--[[
	THE MONARCH INVASION: EVERY NUMBER (BitLeveling, shared). The plan is docs/MONARCH_INVASION.md.
	Want it shorter, harder, more often? Change it here and nowhere else. Times are seconds, distances
	are studs. The server and the screen both read this file.
]]

local Config = {}

-- ── WHEN IT COMES ──
-- it comes by itself, once an hour. OFF until all of it is built (docs/MONARCH_INVASION.md, "How far it is"):
-- until then only the mod menu starts one
Config.auto = false
Config.minute = 30 -- at this minute of every hour, on the world's clock (UTC): the same moment on every server
Config.late = 240 -- something else big is still going on? It waits this long for it, then skips the hour
Config.hush = 540 -- and nothing else that is big starts by itself this long before it
Config.streetHush = 240 -- (the small events of the streets)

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

-- ── WHAT DROPS OUT OF THE GATES ──
-- down: how many ranks under the crowd's own rank (a C-rank city gets E, then D, then C). bosses and
-- pack: how many for one Hunter, and how many more for each one after that. scale: how big the bosses
-- are. toughness: their Health, times an ordinary one of their kind, for one Hunter (and for each more).
Config.waves = {
	{ down = 2, bosses = { 1, 0.2 }, pack = { 3, 0.75 }, scale = 2.1, toughness = { 3.2, 1.1 } },
	{ down = 1, bosses = { 1, 0.3 }, pack = { 4, 0.85 }, scale = 2.4, toughness = { 3.6, 1.3 } },
	{ down = 0, bosses = { 2, 0.25 }, pack = { 4, 0.9 }, scale = 2.7, toughness = { 3.8, 1.4 } },
}
Config.most = { bosses = 5, pack = 15 } -- of one wave, whatever the crowd
Config.alive = 14 -- this many out at once; the rest wait up in the Gates, so a laptop keeps up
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
	part = 0.8,
	least = 1.3,
	half = 0.5, -- the scene comes at this share of its Health
	-- its blows: x its rank's share of the Health of whoever it hits, first form and second
	blows = { 1, 1.22 },
	-- seconds between two attacks: first form, second form
	pace = { 2.5, 1.75 },
	walk = 13,
	leash = 70,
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
	most = 5, -- buildings at once
	arrival = 2, -- how many break as it lands
	second = 2, -- how many more as its second form breaks out
	great = 1, -- and by each of its greatest attacks
	reach = 230, -- how far from the middle
	pieces = 74, -- parts a ruin is built from, at most (the building it stands in for has more)
	craters = 6, -- holes in the street at once
}

-- ── WHAT YOU GET ──
Config.spoils = {
	share = 0.01, -- at least this much of the fight (dealt, healed or guarded) counts as taking part
	money = 4.5, xp = { 520, 730, 1040, 1460, 2080, 3000 }, shards = 16,
	lost = 0.3, -- of all that, when the Monarch leaves by itself
	-- one roll each for something of the Monarch's own: a place in the top three, everybody else
	own = { top = 1 / 12, rest = 1 / 60 },
}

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
