--[[
	WHAT THE MEASURE LEAVES BEHIND (BitLeveling, ORIGINAL items): data only, read by Hunter/WeaponsMore. The first
	time the Weigher falls each Hunter who was in there gets the one for their class, and a raid that is won puts
	one more star on it (Games/BitLeveling/MeasureArc: ARM, STARS, BEST; server/HunterLive/Measure/Prize).
	No Gate, shelf, blueprint or auction has one (unique). Brass, white paint and black ticks, all of them.
]]
local BRASS, OLD, PAPER, INK, LIT = { 206, 162, 84 }, { 110, 82, 46 }, { 240, 236, 224 }, { 44, 42, 50 }, { 255, 246, 220 }

local Arms = {}

Arms.WEAPONS = {
	{ id = "mz_longbeam", class = "fighter", name = "The Long Beam", family = "greatsword", element = "earth", c = { PAPER, INK, BRASS, LIT }, p = { len = 4.7, width = 0.75 }, desc = "The beam of the Weigher, ground to an edge. It still tries to hang level." },
	{ id = "mz_even_ground", class = "tanker", name = "Even Ground", family = "towershield", element = "holy", c = { BRASS, OLD, PAPER, LIT }, p = {}, desc = "One of its pans, with straps on. Whatever lands in it weighs less than it should." },
	{ id = "mz_two_grains", class = "assassin", name = "Two Grains", family = "daggers", element = "void", c = { PAPER, INK, BRASS, LIT }, p = { len = 1.4 }, desc = "A pair of the smallest weights in the box, sharpened. Neither pan ever noticed them." },
	{ id = "mz_plumbline", class = "ranger", name = "The Plumb Line", family = "longbow", element = "wind", c = { BRASS, INK, PAPER, LIT }, p = { len = 5.3 }, desc = "The string hangs dead straight, whichever way you hold it. So does the arrow." },
	{ id = "mz_awake_orb", class = "mage", name = "The Orb That Looked Away", family = "orb", element = "lightning", c = { PAPER, OLD, BRASS, LIT }, p = { size = 0.95 }, desc = "A splinter of the orb in the exam centre. Hold it up to somebody and it shuts its eye." },
	{ id = "mz_true_bell", class = "healer", name = "The True Weight", family = "bell", element = "holy", c = { BRASS, OLD, PAPER, LIT }, p = {}, desc = "A brass weight with a tongue in it. It rings the same for everybody." },
}
Arms.BUFFS = {
	mz_longbeam = { "Off Balance", "finisher" },
	mz_even_ground = { "Counterweight", "ward" },
	mz_two_grains = { "Both Pans", "echo", { chance = 0.3 } },
	mz_plumbline = { "Dead Straight", "precision" },
	mz_awake_orb = { "Shut Eye", "nova", { every = 3 } },
	mz_true_bell = { "The Same For All", "lifesteal" },
}
Arms.OF = {} :: { [string]: string } -- [class] = its weapon's id
Arms.IDS = {} :: { [string]: boolean }
for _, w in Arms.WEAPONS do
	w.grade, w.unique = 6, true
	Arms.OF[w.class], Arms.IDS[w.id] = w.id, true
end

return Arms
