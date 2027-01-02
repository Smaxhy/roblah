--[[
	WHAT YOU BEAT GETS UP AND FIGHTS FOR YOU (BitLeveling, ORIGINAL): the rules of the Gravecaller's dead.
	Pure data and small functions; server/HunterLive/Risen does it, client/Raised and client/RaisedLook show it.

	A monster that falls near a Gravecaller leaves its ECHO where it fell, for WAIT seconds. Raise it (its
	key is in Hunter/Controls: "raise") and that very monster stands up again: its body, its way of
	fighting, its own attacks. They stay for the whole Gate and come along through the city.

		Graves.cap(rank, tier, crowned) -> n     how many ordinary ones stand at once
		Graves.slots(tier) -> n                  how many can be kept for good, of any kind
		Graves.places(rank, crowned?) -> n       how many of those fit in the lineup: by rank, a Monarch has all six
		Graves.greats(places) -> n               guardians and bosses among them, at most: half of it
		Graves.chance(e, rank, tier, misses) -> p   will it get up? The stronger beside you, the less likely;
		                                         each try that failed helps the next (misses)
		Graves.drain(e, rank, calm?) -> share    of their Hunter's whole MP that one asks a second
		Graves.worth(e, rank) -> x               how strong one is beside an ordinary one of your own rank
		Graves.share(e, rank) -> dps, hp         what of a Hunter's own strength it has (blows a second, Health)
		Graves.grade(kills) -> 0..3              a kept one gets a little better with what it beats
		Graves.clean(raw) -> { list, line, luck, away }   the kept ones as saved (Hunter/Progression.clean)
		Graves.put(k, id, places, out?) -> ok, why   one into the lineup (`out`: in that one's place). Nobody is
		                                         ever thrown out without being named
		Graves.fill(k, places, rank) -> n, why   the strongest that fit into the free places
		Graves.take(k, id) -> ok                 and out of it

	One echo, one raised, one kept: { k = kind, r = rank, n = name, s = scale, l = its boss's look?, g = 1 | 2 for
	a guardian or a boss, e = an elite?, kills? , id? }. Where each of them stands: Hunter/GraveRanks.
]]
local Graves = {}

Graves.SUB = "gravecaller"
Graves.CAP = { 2, 3, 3, 4, 5, 6 } -- (by the Hunter's rank)
Graves.MORE = { 1, 2, 4 } -- (by the class upgrade: S+, SS+, SSS+)
Graves.CROWN = 2 -- (the Monarch of the Restless Grave: two more)
Graves.SLOTS = { [0] = 12, 16, 20, 24 } -- kept for good (any monster you raised)
Graves.LINE = { 3, 3, 4, 4, 5, 6 } -- of them in the lineup, by the Hunter's rank: those who come when you call
Graves.MOST = 6 -- (and what a Monarch has, whatever their rank)
Graves.WAIT = { 14, 26 } -- seconds an echo stands: an ordinary one's, a great one's
Graves.NEAR = 75 -- a monster that falls this near leaves one
Graves.REACH = 62 -- and from this near it can be raised
Graves.ECHOES = 12 -- at once
Graves.REST = 45 -- a great one that fell is back on its feet after this
Graves.BODIES = 48 -- bodies on a whole server, everybody's together (each Gravecaller gets a fair part)
Graves.LEAST = 4 -- (and never fewer than this)
Graves.REST_ONE = 25 -- (an ordinary one that is kept: sooner)
Graves.TALL = 2.6 -- size x scale: a boss that filled its hall comes along no taller than this
Graves.TALL_ONE = 1.9 -- (an ordinary one)
Graves.WIDE = 6 -- and none takes more room than this to each side (studs)
-- one of them beside its Hunter: blows a second and Health, as parts of theirs
Graves.DPS = { 0.68, 1.8, 2.25 } -- an ordinary one, a guardian, a boss (parts of a Hunter's own blow, each second)
-- (their swings are wide: this many more foes round the one struck, each for this part of it)
Graves.SWEEP = { most = 2, great = 4, near = 7, part = 0.6 }
Graves.HP = { 0.55, 1.3, 1.6 }
Graves.ELITE = 1.35
Graves.TAKES = 0.5 -- of a blow gets through old bones
Graves.WALL = 0.3 -- of a blow meant for you goes to one of yours, while one is this near:
Graves.BESIDE = 14
Graves.KILLS = { 20, 80, 250 }
Graves.GRADES = { "", "Seasoned", "Proven", "Unforgotten" }
Graves.BETTER = 0.06 -- (a grade)
-- will it get up? By how many ranks it stands over its Hunter, less for what it was; a failed try helps the next
Graves.CHANCE = { [-2] = 1, [-1] = 0.96, [0] = 0.88, [1] = 0.68, [2] = 0.48, [3] = 0.32, [4] = 0.2, [5] = 0.12 }
Graves.HARD = { elite = 0.1, guardian = 0.22, boss = 0.38 }
Graves.SKILL = { [0] = 0, 0.03, 0.06, 0.12 } -- (a class upgrade)
Graves.LUCK = { 0.12, 0.1 } -- a failed try: the next one's so much likelier (ordinary ones; great ones)
Graves.LUCKY = 5 -- (so many failed tries count)
Graves.TRIES = { 1, 2 } -- how often one echo can be tried
-- what they ask of their Hunter's MP, each second, as a part of the whole bar (1.4% comes back by itself)
Graves.ASKS = { 0.0011, 0.0022, 0.003 } -- an ordinary one, a guardian, a boss
Graves.CALM = 0.5 -- (out of a fight)
Graves.DRY = 0.02 -- with less MP than this part of it the weakest goes back into the ground
Graves.WET = 0.35 -- and with this much they come back, one by one
-- nameless ones, called up by a move when there is nobody to raise (Hunter/PlaysGrave)
Graves.NAMELESS = { "skeleton", "skeleton", "skeleton_pikeman", "barrow_wight", "grave_knight", "grave_knight" }
Graves.COLOR = { 62, 222, 176 }

local function whole(v: any, lo: number, hi: number, or_: number): number
	local n = tonumber(v)
	return if n and n == n then math.clamp(math.floor(n), lo, hi) else or_
end

function Graves.cap(rank: number, tier: number?, crowned: boolean?): number
	return Graves.CAP[whole(rank, 1, 6, 1)] + (Graves.MORE[whole(tier, 0, 3, 0)] or 0) + (if crowned then Graves.CROWN else 0)
end
function Graves.slots(tier: number?): number
	return Graves.SLOTS[whole(tier, 0, 3, 0)]
end
function Graves.places(rank: number, crowned: boolean?): number
	return if crowned then Graves.MOST else Graves.LINE[whole(rank, 1, 6, 1)]
end
function Graves.greats(places: number): number
	return math.max(1, math.floor(places / 2))
end
-- the rank from which there is an `i`th place
function Graves.opens(i: number): number
	for r, n in Graves.LINE do
		if n >= i then
			return r
		end
	end
	return 6
end
function Graves.chance(e: any, rank: number, tier: number?, misses: number?): number
	local off = math.clamp((tonumber(e.r) or 1) - rank, -2, 5)
	local g = tonumber(e.g)
	local hard = (if g then (if g >= 2 then Graves.HARD.boss else Graves.HARD.guardian) else 0) + (if e.e then Graves.HARD.elite else 0)
	local luck = math.clamp(tonumber(misses) or 0, 0, Graves.LUCKY) * Graves.LUCK[if g then 2 else 1]
	local p = Graves.CHANCE[off] - hard + (Graves.SKILL[whole(tier, 0, 3, 0)] or 0)
	return math.floor(math.clamp(math.max(0.08, p) + luck, 0.08, 1) * 100 + 0.5) / 100
end
function Graves.drain(e: any, rank: number, calm: boolean?): number
	return Graves.ASKS[(tonumber(e.g) or 0) + 1] * Graves.worth(e, rank) * (if calm then Graves.CALM else 1)
end
function Graves.grade(kills: any): number
	local n = 0
	for i, k in Graves.KILLS do
		if (tonumber(kills) or 0) >= k then
			n = i
		end
	end
	return n
end
-- (one from two ranks below does less, one from above a little more)
function Graves.worth(e: any, rank: number): number
	local off = (tonumber(e.r) or 1) - rank
	local w = if off < 0 then math.max(0.45, 1 + off * 0.13) else 1 + math.min(1, off) * 0.08
	return w * (if e.e then Graves.ELITE else 1) * (1 + Graves.grade(e.kills) * Graves.BETTER) * math.clamp(tonumber(e.w) or 1, 0.8, 1.25)
end
function Graves.share(e: any, rank: number): (number, number)
	local w, g = Graves.worth(e, rank), (tonumber(e.g) or 0) + 1
	return Graves.DPS[g] * w, Graves.HP[g] * math.sqrt(w)
end

-- the lineup: known ones only, each once, no more than fit, half of them great ones at most
local function fit(list: { any }, line: any, places: number): { number }
	local by: { [number]: any } = {}
	for _, e in list do
		by[e.id] = e
	end
	local out: { number }, great = {}, 0
	for _, v in (if type(line) == "table" then line else {}) do
		local id = tonumber(v)
		local e = id and by[id]
		if e and #out < places and not table.find(out, id :: number) and not (e.g and great >= Graves.greats(places)) then
			great += if e.g then 1 else 0
			table.insert(out, id :: number)
		end
	end
	return out
end
Graves.fit = fit
local function of(k: any, id: any): any
	for _, e in k.list do
		if e.id == id then
			return e
		end
	end
	return nil
end
Graves.of = of
-- (a lineup made at a higher rank waits as it was; the first change at this one leaves only who really comes)
local function trim(k: any, places: number?)
	if places then
		k.line = fit(k.list, k.line, places)
	end
end
function Graves.take(k: any, id: any, places: number?): boolean
	trim(k, places)
	local i = table.find(k.line, id)
	if i then
		table.remove(k.line, i)
	end
	return i ~= nil
end
function Graves.put(k: any, id: any, places: number, out: any): (boolean, string?)
	trim(k, places)
	local e = of(k, id)
	if not e then
		return false, "That one isn't here any more."
	elseif table.find(k.line, id) then
		return false, "It is in your lineup already."
	end
	local at = if out ~= nil then table.find(k.line, out) else nil
	if out ~= nil and not at then
		return false, "That place is empty by now."
	end
	if e.g then
		local n, most = 0, Graves.greats(places)
		for i, o in k.line do
			local other = of(k, o)
			n += if other and other.g and i ~= at then 1 else 0
		end
		if n >= most then
			return false, if most == 1 then "Only 1 guardian or boss fits in your lineup." else string.format("Only %d guardians or bosses fit in your lineup.", most)
		end
	end
	if at then
		k.line[at] = id
	elseif #k.line >= places then
		return false, "Your lineup is full."
	else
		table.insert(k.line, id)
	end
	return true, nil
end
function Graves.fill(k: any, places: number, rank: number): (number, string?)
	trim(k, places)
	if #k.line >= places then
		return 0, "Your lineup is full."
	end
	local free: { { any } } = {}
	for _, e in k.list do
		if not table.find(k.line, e.id) then
			table.insert(free, { e.id, (Graves.share(e, rank)) })
		end
	end
	table.sort(free, function(a, b)
		return if a[2] == b[2] then a[1] < b[1] else a[2] > b[2]
	end)
	local n, why = 0, if #k.list == 0 then "You keep nobody yet." else "Everybody you keep is in your lineup."
	for _, f in free do
		local ok, no = Graves.put(k, f[1], places)
		n += if ok then 1 else 0
		why = no or why
	end
	return n, if n == 0 then why else nil
end

-- the kept ones, as saved: known kinds only (`known`, else any short word), sane numbers, no more than fit.
-- (`walk`: the one that walked along, in saves from before there was a lineup)
function Graves.clean(raw: any, known: ((string) -> boolean)?): any
	local out: any = { list = {}, line = {}, luck = { 0, 0 } }
	if type(raw) ~= "table" then
		return out
	end
	local ids: { [number]: boolean } = {}
	for _, e in (if type(raw.list) == "table" then raw.list else {}) do
		if type(e) ~= "table" or type(e.k) ~= "string" or #e.k > 40 or not string.match(e.k, "^[%w_]+$") or (known and not known(e.k)) or #out.list >= Graves.SLOTS[3] then
			continue
		end
		local id = whole(e.id, 1, 99, 0)
		while id == 0 or ids[id] do
			id += 1
		end
		ids[id] = true
		local scale = tonumber(e.s)
		local name = if type(e.n) == "string" then string.sub((string.gsub(e.n, "%c", "")), 1, 40) else ""
		table.insert(out.list, {
			id = id, k = e.k, r = whole(e.r, 1, 6, 1), g = if e.g ~= nil then whole(e.g, 1, 2, 1) else nil, n = if #name > 0 then name else "Nameless",
			s = if scale and scale == scale then math.clamp(math.floor(scale * 100 + 0.5) / 100, 0.4, 6) else 1,
			l = if type(e.l) == "string" and #e.l <= 48 and string.match(e.l, "^[%w_]+$") then e.l else nil,
			e = (e.e == true) or nil,
			kills = whole(e.kills, 0, 99999, 0),
		})
	end
	out.line = fit(out.list, if type(raw.line) == "table" then raw.line else { raw.walk }, Graves.MOST)
	local luck = if type(raw.luck) == "table" then raw.luck else {}
	out.luck = { whole(luck[1], 0, Graves.LUCKY, 0), whole(luck[2], 0, Graves.LUCKY, 0) }
	out.away = (raw.away == true) or nil
	return out
end
-- (nothing in it worth a place in the save?)
function Graves.bare(k: any): boolean
	return #k.list == 0 and k.luck[1] == 0 and k.luck[2] == 0 and not k.away
end

return Graves
