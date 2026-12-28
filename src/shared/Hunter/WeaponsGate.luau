--[[
	THE GATE ARMS (BitLeveling, ORIGINAL items): data only, read by Hunter/Weapons.luau. Each has a drawing of
	its own (tools/blender/wk_each_g.py, the second weapon pack), and no two are alike.

	WHERE THEY COME FROM
		place = { theme, ... }   only that kind of place has it: the boss's hoard there, when it holds a
		                         weapon at all (Weapons.roll, Weapons.ODDS.place). No shelf, no other Gate and
		                         no smith has it; other Hunters may sell theirs at the Auction House.
		where = "..."            that kind of place, in words (the card says it)
		neither                  an ordinary weapon: Gates of its grade, the shelf, the Forge

	WHAT THEY DO: from C-grade up most have a passive you can see (Hunter/WeaponTraits, TRAITS here; carried
	out by server/HunterLive/GateGear; drawn by client/GearFx; client/WeaponShift moves the weapon's own parts).
]]

local function rgb(r: number, g: number, b: number): { number }
	return { r, g, b }
end
local DARK, GOLD, SILVER, NAVY, LEATHER, WOOD, BRASS, IRON = rgb(34, 30, 30), rgb(255, 210, 90), rgb(222, 226, 236), rgb(30, 44, 90), rgb(110, 74, 48), rgb(150, 108, 68), rgb(206, 164, 92), rgb(120, 124, 134)
local FIRE, FROST, BOLT, VOID, HOLY, WIND, EARTH, VENOM = rgb(255, 120, 50), rgb(170, 230, 255), rgb(255, 236, 100), rgb(150, 80, 230), rgb(255, 244, 200), rgb(150, 255, 205), rgb(214, 160, 80), rgb(130, 230, 90)
local MANA = rgb(90, 180, 255)

local G = {}

G.LIST = {
	-- ── E: what people had in the house when the first Gate opened ──
	{ id = "caretakers_broom", name = "The Caretaker's Broom", family = "staff", grade = 1, element = "none", price = 3, c = { rgb(222, 186, 108), WOOD, rgb(150, 60, 60), MANA }, p = {}, desc = "It has swept the same hall for thirty years. The dust has started to listen." },
	{ id = "bowl_of_small_light", name = "Bowl of Small Light", family = "orb", grade = 1, element = "none", price = 3, c = { rgb(196, 226, 240), LEATHER, BRASS, rgb(110, 200, 255) }, p = {}, desc = "A goldfish bowl. The fish has never been wrong about a Gate." },
	{ id = "umbrella_broken", name = "Umbrella, Broken", family = "rapier", grade = 1, element = "wind", price = 2, c = { SILVER, rgb(120, 70, 40), IRON, rgb(70, 90, 160) }, p = {}, desc = "The wind won, that day. The spike is still good." },
	{ id = "rake_hands", name = "Rake Hands", family = "claws", grade = 1, element = "earth", price = 2, c = { rgb(170, 90, 60), WOOD, IRON, EARTH }, p = {}, desc = "One garden rake, sawn in half, and a lot of string." },
	{ id = "door_slightly_used", name = "Door, Slightly Used", family = "towershield", grade = 1, element = "none", price = 3, c = { rgb(74, 110, 150), rgb(92, 134, 176), BRASS, rgb(255, 230, 150) }, p = {}, desc = "Number seven. Nobody has got past it yet." },
	{ id = "giants_rolling_pin", name = "The Giant's Rolling Pin", family = "warclub", grade = 1, element = "earth", place = { "pantry", "giant" }, where = "a giant's house", c = { rgb(214, 170, 116), rgb(150, 96, 60), rgb(180, 60, 50), rgb(255, 250, 238) }, p = {}, desc = "It has flattened harder things than you." },
	{ id = "forked_slingshot", name = "Forked Slingshot", family = "sling", grade = 1, element = "none", price = 2, c = { WOOD, rgb(130, 90, 56), rgb(190, 60, 50), rgb(190, 220, 255) }, p = {}, desc = "Banned from every school in the district, for good reasons." },
	{ id = "good_kettle", name = "The Good Kettle", family = "vessel", grade = 1, element = "holy", price = 3, c = { rgb(210, 116, 74), WOOD, BRASS, rgb(255, 250, 236) }, p = {}, desc = "Whatever is wrong, it helps to put this on first." },
	{ id = "goose_herds_crook", name = "The Goose-Herd's Crook", family = "rod", grade = 1, element = "wind", price = 3, c = { rgb(230, 190, 100), rgb(170, 128, 84), BRASS, rgb(120, 190, 255) }, p = {}, desc = "Geese are harder than most E-rank monsters. Ask anyone who has kept them." },
	{ id = "fence_post", name = "Two Pickets and a Rail", family = "greatsword", grade = 1, element = "earth", price = 3, c = { rgb(232, 228, 216), rgb(150, 116, 80), IRON, EARTH }, p = { len = 4.4 }, desc = "The rest of the fence is still standing. This part wanted to travel." },
	{ id = "gleaners_cradle", name = "The Gleaner's Cradle", family = "scythe", grade = 1, element = "earth", price = 3, c = { rgb(196, 204, 210), rgb(176, 134, 86), IRON, rgb(230, 90, 70) }, p = {}, desc = "It cuts, and it catches what it cuts. Old farms knew what they were doing." },
	-- ── D ──
	{ id = "street_lid", name = "Street Lid", family = "roundshield", grade = 2, element = "earth", place = { "subway", "street" }, where = "a Gate under the streets", c = { rgb(96, 100, 110), LEATHER, rgb(128, 132, 142), rgb(120, 220, 255) }, p = {}, desc = "It kept the city's worst smell in for fifty years. You'll be fine behind it." },
	{ id = "bent_street_sign", name = "One Way", family = "boomerang", grade = 2, element = "none", price = 7, c = { rgb(40, 96, 190), DARK, rgb(240, 244, 250), rgb(236, 244, 255) }, p = {}, desc = "It says ONE WAY. It comes back anyway." },
	{ id = "fairground_sparkler", name = "The Last Sparkler", family = "wand", grade = 2, element = "fire", place = { "funfair", "toybox" }, where = "a Gate full of toys", c = { rgb(240, 90, 90), rgb(240, 236, 226), rgb(250, 220, 90), rgb(255, 216, 120) }, p = {}, desc = "Somebody lit it on the last night of the fair. It hasn't been told the fair is over." },
	{ id = "padlock_flail", name = "The Padlock", family = "flail", grade = 2, element = "none", price = 8, c = { rgb(210, 160, 80), LEATHER, rgb(150, 154, 164), rgb(255, 210, 120) }, p = {}, desc = "The key was never found. It turned out not to need one." },
	-- ── C ──
	{ id = "antler_axe", name = "Autumn's Shed Crown", family = "axe", grade = 3, element = "wind", place = { "grove", "orchard", "jungle", "thornmaze" }, where = "a forest Gate", c = { rgb(196, 206, 204), rgb(92, 66, 46), rgb(222, 202, 166), rgb(150, 240, 170) }, p = {}, desc = "Something drops these every autumn. Something comes back to count them." },
	{ id = "skiff_anchor", name = "The Skiff's Anchor", family = "chainblade", grade = 3, element = "frost", place = { "wreck", "drowned", "leviathan" }, where = "a drowned Gate", c = { rgb(118, 134, 150), rgb(96, 70, 50), rgb(170, 130, 90), rgb(120, 230, 240) }, p = {}, desc = "The boat went down. The anchor thought that was cheating." },
	{ id = "nave_candlestick", name = "Three Small Flames", family = "scepter", grade = 3, element = "holy", place = { "cathedral", "choir", "sanctum" }, where = "a Gate somebody used to pray in", c = { rgb(214, 172, 92), rgb(80, 50, 44), GOLD, rgb(255, 214, 120) }, p = {}, desc = "Nobody remembers lighting it. Everybody remembers it lit." },
	-- ── B ──
	{ id = "wardrobe_shears", name = "The Wardrobe Shears", family = "hookswords", grade = 4, element = "void", place = { "opera", "mirror", "papergarden" }, where = "a Gate with a stage in it", c = { rgb(206, 212, 226), rgb(70, 30, 44), GOLD, rgb(226, 90, 130) }, p = {}, desc = "Shut, they are two good swords. Open, they are the end of the argument." },
	{ id = "field_guide", name = "Field Guide to What Lives Below", family = "codex", grade = 4, element = "earth", c = { rgb(112, 84, 56), LEATHER, BRASS, rgb(180, 230, 255) }, p = {}, desc = "Eleven Hunters have written in it. The last page always says \"continued\"." },
	{ id = "toadstool_parasol", name = "The Toadstool Parasol", family = "parasol", grade = 4, element = "venom", place = { "mushroom", "bog", "roots" }, where = "a Gate where things grow in the dark", c = { rgb(222, 66, 58), rgb(200, 180, 150), GOLD, rgb(190, 255, 170) }, p = {}, desc = "It was picked an hour ago and it is still growing." },
	{ id = "mainspring_bow", name = "The Mainspring", family = "compound", grade = 4, element = "lightning", place = { "clockwork", "observatory", "hourglass" }, where = "a Gate that runs like a clock", c = { rgb(200, 150, 78), rgb(84, 56, 42), rgb(236, 206, 130), rgb(120, 220, 255) }, p = {}, desc = "Wound once, by somebody who isn't here any more. It has nine hundred years left." },
	-- ── A ──
	{ id = "lantern_on_a_chain", name = "The Grave-Keeper's Light", family = "kusarigama", grade = 5, element = "holy", place = { "graveyard", "crypt", "tomb", "lichtower", "kingsroad" }, where = "a Gate of the dead", c = { rgb(98, 104, 122), rgb(66, 48, 44), rgb(160, 140, 104), rgb(170, 255, 214) }, p = {}, desc = "He never let it go out. They never followed him home." },
	{ id = "bell_jelly_lamp", name = "The Bell That Swims", family = "thurible", grade = 5, element = "frost", place = { "coral", "lilypond", "glasssea" }, where = "a Gate full of clear water", c = { rgb(206, 226, 244), rgb(50, 66, 110), rgb(240, 170, 220), rgb(150, 210, 255) }, p = {}, desc = "It drifts beside you as if there were still a sea there." },
	-- ── S ──
	{ id = "first_key", name = "The First Key", family = "javelin", grade = 6, element = "void", place = { "firstgate", "rift", "worldspine" }, where = "the oldest Gates", c = { rgb(226, 214, 188), rgb(52, 42, 74), GOLD, rgb(140, 190, 255) }, p = {}, desc = "Every Gate is a copy of the first one. So is every lock." },
	-- ── MORE OF THEM (drawn in tools/blender/wk_each_h.py) ──
	-- E
	{ id = "fair_mallet", name = "The Strongman's Mallet", family = "warhammer", grade = 1, element = "none", price = 3, c = { rgb(210, 60, 58), WOOD, BRASS, rgb(255, 224, 120) }, p = {}, desc = "Three tries for a ticket. You won it on the first." },
	{ id = "flagpole_lance", name = "The School Flagpole", family = "lance", grade = 1, element = "none", price = 3, c = { rgb(214, 220, 228), rgb(70, 74, 90), GOLD, rgb(255, 240, 190) }, p = {}, desc = "The flag is still on it. Nobody can say who you're fighting for, but it's clearly somebody." },
	{ id = "pot_lids", name = "Two Pot Lids", family = "chakram", grade = 1, element = "none", price = 2, c = { rgb(196, 206, 220), rgb(90, 60, 44), rgb(160, 170, 186), rgb(190, 226, 255) }, p = {}, desc = "The soup will have to manage without them." },
	{ id = "skipping_rope", name = "The Long Rope", family = "whip", grade = 1, element = "wind", price = 2, c = { rgb(236, 226, 206), rgb(214, 90, 80), rgb(80, 150, 220), rgb(120, 210, 255) }, p = {}, desc = "Everybody in the playground knew your record. Foes only learn it once." },
	{ id = "chalk_glove", name = "The Chalk Glove", family = "runegauntlet", grade = 1, element = "none", price = 3, c = { rgb(120, 86, 60), rgb(150, 108, 72), BRASS, rgb(236, 246, 255) }, p = {}, desc = "It belonged to a teacher who never had to ask twice." },
	{ id = "wing_mirror", name = "Wing Mirror", family = "mirror", grade = 1, element = "holy", price = 3, c = { rgb(66, 78, 104), DARK, IRON, rgb(170, 220, 255) }, p = {}, desc = "Things in it are closer than they look. So is help." },
	-- D
	{ id = "harbor_cutlass", name = "The Harbor Cutlass", family = "falchion", grade = 2, element = "none", price = 8, c = { rgb(198, 208, 218), rgb(50, 60, 92), rgb(220, 172, 84), rgb(120, 220, 240) }, p = {}, desc = "It guarded a harbor for a hundred years. Mostly from gulls." },
	{ id = "icicle_dagger", name = "Off the Roof", family = "dagger", grade = 2, element = "frost", place = { "crevasse", "ice", "snowfield" }, where = "a frozen Gate", c = { rgb(196, 232, 250), rgb(200, 58, 62), rgb(236, 240, 248), rgb(140, 220, 255) }, p = {}, desc = "An icicle with a scarf on. It hasn't melted because it hasn't been asked to." },
	{ id = "chainring_stars", name = "The Front Sprocket", family = "shuriken", grade = 2, element = "none", price = 7, c = { rgb(186, 194, 206), DARK, rgb(120, 126, 140), rgb(255, 150, 80) }, p = {}, desc = "Off a racing bike. It still wants to go faster than you do." },
	{ id = "heron_quill", name = "The Heron's Quill", family = "quill", grade = 2, element = "wind", place = { "bamboo", "lilypond" }, where = "a Gate with reeds and still water", c = { rgb(214, 222, 236), rgb(60, 70, 100), rgb(244, 246, 250), rgb(110, 190, 255) }, p = {}, desc = "It waits, and waits, and then writes exactly one word." },
	{ id = "kite_bow", name = "The Kite Bow", family = "recurve", grade = 2, element = "wind", place = { "skyisle", "roost", "stormpeak" }, where = "a Gate up in the wind", c = { rgb(226, 80, 76), rgb(150, 100, 60), rgb(190, 150, 100), rgb(120, 220, 255) }, p = {}, desc = "It came down a long way from where anybody lost it." },
	{ id = "three_small_slimes", name = "Three Small Slimes", family = "bolas", grade = 2, element = "venom", place = { "slime" }, where = "a Gate full of slime", c = { rgb(130, 226, 110), rgb(96, 70, 50), rgb(230, 224, 200), rgb(255, 255, 255) }, p = {}, desc = "They're fine. They like the spinning." },
	{ id = "suitcase_buckler", name = "The Lost Suitcase", family = "buckler", grade = 2, element = "none", place = { "luggage", "market" }, where = "a Gate full of other people's things", c = { rgb(156, 96, 58), rgb(84, 50, 36), BRASS, rgb(255, 226, 130) }, p = {}, desc = "Nobody has come for it. Everything else has stopped at it." },
	{ id = "snow_shovel", name = "The Snow Shovel", family = "bardiche", grade = 2, element = "frost", price = 8, c = { rgb(64, 118, 190), rgb(170, 128, 84), rgb(206, 214, 224), rgb(224, 244, 255) }, p = {}, desc = "Its edge has been filed every winter since the big one." },
	{ id = "acorn_beads", name = "Forty Acorns, Counted", family = "beads", grade = 2, element = "earth", price = 7, c = { rgb(172, 110, 54), rgb(96, 70, 50), rgb(122, 86, 54), rgb(255, 214, 120) }, p = {}, desc = "Every squirrel in the park knows who has these." },
	{ id = "ceiling_lamp", name = "The Lamp from Upside Street", family = "spear", grade = 2, element = "lightning", place = { "upturned" }, where = "a Gate that is the wrong way up", c = { rgb(44, 72, 66), rgb(30, 44, 42), rgb(196, 160, 90), rgb(255, 226, 150) }, p = {}, desc = "The street hung from the sky. This still comes on at dusk." },
	-- C
	{ id = "rainline", name = "Three Lines of Rain", family = "katana", grade = 3, element = "frost", c = { rgb(178, 204, 230), rgb(40, 56, 90), rgb(196, 206, 224), rgb(110, 200, 255) }, p = {}, desc = "It rained the whole day it was made. The smith left it in." },
	{ id = "school_slate", name = "The Slate That Counts", family = "tablet", grade = 3, element = "none", place = { "nightschool", "library", "manor" }, where = "a Gate where lessons are still going on", c = { rgb(52, 66, 74), rgb(176, 126, 78), BRASS, rgb(240, 250, 255) }, p = {}, desc = "Nobody has ever told it what it's counting to. It's five." },
	{ id = "fishbone_longbow", name = "What the Sea Left", family = "longbow", grade = 3, element = "frost", place = { "saltflat" }, where = "a Gate that used to be a sea", c = { rgb(232, 228, 210), rgb(96, 84, 70), rgb(214, 206, 184), rgb(110, 230, 240) }, p = {}, desc = "The sea went away. The fish took it personally." },
	{ id = "anvil_maul", name = "The Apprentice's Anvil", family = "hammer", grade = 3, element = "fire", place = { "caldera", "lavatube", "obsidian", "quarry" }, where = "a Gate of fire and stone", c = { rgb(84, 90, 104), rgb(130, 90, 56), rgb(150, 156, 168), rgb(255, 140, 60) }, p = {}, desc = "Somebody left the shop in a hurry and took the heavy half." },
	{ id = "moth_daggers", name = "Two Moths, Asleep", family = "daggers", grade = 3, element = "void", c = { rgb(206, 204, 224), rgb(74, 56, 80), rgb(150, 112, 140), rgb(255, 216, 130) }, p = {}, desc = "Move slowly and they sleep. Move fast and you have wings." },
}

-- [weapon id] = { the buff's name, its kind, its own numbers? }  (Hunter/WeaponBuffs)
G.BUFFS = {
	antler_axe = { "Autumn Charge", "nova" },
	skiff_anchor = { "Undertow", "chain" },
	nave_candlestick = { "Candle Hour", "lifesteal" },
	wardrobe_shears = { "Loose Thread", "echo", { chance = 0.25 } },
	field_guide = { "Weak Spot, Page 40", "mark" },
	toadstool_parasol = { "Under the Cap", "ward" },
	mainspring_bow = { "Tick", "haste" },
	lantern_on_a_chain = { "Last Rounds", "mark" },
	bell_jelly_lamp = { "Slow Tide", "lifesteal" },
	first_key = { "Every Lock", "precision" },
}

-- WHAT THEY DO (Hunter/WeaponTraits reads these with its own: `v` at each of its three ranks). Every one of
-- them is seen: `shift` moves the weapon's own parts (client/WeaponShift), the rest is client/GearFx
G.TRAITS = {
	{ id = "stagrush", name = "Stag Rush", v = { 0.9, 1.2, 1.5 }, pct = true, text = "The first blow within a second of a dash carries the foe and everything behind it back with you, and takes %s of a blow more from each.", last = 1.1, reach = 13, cd = 2 },
	{ id = "anchor", name = "Drop Anchor", v = { 2.2, 2.7, 3.3 }, text = "A heavy string ender drops the anchor on the foe: it can't leave that spot for %s seconds, and what is near is dragged to it.", reach = 12, cd = 4 },
	{ id = "candles", name = "Three Flames", v = { 0.7, 0.9, 1.2 }, pct = true, text = "Each heal lights a flame over you. The third sends all three at your foes, %s of a blow each, and warms everyone near you.", most = 3, range = 34, share = 0.04, cd = 0.35 },
	{ id = "snip", name = "Snip", v = { 1.5, 1.9, 2.4 }, blows = true, text = "A heavy string opens the shears. The next light string ends with them snapping shut: %s blows more, half as much again on a foe under a third of its Health.", last = 9, low = 1 / 3, shift = "open" },
	{ id = "notes", name = "Field Notes", v = { 0.025, 0.032, 0.04 }, pct = true, text = "Finish a kind of foe you haven't yet in this Gate and a page fills: you do %s more for each, six pages at most. The book grows with you.", most = 6, shift = "grow" },
	{ id = "fairyring", name = "Fairy Ring", v = { 0.28, 0.36, 0.46 }, pct = true, text = "Where you heal somebody a ring of mushrooms comes up for six seconds. Foes in it are slow, and it takes %s of a blow from them each second.", last = 6, radius = 9, cd = 7 },
	{ id = "wound", name = "Wound Up", v = { 0.4, 0.5, 0.62 }, pct = true, text = "Stand still and the spring winds, three turns at most. Your next shot looses that many bolts more, %s of a blow each.", most = 3, each = 0.55, range = 70, shift = "wind" },
	{ id = "gravelight", name = "Grave Lights", v = { 0.4, 0.5, 0.65 }, pct = true, text = "A foe you finish leaves a small light for ten seconds. Dash through it and your next blow counts as from behind, lands %s harder, and some of your MP comes back.", last = 10, radius = 7, mp = 0.06, most = 4 },
	{ id = "drift", name = "Drift", v = { 0.8, 1, 1.3 }, pct = true, text = "Whoever you heal has a jellyfish beside them for eight seconds. A foe that strikes them is stung for %s of a blow, and slowed.", last = 8, cd = 1 },
	{ id = "doors", name = "Every Door", v = { 0.7, 0.9, 1.15 }, pct = true, text = "Every fourth blow comes out of a small Gate behind the foe: it counts as from behind, and takes %s of a blow more.", every = 4 },
}
G.TRAIT_OF = {
	antler_axe = "stagrush", skiff_anchor = "anchor", nave_candlestick = "candles", wardrobe_shears = "snip", field_guide = "notes",
	toadstool_parasol = "fairyring", mainspring_bow = "wound", lantern_on_a_chain = "gravelight", bell_jelly_lamp = "drift", first_key = "doors",
}

for _, w in G.LIST do
	w.gate = true
end

return G
