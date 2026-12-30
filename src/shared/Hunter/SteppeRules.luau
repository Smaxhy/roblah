--[[
	WHAT THERE IS TO DO ON THE HOLLOW STEPPE (BitLeveling, shared): every number and every word of it in one place.
	Places are the land's own (Hunter/SteppeLand). Money is a share of what a mission of the Hunter's rank pays
	(HunterWork.MISSION_PAY), XP of what an island's crossing gives; the monsters are as strong as the place, never as
	strong as the Hunter. What pays in full once a day pays AGAIN times as much after that.
]]
local Rules = {}

-- (the places there is something in: the others are there to look at, for now)
Rules.OPEN = { camp = true, grass = true, mirror = true, ribs = true, canyon = true, herd = true, edge = true }
Rules.AGAIN = 0.35
Rules.XP = { 900, 1250, 1800, 2500, 3500, 5000 } -- (by the Hunter's rank, the same as an island's: a job is a third of it)
Rules.JOB_XP = 0.32

-- ── the camp ──────────────────────────────────────────────────────────────────
Rules.CAMP = {
	entry = { -2640, 0 }, look = { -2300, -60 },
	home = { -2676, 0 },
	jobs = { -2546, -58 }, race = { -2494, 62 }, beasts = { -2560, 66 }, fire = { -2560, -6 },
	-- who is there: { name, x, z, faces x, z, what they say }
	folk = {
		{ "Odrun", -2548, 56, -2580, 20, { "No beast of your own? Take one of ours. They know the way back.", "Lean into the wind and she'll gallop all day.", "Don't walk into the high grass. Ride." } },
		{ "Sefa", -2486, 54, -2540, 20, { "One lap, and the wind doesn't wait.", "Ride through the blue wind on the trail. It carries you." } },
		{ "Marshal Ivo", -2538, -48, -2580, -10, { "Something hunts in the grass. If it moves and there's no wind: ride.", "The board has work. The pay is good, the road is long." } },
		{ "Old Katra", -2572, -20, -2560, -6, { "This land lost its floor a long time ago. Look down a hole: that's sky.", "There's a rider on the salt lake. He has no face. The water has one for him." } },
	},
}

-- the beast somebody without one is lent (Hunter/Rides.STABLE)
Rules.LENT = { beast = "hart", level = 249 }

-- ── on foot in the deep grass ─────────────────────────────────────────────────
Rules.WADE = 0.5 -- (times their pace)
-- how high a flyer may go over a place: { over the ground, how hard the wind pushes }
Rules.WIND = { grass = 46, mirror = 60, ribs = 90 }

-- ── the blue wind: ride through one and it carries you ────────────────────────
Rules.GUST = { reach = 15, boost = 1.3, seconds = 3.2, again = 5 }
Rules.GUSTS = {
	{ -2060, -120 }, { -1640, -290 }, { -1230, -450 }, { -860, -650 }, { -500, -850 }, { -130, -1050 },
	{ -2000, 215 }, { -1600, 385 }, { -1150, 372 }, { -700, 380 }, { -260, 475 }, { 200, 510 },
	{ -580, -200 }, { -570, 190 }, { 2120, 430 }, { 2440, 290 },
	{ -1330, 590 }, { -1100, 910 }, { -740, 1255 }, { 20, 1310 }, { 780, 1335 }, { 1160, 1060 }, { 1350, 730 },
}

-- ── the race ──────────────────────────────────────────────────────────────────
Rules.RACE = {
	id = "wind", name = "The Wind Run", verb = "Race", r = 15, gap = 190,
	sign = "THE WIND RUN\nRide through every ring",
	way = { { -2420, 40 }, { -2180, 110 }, { -1840, 330 }, { -1420, 420 }, { -960, 330 }, { -560, 380 }, { -600, -20 }, { -560, -380 }, { -720, -700 }, { -1080, -560 }, { -1440, -330 }, { -1820, -250 }, { -2200, -60 }, { -2420, -20 } },
	par = { 74, 60, 44 }, -- (studs a second: gold, silver, bronze)
	pay = { gold = 2.4, silver = 1.6, bronze = 1, done = 0.4 }, xp = 0.3,
}

-- ── what hunts you ────────────────────────────────────────────────────────────
-- { x, z, how far it hunts, rank, the kinds, how many, the leader }
Rules.PACKS = {
	{ id = "lynx", at = { -1640, -470 }, r = 330, kinds = { "bamboo_lynx" }, n = 5, name = "the grass cats" },
	{ id = "wolves", at = { -1240, -760 }, r = 380, kinds = { "dire_wolf" }, n = 5, lead = "wolf_alpha", name = "the gray pack" },
	{ id = "dusk", at = { -900, 40 }, r = 360, kinds = { "dusk_panther" }, n = 4, name = "the dusk cats" },
	{ id = "storm", at = { -240, -640 }, r = 400, kinds = { "storm_wolf" }, n = 4, lead = "moon_wolf", name = "the storm pack" },
}
Rules.PACK = {
	from = 210, -- studs away it starts to run beside you
	near = 58, -- so close it goes for you
	speed = 78, -- (a gallop outruns it, a trot doesn't)
	seen = 3.4, -- seconds you see the grass move, at least
	lose = 420, -- so far ahead it gives up
	calm = 45, -- seconds until another hunts you
	back = 240, -- seconds until one that was put out is back
	pay = 0.6, xp = 0.12,
}

-- ── chests ────────────────────────────────────────────────────────────────────
Rules.CHESTS = {
	{ -2060, -700 }, { -1500, 230 }, { -1330, -1230 }, { -620, -1000 }, { -880, 640 }, { -330, -160 }, { 180, -760 }, { 1080, -880 }, { 560, -1640 }, { 380, 230 }, { 1420, 330 }, { 2060, 760 }, { -880, 1790 }, { 430, 1800 }, { 1330, 1300 },
}
Rules.CHEST = { pay = 0.5, xp = 0.05, chance = 0.35, stars = 2 }

-- ── THE STORM WALL ────────────────────────────────────────────────────────────
-- It comes out of the west, behind the camp, and goes over the whole land. A walker can't outrun it, a beast can.
-- Inside: no sight, lightning, what lives in it, and what it carries: storm glass, and its heart.
Rules.STORM = {
	every = 720, first = 260, told = 110, -- seconds: from one to the next, after somebody came, and how long you see it coming
	from = -3500, speed = 36, deep = 880, half = 2500, high = 620, -- (studs: where its front stands when it reaches the land, a second, how thick, how wide, how high)
	shelter = 60, -- (round the camp its wind stones keep it off)
	bolt = { every = { 1.7, 2.9 }, r = 15, after = 1.5, share = 0.17, ahead = 1.15 },
	glass = { chance = 0.62, reach = 13, seconds = 46, most = 26, pay = 0.13, xp = 0.02, full = 10 },
	heart = { reach = 34, need = 7, wave = 210, pay = 2, xp = 0.34, chance = 0.6, stars = 3 },
	pack = { every = 26, n = 3, kinds = { "storm_wolf", "thunder_ram", "spark_ray" }, most = 2, rank = 4 },
}

-- ── the jobs on the board ─────────────────────────────────────────────────────
Rules.JOBS = {
	{ id = "hunt", name = "The hunted hunt", line = "A pack runs in the deep grass. Let it find you, then end it.", goal = "End a pack in the grass", need = 1, pay = 1.6 },
	{ id = "bags", name = "Lost saddlebags", line = "A rider lost three bags on the way to the lake. Ride by and grab them.", goal = "Saddlebags", need = 3, pay = 1.2, spots = { { -1730, -390 }, { -1010, -790 }, { -330, -860 } } },
	{ id = "ribbons", name = "Wake the wind stones", line = "Five stones must ring before the wind turns. You have three minutes.", goal = "Wind stones", need = 5, pay = 1.4, seconds = 180, spots = { { -1960, -170 }, { -1330, -400 }, { -620, -560 }, { -590, 60 }, { -1060, 350 } } },
	{ id = "caravan", name = "The sail wagons", line = "Three wagons sail to the lake. Raiders want them. Ride along.", goal = "Bring the wagons through", need = 1, pay = 2.2 },
	{ id = "bones", name = "The nest in the skull", line = "Big birds nest in the dead giant's head. They take our beasts. End it.", goal = "End the mother of the nest", need = 1, pay = 1.8 },
	{ id = "lamps", name = "The last lights", line = "Four great lanterns over the canyon are out. Light them. Then hold them.", goal = "End what eats the light", need = 1, pay = 1.9 },
	{ id = "rider", name = "The Hollow Rider", line = "Somebody rides on the white lake. He leaves no tracks. Go and look.", goal = "Beat the rider on the Salt Mirror", need = 1, pay = 1.5 },
}
Rules.JOB = {}
for _, j in Rules.JOBS do
	Rules.JOB[j.id] = j
end

-- ── THE RIB ROAD ─────────────────────────────────────────────────────────────
-- The road runs through a dead giant. Birds sit up on its ribs: dust and splinters fall first, then they do. Now and then
-- the giant breathes: a wind runs through it from the last rib to the skull and takes riders along. In the skull is a nest.
Rules.BONES = {
	perches = { 190, 500, 850, 1180 }, -- (studs along the road from the first rib: under these they wait)
	reach = 80, told = 1.9, calm = 110, -- (so near they come; seconds of falling dust first; seconds until others sit there)
	birds = { kind = "cliff_shrike", rank = 4, n = 3, up = 62, pay = 0.45, xp = 0.09 },
	breath = { every = 52, told = 2.2, from = 40, to = 1500, speed = 118, reach = 26, boost = 1.35, seconds = 3.4 },
	nest = { kind = "thunderbird", rank = 5, with = 2, reach = 95, told = 2.6, calm = 300, pay = 1.2, xp = 0.2, chance = 0.45, stars = 2, name = "The mother in the skull" },
}

-- ── LANTERN CANYON ───────────────────────────────────────────────────────────
-- A crack 96 studs wide with evening in it. Leap it, fly it, or climb down on the hanging stones. Four great lanterns are
-- out: ride by and they burn. When all four burn, something comes to eat the light.
Rules.CANYON = {
	lamp = { reach = 30, burns = 600, pay = 0.18, xp = 0.03 },
	eater = {
		kind = "aurora_moth", rank = 5, with = "glow_moth", low = 4, n = 2, told = 3, every = 15, calm = 300, name = "The Light Eater",
		pay = 1.3, xp = 0.22, chance = 0.5, stars = 2,
	},
	leap = { pay = 0.35, xp = 0.05, within = 2.6 }, -- (from rim to rim in so many seconds)
	guards = { kind = "glow_moth", rank = 3, n = 3, reach = 60, calm = 240 }, -- (on the shelf, by the way to the chest)
	chest = { pay = 1.1, xp = 0.12, chance = 0.7, stars = 3 },
	lift = 13, -- (stand this near the wind on the shelf and it takes you up)
}

-- ── the sail wagons ───────────────────────────────────────────────────────────
Rules.WAGONS = {
	trail = "mirror", from = 0.12, to = 0.94, -- (of that trail)
	speed = 24, gap = 30, n = 3, wait = 8,
	raids = { { at = 0.34, kinds = { "centaur_skirmisher" }, n = 4 }, { at = 0.7, kinds = { "centaur_skirmisher", "centaur_archer" }, n = 5 } },
	hp = 100, hurt = 1.6, -- (a raider beside them takes this much a second)
	near = 170,
}

-- ── the rider on the lake ─────────────────────────────────────────────────────
Rules.RIDER = {
	kind = "hollow_rider", rank = 5, name = "The Hollow Rider", title = "Who Rides Under The Water",
	scale = 1.12, -- (his body is made as big as he is: a little over that)
	wake = 150, -- (this near the middle of the lake he comes)
	scene = 5.7, -- (seconds of it: nobody is hurt while it runs)
	calm = 300, soon = 25, -- seconds until he rides again: beaten, or left alone
	edge = 70, alone = 9, -- (this far off the shore the fight is over for you; nobody left for so long: he goes)
	half = 0.5, -- (of his Health: the one in the water rides too)
	first = { money = 5, xp = 1, shards = 16 }, again = { money = 1.2, xp = 0.3, shards = 4 },
	pace = { trot = 26, circle = 46, run = 150 },
	-- WHAT HE DOES. after: seconds from the first sign to the blow; share: of your Health, before armor.
	-- The one in the water always does it first: that is the sign (client/SteppeRiderView)
	MOVES = {
		-- along a line, through you and out the other side. Meet him with your own charge and he is thrown open
		lance = { after = 1.45, width = 15, past = 60, share = 0.24, rest = 2.4, open = 4.5 },
		-- salt stands up in a ring round him: go to him, or go far
		ring = { after = 1.7, inner = 26, radius = 78, share = 0.20, rest = 1.6 },
		-- the mirror breaks in slices, every other one, then the rest: step across
		shards = { after = 1.6, next = 1.35, n = 4, radius = 105, share = 0.19, rest = 1.6 },
		-- pieces of the sky come down where you are going
		fall = { after = 1.35, n = 5, every = 0.38, radius = 12, share = 0.17, rest = 1.2 },
		-- both of them, two lines that cross where you stand
		cross = { after = 1.55, width = 13, past = 65, share = 0.24, rest = 2.6, open = 4.5 },
	},
	ONE = { "lance", "ring", "lance", "fall", "shards" }, TWO = { "cross", "fall", "shards", "lance", "ring" }, -- (round and round: learn it)
}

-- ── the Standing Herd ─────────────────────────────────────────────────────────
-- Seventy horses of stone. One of them breathes: you see it, and near it you hear its heart. Wake it, and ride with it.
Rules.HERD = {
	near = 640, every = 2.6, -- (within so many studs of the herd it breathes for you; seconds between two breaths)
	wake = 15, -- (studs: near enough to lay a hand on it)
	speed = 44, start = 1.6, -- (it runs so fast round the others; seconds until it does)
	beside = 30, need = 11, lasts = 55, -- (so near to it, for so many seconds in all; after `lasts` it is stone again)
	calm = 45, pay = 1.4, xp = 0.24, chance = 0.55, stars = 2,
	name = "The one that breathes",
}

-- ── the last one, at the Edge ─────────────────────────────────────────────────
-- A bell hangs on a round piece of land beyond the rim. Whoever rings it calls who it belongs to. Three parts: he keeps
-- his ground; he rides, and you can meet him; the ground goes, and everything he ever drove comes at once.
-- after: seconds from the first sign to the blow; share: of your Health, before armor.
Rules.DROVER = {
	kind = "last_drover", rank = 6, name = "The Last Drover", title = "Who Drives Them Over", scale = 1.15,
	scene = 5.7, turn = 3.2, last = 4.1, -- (seconds of his scenes: he comes, he changes, he falls. Nobody is hurt)
	calm = 420, soon = 8, alone = 10, -- seconds until the bell hangs there again: beaten, left alone; nobody left so long: he goes
	reach = 175, out = 18, -- (this far from the middle you are in it; seconds he throws you off for, more each time)
	hp = 3.2, most = 0.018, open = 0.04, -- (his Health over an open boss's; what one turn of his can cost him at most, and while he is open)
	parts = { 0.67, 0.34 }, -- (of his Health: he changes)
	pace = { walk = 22, run = 135, round = 92 },
	first = { pay = 7, xp = 1.1, chance = 1, stars = 3, shards = 26 },
	MOVES = {
		-- the crook goes round in front of him, wide: get behind him or far off
		sweep = { after = 1.35, angle = 170, radius = 62, share = 0.3, rest = 1.7 },
		-- the bell: first under him, then all round outside that. Out, and in again
		bell = { after = 1.5, next = 1.15, inner = 38, radius = 96, share = 0.275, rest = 1.6 },
		-- the herd runs over the plate in lanes: stand between them
		herd = { after = 1.8, n = 3, width = 20, gap = 46, share = 0.29, rest = 1.4, run = 120 },
		-- ropes drop where you stand and where you are going
		ropes = { after = 1.3, n = 4, every = 0.5, radius = 13, share = 0.23, rest = 1.2 },
		-- straight through the middle, all three horses. Meet him with your own charge and he is thrown open
		drive = { after = 1.6, width = 22, share = 0.35, rest = 2.4, open = 5 },
		-- once round on the slabs: be in the middle, or meet him
		round = { after = 1.9, width = 48, turn = 1, share = 0.33, rest = 2.2, open = 5 },
		-- everything he ever drove, side by side. Two gaps, and they are lit
		over = { after = 2.7, gaps = 2, gap = 27, share = 0.35, rest = 2, run = 105 },
	},
	ONE = { "sweep", "herd", "bell", "ropes" },
	TWO = { "round", "herd", "drive", "bell", "drive", "ropes" },
	THREE = { "over", "sweep", "bell", "over", "ropes", "herd" },
	fall = { after = 2.4, every = 1.1, back = 60, first = 4 }, -- (the slabs: seconds they glow, one after the other; how many go)
}

return Rules
