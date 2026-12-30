--[[
	WHAT YOU BEAT GETS UP AND FIGHTS FOR YOU (BitLeveling, ORIGINAL): the rules of the Gravecaller's dead.
	Pure data and small functions; server/HunterLive/Risen does it, client/Raised and client/RaisedLook show it.

	A monster that falls near a Gravecaller leaves its ECHO where it fell, for WAIT seconds. Raise it (its
	key is in Hunter/Controls: "raise") and that very monster stands up again: its body, its way of
	fighting, its own attacks. They stay for the whole Gate and come along through the city.

		Graves.cap(rank, tier, crowned) -> n     how many ordinary ones stand at once
		Graves.slots(tier) -> n                  how many great ones (guardians, bosses) can be kept for good
		Graves.worth(e, rank) -> x               how strong one is beside an ordinary one of your own rank
		Graves.share(e, rank) -> dps, hp         what of a Hunter's own strength it has (blows a second, Health)
		Graves.grade(kills) -> 0..3              a kept one gets a little better with what it beats
		Graves.clean(raw) -> { list, walk }      the kept ones as saved (Hunter/Progression.clean)

	One echo, one raised, one kept: { k = kind, r = rank, n = name, s = scale, l = its boss's look?, g = 1 | 2 for
	a guardian or a boss, e = an elite?, kills? , id? }.
]]
local Graves = {}

Graves.SUB = "gravecaller"
Graves.CAP = { 2, 3, 3, 4, 5, 6 } -- (by the Hunter's rank)
Graves.MORE = { 1, 2, 4 } -- (by the class upgrade: S+, SS+, SSS+)
Graves.CROWN = 2 -- (the Monarch of the Restless Grave: two more)
Graves.GREAT = 1 -- guardians and bosses, at once
Graves.SLOTS = { [0] = 3, 4, 5, 6 } -- kept for good
Graves.WAIT = { 14, 26 } -- seconds an echo stands: an ordinary one's, a great one's
Graves.NEAR = 75 -- a monster that falls this near leaves one
Graves.REACH = 62 -- and from this near it can be raised
Graves.ECHOES = 12 -- at once
Graves.REST = 45 -- a great one that fell is back on its feet after this
Graves.BODIES = 48 -- bodies on a whole server, everybody's together (each Gravecaller gets a fair part)
Graves.LEAST = 4 -- (and never fewer than this)
Graves.TALL = 3.4 -- size x scale: a boss that filled its hall comes along no taller than this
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

-- the kept ones, as saved: known kinds only (`known`, else any short word), sane numbers, no more than fit
function Graves.clean(raw: any, known: ((string) -> boolean)?): any
	local out: any = { list = {}, walk = nil }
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
			id = id, k = e.k, r = whole(e.r, 1, 6, 1), g = whole(e.g, 1, 2, 1), n = if #name > 0 then name else "Nameless",
			s = if scale and scale == scale then math.clamp(math.floor(scale * 100 + 0.5) / 100, 0.4, 6) else 1,
			l = if type(e.l) == "string" and #e.l <= 48 and string.match(e.l, "^[%w_]+$") then e.l else nil,
			kills = whole(e.kills, 0, 99999, 0),
		})
	end
	local walk = tonumber(raw.walk)
	if walk and ids[walk] then
		out.walk = walk
	end
	return out
end

return Graves
