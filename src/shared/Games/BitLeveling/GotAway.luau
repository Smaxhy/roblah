--[[
	THE ONE THAT GOT AWAY (BitLeveling, ORIGINAL): every Hunter's life has one monster of its own. It comes back.

		E   it breaks in after the boss of your third Gate. You can't win yet: hold on, and it goes with
		    something of yours. It has your mark from then on, and you have its.
		D   signs in the halls: marks on a wall, a torn flag, somebody it left alive. Then it hits, once.
		C   it comes into your life. A choice about somebody of yours, and a chase (GotAwayCards, GotAwayGate).
		B   its den. The last time, whichever way you want it.

	Who each of them is, how it fights and what it learns is Games/BitLeveling/GotAwayWho. The fights are
	server/HunterLive/GotAway, the films client/GotAwayScenes, the bodies Hunter/GotAwayPack.

		GotAway.of(life) -> row               which one this life has: always the same answer. Changes nothing.
		GotAway.look(life) -> { id, name, kind, size, child, mark, c, a, eye }    what it looks like, at eleven or later
		GotAway.state(life) -> life.ga        made when it is asked for
		GotAway.due(life, gates, rank, story) -> "e" | "sign" | "strike" | nil     what this Gate has of it
		GotAway.how(tally) -> "far" | "dodge" | "guard" | "friends"                how it was beaten back
		GotAway.clean(life)                   as a save is opened: only what belongs there

	WHAT A LIFE KEEPS: life.ga = { id, met (0 none, 1 E, 2 D, 3 C, 4 B), next (the Gates won from which something of
	it may come again), sign, how, took = { k, who }, felled (it won, last time), back (it gave your thing back),
	lost (a name), saved (a name), c (what you chose), fin ("ended" | "freed" | "third") }
	and life.gaPast: the ones this player's last lives had.
	It never spams: one thing about it in three Gates (EVERY), except the chase and the den.
]]
local Who = require(script.Parent:WaitForChild("GotAwayWho")) :: any

local GotAway = {}
GotAway.LIST = Who.LIST
GotAway.byId = Who.byId
GotAway.EVERY = 3 -- (Gates between two things of it)
GotAway.FIRST = 2 -- (so many Gates won before it may break in: the third Gate. The first, second and fourth open a move: DungeonLesson)
GotAway.KEEP = 5 -- (lives before the same one may come again)
GotAway.STAGE = { e = 1, d = 2, c = 3, b = 4 }

local function hash(text: string): number
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 2147483647
	end
	return h
end
GotAway.hash = hash

-- the one a life has: dealt by the life's own number, never one its player's last lives had
function GotAway.of(life: any): any
	local ga = life.ga
	if type(ga) == "table" and GotAway.byId[ga.id] then
		return GotAway.byId[ga.id]
	end
	local n = #GotAway.LIST
	local past = {}
	for _, id in if type(life.gaPast) == "table" then life.gaPast else {} do
		past[id] = true
	end
	local at = hash("ga|" .. tostring(life.id) .. "|" .. tostring(life.first)) % n
	for i = 0, n - 1 do
		local w = GotAway.LIST[(at + i * 5) % n + 1]
		if not past[w.id] then
			return w
		end
	end
	return GotAway.LIST[at + 1]
end
-- what it looks like: for a film, a picture or a shape far away (kind: Hunter/Monsters; size: times its own)
function GotAway.look(life: any): any
	local w = GotAway.of(life)
	return { id = w.id, name = w.name, kind = w.kind, size = w.size[1], rank = 1, child = w.child, mark = w.mark, c = w.c, a = w.a, eye = w.eye, silent = w.voice == nil }
end

function GotAway.state(life: any): any
	local ga = life.ga
	if type(ga) ~= "table" or not GotAway.byId[ga.id] then
		ga = { id = GotAway.of(life).id, met = 0, next = 0 }
		life.ga = ga
	end
	return ga
end

-- what a Gate has of it. gates: how many this Hunter has won; rank: the Gate's
function GotAway.due(life: any, gates: number, rank: number, plain: boolean): string?
	if not plain or (life.age or 0) < 12 then
		return nil
	end
	local ga = life.ga
	local met = type(ga) == "table" and tonumber(ga.met) or 0
	if met == 0 then
		return if rank <= 3 and gates >= GotAway.FIRST then "e" else nil
	end
	if ga.fin or gates < (tonumber(ga.next) or 0) then
		return nil
	end
	if met == 1 and rank >= 2 and rank <= 3 then
		return if ga.sign then "strike" else "sign"
	end
	return nil
end
-- the testers' menu: its life stands just before one of the meetings (id: one of the twelve, or "next")
GotAway.MENU = { e = { met = 0, rank = 1 }, sign = { met = 1, rank = 2 }, d = { met = 1, rank = 2, sign = true }, c = { met = 2, rank = 3 }, den = { met = 3, rank = 4 } }
function GotAway.menu(life: any, to: string, id: any, gates: number): any
	local m = GotAway.MENU[to]
	local row = GotAway.of(life)
	if id == "next" then
		row = GotAway.LIST[table.find(GotAway.LIST, row) % #GotAway.LIST + 1]
	elseif GotAway.byId[id] then
		row = GotAway.byId[id]
	end
	life.ga = { id = row.id, met = m.met, next = 0, sign = m.sign, how = if m.met > 0 then "dodge" else nil, took = if m.met > 0 then { k = "ribbon" } else nil }
	return row
end
-- something of it has been: the next comes this many Gates later
function GotAway.rest(ga: any, gates: number)
	ga.next = gates + GotAway.EVERY
end

-- how it was beaten back: t = { far, near (damage from afar, and close), friends (theirs), dodge, guard (times) }
function GotAway.how(t: any): string
	local all = math.max(1, (t.far or 0) + (t.near or 0) + (t.friends or 0))
	if (t.friends or 0) / all >= 0.4 then
		return "friends"
	elseif (t.guard or 0) >= 3 and (t.guard or 0) >= (t.dodge or 0) then
		return "guard"
	elseif (t.far or 0) / all >= 0.6 then
		return "far"
	end
	return "dodge"
end

-- its words, with what this life knows of it. {it} its name, {thing} what it took, {who} whose
GotAway.THINGS = {
	charm = { name = "{who}'s lucky charm", short = "the charm" },
	ribbon = { name = "the ribbon from your first Gate", short = "your ribbon" },
	prize = { name = "the boss's prize", short = "the prize" },
}
function GotAway.thing(ga: any): string
	local t = GotAway.THINGS[ga.took and ga.took.k or "ribbon"] or GotAway.THINGS.ribbon
	return (string.gsub(t.name, "{who}", tostring(ga.took and ga.took.who or "your friend")))
end
function GotAway.fill(text: string, ga: any, more: any?): string
	return (string.gsub(text, "(){(%w+)}", function(at: number, k: string)
		local word = nil
		if more and more[k] then
			word = more[k]
		elseif k == "it" then
			word = GotAway.byId[ga.id].name
		elseif k == "thing" then
			word = GotAway.thing(ga)
		elseif k == "who" then
			word = tostring(ga.took and ga.took.who or "your friend")
		end
		-- (first in its sentence: a capital)
		if word and (at == 1 or string.find(string.sub(text, 1, at - 1), "[%.!%?\n]\"?%s*\"?$")) then
			word = string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2)
		end
		return word :: any
	end))
end

-- ── saves ──
local HOW = { far = true, dodge = true, guard = true, friends = true }
local FIN = { ended = true, freed = true, third = true }
local CHOICE = { run = true, team = true, trade = true }
local function word(v: any, most: number): string?
	return if type(v) == "string" and #v > 0 then string.sub(v, 1, most) else nil
end
function GotAway.past(list: any): { string }?
	local out = {}
	for _, id in if type(list) == "table" then list else {} do
		if GotAway.byId[id] and not table.find(out, id) and #out < GotAway.KEEP then
			table.insert(out, id)
		end
	end
	return if #out > 0 then out else nil
end
function GotAway.clean(life: any)
	life.gaPast = GotAway.past(life.gaPast)
	local g = life.ga
	if g == nil then
		return
	elseif type(g) ~= "table" or not GotAway.byId[g.id] then
		life.ga = nil
		return
	end
	local function count(v: any, most: number): number
		v = tonumber(v)
		return if v and v == v then math.clamp(math.floor(v), 0, most) else 0
	end
	local t = type(g.took) == "table" and GotAway.THINGS[g.took.k] and { k = g.took.k, who = word(g.took.who, 40) } or nil
	life.ga = {
		id = g.id, met = count(g.met, 4), next = count(g.next, 1e6), sign = g.sign == true or nil, aid = g.aid == true or nil, how = if HOW[g.how] then g.how else nil, took = t,
		felled = g.felled == true or nil, back = g.back == true or nil, lost = word(g.lost, 60), saved = word(g.saved, 60), rel = if type(g.rel) == "string" or type(g.rel) == "number" then g.rel else nil,
		c = if CHOICE[g.c] then g.c else nil, fin = if FIN[g.fin] then g.fin else nil, owed = word(g.owed, 60), kept = if g.kept then count(g.kept, 9) else nil, den = g.den == true or nil, tries = if g.tries then count(g.tries, 99) else nil,
	}
end

-- a life is over: the one it had doesn't come again for a while (data.legacy.novelty.ga: ids, the last first)
function GotAway.remember(life: any, rec: any)
	if (tonumber(life.age) or 0) >= 11 then -- (from the day a child sees it on a hill)
		local list = { GotAway.of(life).id }
		for _, id in if type(rec.ga) == "table" then rec.ga else {} do
			table.insert(list, id)
		end
		rec.ga = GotAway.past(list)
	end
end

function GotAway.install(pack: any)
	(require(script.Parent:WaitForChild("GotAwayCards")) :: any).install(pack, GotAway)
end

return GotAway
