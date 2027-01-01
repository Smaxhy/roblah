--[[
	WHAT THE MEASURE LEAVES BEHIND (BitLeveling, ORIGINAL items): data only, read by Hunter/WeaponsMore. The first
	time the Weigher falls each Hunter who was in there gets the one for their class, and a raid that is won puts
	one more star on it (Games/BitLeveling/MeasureArc: ARM, STARS, BEST; server/HunterLive/Measure/Prize).
	The Auditor's six are given the same way (MeasureDebt), and the Plumb Line's six (MeasureKings). No Gate, shelf, blueprint or auction has one (unique). Brass, white paint and black ticks, all of them.

	THE SYSTEM's six (act 6, `bn_`) are ABOVE S, the strongest weapons there are: each has `over`, its own number in the place
	of its grade's (Hunter/Weapons.power), is as far grown as a weapon gets from the first day (Hunter/WeaponLevels), and is
	nobody's to sell (`keep`). In the hand of the Arch Monarch they come apart and come back as light
	(Hunter/ArchMonarch.MERGE). tests/strongest_check holds every other weapon in the game under them.
]]
local BRASS, OLD, PAPER, INK, LIT, WINE, GREEN = { 206, 162, 84 }, { 110, 82, 46 }, { 240, 236, 224 }, { 44, 42, 50 }, { 255, 246, 220 }, { 104, 34, 42 }, { 46, 98, 78 }

local STONE, STEEL, PALE, VIOLET = { 38, 38, 46 }, { 126, 130, 142 }, { 232, 238, 255 }, { 88, 58, 142 }

local Arms = {}

-- what THE SYSTEM's weapon of each class counts as, where a plain S counts 14 (Hunter/Weapons.POWER). Each a good third
-- over the best other weapon its class can hold, in damage a second on the live server; a greatsword is slower than a
-- pair of fists, so they are not all the same. Measured: tests/strongest_check
Arms.OVER = { fighter = 40, tanker = 38, assassin = 32, ranger = 37, mage = 29.2, healer = 32 }

-- and what is on it the day it is handed over (Hunter/Forge.finish): as strong as an enchant gets, and two pairs of them
Arms.ENCHANTS = { { id = "gatebreaker", lv = 5 }, { id = "keen", lv = 5 }, { id = "precision", lv = 5 }, { id = "ruin", lv = 5 } }

Arms.WEAPONS = {
	{ id = "mz_longbeam", class = "fighter", name = "The Long Beam", family = "greatsword", element = "earth", c = { PAPER, INK, BRASS, LIT }, p = { len = 4.7, width = 0.75 }, desc = "The beam of the Weigher, ground to an edge. It still tries to hang level." },
	{ id = "mz_even_ground", class = "tanker", name = "Even Ground", family = "towershield", element = "holy", c = { BRASS, OLD, PAPER, LIT }, p = {}, desc = "One of its pans, with straps on. Whatever lands in it weighs less than it should." },
	{ id = "mz_two_grains", class = "assassin", name = "Two Grains", family = "daggers", element = "void", c = { PAPER, INK, BRASS, LIT }, p = { len = 1.4 }, desc = "A pair of the smallest weights in the box, sharpened. Neither pan ever noticed them." },
	{ id = "mz_plumbline", class = "ranger", name = "The Plumb Line", family = "longbow", element = "wind", c = { BRASS, INK, PAPER, LIT }, p = { len = 5.3 }, desc = "The string hangs dead straight, whichever way you hold it. So does the arrow." },
	{ id = "mz_awake_orb", class = "mage", name = "The Orb That Looked Away", family = "orb", element = "lightning", c = { PAPER, OLD, BRASS, LIT }, p = { size = 0.95 }, desc = "A splinter of the orb in the exam center. Hold it up to somebody and it shuts its eye." },
	-- the Auditor's, for act 2 (Games/BitLeveling/MeasureDebt: ARM)
	{ id = "ml_last_word", act = 2, class = "fighter", name = "The Last Word", family = "spear", element = "void", c = { WINE, INK, BRASS, PAPER }, p = { len = 6.2 }, desc = "One of its two pens. It has written ten thousand names, and crossed out every one but yours." },
	{ id = "ml_closed_book", act = 2, class = "tanker", name = "The Closed Book", family = "towershield", element = "earth", c = { WINE, OLD, BRASS, PAPER }, p = {}, desc = "Your own book, shut, with the lock on the inside. Nobody writes in it any more." },
	{ id = "ml_two_nibs", act = 2, class = "assassin", name = "Two Nibs", family = "daggers", element = "void", c = { BRASS, INK, WINE, PAPER }, p = { len = 1.5 }, desc = "The points of both its pens. They still leave a line behind them, for a second." },
	{ id = "ml_strike_out", act = 2, class = "ranger", name = "Strike Out", family = "longbow", element = "wind", c = { INK, BRASS, WINE, PAPER }, p = { len = 5.2 }, desc = "It only draws straight lines. It draws them through things." },
	{ id = "ml_open_page", act = 2, class = "mage", name = "The Blank Page", family = "tome", element = "void", c = { WINE, PAPER, BRASS, INK }, p = {}, desc = "The page after your last one. Whatever you write there happens." },
	{ id = "ml_reading_lamp", act = 2, class = "healer", name = "The Reading Lamp", family = "bell", element = "holy", c = { BRASS, GREEN, PAPER, LIT }, p = {}, desc = "It burned over the last desk for as long as there have been names. Now it only shows you people." },
	-- the Plumb Line's, for act 3 (Games/BitLeveling/MeasureKings: ARM)
	{ id = "mk_dead_weight", act = 3, class = "fighter", name = "Dead Weight", family = "warhammer", element = "earth", c = { BRASS, OLD, PAPER, LIT }, p = {}, desc = "The point of the Plumb Line, on a handle. It only wants to go one way. Help it." },
	{ id = "mk_white_ground", act = 3, class = "tanker", name = "White Ground", family = "towershield", element = "holy", c = { PAPER, INK, BRASS, LIT }, p = {}, desc = "A slab of a finished world. Every line it ever drew stops at it." },
	{ id = "mk_two_cuts", act = 3, class = "assassin", name = "Halves", family = "daggers", element = "wind", c = { PAPER, BRASS, INK, LIT }, p = { len = 1.6 }, desc = "One cuts a thing in two. The other one checks." },
	{ id = "mk_straight_down", act = 3, class = "ranger", name = "Straight Down", family = "longbow", element = "wind", c = { PAPER, BRASS, OLD, LIT }, p = { len = 5.4 }, desc = "Strung with its own line. What it lets go of falls sideways." },
	{ id = "mk_crown_shard", act = 3, class = "mage", name = "Crown Without A World", family = "orb", element = "void", c = { BRASS, WINE, PAPER, LIT }, p = { size = 1 }, desc = "A splinter of a crown, and the last bit of color that world had. It's warm." },
	{ id = "mk_cut_loose", act = 3, class = "healer", name = "Cut Loose", family = "bell", element = "holy", c = { BRASS, PAPER, OLD, LIT }, p = {}, desc = "A brass bob with the line cut off. It swings any way it likes now, and it hums." },
	-- THE SYSTEM's, from under everything (Games/BitLeveling/BeneathGate: ARM): black stone, old steel, a pale crack
	{ id = "bn_last_rule", act = 6, class = "fighter", name = "The Last Rule", family = "greatsword", element = "void", c = { STONE, STEEL, VIOLET, PALE }, p = { len = 5, width = 0.9 }, desc = "An execution blade, broken in three. The pieces still know where they belong." },
	{ id = "bn_shut_door", act = 6, class = "tanker", name = "The Shut Door", family = "towershield", element = "earth", c = { STONE, STEEL, PALE, VIOLET }, p = {}, desc = "A leaf of the doors down there. It was made to keep something in. It doesn't mind which way round." },
	{ id = "bn_no_face", act = 6, class = "assassin", name = "No Face", family = "daggers", element = "void", c = { STONE, PALE, STEEL, VIOLET }, p = { len = 1.7 }, desc = "Two halves of a mask with nobody behind it. Look through the gap and things look back slower." },
	{ id = "bn_broken_orbit", act = 6, class = "ranger", name = "Broken Orbit", family = "longbow", element = "lightning", c = { STEEL, STONE, PALE, VIOLET }, p = { len = 5.6 }, desc = "A third of one of its rings. It still wants to turn. Let it, and the arrow goes." },
	{ id = "bn_bare_core", act = 6, class = "mage", name = "What It Ran On", family = "orb", element = "void", c = { PALE, STONE, STEEL, VIOLET }, p = { size = 1.05 }, desc = "A piece of the light in its chest, with the stone still trying to close round it." },
	{ id = "bn_undo", act = 6, class = "healer", name = "Undo", family = "bell", element = "holy", c = { STONE, PALE, STEEL, VIOLET }, p = {}, desc = "It rings a moment before you swing it. Whoever hears it is how they were." },
	{ id = "mz_true_bell", class = "healer", name = "The True Weight", family = "bell", element = "holy", c = { BRASS, OLD, PAPER, LIT }, p = {}, desc = "A brass weight with a tongue in it. It rings the same for everybody." },
}
Arms.BUFFS = {
	bn_last_rule = { "No Appeal", "finisher" },
	bn_shut_door = { "Nothing Gets Out", "ward" },
	bn_no_face = { "Nobody Was Here", "echo", { chance = 0.35 } },
	bn_broken_orbit = { "Full Turn", "precision" },
	bn_bare_core = { "Unstable", "nova", { every = 3 } },
	bn_undo = { "As You Were", "lifesteal" },
	mz_longbeam = { "Off Balance", "finisher" },
	mz_even_ground = { "Counterweight", "ward" },
	mz_two_grains = { "Both Pans", "echo", { chance = 0.3 } },
	mz_plumbline = { "Dead Straight", "precision" },
	mz_awake_orb = { "Shut Eye", "nova", { every = 3 } },
	mz_true_bell = { "The Same For All", "lifesteal" },
	mk_dead_weight = { "It Only Falls", "finisher" },
	mk_white_ground = { "No Further", "ward" },
	mk_two_cuts = { "In Halves", "echo", { chance = 0.3 } },
	mk_straight_down = { "Never A Curve", "precision" },
	mk_crown_shard = { "Color Again", "nova", { every = 3 } },
	mk_cut_loose = { "Any Way You Like", "lifesteal" },
	ml_last_word = { "Full Stop", "finisher" },
	ml_closed_book = { "Shut Tight", "ward" },
	ml_two_nibs = { "Written Twice", "echo", { chance = 0.3 } },
	ml_strike_out = { "Crossed Out", "precision" },
	ml_open_page = { "New Paragraph", "nova", { every = 3 } },
	ml_reading_lamp = { "Left On For You", "lifesteal" },
}
Arms.OF = {} :: { [string]: string } -- [class] = its weapon's id
Arms.IDS = {} :: { [string]: boolean }
Arms.DONE = {} :: { [string]: boolean } -- (THE SYSTEM's: Hunter/WeaponLevels)
for _, w in Arms.WEAPONS do
	w.grade, w.unique = 6, true
	if w.act == 6 then
		w.over, w.keep = Arms.OVER[w.class], true
		Arms.DONE[w.id] = true
	end
	if not w.act then
		Arms.OF[w.class] = w.id
	end
	Arms.IDS[w.id] = true
end

return Arms
