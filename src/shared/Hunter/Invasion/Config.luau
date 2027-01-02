--[[
	THE MONARCH INVASION: EVERY NUMBER (BitLeveling, shared). The plan is docs/MONARCH_INVASION.md.
	Want it shorter, harder, more often? Change it here and nowhere else. Times are seconds, distances
	are studs. The server and the screen both read this file.
]]

local Config = {}

-- ── WHEN IT COMES ──
-- it comes by itself, once an hour. false: only the mod menu starts one
Config.auto = true
Config.minute = 30 -- at this minute of every hour, on the world's clock (UTC): the same moment on every server
Config.late = 240 -- something else big is still going on? It waits this long for it, then skips the hour
Config.hush = 540 -- and nothing else that is big starts by itself this long before it
Config.streetHush = 420 -- (the small events of the streets: a storm's own Gate can break, and that lasts five minutes)
Config.breakHush = 300 -- (a Gate about to break holds on: it breaks when the Monarch has gone)

-- ── HOW LONG EACH PART LASTS AT MOST ──
-- warning, hush, arrival, scene and ending always take their whole time; the fights end when they are won.
Config.time = {
	warning = 60, -- the sky cracks, everybody can get there
	waves = 300, -- what drops out of the sky Gates
	hush = 4, -- nothing moves; everybody looks up
	arrival = 8.5, -- the Monarch comes down
	stage1 = 280, -- its first form, down to half its Health
	scene = 11.6, -- the scene everybody sees at the same moment (client/Invasion/Duel)
	stage2 = 300, -- its second form, to the end
	ending = 14, -- it falls (or leaves), the sky heals, the plate says what you did
}
Config.sceneLong = 10.2 -- the scene itself, inside its part: a second before it so every screen starts together
Config.sceneTurn = 8.4 -- when the second form breaks out in it (client/Invasion/Duel, T.rise)
Config.heal = 6.5 -- this long after its end the buildings are whole again
Config.ORDER = { "warning", "waves", "hush", "arrival", "stage1", "scene", "stage2", "ending" }

-- ── WHERE ──
Config.radius = 130 -- who stands within this is in the fight
Config.reach = 520 -- who is within this gets the fight's marks, sparks and shakes
Config.gateHeight = 118 -- how high the sky Gates hang
Config.gateRing = 74 -- how far out from the middle

-- ── EVERY BLOW COUNTS, whatever your rank ──
-- A street is never of one rank: an S-rank hits as hard as dozens of C-ranks, and somebody on their first day
-- hardly at all. Here the ranks are drawn together: what you are worth beside the crowd's own rank, to the power
-- of `above` (stronger than the crowd) or `below` (weaker). In a C-rank street an S-rank is worth three of them
-- (not thirty-eight), an E-rank nearly half of one (not a tenth). Alone, or among your own rank, nothing changes.
Config.level = { above = 0.3, below = 0.35 }

-- ── WHAT DROPS OUT OF THE GATES ──
-- down: how many ranks under the crowd's own rank (a C-rank city gets E, then D, then C). bosses and
-- pack: how many for one Hunter, and how many more for each one after that. scale: how big the bosses
-- are. toughness: their Health, times an ordinary one of their kind, for one Hunter, for each more, and how
-- many more count (a big crowd gets more of them instead); body: the same for the pack. A wave is about half a
-- minute, whether you are one or fifteen (tests/invasion_play_check -- 3 corrow waves).
Config.waves = {
	{ down = 2, bosses = { 1, 0.2 }, pack = { 5, 1 }, scale = 2.1, toughness = { 70, 80, 8 }, body = { 8.4, 7.6, 8 } },
	{ down = 1, bosses = { 1, 0.3 }, pack = { 5, 1 }, scale = 2.4, toughness = { 29, 23, 9.5 }, body = { 4.8, 3.1, 9.5 } },
	{ down = 0, bosses = { 2, 0.25 }, pack = { 6, 1.1 }, scale = 2.7, toughness = { 9, 11.5, 4 }, body = { 2, 1.6, 4 } },
}
Config.most = { bosses = 6, pack = 20 } -- of one wave, whatever the crowd
Config.alive = 16 -- this many out at once; the rest wait up in the Gates, so a laptop keeps up
Config.handful = 5 -- one more of them drops at once for every so many Hunters: a crowd sees a street fill up
Config.fall = 1.15 -- how long one falls
Config.between = 5 -- between two waves
Config.straggler = 22 -- the last three of a wave: after this they come to you, so nobody hunts for them

-- ── THE MONARCH ──
Config.monarch = {
	scale = 2.4, -- its model is 16 to 17 studs tall: about forty in the street
	-- its rank: the crowd's own for one or two Hunters, one above it from three on
	above = 3,
	-- its Health (Hunter/Scaling.OPEN: how long a crowd of its rank needs): part of a whole crowd's fight,
	-- and the fewest Hunters it is ever set for. Never a wall: what makes it hard is what it does.
	part = 0.86,
	least = 1.3,
	-- HOW FAST IT CAN BE BURNED DOWN, the same for everybody and for every crowd: this share of its Health in a
	-- second goes through, with `room` for one good burst; whatever comes on top of that counts `over` of itself.
	-- Not while it is out of breath: after its greatest attack everything counts
	burn = { per = 0.0038, room = 0.03, over = 0.08 },
	half = 0.5, -- the scene comes at this share of its Health
	-- its blows: x its rank's share of the Health of whoever it hits, first form and second
	blows = { 1.3, 1.6 },
	-- (a Hunter two ranks and more below it takes this much of that; the greatest attack may take this much more
	-- in one blow than anything else in the game may)
	gentle = 0.75,
	great = 0.1, -- (it was 0.2: with an S-rank's blow that left nobody a second mistake)
	-- seconds between two attacks: first form, second form; in the second, this often there is no pause at all
	pace = { 1.5, 0.85 },
	chain = 0.4,
	walk = 17,
	leash = 85,
	-- IT COMES FOR WHOEVER RUNS: `far` studs away is running. every: seconds between two charges (first form, second
	-- form); due: and one comes at the latest after so long. close: this near at its feet gets a stamp
	rush = { far = 40, every = { 8, 5.5 }, due = { 19, 13 }, long = { 34, 96 }, close = 17, stamp = { 11, 7.5 } },
	near = 22, -- it walks to somebody further off than this
}

-- ── WHOEVER GOES DOWN ──
-- the medics have you for `first` seconds, for `more` longer each time after that, never over `most`; then you
-- stand at the edge again, so far from the middle. It is never the end of a life
Config.down = { first = 4, more = 3, most = 13, edge = 92 }

-- ── WHAT A BLOW ON IT FEELS LIKE (client/Invasion/Impact) ──
Config.feel = {
	stop = { 0.03, 0.09 }, -- the tiny freeze: a light blow, a huge one (seconds)
	shake = { 0.12, 0.7 }, -- how hard the camera shakes
	big = 0.012, -- a blow that takes this share of its Health counts as huge
}

-- ── WHAT FALLS DOWN ──
Config.ruins = {
	most = 6, -- buildings at once
	arrival = 2, -- how many break as it lands
	second = 2, -- how many more as its second form breaks out
	great = 1, -- and by each of its greatest attacks
	reach = 230, -- how far from the middle
	pieces = 74, -- parts a ruin is built from, at most (the building it stands in for has more)
	craters = 6, -- holes in the street at once
}

-- ── WHAT ITS BLOWS BREAK IN THE STREET (server/HunterLive/Invasion/Smash) ──
Config.smash = {
	reach = 150, -- how far from the middle something in the street can be broken
	left = 11, -- cars that people leave standing in the streets round it as the sky cracks
	cars = 12, props = 26, walls = 11, rifts = 4, -- the most of each in one invasion (of cracks: at once)
	each = { car = 3, prop = 4, wall = 2 }, -- the most one blow takes with it
	wallFrom = 0.3, -- a blow of at least this share breaks walls too
	stands = 2, -- a house stands this many holes; the next blow brings it down
	tower = 46, -- the least height of a tower that can lose its top
	mend = { from = 2.6, every = 0.16, crew = 3 }, -- at the end: it is put back piece by piece, by these people
}

-- ── WHAT YOU GET ──
Config.spoils = {
	-- you took part from this many seconds of your own rank's blows on (healing somebody all the way up is worth
	-- `heal` seconds, a blow of the Monarch's turned on your guard `guard`). It is counted by your OWN rank: a
	-- new Hunter beside an S-rank is paid for a full fight too (server/HunterLive/Invasion/Tally)
	effort = 10, heal = 14, guard = 3,
	money = 4.5, xp = { 520, 730, 1040, 1460, 2080, 3000 }, shards = 16,
	lost = 0.3, -- of all that, when the Monarch leaves by itself
	-- when it is won: the chance of something of the Monarch's own (Hunter/Invasion/Regalia), by place; everybody
	-- after the last number has that one too. These are rare on purpose: they should be talked about when somebody
	-- has one. stars: of a weapon found this way
	own = { 1 / 8, 1 / 12, 1 / 12, 1 / 40 },
	stars = 3,
	-- and first pick of an ordinary weapon for the best three. alone (or two of you): one time in three
	pick = { { minStars = 3, shiny = 4 }, { minStars = 2, shiny = 2 }, { minStars = 2, shiny = 1 } },
	alone = 1 / 3,
}

-- how tough something is for n Hunters: { for one, for each more, how many more count }
function Config.tough(row: { number }, n: number): number
	return row[1] + row[2] * math.clamp(n - 1, 0, row[3] or 99)
end

-- how many of something for n Hunters: { for one, more for each one after }
function Config.count(row: { number }, n: number, most: number?): number
	local v = math.floor(row[1] + row[2] * math.max(0, n - 1) + 0.5)
	return math.max(1, if most then math.min(v, most) else v)
end

-- when the next one starts (UTC seconds), after `now`
function Config.nextAt(now: number): number
	local at = math.floor(now / 3600) * 3600 + Config.minute * 60
	return if at <= now then at + 3600 else at
end

-- the ranks its waves come at, for a crowd of rank r
function Config.waveRank(r: number, i: number): number
	return math.clamp(r - Config.waves[i].down, 1, 6)
end

return Config
