--[[
	THE MONARCHS' MOVES in the live city (BitLeveling, NON-CANON). Merged into Hunter/
	Abilities.luau (see the comment there where it merges this file):
		{ groups = { { id, name, kind = "monarch" } }, sets = { { base = {...}, rows = { ... } } } }
	Rows are Abilities' own rows ({ id, name, slot, tier, shape, desc, extras }) and go through
	the same formula, so a Monarch's move is a move like any other, only bigger: they sit at
	tiers C to S, and the top of each class is tier 6 with a power and size factor no class move
	has (up to x2 power, x1.8 reach), at a mana cost to match.

	Each move is unlocked by one of the Monarch's authorities (Games/BitLeveling/
	MonarchSkills.luau: unlock = the authority's trait id). Those are only ever learned after
	taking a dead Monarch's crown on the world line that kept its Gates, so without the crown no
	Hunter can use (or even see) one of these: the server shows a class "any" move only to a
	Hunter who has its authority.

		Rakan, Monarch of Fangs          physical and wind: claws, fangs, a roar, wolves of mana
		Sillad, the Frost Monarch        frost: spears and lances of ice, blizzards, a court of ice
		Querehsha, Monarch of Plagues    venom: stings, swarms of mana, blight, a hive
		Legia, Monarch of the Beginning  earth: fists out of the ground, mountains rising, a titan
		Tarnak, Monarch of Iron Body     physical and earth: iron skin, a horde of mana, guards

	Constructs here are mana given a shape (a wolf, a pack, a sentinel of ice, a court, a hive,
	a swarm, a titan of stone, a horde of iron warriors): never the dead, never a soul.
	Moves marked sig = true have a hand-made effect in client/SkillFx.luau (fx = their id);
	the rest are drawn by their shape, in their element.

	Their names, titles and the idea of their kinds are canon; every move here is this game's own.
]]

local function monarch(key: string): any
	return { class = "any", group = "mon_" .. key, monarch = key }
end
local function sk(key: string, slug: string): string
	return "sk_mon_" .. key .. "_" .. slug
end

local R, S, Q, L, T = "rakan", "sillad", "querehsha", "legia", "tarnak"

local out: any = {
	groups = {
		{ id = "mon_rakan", name = "Fangs (non-canon)", kind = "monarch", monarch = "rakan" },
		{ id = "mon_sillad", name = "Frost Monarch (non-canon)", kind = "monarch", monarch = "sillad" },
		{ id = "mon_querehsha", name = "Plagues (non-canon)", kind = "monarch", monarch = "querehsha" },
		{ id = "mon_legia", name = "Beginning (non-canon)", kind = "monarch", monarch = "legia" },
		{ id = "mon_tarnak", name = "Iron Body (non-canon)", kind = "monarch", monarch = "tarnak" },
	},
	sets = {
		-- ── RAKAN, MONARCH OF FANGS ──
		{
			base = monarch(R),
			rows = {
				{ "mon_rakan_rending_claw", "Rending Claw", "Q", 3, "slash", "Five lines of mana where your fingers were, through everything in front of you. (non-canon)", { element = "physical", unlock = sk(R, "fang_1"), range = 13, arc = 0.1, manaMul = 1.1 } },
				{ "mon_rakan_jaws", "Jaws of the Beast King", "Q", 5, "strike", "A bite of pure mana closes twice on the nearest monster. (non-canon)", { element = "physical", unlock = sk(R, "fang_3"), hits = 2, power = 1.25, manaMul = 1.1 } },
				{ "mon_rakan_alpha_strike", "Alpha Strike", "Q", 6, "strike", "The first blow of a hunt, and usually the only one it needs. (non-canon)", { element = "physical", unlock = sk(R, "fang_4"), hits = 1, power = 1.6, size = 1.2, manaMul = 1.15 } },
				{ "mon_rakan_predator_lunge", "Predator's Lunge", "E", 3, "dash", "Close on the nearest monster in one bound and land behind it. (non-canon)", { element = "wind", unlock = sk(R, "hunt_1"), center = "target", range = 34, width = 4, power = 1.1, manaMul = 1.1 } },
				{ "mon_rakan_endless_stride", "Endless Stride", "E", 5, "haste", "Run like the hunt runs: faster than anything behind a Gate, for a long time. (non-canon)", { element = "wind", unlock = sk(R, "hunt_2"), duration = 9, manaMul = 1.1 } },
				{ "mon_rakan_long_chase", "The Long Chase", "E", 6, "leap", "One leap across the street onto whatever you aimed at; the ground cracks where you land. (non-canon)", { element = "wind", unlock = sk(R, "hunt_5"), range = 40, radius = 12, stun = 0.8, power = 1.3, size = 1.3, manaMul = 1.2 } },
				{ "mon_rakan_howl", "Howl of the Hunt", "R", 4, "shockwave", "A howl that stops every monster near you where it stands. (non-canon)", { element = "wind", unlock = sk(R, "hunt_3"), radius = 20, stun = 1.2, knock = false, manaMul = 1.1 } },
				{ "mon_rakan_mana_wolf", "Mana Wolf", "R", 4, "construct", "A wolf made of your own mana runs at your heel and bites what you point at. (non-canon)", { element = "physical", unlock = sk(R, "pack_2"), duration = 10, construct = { style = "wolf", speed = 30, reach = 7 }, manaMul = 1.1 } },
				{ "mon_rakan_thousand_fangs", "Thousand Fangs", "R", 6, "volley", "A storm of mana fangs falls on everything in front of you. (non-canon)", { element = "physical", unlock = sk(R, "fang_5"), count = 10, arc = 0.45, speed = 170, power = 1.3, size = 1.2, manaMul = 1.2, sig = true } },
				{ "mon_rakan_scent_of_fear", "Scent of Fear", "T", 3, "curse", "Smell where its fear runs; every blow on it lands deeper. (non-canon)", { element = "wind", unlock = sk(R, "hunt_1"), center = "target", expose = true, manaMul = 1.1 } },
				{ "mon_rakan_pack_tactics", "Pack Tactics", "T", 5, "aura", "Everyone near you fights like a pack: from every side, harder. (non-canon)", { element = "physical", unlock = sk(R, "pack_3"), allies = true, radius = 30, duration = 10, manaMul = 1.1 } },
				{ "mon_rakan_prey_terror", "Prey's Terror", "T", 6, "curse", "Everything that sees you coming forgets how to fight back. (non-canon)", { element = "wind", unlock = sk(R, "hunt_4"), center = "self", weaken = true, slow = 0.6, slowFor = 3, size = 1.4, manaMul = 1.15 } },
				{ "mon_rakan_great_pack", "The Great Pack", "G", 5, "construct", "A pack of mana wolves runs out of the dark and does what packs do. (non-canon)", { element = "physical", unlock = sk(R, "pack_5"), duration = 12, power = 1.35, construct = { style = "wolfpack", speed = 30, reach = 9 }, manaMul = 1.2, sig = true } },
				{ "mon_rakan_fang_of_the_king", "Fang of the Beast King", "G", 6, "wave", "One fang of mana the size of a bus, down the whole street. (non-canon)", { element = "physical", unlock = sk(R, "fang_6"), width = 9, power = 1.9, size = 1.7, manaMul = 1.3, sig = true } },
				{ "mon_rakan_king_of_beasts", "King of Beasts", "G", 6, "shockwave", "The roar of the King of Beasts: a beast's head of mana as tall as a building, and everything near it falls. (non-canon)", { element = "physical", unlock = sk(R, "pack_6"), radius = 26, stun = 1.6, knock = 70, power = 1.8, size = 1.5, manaMul = 1.3, sig = true } },
				{ "mon_rakan_hunt_without_end", "Hunt Without End", "G", 6, "chain", "From monster to monster faster than they can turn, and the hunt doesn't stop. (non-canon)", { element = "wind", unlock = sk(R, "hunt_6"), range = 40, chains = 8, jump = 24, power = 1.6, manaMul = 1.3 } },
			},
		},
		-- ── SILLAD, THE FROST MONARCH ──
		{
			base = monarch(S),
			rows = {
				{ "mon_sillad_rime_touch", "Rime Touch", "Q", 3, "projectile", "A bead of rime that freezes what it touches. (non-canon)", { element = "frost", unlock = sk(S, "frost_1"), speed = 150, slow = 0.4, slowFor = 3, manaMul = 1.1 } },
				{ "mon_sillad_rime_spear", "Rime Spear", "Q", 4, "lance", "A spear of ice the length of a car, thrown without lifting your hand. (non-canon)", { element = "frost", unlock = sk(S, "frost_2"), slow = 0.5, slowFor = 3, manaMul = 1.1 } },
				{ "mon_sillad_glacier_lance", "Glacier Lance", "Q", 6, "lance", "A lance of blue glacier ice down the whole street, and it doesn't melt until you let it. (non-canon)", { element = "frost", unlock = sk(S, "frost_4"), width = 6, stun = 0.6, power = 1.5, size = 1.5, manaMul = 1.2, sig = true } },
				{ "mon_sillad_frozen_moment", "Frozen Moment", "E", 4, "blink", "The world holds still for half a second; you don't. Everything where you land freezes. (non-canon)", { element = "frost", unlock = sk(S, "still_2"), range = 28, radius = 9, hit = 0.6, stun = 0.8, manaMul = 1.1 } },
				{ "mon_sillad_winter_road", "Winter Road", "E", 6, "dash", "A road of ice opens in front of you and you ride it, freezing everything beside it. (non-canon)", { element = "frost", unlock = sk(S, "court_4"), slow = 0.4, slowFor = 3, power = 1.3, size = 1.4, manaMul = 1.2 } },
				{ "mon_sillad_long_winter", "Breath of the Long Winter", "R", 5, "cone", "Breathe out, and the street in front of you is a winter that lasted a thousand years. (non-canon)", { element = "frost", unlock = sk(S, "frost_3"), slow = 0.4, slowFor = 4, size = 1.3, manaMul = 1.1 } },
				{ "mon_sillad_ice_sentinel", "Ice Sentinel", "R", 4, "construct", "A sentinel of ice and mana, tall and patient, fights where you point. (non-canon)", { element = "frost", unlock = sk(S, "court_2"), duration = 10, slow = 0.5, slowFor = 2, construct = { style = "sentinel", speed = 16, reach = 9 }, manaMul = 1.1 } },
				{ "mon_sillad_spear_hail", "Hail of Spears", "R", 6, "rain", "Spears of ice fall out of a clear sky on a whole block. (non-canon)", { element = "frost", unlock = sk(S, "frost_5"), slow = 0.5, slowFor = 1, power = 1.35, size = 1.4, manaMul = 1.2 } },
				{ "mon_sillad_frozen_banner", "Frozen Banner", "T", 4, "aura", "A banner of frost planted in the street; everyone under it stands straighter and hits harder. (non-canon)", { element = "frost", unlock = sk(S, "court_3"), allies = true, radius = 28, manaMul = 1.1 } },
				{ "mon_sillad_ice_mirror", "Ice Mirror", "T", 5, "ward", "A mirror of ice takes the blow, and you're a step to the left of it. (non-canon)", { element = "frost", unlock = sk(S, "still_4"), duration = 7, manaMul = 1.1 } },
				{ "mon_sillad_hall_of_winter", "Hall of Winter", "T", 6, "dome", "A hall of ice rises over you and everyone near you, and little gets in. (non-canon)", { element = "frost", unlock = sk(S, "court_5"), radius = 22, duration = 9, guardMul = 1.15, manaMul = 1.2, sig = true } },
				{ "mon_sillad_endless_blizzard", "Endless Blizzard", "G", 5, "storm", "A blizzard over a whole district, and you can see through every flake of it. (non-canon)", { element = "frost", unlock = sk(S, "frost_5"), slow = 0.3, slowFor = 1, power = 1.3, size = 1.35, manaMul = 1.2, sig = true } },
				{ "mon_sillad_frozen_court", "The Frozen Court", "G", 6, "construct", "Knights of ice and mana kneel out of the snow and fight for their king. (non-canon)", { element = "frost", unlock = sk(S, "court_6"), duration = 14, power = 1.6, slow = 0.5, slowFor = 2, construct = { style = "court", speed = 18, reach = 10 }, manaMul = 1.3, sig = true } },
				{ "mon_sillad_absolute_zero", "Absolute Zero", "G", 6, "nova", "Everything near you stops: heat, motion, breath. Then you let it start again. (non-canon)", { element = "frost", unlock = sk(S, "frost_6"), radius = 24, stun = 2.5, power = 1.9, size = 1.6, manaMul = 1.3, sig = true } },
				{ "mon_sillad_long_stillness", "The Long Stillness", "G", 6, "field", "Around you the street goes quiet and cold: monsters in it slow to nothing, and the people in it are shielded. (non-canon)", { element = "frost", unlock = sk(S, "still_6"), center = "self", follow = true, guards = true, slow = 0.25, slowFor = 1, power = 1.4, size = 1.5, manaMul = 1.3 } },
			},
		},
		-- ── QUEREHSHA, MONARCH OF PLAGUES ──
		{
			base = monarch(Q),
			rows = {
				{ "mon_querehsha_royal_sting", "Royal Sting", "Q", 3, "projectile", "A sting of venom the size of a spear. (non-canon)", { element = "venom", unlock = sk(Q, "swarm_1"), speed = 160, burn = 0.3, manaMul = 1.1 } },
				{ "mon_querehsha_blight_touch", "Blight Touch", "Q", 4, "strike", "Two touches of blight, and the thing in front of you wilts. (non-canon)", { element = "venom", unlock = sk(Q, "plague_1"), hits = 2, burn = 0.4, manaMul = 1.1 } },
				{ "mon_querehsha_stinging_cloud", "Stinging Cloud", "Q", 6, "volley", "Ten thousand stings at once, all on what you're looking at. (non-canon)", { element = "venom", unlock = sk(Q, "swarm_2"), count = 9, arc = 0.4, burn = 0.4, power = 1.3, manaMul = 1.2 } },
				{ "mon_querehsha_swarm_step", "Swarm Step", "E", 4, "dash", "Come apart into a swarm and come back together a street away, stinging what you passed. (non-canon)", { element = "venom", unlock = sk(Q, "swarm_3"), burn = 0.2, manaMul = 1.1 } },
				{ "mon_querehsha_thousand_wings", "Thousand Wings", "E", 6, "blink", "Be wherever the swarm is; it bursts where you land. (non-canon)", { element = "venom", unlock = sk(Q, "swarm_5"), range = 32, radius = 12, hit = 0.8, burn = 0.3, size = 1.3, manaMul = 1.2 } },
				{ "mon_querehsha_withering_mist", "Withering Mist", "R", 4, "field", "A green-grey mist that leaves monsters slow and weak. (non-canon)", { element = "venom", unlock = sk(Q, "plague_2"), weaken = true, slow = 0.6, slowFor = 1, manaMul = 1.1 } },
				{ "mon_querehsha_locust_tide", "Locust Tide", "R", 5, "wave", "A tide of wings down the street, and nothing in front of it keeps its footing. (non-canon)", { element = "venom", unlock = sk(Q, "swarm_3"), knock = 35, size = 1.4, manaMul = 1.1 } },
				{ "mon_querehsha_plague_bloom", "Plague Bloom", "R", 6, "eruption", "Pale flowers of blight open under their feet and keep opening. (non-canon)", { element = "venom", unlock = sk(Q, "plague_3"), burn = 0.5, launch = false, power = 1.35, size = 1.4, manaMul = 1.2 } },
				{ "mon_querehsha_hive_mind", "Hive Mind", "T", 3, "aura", "A thousand small minds agree with yours, and everyone near you fights as one. (non-canon)", { element = "venom", unlock = sk(Q, "hive_1"), allies = true, radius = 26, manaMul = 1.1 } },
				{ "mon_querehsha_drone_guard", "Drone Guard", "T", 4, "orbit", "Drones of mana circle you and sting whatever comes close. (non-canon)", { element = "venom", unlock = sk(Q, "hive_2"), burn = 0.2, manaMul = 1.1 } },
				{ "mon_querehsha_carapace", "Carapace", "T", 5, "ward", "The swarm settles over you like armor, and blows skid off it. (non-canon)", { element = "venom", unlock = sk(Q, "swarm_4"), duration = 7, manaMul = 1.1 } },
				{ "mon_querehsha_mark_of_wilting", "Mark of Wilting", "T", 6, "curse", "A mark of blight on everything near the aimed spot: every blow on them lands deeper. (non-canon)", { element = "venom", unlock = sk(Q, "plague_4"), expose = true, size = 1.4, manaMul = 1.15 } },
				{ "mon_querehsha_living_hive", "The Living Hive", "G", 5, "construct", "A hive of mana rises out of the street, and its swarm fights for you. (non-canon)", { element = "venom", unlock = sk(Q, "hive_5"), duration = 12, power = 1.35, burn = 0.2, construct = { style = "hive", speed = 8, reach = 12 }, manaMul = 1.2, sig = true } },
				{ "mon_querehsha_swarm_without_end", "Swarm Without End", "G", 6, "storm", "The sky over a whole block goes dark with wings, all of them yours. (non-canon)", { element = "venom", unlock = sk(Q, "swarm_6"), burn = 0.3, power = 1.6, size = 1.5, manaMul = 1.3, sig = true } },
				{ "mon_querehsha_queens_plague", "The Queen's Plague", "G", 6, "implode", "One breath of blight over the aimed spot, and every monster in it withers at once. (non-canon)", { element = "venom", unlock = sk(Q, "plague_6"), weaken = true, burn = 0.6, power = 1.8, size = 1.6, manaMul = 1.3, sig = true } },
				{ "mon_querehsha_queen_of_insects", "Queen of Insects", "G", 6, "construct", "A great swarm of mana takes the shape of a queen's host and goes where you send it. (non-canon)", { element = "venom", unlock = sk(Q, "hive_6"), duration = 14, power = 1.6, burn = 0.3, construct = { style = "swarm", speed = 24, reach = 11 }, manaMul = 1.3, sig = true } },
			},
		},
		-- ── LEGIA, MONARCH OF THE BEGINNING ──
		{
			base = monarch(L),
			rows = {
				{ "mon_legia_lords_stone", "Lord's Stone", "Q", 3, "projectile", "A boulder lifts out of the street and flies where you look. (non-canon)", { element = "earth", unlock = sk(L, "stone_1"), splash = 8, knock = 35, speed = 90, manaMul = 1.1 } },
				{ "mon_legia_earthen_fist", "Earthen Fist", "Q", 5, "smite", "A fist of stone the size of a car comes up out of the street under the nearest monster. (non-canon)", { element = "earth", unlock = sk(L, "stone_2"), radius = 8, knock = 50, launch = true, power = 1.25, manaMul = 1.1, sig = true } },
				{ "mon_legia_rising_stone", "Rising Stone", "R", 4, "spikes", "Pillars of rock punch up in a line, one after another. (non-canon)", { element = "earth", unlock = sk(L, "stone_3"), stun = 0.6, manaMul = 1.1 } },
				{ "mon_legia_mountains_grip", "Mountain's Grip", "R", 5, "eruption", "The ground closes over their feet and doesn't let go. (non-canon)", { element = "earth", unlock = sk(L, "stone_4"), stun = 1.8, launch = false, manaMul = 1.1 } },
				{ "mon_legia_landslide", "Landslide", "R", 6, "wave", "The whole street slides at them, and then settles back where it was. (non-canon)", { element = "earth", unlock = sk(L, "stone_5"), width = 8, knock = 55, power = 1.35, size = 1.5, manaMul = 1.2 } },
				{ "mon_legia_ancient_growth", "Ancient Growth", "R", 5, "pillar", "A column of stone grows out of the aimed spot like a tree a thousand years old. (non-canon)", { element = "earth", unlock = sk(L, "begin_4"), radius = 11, knock = 40, launch = true, size = 1.2, manaMul = 1.1 } },
				{ "mon_legia_giants_stride", "Giant's Stride", "E", 4, "leap", "One giant's step to where you aim, and the street jumps when you land. (non-canon)", { element = "earth", unlock = sk(L, "titan_2"), stun = 0.8, manaMul = 1.1 } },
				{ "mon_legia_titans_charge", "Titan's Charge", "E", 6, "dash", "A charge with a giant's weight behind it, through everything in the way. (non-canon)", { element = "earth", unlock = sk(L, "titan_3"), knock = 70, power = 1.3, size = 1.4, manaMul = 1.2 } },
				{ "mon_legia_titans_frame", "Titan's Frame", "T", 3, "ward", "You stand taller, and claws skid off a giant's skin. (non-canon)", { element = "earth", unlock = sk(L, "titan_1"), duration = 7, manaMul = 1.1 } },
				{ "mon_legia_primordial_ground", "Primordial Ground", "T", 5, "field", "The ground under everyone near you remembers being young: it holds them up and wears monsters down. (non-canon)", { element = "earth", unlock = sk(L, "begin_2"), center = "self", heals = true, guards = true, tick = 1, power = 0.5, manaMul = 1.1 } },
				{ "mon_legia_genesis_pulse", "Genesis Pulse", "T", 6, "renew", "A pulse goes out through the ground, and everyone it touches starts healing. (non-canon)", { element = "life", unlock = sk(L, "begin_5"), radius = 26, duration = 8, size = 1.3, manaMul = 1.2 } },
				{ "mon_legia_stone_titan", "Stone Titan", "G", 5, "construct", "A titan of stone and mana stands up out of the ground and fights at your side. (non-canon)", { element = "earth", unlock = sk(L, "titan_5"), duration = 14, power = 1.4, construct = { style = "titan", speed = 13, reach = 13 }, manaMul = 1.2, sig = true } },
				{ "mon_legia_mountain_rising", "Mountain Rising", "G", 6, "eruption", "A mountain comes up out of the city under the aimed spot in a breath, and goes back down in another. (non-canon)", { element = "earth", unlock = sk(L, "stone_6"), stun = 1.2, launch = true, power = 1.9, size = 1.7, manaMul = 1.3, sig = true } },
				{ "mon_legia_footfall", "The Giant King's Footfall", "G", 6, "meteor", "A giant's foot of stone and mana, as big as a house, comes down on the aimed spot. (non-canon)", { element = "earth", unlock = sk(L, "titan_6"), stun = 1.4, knock = 60, power = 1.8, size = 1.5, manaMul = 1.3, sig = true } },
				{ "mon_legia_the_beginning", "The Beginning", "G", 6, "nova", "For one moment the street is the world's first morning: everyone in it heals, and nothing else can stand. (non-canon)", { element = "earth", unlock = sk(L, "begin_6"), radius = 26, heals = true, healMul = 0.6, stun = 1, power = 1.7, size = 1.5, manaMul = 1.3, sig = true } },
			},
		},
		-- ── TARNAK, MONARCH OF IRON BODY ──
		{
			base = monarch(T),
			rows = {
				{ "mon_tarnak_iron_knuckles", "Iron Knuckles", "Q", 3, "strike", "Two punches with a ton of iron behind each. (non-canon)", { element = "physical", unlock = sk(T, "iron_2"), hits = 2, knock = 30, manaMul = 1.1 } },
				{ "mon_tarnak_shrapnel", "Iron Shrapnel", "Q", 4, "cone", "Shards of iron mana burst off your skin at everything in front of you. (non-canon)", { element = "physical", unlock = sk(T, "iron_1"), manaMul = 1.1 } },
				{ "mon_tarnak_iron_storm", "Iron Storm", "Q", 6, "volley", "Iron shards of mana tear out of you at everything ahead. (non-canon)", { element = "physical", unlock = sk(T, "iron_5"), count = 9, arc = 0.35, power = 1.3, manaMul = 1.2 } },
				{ "mon_tarnak_iron_rampage", "Iron Rampage", "E", 4, "dash", "Lower your head and go through the line like a train made of iron. (non-canon)", { element = "physical", unlock = sk(T, "iron_3"), knock = 75, guards = true, duration = 2, width = 6, power = 1.15, manaMul = 1.1, sig = true } },
				{ "mon_tarnak_war_march", "War March", "E", 5, "haste", "A drumbeat only your side hears, and everyone near you marches faster. (non-canon)", { element = "physical", unlock = sk(T, "horde_3"), allies = true, radius = 26, manaMul = 1.1 } },
				{ "mon_tarnak_warlords_bellow", "Warlord's Bellow", "R", 4, "shockwave", "A bellow that throws monsters back and leaves them reeling. (non-canon)", { element = "physical", unlock = sk(T, "horde_4"), stun = 0.8, knock = 55, manaMul = 1.1 } },
				{ "mon_tarnak_horde_call", "Horde Call", "R", 5, "construct", "Iron warriors of mana march out of the ground, three abreast, shields up. (non-canon)", { element = "physical", unlock = sk(T, "horde_2"), duration = 11, power = 1.2, construct = { style = "horde", speed = 14, reach = 9 }, manaMul = 1.1, sig = true } },
				{ "mon_tarnak_iron_legion", "Iron Legion", "R", 6, "wall", "A wall of iron shields of mana across the street; it batters what crosses, and the people behind it take less. (non-canon)", { element = "earth", unlock = sk(T, "horde_3"), guards = true, power = 1.3, size = 1.4, manaMul = 1.2 } },
				{ "mon_tarnak_anvil_stance", "Anvil Stance", "T", 3, "ward", "Plant your feet and become the thing hammers are made to hit. (non-canon)", { element = "physical", unlock = sk(T, "unbreak_2"), duration = 7, manaMul = 1.1 } },
				{ "mon_tarnak_war_drum", "War Drum", "T", 4, "aura", "You beat a rhythm on your chest, and every arm near you swings harder. (non-canon)", { element = "physical", unlock = sk(T, "horde_1"), allies = true, radius = 28, manaMul = 1.1 } },
				{ "mon_tarnak_unbroken", "Unbroken", "T", 5, "dome", "A wall of iron around everyone behind you, and nothing gets through it. (non-canon)", { element = "physical", unlock = sk(T, "unbreak_4"), radius = 20, duration = 8, guardMul = 1.1, manaMul = 1.15, sig = true } },
				{ "mon_tarnak_unbreakable_body", "Unbreakable Body", "T", 6, "ward", "Nothing in this world can break you, for a while. (non-canon)", { element = "physical", unlock = sk(T, "unbreak_6"), duration = 9, guardMul = 1.2, manaMul = 1.2 } },
				{ "mon_tarnak_last_wall", "The Last Wall", "G", 5, "taunt", "Every monster near comes to you, and everyone behind you is safe. (non-canon)", { element = "earth", unlock = sk(T, "unbreak_5"), allies = true, stun = 0.8, size = 1.5, manaMul = 1.2 } },
				{ "mon_tarnak_endless_horde", "The Endless Horde", "G", 6, "construct", "A horde of iron warriors of mana pours out of the ground, and keeps pouring. (non-canon)", { element = "physical", unlock = sk(T, "horde_5"), duration = 14, power = 1.7, construct = { style = "horde", speed = 16, reach = 11 }, manaMul = 1.3, sig = true } },
				{ "mon_tarnak_body_of_iron", "Body of Iron", "G", 6, "shockwave", "Your body rings like a struck bell, and the shock of it flattens the street. (non-canon)", { element = "physical", unlock = sk(T, "iron_6"), radius = 24, stun = 1.2, knock = 70, guards = true, duration = 4, power = 2, size = 1.5, manaMul = 1.3, sig = true } },
				{ "mon_tarnak_king_of_humanoids", "King of the Monstrous Humanoids", "G", 6, "taunt", "Every monster near you turns and comes to its king, and you take it all. (non-canon)", { element = "earth", unlock = sk(T, "horde_6"), allies = true, stun = 1.2, power = 1.6, size = 1.8, manaMul = 1.3 } },
			},
		},
	},
}

-- (what a Hunter only has while their form is on: Hunter/Forms)
for _, set in (require(script.Parent:WaitForChild("Forms")) :: any).sets do
	table.insert(out.sets, set)
end
return out
