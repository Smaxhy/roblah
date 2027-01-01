--[[
	THE NEWER FAMILIES (BitLeveling): seventeen ORIGINAL monster families, their kinds, their
	bestiary pages and their bodies. None of them is in Solo Leveling; every name and design here
	is this game's own.

		gloomhorns     dusk stags with lanterns in their antlers        quad      grove, thorns, roots
		cinderfolk     living coal people with fire for hair            biped     forge, lava tubes, caldera
		hermits        crabs living in borrowed houses (urns, helms)    crawler   coral, drowned city, salt
		glassborn      crystal beings with shards going round them      orbit     mirrors, cathedral, stars
		rollbacks      banded rollers that curl and roll at you         quad      quarry, burrows, tombs
		marionettes    puppets on glowing strings from nowhere          float     toy box, manor, arena
		anglers        lure fish that swim through the air              swim      drowned city, coral, bog
		skyrays        manta rays gliding over the clouds               flyer     sky islands, storm peak
		masques        floating masks trailing ribbons                  float     sanctum, bamboo, manor
		rimemoths      frost moths with feather feelers                 flyer     ice, crevasse, citadel
		orreries       brass rings around a little sun                  orbit     clockwork, library, stars
		gourdlings     gourd-headed scarecrows hopping on a post        hop       graveyard, manor, maze
		driftjellies   floating jellyfish with stinging threads         tentacled coral, drowned, rift
		totems         stacked carved heads that turn to watch you      hop       jungle, tomb, arena
		woolhorns      shaggy curl-horned rams and yaks                 quad      snowfield, storm peak
		foldwings      folded paper birds and dragons                   flyer     library, toy box, sky
		glimmersnails  snails with crystal shells                       slither   mushrooms, slime, bog

	Hunter/Monsters reads STYLE and ROWS (the kinds join its table) and hands its PLANS to
	Hunter/MonsterKinBodies, which adds the bodies; Hunter/Bestiary reads FAMILIES, KINDS and FOES. Each kind of a
	family has a piece the others don't (tests/unique_models_check: no recolours).

	The moving pieces the bodies add hang on joints client/MonsterAnim turns by name: Whirl1..6
	(round and round), Tumble1..4 (a gimbal ring rolling), Sway1..8 (a lantern, a loose leg, a
	ribbon: swinging), Pulse1..8 (a fin, a flap, a frill: opening and shutting), Lure (bobbing on
	its stalk) and Curl (a shell that rolls when it charges).

	TROPHY[family]: what a kill leaves with its crystal (a horn, a coal, a shell...), and how much
	more the collection team pays for it (server/HunterLive: a dropped crystal's name and price).
]]

local MonsterKin = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local V = Vector3.new

-- ── how each family looks by default, and what it does to the numbers ─────────────
MonsterKin.STYLE = {
	gloomhorns = { gait = "quad", c = rgb(62, 56, 80), a = rgb(196, 178, 148), eye = rgb(160, 230, 255), atk = "horn", b = { plan = "stag" }, stats = { spd = 4 } },
	cinderfolk = { gait = "biped", c = rgb(46, 40, 38), a = rgb(255, 120, 40), eye = rgb(255, 210, 90), atk = "slam", b = { plan = "cinder" }, stats = { hp = 1.05, dmg = 1.05 } },
	hermits = { gait = "crawler", c = rgb(206, 92, 60), a = rgb(232, 214, 176), eye = rgb(255, 240, 150), atk = "claw", b = { plan = "hermit" }, stats = { hp = 1.15, spd = -2 } },
	glassborn = { gait = "orbit", c = rgb(170, 220, 255), a = rgb(236, 248, 255), eye = rgb(200, 240, 255), atk = "cast", b = { plan = "prism" }, stats = { hp = 0.9, dmg = 1.1 } },
	rollbacks = { gait = "quad", c = rgb(156, 124, 92), a = rgb(112, 92, 72), eye = rgb(255, 200, 120), atk = "horn", b = { plan = "roller" }, stats = { hp = 1.15 } },
	marionettes = { gait = "float", c = rgb(194, 152, 104), a = rgb(170, 40, 60), eye = rgb(196, 166, 255), atk = "swing", b = { plan = "puppet" }, stats = { spd = 1 } },
	anglers = { gait = "swim", c = rgb(52, 62, 84), a = rgb(124, 144, 166), eye = rgb(180, 255, 200), atk = "bite", b = { plan = "angler" }, stats = { dmg = 1.1, spd = -1 } },
	skyrays = { gait = "flyer", c = rgb(72, 112, 152), a = rgb(222, 232, 242), eye = rgb(170, 220, 255), atk = "sting", b = { plan = "ray" }, stats = { spd = 3 } },
	masques = { gait = "float", c = rgb(238, 232, 222), a = rgb(164, 40, 52), eye = rgb(255, 210, 120), atk = "cast", b = { plan = "mask" }, stats = { hp = 0.85, dmg = 1.1, spd = 1 } },
	rimemoths = { gait = "flyer", c = rgb(222, 232, 246), a = rgb(140, 180, 232), eye = rgb(120, 200, 255), atk = "cast", b = { plan = "moth" }, stats = { hp = 0.85, spd = 3 } },
	orreries = { gait = "orbit", c = rgb(182, 142, 72), a = rgb(92, 72, 52), eye = rgb(255, 230, 150), atk = "cast", b = { plan = "orrery" }, stats = { hp = 1.1, spd = -3 } },
	gourdlings = { gait = "hop", c = rgb(232, 132, 42), a = rgb(156, 124, 72), eye = rgb(255, 200, 60), atk = "swing", b = { plan = "gourd" } },
	driftjellies = { gait = "tentacled", c = rgb(192, 142, 232), a = rgb(255, 182, 230), eye = rgb(220, 160, 255), atk = "whip", b = { plan = "jelly" }, stats = { hp = 0.95, spd = -3 } },
	totems = { gait = "hop", c = rgb(152, 102, 62), a = rgb(60, 162, 152), eye = rgb(255, 210, 100), atk = "slam", b = { plan = "totem" }, stats = { hp = 1.2, spd = -4 } },
	woolhorns = { gait = "quad", c = rgb(222, 212, 192), a = rgb(112, 92, 72), eye = rgb(255, 210, 120), atk = "horn", b = { plan = "shaggy" }, stats = { hp = 1.1, spd = 2 } },
	foldwings = { gait = "flyer", c = rgb(242, 238, 226), a = rgb(204, 62, 62), eye = rgb(255, 150, 120), atk = "peck", b = { plan = "origami" }, stats = { hp = 0.8, dmg = 1.05, spd = 4 } },
	glimmersnails = { gait = "slither", c = rgb(162, 192, 142), a = rgb(150, 220, 255), eye = rgb(200, 255, 220), atk = "slam", b = { plan = "snail" }, stats = { hp = 1.2, dmg = 0.9, spd = -5 } },
}

-- ── the kinds: { id, family, rank, role, behaviour, name, opts } (opts as Hunter/Monsters' R;
-- b.kin holds the body's own knobs, read by the plan) ───────────────────────────────
MonsterKin.ROWS = {}
local function R(id: string, fam: string, rank: number, role: string, beh: string, name: string, o: any)
	table.insert(MonsterKin.ROWS, { id, fam, rank, role, beh, name, o or {} })
end
local function kin(t: any): any
	return { kin = t }
end

-- gloomhorns
R("gloomfawn", "gloomhorns", 1, "swarm", "swarm", "Gloomfawn", { s = 0.6, sp = { "leap" }, b = kin({ spots = true, bigEars = true }) })
R("gloomhorn_buck", "gloomhorns", 2, "warrior", "melee", "Gloomhorn Buck", { s = 0.95, sp = { "charge" }, b = kin({ tines = 2 }) })
R("lantern_stag", "gloomhorns", 3, "caster", "caster", "Lantern Stag", { s = 1.1, sp = { "shadowbolt", "ward" }, basic = "shadowbolt", atk = "cast", b = kin({ tines = 3, lanterns = 4 }) })
R("hush_doe", "gloomhorns", 3, "shaman", "healer", "Hush Doe", { s = 1.0, c = rgb(80, 72, 96), sp = { "heal", "howl" }, atk = "cast", b = kin({ collar = true, bigEars = true }) })
R("thornback_stag", "gloomhorns", 4, "brute", "brute", "Thornback Stag", { s = 1.45, c = rgb(58, 62, 52), a = rgb(120, 96, 64), sp = { "charge", "stomp" }, b = kin({ tines = 2, thorns = true, bark = true, bulk = 1.25 }) })
R("mist_stag", "gloomhorns", 5, "ambusher", "melee", "Mist Stag", { s = 1.4, c = rgb(150, 170, 200), eye = rgb(220, 240, 255), sp = { "ambush", "blink" }, b = kin({ tines = 4, mist = true }) })
R("gloomhorn_elder", "gloomhorns", 5, "leader", "leader", "Gloomhorn Elder", { s = 1.7, c = rgb(54, 48, 70), sp = { "warcry", "howl", "charge" }, b = kin({ tines = 4, lanterns = 6, mane = true, bulk = 1.1 }) })
R("duskcrown_stag", "gloomhorns", 6, "elite", "melee", "Duskcrown Stag", { s = 2.2, c = rgb(40, 34, 58), a = rgb(230, 210, 160), eye = rgb(200, 160, 255), sp = { "charge", "gaze", "stomp" }, b = kin({ tines = 5, crown = true, runes = true, lanterns = 2, bulk = 1.15 }) })
-- cinderfolk
R("emberling", "cinderfolk", 1, "swarm", "swarm", "Emberling", { s = 0.5, sp = { "leap" }, b = kin({ wick = true, bulk = 0.9 }) })
R("cinder_stoker", "cinderfolk", 2, "warrior", "melee", "Cinder Stoker", { s = 0.95, sp = { "charge" }, atk = "swing", b = kin({ poker = true }) })
R("coal_hurler", "cinderfolk", 2, "archer", "ranged", "Coal Hurler", { s = 0.9, sp = { "firepot" }, basic = "firepot", atk = "shoot", b = kin({ sack = true }) })
R("clinker_brute", "cinderfolk", 3, "brute", "brute", "Clinker Brute", { s = 1.35, gait = "stomp", sp = { "slam", "enrage" }, b = kin({ fists = true, bulk = 1.3, slag = true }) })
R("cinder_kindler", "cinderfolk", 3, "shaman", "healer", "Cinder Kindler", { s = 1.0, sp = { "heal", "fire_nova" }, atk = "cast", b = kin({ brazier = true }) })
R("slag_caster", "cinderfolk", 4, "caster", "caster", "Slag Caster", { s = 1.25, sp = { "firebolt", "fire_breath" }, basic = "firebolt", atk = "cast", b = kin({ hood = true, embers = 3 }) })
R("furnace_walker", "cinderfolk", 5, "brute", "brute", "Furnace Walker", { s = 2.0, gait = "stomp", sp = { "fire_breath", "stomp", "regen" }, b = kin({ furnace = true, bulk = 1.25, slag = true }) })
R("ash_regent", "cinderfolk", 6, "leader", "leader", "Ash Regent", { s = 2.4, a = rgb(255, 160, 60), sp = { "warcry", "meteor", "fire_nova" }, atk = "cast", b = kin({ crown = true, embers = 5, flame = 1.4 }) })
-- hermits
R("pebble_hermit", "hermits", 1, "swarm", "swarm", "Pebble Hermit", { s = 0.55, sp = { "shield" }, b = kin({ house = "pebble", houseSize = 0.8 }) })
R("urn_hermit", "hermits", 2, "warrior", "melee", "Urn Hermit", { s = 0.9, a = rgb(170, 110, 70), sp = { "shield", "charge" }, b = kin({ house = "urn" }) })
R("bubble_hermit", "hermits", 2, "archer", "ranged", "Bubble Hermit", { s = 0.85, c = rgb(90, 150, 190), sp = { "scald" }, basic = "scald", atk = "shoot", b = kin({ house = "bubble" }) })
R("helm_hermit", "hermits", 3, "elite", "melee", "Helm Hermit", { s = 1.2, a = rgb(150, 152, 160), sp = { "shield", "cleave" }, b = kin({ house = "helm", bigClaw = 1.6 }) })
R("bell_hermit", "hermits", 3, "caster", "caster", "Bell Hermit", { s = 1.1, a = rgb(200, 160, 70), sp = { "scream", "ward" }, atk = "cast", b = kin({ house = "bell" }) })
R("reef_hermit", "hermits", 4, "shaman", "healer", "Reef Hermit", { s = 1.25, c = rgb(230, 120, 110), a = rgb(250, 150, 170), sp = { "heal", "ward" }, atk = "cast", b = kin({ house = "coral" }) })
R("anchor_hermit", "hermits", 5, "brute", "brute", "Anchor Hermit", { s = 1.9, c = rgb(150, 70, 50), a = rgb(90, 100, 110), sp = { "slam", "quake", "shield" }, b = kin({ house = "anchor", bigClaw = 1.9 }) })
R("palace_hermit", "hermits", 6, "leader", "leader", "Palace Hermit", { s = 2.5, c = rgb(190, 80, 60), a = rgb(236, 226, 200), sum = "pebble_hermit", sp = { "warcry", "summon", "quake" }, b = kin({ house = "palace", houseSize = 1.2 }) })
-- glassborn
R("glass_mote", "glassborn", 1, "swarm", "swarm", "Glass Mote", { s = 0.55, sp = { "blink" }, atk = "lunge", b = kin({ orbs = 2, glint = true }) })
R("glass_splinter", "glassborn", 2, "archer", "ranged", "Glass Splinter", { s = 0.85, sp = { "shard" }, basic = "shard", atk = "shoot", b = kin({ orbs = 3, quills = true }) })
R("facet_knight", "glassborn", 3, "elite", "melee", "Facet Knight", { s = 1.15, c = rgb(150, 200, 240), sp = { "cleave", "shield" }, atk = "swing", b = kin({ orbs = 2, blades = true }) })
R("prism_eye", "glassborn", 3, "caster", "caster", "Prism Eye", { s = 1.1, eye = rgb(255, 200, 255), sp = { "lightning", "blink" }, b = kin({ orbs = 4, iris = true }) })
R("mirror_saint", "glassborn", 4, "shaman", "healer", "Mirror Saint", { s = 1.3, c = rgb(220, 236, 250), sp = { "heal", "ward" }, b = kin({ orbs = 4, panes = true }) })
R("shard_warden", "glassborn", 5, "elite", "melee", "Shard Warden", { s = 1.8, c = rgb(120, 180, 230), sp = { "cleave", "shield", "shard" }, atk = "swing", b = kin({ orbs = 3, halberd = true }) })
R("glass_chandelier", "glassborn", 5, "caster", "caster", "Glass Chandelier", { s = 1.7, a = rgb(255, 240, 200), eye = rgb(255, 240, 200), sp = { "meteor", "shard" }, basic = "shard", b = kin({ orbs = 0, rings = 2 }) })
R("glass_sovereign", "glassborn", 6, "leader", "leader", "Glass Sovereign", { s = 2.4, c = rgb(190, 170, 255), eye = rgb(230, 210, 255), sp = { "warcry", "lightning", "ward" }, b = kin({ orbs = 6, crown = true, blades = true }) })
-- rollbacks
R("rollpup", "rollbacks", 1, "swarm", "swarm", "Rollpup", { s = 0.55, sp = { "charge" }, b = kin({ bands = 3, bigEars = true }) })
R("burrow_roller", "rollbacks", 2, "burrower", "burrower", "Burrow Roller", { s = 0.9, sp = { "burrow" }, b = kin({ bands = 4, diggers = true }) })
R("spikeback_roller", "rollbacks", 3, "warrior", "melee", "Spikeback Roller", { s = 1.15, sp = { "charge", "shield" }, b = kin({ bands = 5, spikes = true }) })
R("sand_spitter", "rollbacks", 3, "archer", "ranged", "Sand Spitter", { s = 1.05, c = rgb(206, 176, 120), sp = { "sling", "burrow" }, basic = "sling", atk = "shoot", b = kin({ bands = 4, cheeks = true }) })
R("boulder_roller", "rollbacks", 4, "brute", "brute", "Boulder Roller", { s = 1.6, c = rgb(130, 126, 120), a = rgb(100, 98, 96), sp = { "charge", "slam" }, b = kin({ bands = 5, stone = true }) })
R("quarry_matron", "rollbacks", 5, "leader", "leader", "Quarry Matron", { s = 1.9, sp = { "warcry", "charge", "quake" }, b = kin({ bands = 6, gems = true, harness = true }) })
R("mountainback", "rollbacks", 6, "brute", "brute", "Mountainback", { s = 2.9, c = rgb(120, 110, 100), a = rgb(96, 90, 84), sp = { "quake", "stomp", "charge" }, b = kin({ bands = 6, peak = true, stone = true }) })
-- marionettes
R("jester_doll", "marionettes", 1, "swarm", "swarm", "Jester Doll", { s = 0.6, sp = { "leap" }, b = kin({ hat = "jester" }) })
R("stringed_soldier", "marionettes", 2, "warrior", "melee", "Stringed Soldier", { s = 0.95, a = rgb(60, 70, 150), sp = { "charge" }, b = kin({ hat = "shako", sword = true }) })
R("ballet_doll", "marionettes", 3, "elite", "melee", "Ballet Doll", { s = 1.05, a = rgb(240, 170, 200), sp = { "blink", "cleave" }, b = kin({ tutu = true, hat = "bun" }) })
R("doll_archer", "marionettes", 3, "archer", "ranged", "Doll Archer", { s = 1.0, a = rgb(60, 120, 70), sp = { "arrow", "volley" }, basic = "arrow", atk = "shoot", b = kin({ bow = true, hat = "cap" }) })
R("string_witch", "marionettes", 4, "caster", "caster", "String Witch", { s = 1.2, a = rgb(90, 40, 120), eye = rgb(220, 120, 255), sp = { "shadowbolt", "web" }, basic = "shadowbolt", atk = "cast", b = kin({ hat = "witch", threads = true }) })
R("puppet_keeper", "marionettes", 5, "summoner", "summoner", "Puppet Keeper", { s = 1.5, c = rgb(120, 96, 80), a = rgb(40, 30, 50), sum = "jester_doll", sp = { "summon", "lash" }, atk = "cast", b = kin({ controls = true, hat = "top" }) })
R("giant_marionette", "marionettes", 5, "brute", "brute", "Giant Marionette", { s = 2.4, c = rgb(150, 110, 76), sp = { "slam", "stomp" }, atk = "slam", b = kin({ nails = true, hat = "none" }) })
R("curtain_king", "marionettes", 6, "leader", "leader", "Curtain King", { s = 2.3, c = rgb(230, 220, 200), a = rgb(150, 20, 40), eye = rgb(255, 90, 120), sum = "stringed_soldier", sp = { "warcry", "summon", "drain" }, b = kin({ hat = "crown", curtain = true }) })
-- anglers
R("anglerfry", "anglers", 1, "swarm", "swarm", "Anglerfry", { s = 0.55, sp = { "leap" }, b = kin({}) })
R("mud_lurker", "anglers", 2, "ambusher", "melee", "Mud Lurker", { s = 1.0, c = rgb(80, 72, 56), a = rgb(120, 110, 80), sp = { "ambush", "lash" }, b = kin({ barbels = true, flat = true }) })
R("glowmaw", "anglers", 3, "warrior", "melee", "Glowmaw", { s = 1.2, sp = { "charge" }, b = kin({ glowTeeth = true, jaw = 1.25 }) })
R("ink_angler", "anglers", 3, "archer", "ranged", "Ink Angler", { s = 1.1, c = rgb(40, 40, 60), sp = { "spit", "ink" }, basic = "spit", atk = "shoot", b = kin({ inkSac = true }) })
R("lamp_angler", "anglers", 4, "caster", "caster", "Lamp Angler", { s = 1.35, eye = rgb(255, 250, 170), sp = { "gaze", "shard" }, basic = "shard", atk = "cast", b = kin({ lures = 3 }) })
R("gulper", "anglers", 5, "brute", "brute", "Gulper", { s = 2.0, c = rgb(60, 50, 70), sp = { "drain", "slam" }, b = kin({ pouch = true, jaw = 1.5 }) })
R("deep_lantern", "anglers", 6, "leader", "leader", "Deep Lantern", { s = 2.6, c = rgb(30, 34, 54), eye = rgb(120, 255, 230), sp = { "warcry", "ink", "drain" }, b = kin({ lures = 3, spines = true, jaw = 1.3 }) })
-- skyrays
R("kite_ray", "skyrays", 1, "flier", "flier", "Kite Ray", { s = 0.6, sp = { "dive" }, b = kin({ streamers = true }) })
R("glider_ray", "skyrays", 2, "flier", "flier", "Glider Ray", { s = 0.95, sp = { "dive", "sting" }, b = kin({ barb = true, spots = true }) })
R("spark_ray", "skyrays", 3, "caster", "caster", "Spark Ray", { s = 1.1, c = rgb(60, 80, 140), a = rgb(170, 230, 255), sp = { "lightning", "dive" }, b = kin({ sparks = true }) })
R("barb_ray", "skyrays", 3, "warrior", "melee", "Barb Ray", { s = 1.15, c = rgb(90, 96, 120), sp = { "sting", "lash" }, b = kin({ barb = true, spines = true }) })
R("cloud_ray", "skyrays", 4, "shaman", "healer", "Cloud Ray", { s = 1.4, c = rgb(200, 214, 236), sp = { "heal", "ward" }, b = kin({ clouds = true }) })
R("storm_ray", "skyrays", 5, "brute", "brute", "Storm Ray", { s = 2.1, c = rgb(50, 56, 80), a = rgb(150, 200, 255), sp = { "lightning", "tail_sweep", "dive" }, b = kin({ bolts = true, barb = true }) })
R("sky_mantle", "skyrays", 6, "leader", "leader", "Sky Mantle", { s = 3.0, c = rgb(90, 120, 160), sum = "kite_ray", sp = { "warcry", "lightning", "summon" }, b = kin({ isle = true }) })
-- masques
R("grinning_masque", "masques", 1, "swarm", "swarm", "Grinning Masque", { s = 0.6, sp = { "blink" }, atk = "lunge", b = kin({ face = "grin" }) })
R("weeping_masque", "masques", 2, "caster", "caster", "Weeping Masque", { s = 0.95, a = rgb(60, 80, 140), eye = rgb(140, 200, 255), sp = { "frostbolt" }, basic = "frostbolt", b = kin({ face = "weep" }) })
R("fox_masque", "masques", 3, "elite", "melee", "Fox Masque", { s = 1.05, c = rgb(250, 246, 240), a = rgb(200, 60, 40), sp = { "blink", "cleave" }, atk = "swing", b = kin({ face = "fox", blades = true }) })
R("horned_masque", "masques", 3, "brute", "brute", "Horned Masque", { s = 1.3, c = rgb(190, 60, 50), a = rgb(40, 30, 30), sp = { "slam", "enrage" }, atk = "slam", b = kin({ face = "horned", club = true }) })
R("sun_masque", "masques", 4, "shaman", "healer", "Sun Masque", { s = 1.25, c = rgb(250, 220, 140), a = rgb(230, 140, 40), sp = { "heal", "fire_nova" }, b = kin({ face = "sun" }) })
R("twin_masque", "masques", 5, "elite", "melee", "Twin Masque", { s = 1.6, c = rgb(230, 230, 236), a = rgb(30, 30, 40), sp = { "blink", "drain", "cleave" }, atk = "swing", b = kin({ face = "twin", rapier = true }) })
R("masque_of_the_court", "masques", 6, "leader", "leader", "Masque of the Court", { s = 2.2, c = rgb(240, 230, 210), a = rgb(120, 30, 60), eye = rgb(255, 220, 140), sum = "grinning_masque", sp = { "warcry", "summon", "shadowbolt" }, b = kin({ face = "court", court = 4 }) })
-- rimemoths
R("flake_moth", "rimemoths", 1, "flier", "flier", "Flake Moth", { s = 0.55, sp = { "dive" }, b = kin({ flakes = true }) })
R("frost_duster", "rimemoths", 2, "caster", "caster", "Frost Duster", { s = 0.9, sp = { "frostbolt" }, basic = "frostbolt", b = kin({ dust = true }) })
R("glow_moth", "rimemoths", 3, "flier", "flier", "Glow Moth", { s = 1.05, a = rgb(150, 255, 220), eye = rgb(170, 255, 230), sp = { "dive", "blink" }, atk = "bite", b = kin({ lamp = true }) })
R("veil_moth", "rimemoths", 3, "shaman", "healer", "Veil Moth", { s = 1.1, a = rgb(200, 190, 240), sp = { "heal", "ward" }, b = kin({ streamers = true }) })
R("blizzard_moth", "rimemoths", 4, "caster", "caster", "Blizzard Moth", { s = 1.4, a = rgb(110, 160, 230), sp = { "frost_breath", "frost_nova" }, b = kin({ icicles = true }) })
R("rime_empress", "rimemoths", 5, "leader", "leader", "Rime Empress", { s = 1.8, a = rgb(170, 140, 240), eye = rgb(200, 180, 255), sum = "flake_moth", sp = { "warcry", "frost_nova", "summon" }, b = kin({ diadem = true, train = true }) })
R("aurora_moth", "rimemoths", 6, "flier", "flier", "Aurora Moth", { s = 2.3, c = rgb(210, 236, 246), a = rgb(120, 255, 190), eye = rgb(180, 255, 220), sp = { "frost_breath", "lightning", "dive" }, atk = "bite", b = kin({ aurora = true }) })
-- orreries
R("tick_gyro", "orreries", 1, "swarm", "swarm", "Tick Gyro", { s = 0.55, sp = { "charge" }, atk = "lunge", b = kin({ rings = 1, cogs = true }) })
R("brass_beacon", "orreries", 2, "archer", "ranged", "Brass Beacon", { s = 0.85, sp = { "shard" }, basic = "shard", atk = "shoot", b = kin({ rings = 1, lens = true }) })
R("gimbal_guard", "orreries", 3, "warrior", "melee", "Gimbal Guard", { s = 1.15, sp = { "shield", "cleave" }, atk = "slam", b = kin({ rings = 2, hammers = true }) })
R("astrolabe", "orreries", 3, "caster", "caster", "Astrolabe", { s = 1.1, a = rgb(60, 70, 120), eye = rgb(170, 200, 255), sp = { "lightning", "blink" }, b = kin({ rings = 2, dial = true }) })
R("planet_wheel", "orreries", 4, "summoner", "summoner", "Planet Wheel", { s = 1.4, sum = "tick_gyro", sp = { "summon", "shard" }, b = kin({ rings = 1, planets = 4 }) })
R("eclipse_engine", "orreries", 5, "brute", "brute", "Eclipse Engine", { s = 1.9, c = rgb(120, 96, 60), eye = rgb(255, 140, 80), sp = { "slam", "meteor", "charge" }, atk = "slam", b = kin({ rings = 3, eclipse = true, hammers = true }) })
R("grand_orrery", "orreries", 6, "leader", "leader", "Grand Orrery", { s = 2.5, c = rgb(210, 170, 90), sp = { "warcry", "meteor", "ward" }, b = kin({ rings = 4, planets = 6, spire = true }) })
-- gourdlings
R("gourd_sprout", "gourdlings", 1, "swarm", "swarm", "Gourd Sprout", { s = 0.55, sp = { "leap" }, atk = "bite", b = kin({ leaves = true }) })
R("straw_guard", "gourdlings", 2, "warrior", "melee", "Straw Guard", { s = 1.0, a = rgb(120, 96, 60), sp = { "cleave" }, b = kin({ hat = true, sickle = true }) })
R("vine_gourd", "gourdlings", 3, "shaman", "healer", "Vine Gourd", { s = 1.05, c = rgb(150, 190, 80), sp = { "heal", "spores" }, atk = "cast", b = kin({ vines = true }) })
R("lantern_gourd", "gourdlings", 3, "caster", "caster", "Lantern Gourd", { s = 1.05, sp = { "firebolt", "fire_nova" }, basic = "firebolt", atk = "cast", b = kin({ lantern = true }) })
R("field_reaper", "gourdlings", 4, "brute", "brute", "Field Reaper", { s = 1.5, c = rgb(200, 110, 40), sp = { "cleave", "charge" }, b = kin({ scythe = true, sack = true }) })
R("patch_king", "gourdlings", 5, "leader", "leader", "Patch King", { s = 1.8, c = rgb(240, 150, 40), a = rgb(110, 40, 70), sum = "gourd_sprout", sp = { "warcry", "summon", "firepot" }, b = kin({ crown = true, cape = true }) })
R("great_gourd", "gourdlings", 6, "brute", "brute", "Great Gourd", { s = 2.5, c = rgb(220, 110, 30), sp = { "stomp", "fire_breath", "regen" }, atk = "slam", b = kin({ gourds = true, roots = true }) })
-- driftjellies
R("dropjelly", "driftjellies", 1, "swarm", "swarm", "Dropjelly", { s = 0.55, sp = { "lash" }, b = kin({ tents = 4, dots = true }) })
R("stinging_bell", "driftjellies", 2, "warrior", "melee", "Stinging Bell", { s = 0.95, sp = { "sting", "lash" }, b = kin({ tents = 6, nettles = true }) })
R("glowbell", "driftjellies", 3, "shaman", "healer", "Glowbell", { s = 1.05, c = rgb(160, 230, 210), eye = rgb(180, 255, 230), sp = { "heal", "ward" }, atk = "cast", b = kin({ tents = 6, halo = true }) })
R("sparkbell", "driftjellies", 3, "caster", "caster", "Sparkbell", { s = 1.05, c = rgb(150, 170, 255), eye = rgb(200, 230, 255), sp = { "lightning", "ink" }, atk = "cast", b = kin({ tents = 5, sparks = true }) })
R("crown_jelly", "driftjellies", 4, "brute", "brute", "Crown Jelly", { s = 1.5, c = rgb(230, 120, 160), sp = { "drain", "lash", "regen" }, b = kin({ tents = 8, crest = true }) })
R("brood_bell", "driftjellies", 5, "summoner", "summoner", "Brood Bell", { s = 1.8, sum = "dropjelly", sp = { "summon", "lash" }, atk = "cast", b = kin({ tents = 6, polyps = true }) })
R("storm_bell", "driftjellies", 6, "leader", "leader", "Storm Bell", { s = 2.4, c = rgb(120, 140, 230), eye = rgb(170, 220, 255), sp = { "warcry", "lightning", "drain" }, b = kin({ tents = 10, sail = true }) })
-- totems
R("peg_totem", "totems", 1, "swarm", "swarm", "Peg Totem", { s = 0.6, sp = { "leap" }, b = kin({ heads = 2 }) })
R("guard_totem", "totems", 2, "warrior", "melee", "Guard Totem", { s = 0.95, sp = { "shield" }, b = kin({ heads = 3, shield = true }) })
R("drum_totem", "totems", 3, "shaman", "healer", "Drum Totem", { s = 1.05, a = rgb(200, 80, 60), sp = { "heal", "howl" }, atk = "cast", b = kin({ heads = 3, drum = true }) })
R("eye_totem", "totems", 3, "caster", "caster", "Eye Totem", { s = 1.05, a = rgb(220, 180, 60), sp = { "gaze", "firebolt" }, basic = "firebolt", atk = "cast", b = kin({ heads = 3, eye = true }) })
R("thunder_totem", "totems", 4, "caster", "caster", "Thunder Totem", { s = 1.35, a = rgb(80, 140, 220), sp = { "lightning", "quake" }, atk = "cast", b = kin({ heads = 4, wings = true, bolt = true }) })
R("crusher_totem", "totems", 5, "brute", "brute", "Crusher Totem", { s = 1.8, c = rgb(120, 90, 70), sp = { "slam", "quake", "stomp" }, b = kin({ heads = 5, fists = true }) })
R("sky_totem", "totems", 6, "leader", "leader", "Sky Totem", { s = 2.3, a = rgb(230, 190, 60), sum = "peg_totem", sp = { "warcry", "lightning", "summon" }, atk = "cast", b = kin({ heads = 6, wings = true, sun = true }) })
-- woolhorns
R("woollamb", "woolhorns", 1, "swarm", "swarm", "Woollamb", { s = 0.55, sp = { "charge" }, b = kin({ nubs = true }) })
R("curlhorn_ram", "woolhorns", 2, "warrior", "melee", "Curlhorn Ram", { s = 0.95, sp = { "charge" }, b = kin({ curl = 1 }) })
R("bellwether", "woolhorns", 3, "shaman", "healer", "Bellwether", { s = 1.05, sp = { "heal", "howl" }, atk = "cast", b = kin({ curl = 1, bell = true }) })
R("shag_yak", "woolhorns", 3, "brute", "brute", "Shag Yak", { s = 1.35, c = rgb(110, 84, 64), a = rgb(230, 220, 200), sp = { "stomp", "charge" }, b = kin({ yak = true, hump = true }) })
R("thunder_ram", "woolhorns", 4, "elite", "melee", "Thunder Ram", { s = 1.4, c = rgb(90, 96, 120), a = rgb(170, 220, 255), sp = { "charge", "lightning" }, b = kin({ curl = 1.2, sparks = true }) })
R("flock_mother", "woolhorns", 5, "leader", "leader", "Flock Mother", { s = 1.8, sp = { "warcry", "stomp", "charge" }, b = kin({ curl = 1.3, ribbons = true }) })
R("glacier_ram", "woolhorns", 6, "brute", "brute", "Glacier Ram", { s = 2.6, c = rgb(210, 230, 245), a = rgb(150, 210, 255), eye = rgb(140, 220, 255), sp = { "frost_breath", "quake", "charge" }, b = kin({ curl = 1.5, glacier = true }) })
-- foldwings
R("paper_sparrow", "foldwings", 1, "flier", "flier", "Paper Sparrow", { s = 0.55, sp = { "dive" }, b = kin({}) })
R("fold_crane", "foldwings", 2, "flier", "flier", "Fold Crane", { s = 0.95, sp = { "dive" }, b = kin({ crane = true }) })
R("letter_hawk", "foldwings", 2, "archer", "ranged", "Letter Hawk", { s = 0.9, c = rgb(236, 220, 190), sp = { "javelin" }, basic = "javelin", atk = "shoot", b = kin({ seal = true }) })
R("inkwing", "foldwings", 3, "caster", "caster", "Inkwing", { s = 1.1, c = rgb(40, 40, 48), a = rgb(120, 110, 150), eye = rgb(190, 150, 255), sp = { "ink", "shadowbolt" }, basic = "shadowbolt", atk = "cast", b = kin({ ink = true }) })
R("paper_swan", "foldwings", 4, "shaman", "healer", "Paper Swan", { s = 1.35, a = rgb(220, 190, 90), sp = { "heal", "ward" }, atk = "cast", b = kin({ swan = true }) })
R("fold_dragon", "foldwings", 5, "brute", "brute", "Fold Dragon", { s = 2.0, a = rgb(220, 60, 40), eye = rgb(255, 180, 80), sp = { "fire_breath", "dive" }, atk = "bite", b = kin({ dragon = true }) })
R("thousand_fold", "foldwings", 6, "leader", "leader", "Thousand Fold", { s = 2.5, a = rgb(255, 140, 60), eye = rgb(255, 200, 120), sum = "paper_sparrow", sp = { "warcry", "fire_breath", "summon" }, b = kin({ flock = 5, flames = true }) })
-- glimmersnails
R("bead_snail", "glimmersnails", 1, "swarm", "swarm", "Bead Snail", { s = 0.55, sp = { "shield" }, b = kin({}) })
R("slick_snail", "glimmersnails", 2, "warrior", "melee", "Slick Snail", { s = 0.95, sp = { "lash", "shield" }, b = kin({ trail = true }) })
R("acid_snail", "glimmersnails", 2, "archer", "ranged", "Acid Snail", { s = 0.9, c = rgb(170, 200, 80), a = rgb(200, 255, 120), sp = { "spit" }, basic = "spit", atk = "shoot", b = kin({ siphon = true }) })
R("lamp_snail", "glimmersnails", 3, "shaman", "healer", "Lamp Snail", { s = 1.1, a = rgb(255, 230, 150), eye = rgb(255, 240, 180), sp = { "heal", "ward" }, atk = "cast", b = kin({ lamp = true }) })
R("geode_snail", "glimmersnails", 4, "brute", "brute", "Geode Snail", { s = 1.5, c = rgb(130, 120, 110), a = rgb(190, 120, 255), sp = { "shield", "slam", "regen" }, b = kin({ geode = true }) })
R("prism_snail", "glimmersnails", 5, "caster", "caster", "Prism Snail", { s = 1.7, a = rgb(255, 200, 255), sp = { "shard", "frost_nova" }, basic = "shard", atk = "cast", b = kin({ prism = true }) })
R("cathedral_snail", "glimmersnails", 6, "leader", "leader", "Cathedral Snail", { s = 2.6, a = rgb(200, 220, 255), sum = "bead_snail", sp = { "warcry", "quake", "summon" }, b = kin({ spire = true }) })

-- ── the bestiary: the families ────────────────────────────────────────────────
MonsterKin.FAMILIES = {
	gloomhorns = {
		name = "Gloomhorns", canon = false,
		note = "ORIGINAL: gloomhorns are this game's own: dusk stags of the forest Gates.",
		habitat = "E to S Gates: forests with no sky, thorn mazes, the roots of huge trees.",
		behaviour = "A herd. Fawns rush you, bucks charge, a doe keeps them well, and the old ones hang lanterns in their antlers to call the rest.",
		weakness = "The legs. A stag that can't run can't charge.",
		text = "Tall, dark deer with long legs and pale antlers. The big ones carry lights in their antlers, and the light is how they find you.",
	},
	cinderfolk = {
		name = "Cinderfolk", canon = false,
		note = "ORIGINAL: cinderfolk are this game's own: living coal from the fire Gates.",
		habitat = "E to S Gates: forges, lava tubes, the walls of a living volcano.",
		behaviour = "Hot and slow. Stokers swing pokers, hurlers throw burning coal, kindlers feed the others fire, and the big ones open a furnace in their chests.",
		weakness = "Water and cold. A cinderfolk that cools goes gray and cracks.",
		text = "Lumps of coal that walk, with fire for hair and cracks that glow. Where they stand, the floor goes black.",
	},
	hermits = {
		name = "Shell Hermits", canon = false,
		note = "ORIGINAL: shell hermits are this game's own: crabs that live in things they find.",
		habitat = "E to S Gates: coral grottos, drowned cities, salt flats, bogs.",
		behaviour = "They hide, then pinch. Each one carries a house, an urn, a helmet, a bell, and pulls into it when hit.",
		weakness = "The soft back legs, under the house. Flip one and it's done.",
		text = "Red crabs on long legs, each with a house on its back that it took from somewhere. The oldest carry whole towers.",
	},
	glassborn = {
		name = "Glassborn", canon = false,
		note = "ORIGINAL: the glassborn are this game's own: living crystal from the bright Gates.",
		habitat = "E to S Gates: halls of mirrors, crystal cathedrals, the craters where stars fell.",
		behaviour = "They float and shine. Shards go round them like moons, and they throw them, or swing them as blades.",
		weakness = "Blunt blows. Glass cracks where a sword would slide.",
		text = "Clear crystal shapes with a light inside, and sharp pieces going round and round them. They ring softly when they move.",
	},
	rollbacks = {
		name = "Rollbacks", canon = false,
		note = "ORIGINAL: rollbacks are this game's own: banded beasts that curl up and roll.",
		habitat = "E to S Gates: quarries, sand tunnels, tombs, dens.",
		behaviour = "They curl into a ball and roll straight at you, then dig in. Spitters stay back and spit stones.",
		weakness = "The belly. A rollback that's uncurled can't guard it.",
		text = "Stout beasts with plated bands down their backs, long ears and a long nose. The biggest one has a mountain on its back.",
	},
	marionettes = {
		name = "Marionettes", canon = false,
		note = "ORIGINAL: marionettes are this game's own: puppets moved by strings that hang from nothing.",
		habitat = "E to S Gates: toy boxes, empty manors, old theaters and arenas.",
		behaviour = "A show. Dolls dance in, soldiers march, archers shoot from the back, and a puppet keeper pulls more strings.",
		weakness = "The strings. Cut them and the doll falls.",
		text = "Wooden dolls with painted faces, hanging from glowing strings that go up into the dark. Nobody has found the hands that hold them.",
	},
	anglers = {
		name = "Lantern Anglers", canon = false,
		note = "ORIGINAL: lantern anglers are this game's own: deep fish that swim through the air of a Gate.",
		habitat = "E to S Gates: drowned cities, coral grottos, bogs, the void.",
		behaviour = "They wait in the dark with a light on a stalk. Look at the light, and the mouth comes.",
		weakness = "Light. In a bright room their lure is nothing.",
		text = "Big round fish with huge mouths full of needle teeth, and a glowing lure on a stalk over their eyes.",
	},
	skyrays = {
		name = "Skyrays", canon = false,
		note = "ORIGINAL: skyrays are this game's own: manta rays of the sky Gates.",
		habitat = "E to S Gates: sky islands, storm peaks, salt flats that mirror the sky.",
		behaviour = "They glide high and drop down to sting. Spark rays call lightning, cloud rays heal the flock.",
		weakness = "The ground. A ray that dives too low can be pinned.",
		text = "Wide, flat rays that fly like kites, with long whip tails. The oldest is so big that a little island rides on its back.",
	},
	masques = {
		name = "Masques", canon = false,
		note = "ORIGINAL: masques are this game's own: masks that float with nobody behind them.",
		habitat = "E to S Gates: shrines, bamboo groves, empty manors, arenas.",
		behaviour = "They drift and trick you. Grinning ones blink at you, foxes cut, horned ones smash, and the court mask calls more.",
		weakness = "The back. A masque only sees the way its face points.",
		text = "Painted masks over a drifting veil, trailing long ribbons. Each face is a feeling: a grin, a tear, a fox, the sun.",
	},
	rimemoths = {
		name = "Rimemoths", canon = false,
		note = "ORIGINAL: rimemoths are this game's own: frost moths of the cold Gates.",
		habitat = "E to S Gates: frozen halls, glacier cracks, ice castles, snowfields.",
		behaviour = "A soft swarm. They shake frost dust from their wings, and the big ones breathe snow.",
		weakness = "Fire. Their wings are dust and they burn fast.",
		text = "Fluffy white moths with feather feelers and eye spots on their wings. Where they fly, the air turns to frost.",
	},
	orreries = {
		name = "Orreries", canon = false,
		note = "ORIGINAL: orreries are this game's own: brass star-machines of the clockwork Gates.",
		habitat = "E to S Gates: clockwork foundries, burned libraries, palaces in the sky.",
		behaviour = "They turn and turn. Rings spin faster when they are about to strike, and little planets go round to guard them.",
		weakness = "The core in the middle. Stop the rings and it stops.",
		text = "Brass rings in rings around a tiny sun, with planets on long arms. They tick as they float.",
	},
	gourdlings = {
		name = "Gourdlings", canon = false,
		note = "ORIGINAL: gourdlings are this game's own: gourd-headed scarecrows of the harvest Gates.",
		habitat = "E to S Gates: moonlit graveyards, empty manors, hedge mazes, mushroom woods.",
		behaviour = "They hop on their posts. Scarecrows cut, lanterns throw fire, and the patch king calls up sprouts.",
		weakness = "The post. Break it and the gourdling falls flat.",
		text = "Straw bodies on a wooden post with a carved gourd for a head and a candle glow where the face is.",
	},
	driftjellies = {
		name = "Driftjellies", canon = false,
		note = "ORIGINAL: driftjellies are this game's own: jellyfish that float in the air of a Gate.",
		habitat = "E to S Gates: coral grottos, drowned cities, slime caves, the void.",
		behaviour = "They drift close and drag their stinging threads over you. Some glow and heal, some spark.",
		weakness = "Wind and speed. They are slow, and their bells tear.",
		text = "Glowing see-through bells with long threads hanging down. They pulse as they float, and they never make a sound.",
	},
	totems = {
		name = "Totemkin", canon = false,
		note = "ORIGINAL: totemkin are this game's own: carved poles of stacked heads that wake up.",
		habitat = "E to S Gates: jungle pyramids, tombs, arenas.",
		behaviour = "Slow, tough and watchful. Every head turns to look, the drums heal, the eyes shoot fire, the tall ones call thunder.",
		weakness = "The bottom head. Knock it out and the stack comes down.",
		text = "Poles of carved, painted faces, one on top of the next. They hop to move, and the heads turn on their own.",
	},
	woolhorns = {
		name = "Woolhorns", canon = false,
		note = "ORIGINAL: woolhorns are this game's own: shaggy rams and yaks of the mountain Gates.",
		habitat = "E to S Gates: snowfields, storm peaks, glacier cracks, giant halls.",
		behaviour = "A flock that charges. Rams butt, yaks stomp, a bellwether keeps them well, and the flock mother leads them.",
		weakness = "Turning. A woolhorn charges straight and can't stop.",
		text = "Big, shaggy sheep and yaks with curled horns and thick wool that hides how strong they are.",
	},
	foldwings = {
		name = "Foldwings", canon = false,
		note = "ORIGINAL: foldwings are this game's own: folded paper birds brought to life by mana.",
		habitat = "E to S Gates: burned libraries, toy boxes, sky islands, bamboo groves.",
		behaviour = "Fast and sharp. Sparrows dive, hawks throw paper darts, inkwings spray ink, the paper dragon breathes fire.",
		weakness = "Water and fire. Wet paper can't fly.",
		text = "Birds folded from white paper, with sharp edges and a red seal for an eye. They rustle as they fly.",
	},
	glimmersnails = {
		name = "Glimmersnails", canon = false,
		note = "ORIGINAL: glimmersnails are this game's own: snails with shells of crystal.",
		habitat = "E to S Gates: mushroom woods, slime caves, bogs, crystal halls.",
		behaviour = "Slow and hard to hurt. They pull into their shells, spit, and leave slick trails. The biggest has a church on its back.",
		weakness = "Salt and fire. And the soft body, when it comes out.",
		text = "Pale soft snails with eye stalks, under shells of clear crystal that glow from inside.",
	},
}

-- ── the bestiary: one line for every kind ─────────────────────────────────────────
MonsterKin.KINDS = {
	gloomfawn = { text = "A spotted dark fawn that leaps at you. It has no antlers yet, just a bad temper." },
	gloomhorn_buck = { text = "A young stag with short pale antlers. It lowers its head and runs." },
	lantern_stag = { text = "A stag with four lanterns hanging from its antlers. It throws their dark light at you." },
	hush_doe = { text = "A doe with a ring of glowing beads at its throat. It calls, and the herd heals." },
	thornback_stag = { text = "A huge stag grown over with bark and thorns. It charges and stamps." },
	mist_stag = { text = "A see-through stag of mist. It waits without a sound, then steps out of nowhere." },
	gloomhorn_elder = { text = "The old herd leader, with a ruff and six lanterns. Its call makes the herd brave." },
	duskcrown_stag = { text = "A stag with a ring of light over its antlers and runes on its sides. Don't meet its eyes." },
	emberling = { text = "A little coal person with a wick for a head. It hops at you and burns." },
	cinder_stoker = { text = "A coal fighter with a glowing poker. It charges in to stir you up." },
	coal_hurler = { text = "Carries a sack of burning coal and throws it, one lump at a time." },
	clinker_brute = { text = "A big coal brute with slag lumps for fists. Hit it and it gets hotter." },
	cinder_kindler = { text = "A coal shaman with a fire bowl on its back. It feeds fire to the others." },
	slag_caster = { text = "A hooded coal mage with embers going round it. It throws fire and breathes it." },
	furnace_walker = { text = "A giant with a furnace door in its chest and two chimneys. When the door opens, run." },
	ash_regent = { text = "The coal folk's ruler, with a crown of fire and an ash cape. It calls fire from the sky." },
	pebble_hermit = { text = "A tiny crab in a pebbly shell. It hides at the first touch." },
	urn_hermit = { text = "A crab living in an old clay urn. It hides, then charges." },
	bubble_hermit = { text = "A blue crab in a shell full of bubbles. It sprays hot water from far away." },
	helm_hermit = { text = "A crab in a giant knight's helmet, with one huge claw. It guards and cuts." },
	bell_hermit = { text = "A crab in a bronze bell. It rings it, and the sound hurts." },
	reef_hermit = { text = "A pink crab whose house is living coral. It mends the others." },
	anchor_hermit = { text = "A huge old crab under a barnacle shell, with a claw like an anchor. It shakes the floor." },
	palace_hermit = { text = "A giant crab carrying a whole little palace. Smaller hermits pour out of the doors." },
	glass_mote = { text = "A small spark of crystal with two shards going round it. It blinks around you." },
	glass_splinter = { text = "A spiky crystal that throws its own shards." },
	facet_knight = { text = "A crystal with two glass blades for arms. It guards and cuts." },
	prism_eye = { text = "A floating crystal with one big eye. Lightning comes where it looks." },
	mirror_saint = { text = "A crystal ringed with flat mirrors. Its light mends the others." },
	shard_warden = { text = "A tall crystal guard with a glass halberd. It cuts, guards and throws shards." },
	glass_chandelier = { text = "Rings of crystal drops hanging around a light. It calls down falling stars." },
	glass_sovereign = { text = "The crystal ruler, with a crown of shards and six moons. It calls lightning." },
	rollpup = { text = "A little banded beast with big ears. It curls up and rolls at your shins." },
	burrow_roller = { text = "Digs down with big front claws and comes up under you." },
	spikeback_roller = { text = "Spikes on every band. It rolls in like a spiked ball." },
	sand_spitter = { text = "A sandy roller that fills its cheeks with stones and spits them." },
	boulder_roller = { text = "Its bands are stone. When it rolls, the room shakes." },
	quarry_matron = { text = "The herd's mother, with gems in her bands. She leads the roll." },
	mountainback = { text = "A roller so big that a rocky peak grows from its back. It shakes the whole Gate." },
	jester_doll = { text = "A puppet in a belled hat that jumps at you, laughing without a mouth." },
	stringed_soldier = { text = "A wooden soldier with a tall hat and a wooden sword. It marches in." },
	ballet_doll = { text = "A dancing doll in a frilly skirt. It spins, blinks and cuts." },
	doll_archer = { text = "A doll with a wooden bow and a quiver. It shoots from the back." },
	string_witch = { text = "A doll in a witch's hat that throws shadow and strings that stick." },
	puppet_keeper = { text = "A tall doll holding two control bars. It calls more dolls and whips its strings." },
	giant_marionette = { text = "A wooden giant held together with nails. Its fists come down hard." },
	curtain_king = { text = "A crowned doll with a red stage curtain. It calls soldiers and drains you." },
	anglerfry = { text = "A small fish with a tiny lure. It snaps at your ankles." },
	mud_lurker = { text = "A flat, whiskered angler that lies in the mud and waits." },
	glowmaw = { text = "Its teeth glow. That's the last thing many see." },
	ink_angler = { text = "Spits and sprays ink from a sac under its jaw." },
	lamp_angler = { text = "Three lures on one stalk. Stare at them and you can't move." },
	gulper = { text = "A huge pouch of a mouth. It swallows the light and drains you." },
	deep_lantern = { text = "The oldest angler, with three lures and spines down its back." },
	kite_ray = { text = "A small ray with streamers on its tail. It dives from above." },
	glider_ray = { text = "A spotted ray with a barbed tail. It dives and stings." },
	spark_ray = { text = "A dark ray with sparks along its wings. It calls lightning." },
	barb_ray = { text = "Spines on its back and a long barb. It stings from close." },
	cloud_ray = { text = "A pale ray with clouds under its wings. It heals the flock." },
	storm_ray = { text = "A huge dark ray marked with lightning. It sweeps its tail and calls the storm." },
	sky_mantle = { text = "A ray so big an island rides its back. Smaller rays fly out from under it." },
	grinning_masque = { text = "A grinning mask that blinks from place to place." },
	weeping_masque = { text = "A mask with frozen tears. It throws them." },
	fox_masque = { text = "A fox mask with two short blades. Quick and sly." },
	horned_masque = { text = "A red horned mask with a big club. It gets angry fast." },
	sun_masque = { text = "A golden mask with sun rays that turn. It heals and burns." },
	twin_masque = { text = "One mask, two faces, one sword. It never shows you its back." },
	masque_of_the_court = { text = "A crowned mask with smaller masks going round it. It calls more." },
	flake_moth = { text = "A small white moth that shakes snowflakes off its wings." },
	frost_duster = { text = "Leaves a trail of frost dust and throws ice." },
	glow_moth = { text = "A moth with a glowing tail. It flits and bites." },
	veil_moth = { text = "A moth with long trailing wings. It heals the swarm." },
	blizzard_moth = { text = "A big moth with icicles on its wings. It breathes snow." },
	rime_empress = { text = "The swarm's queen, with a diadem and a long train. She calls more moths." },
	aurora_moth = { text = "A giant moth with wings like the northern lights. It breathes frost and lightning." },
	tick_gyro = { text = "A little brass ring with cogs, rolling at you." },
	brass_beacon = { text = "A brass lamp with a lens. It shoots bright shards." },
	gimbal_guard = { text = "Two spinning rings and two brass hammers." },
	astrolabe = { text = "A brass star dial with a pointer. Lightning comes where it points." },
	planet_wheel = { text = "Four little planets on long arms. It calls more gyros." },
	eclipse_engine = { text = "A dark disc over its sun. It calls down falling stars and smashes." },
	grand_orrery = { text = "Four rings and six planets around a bright sun, under a brass spire." },
	gourd_sprout = { text = "A small gourd with leaves still on. It hops and bites." },
	straw_guard = { text = "A gourd-headed scarecrow with a hat and a sickle." },
	vine_gourd = { text = "Wrapped in vines and flowers. It heals and puffs spores." },
	lantern_gourd = { text = "A candle burns inside its head. It throws fire." },
	field_reaper = { text = "A big scarecrow with a scythe and a sack. It cuts and charges." },
	patch_king = { text = "A gourd king with a crown of stems and a cape. It calls up sprouts." },
	great_gourd = { text = "A huge gourd giant with little gourds on its shoulders and roots for feet." },
	dropjelly = { text = "A small spotted jelly with four threads." },
	stinging_bell = { text = "A jelly with barbed threads. It stings." },
	glowbell = { text = "A green glowing jelly with a halo. It heals." },
	sparkbell = { text = "A blue jelly full of sparks. It calls lightning." },
	crown_jelly = { text = "A thick jelly with a ridged crown. It drains you and heals itself." },
	brood_bell = { text = "Baby jellies hang from its rim. It lets them go." },
	storm_bell = { text = "A huge jelly with a sail on top and ten threads. It calls the storm." },
	peg_totem = { text = "Two carved heads on a short peg. It hops at you." },
	guard_totem = { text = "Three heads and a carved shield." },
	drum_totem = { text = "Three heads and a drum. The beat heals." },
	eye_totem = { text = "Its top head has one huge eye. It stares and throws fire." },
	thunder_totem = { text = "Four heads, carved wings and a bolt. It calls lightning." },
	crusher_totem = { text = "Five heads and two great fists. It smashes the ground." },
	sky_totem = { text = "Six heads, wings and a sun on top. It calls storms and more totems." },
	woollamb = { text = "A fluffy lamb with little horn nubs. It still charges." },
	curlhorn_ram = { text = "A ram with full curled horns. It runs at you head first." },
	bellwether = { text = "A ram with a big bell. The flock follows it, and it heals them." },
	shag_yak = { text = "A shaggy yak with long horns and a hump. It stamps and charges." },
	thunder_ram = { text = "Sparks crackle on its horns. It charges and calls lightning." },
	flock_mother = { text = "A great ewe with ribbons in her wool. She leads the flock." },
	glacier_ram = { text = "A huge ram with horns of ice. It breathes frost and shakes the ground." },
	paper_sparrow = { text = "A small paper bird that dives at you, edge first." },
	fold_crane = { text = "A long-necked paper crane on stilt legs. It dives." },
	letter_hawk = { text = "A hawk folded from a letter, with a red seal. It throws paper darts." },
	inkwing = { text = "A black paper bird dripping ink. It sprays it." },
	paper_swan = { text = "A paper swan with a gold plume. It heals and guards." },
	fold_dragon = { text = "A paper dragon with horns and whiskers. It breathes fire, even though it's paper." },
	thousand_fold = { text = "A huge paper bird with burning wing tips and small cranes going round it." },
	bead_snail = { text = "A small snail with a bead of crystal for a shell." },
	slick_snail = { text = "Leaves a slick trail and whips its feelers." },
	acid_snail = { text = "A green snail that spits acid from a tube." },
	lamp_snail = { text = "A light glows in its shell. It heals the others." },
	geode_snail = { text = "Its shell is a split stone full of purple crystal. Hard to hurt." },
	prism_snail = { text = "A shell of rainbow crystal. It throws shards and frost." },
	cathedral_snail = { text = "A giant snail with a church tower on its back. Bells ring when it moves." },
}

-- the fight-screen foe each family shows (Games/BitLeveling/Foes.luau)
MonsterKin.FOES = {}
for fam in MonsterKin.STYLE do
	MonsterKin.FOES[fam] = "foe_" .. fam
end

-- where each family lives (Games/BitLeveling/BossScenes.familyTheme: its fights' place)
MonsterKin.HOME = {
	gloomhorns = "grove", cinderfolk = "forge", hermits = "coral", glassborn = "mirror", rollbacks = "quarry",
	marionettes = "toybox", anglers = "drowned", skyrays = "skyisle", masques = "sanctum", rimemoths = "ice",
	orreries = "clockwork", gourdlings = "graveyard", driftjellies = "coral", totems = "jungle", woolhorns = "snowfield",
	foldwings = "library", glimmersnails = "mushroom",
}

-- what a kill leaves (server/HunterLive: the crystal it drops is named for it and sells for more)
MonsterKin.TROPHY = {
	gloomhorns = { name = "gloomhorn antler", pay = 1.3 },
	cinderfolk = { name = "ember coal", pay = 1.25 },
	hermits = { name = "hermit shell", pay = 1.25 },
	glassborn = { name = "living shard", pay = 1.4 },
	rollbacks = { name = "roller band", pay = 1.2 },
	marionettes = { name = "glowing string", pay = 1.3 },
	anglers = { name = "angler lure", pay = 1.35 },
	skyrays = { name = "skyray barb", pay = 1.3 },
	masques = { name = "masque shard", pay = 1.35 },
	rimemoths = { name = "frost wing", pay = 1.3 },
	orreries = { name = "brass cog", pay = 1.25 },
	gourdlings = { name = "gourd seed", pay = 1.2 },
	driftjellies = { name = "jelly pearl", pay = 1.3 },
	totems = { name = "carved face", pay = 1.25 },
	woolhorns = { name = "woolhorn fleece", pay = 1.2 },
	foldwings = { name = "mana paper", pay = 1.3 },
	glimmersnails = { name = "glimmer shell", pay = 1.35 },
}

-- THE NIGHT CARNIVAL'S (Hunter/CarnivalKin) and THE KETTLEKIN (Hunter/LavaKin): the same tables, files of their own
for _, Carnival in { require(script.Parent:WaitForChild("CarnivalKin")) :: any, require(script.Parent:WaitForChild("LavaKin")) :: any } do
	for _, name in { "STYLE", "FAMILIES", "KINDS", "FOES", "HOME", "TROPHY" } do
		for k, v in Carnival[name] do
			MonsterKin[name][k] = v
		end
	end
	for _, row in Carnival.ROWS do
		table.insert(MonsterKin.ROWS, row)
	end
end

-- THE HOLLOW STEPPE'S (Hunter/SteppeKin), THE ONES THAT GOT AWAY (Hunter/GotAwayKin), THE SHATTERED SKY'S (Hunter/SkyKin) and WHAT IS BENEATH (Hunter/SystemKin), the same way
for _, Steppe in { require(script.Parent:WaitForChild("SteppeKin")) :: any, require(script.Parent:WaitForChild("GotAwayKin")) :: any, require(script.Parent:WaitForChild("SkyKin")) :: any, require(script.Parent:WaitForChild("SystemKin")) :: any } do
	for _, name in { "STYLE", "FAMILIES", "KINDS", "FOES", "HOME", "TROPHY" } do
		for k, v in Steppe[name] do
			MonsterKin[name][k] = v
		end
	end
	for _, row in Steppe.ROWS do
		table.insert(MonsterKin.ROWS, row)
	end
end

return MonsterKin
