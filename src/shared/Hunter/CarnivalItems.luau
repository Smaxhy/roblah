--[[
	WHAT THE NIGHT CARNIVAL LEAVES BEHIND (BitLeveling, ORIGINAL items): six weapons and four worn things, each in
	the hands of one of its creatures until somebody finishes it. Data only: Hunter/WeaponsGate and
	Hunter/WearablesGate take the rows in among their own, so a card, a stat line, the Forge and a save know them
	like any other. Their models came finished: tools/blender/carnival_items.py.

		LIST, BUFFS, TRAITS, TRAIT_OF    as Hunter/WeaponsGate has them
		                                 (what the traits do: server/HunterLive/CarnivalGear; client/CarnivalGearFx)
		PIECES, LOOKS                    as Hunter/WearablesGate has them
		DROPS[kind] = { item, chance }   which creature carries which, and how often it falls: a share of its
		                                 kills, whoever they are and however strong (server/HunterLive/CarnivalLoot)
		BIG                              how many times more often an elite one drops it
]]
local function rgb(r: number, g: number, b: number): { number }
	return { r, g, b }
end
local INK, PLUM, NIGHT = rgb(34, 30, 53), rgb(32, 27, 57), rgb(26, 32, 58)
local BONE, IVORY, BRASS, HONEY = rgb(255, 228, 183), rgb(255, 234, 194), rgb(233, 165, 69), rgb(235, 166, 82)
local RED, CYAN, MINT, PINK, TEAL, WINE = rgb(232, 89, 83), rgb(91, 255, 255), rgb(67, 255, 226), rgb(255, 71, 106), rgb(73, 178, 162), rgb(152, 50, 75)

local C = {}
C.PLACE = { "carnival" }

C.LIST = {
	{ id = "paperfang", name = "Paperfang", family = "falchion", grade = 1, element = "none", kit = "paperfang", foe = "stubbit", where = "the Night Carnival, where Stubbits carry it",
		c = { BONE, INK, BRASS, RED }, p = {}, desc = "Folded from old tickets, and folded well. The notch in its edge tears a red seam in the air." },
	{ id = "interval", name = "The Interval", family = "spear", grade = 2, element = "void", kit = "interval", foe = "vesperlace", where = "the Night Carnival, where a Vesperlace carries it",
		c = { IVORY, PLUM, HONEY, CYAN }, p = {}, desc = "A point at both ends and an eye at the fork. It opens when you change your mind." },
	{ id = "downbeat", name = "Downbeat", family = "warhammer", grade = 3, element = "earth", kit = "downbeat", foe = "drub", where = "the Night Carnival, where a Drub carries it",
		c = { BONE, INK, BRASS, MINT }, p = {}, desc = "A drum on a stick. It has two skins, so you hear every blow twice." },
	{ id = "antlerbow", name = "Trackthorn", family = "recurve", grade = 4, element = "wind", kit = "antlerbow", foe = "giltstride", where = "the Night Carnival, where a Giltstride carries it",
		c = { IVORY, NIGHT, BRASS, TEAL }, p = {}, desc = "Six tines off a brass stag. The arrow goes one way, and its shadow goes two more." },
	{ id = "pipeburst", name = "Pipeburst", family = "crossbow", grade = 4, element = "wind", kit = "pipeburst", foe = "hushpipe", where = "the Night Carnival, where a Hushpipe carries it",
		c = { TEAL, NIGHT, BRASS, PINK }, p = {}, desc = "Three pipes out of the big organ. They still take turns, as they were taught to." },
	{ id = "paradehook", name = "The Last Sweep", family = "scythe", grade = 5, element = "fire", kit = "paradehook", foe = "votive", where = "the Night Carnival, where the Votive carries it",
		c = { IVORY, PLUM, HONEY, CYAN }, p = {}, desc = "It swept the lane after every parade. Two tags hang under the blade: one says NOW, one says AGAIN." },
}
for _, w in C.LIST do
	w.place = C.PLACE
end

C.BUFFS = {
	paperfang = { "Paper Cut", "echo", { chance = 0.15 } },
	interval = { "The Second Half", "precision" },
	downbeat = { "On the Beat", "nova" },
	antlerbow = { "Fresh Tracks", "mark" },
	pipeburst = { "All the Stops Out", "haste" },
	paradehook = { "Nothing Left Behind", "execute" },
}

C.TRAITS = {
	{ id = "seam", name = "Red Seam", v = { 0.22, 0.28, 0.36 }, pct = true, text = "Each string ender tears a red seam through the foe. A moment later it shuts, and takes %s of a blow from all it runs through.", wide = 4.5, cd = 0.6 },
	{ id = "eyeopen", name = "The Eye Opens", v = { 0.4, 0.5, 0.62 }, pct = true, text = "End a light string after a heavy one, or a heavy one after a light, and the eye opens: it looks straight ahead and takes %s of a blow from all in line.", reach = 15, wide = 3.2 },
	{ id = "twoskins", name = "Two Skins", v = { 0.35, 0.45, 0.55 }, pct = true, text = "A heavy string ender beats the drum. Two rings of dust go out, one behind the other: %s of a blow each to all they reach.", radius = 8, cd = 1.5 },
	{ id = "threepaths", name = "Three Paths", v = { 0.5, 0.62, 0.78 }, pct = true, text = "The shadow of every third arrow that lands runs on to the two foes nearest, and takes %s of a blow from each.", count = 3, range = 26 },
	{ id = "threepipes", name = "In Turn", v = { 0.3, 0.38, 0.47 }, pct = true, text = "Every fourth shot that lands sounds all three pipes, one after the other: three bursts of %s of a blow, and each one pushes.", count = 4, radius = 5 },
	{ id = "twotags", name = "Now and Again", v = { 0.55, 0.7, 0.88 }, pct = true, text = "A string ender leaves the two tags inside the sweep. The next one calls them back to you: %s of a blow from each to all they pass.", last = 9, wide = 3 },
}
C.TRAIT_OF = { paperfang = "seam", interval = "eyeopen", downbeat = "twoskins", antlerbow = "threepaths", pipeburst = "threepipes", paradehook = "twotags" }

-- { id, name, slot, grade, rarity, class, mix, desc, from, look, { themes }, act? }
-- (from "foe": no Gate's spoils and no shop has it, only the creature that wears it)
C.PIECES = {
	{ "night_pin", "Night Shift", "neck", 1, "uncommon", "any", { "lck", "hp" }, "A cold lantern on an old prize ribbon. Second place, it says, for staying awake.", "foe", "x_night_pin", C.PLACE },
	{ "mothmantle", "Second Audience", "back", 3, "rare", "mage", { "int", "mana" }, "Four silk eyes that watch behind you. They clap when you leave.", "foe", "x_mothmantle", C.PLACE },
	{ "bellcrown", "Six Small Debts", "head", 4, "epic", "healer", { "mp", "hp", "regen" }, "Six bells, one for each thing it lost. A bell goes quiet when one is brought back.", "foe", "x_bellcrown", C.PLACE },
	{ "borrowed_grin", "Borrowed Grin", "face", 6, "legendary", "assassin", { "agi", "crit", "critDmg" }, "The host left the smile for whoever closes the tent. That's you.", "foe", "x_borrowed_grin", C.PLACE },
}
-- (their own colors, as they came)
C.LOOKS = {
	x_night_pin = { spot = "chest", color = { 35, 96, 120 }, glow = { 255, 71, 106 }, paint = { main = "#236078", star = "#49b2a2", gold = "#e9a044", glow = "#ff476a~g" } },
	x_mothmantle = { spot = "pack", color = { 88, 54, 110 }, paint = { main = "#58366e", wing = "#b65683", dark = "#201b39", gold = "#eba652" } },
	x_bellcrown = { spot = "head", cap = "lid", color = { 235, 166, 82 }, paint = { main = "#58366e", dark = "#201b39", bell = "#b65683", gold = "#eba652", white = "#ffeac2" } },
	x_borrowed_grin = { spot = "face", color = { 255, 228, 183 }, paint = { main = "#ffe4b7", dark = "#221e35", red = "#e85953", gold = "#e9a545" } },
}

C.DROPS = {
	stubbit = { item = "paperfang", chance = 0.012 },
	wickskate = { item = "wr_night_pin", chance = 0.012 },
	vesperlace = { item = "interval", chance = 0.010 },
	drub = { item = "downbeat", chance = 0.009 },
	selvage = { item = "wr_mothmantle", chance = 0.009 },
	giltstride = { item = "antlerbow", chance = 0.008 },
	hushpipe = { item = "pipeburst", chance = 0.008 },
	tollbelly = { item = "wr_bellcrown", chance = 0.07 },
	votive = { item = "paradehook", chance = 0.06 },
	last_guest = { item = "wr_borrowed_grin", chance = 0.10 },
}
C.BIG = 3
-- (and what you bring home from the Shattered Sky: Hunter/SkyItems)
do
	local Sky = require(script.Parent:WaitForChild("SkyItems")) :: any
	for _, part in { "LIST", "PIECES" } do
		for _, row in Sky[part] do
			table.insert(C[part], row)
		end
	end
	for _, part in { "BUFFS", "LOOKS", "DROPS" } do
		for id, row in Sky[part] do
			C[part][id] = row
		end
	end
end

-- what a finished creature drops, if anything: the item's id. roll() -> [0, 1). elite: a bigger one of its kind
function C.roll(kind: any, roll: () -> number, elite: boolean?): string?
	local d = type(kind) == "string" and C.DROPS[kind]
	if not d or roll() >= d.chance * (if elite then C.BIG else 1) then
		return nil
	end
	return d.item
end

return C
