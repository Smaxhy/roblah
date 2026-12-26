--[[
	A GUILD'S RECORD: the Gates it cleared and lost, and its place among the guilds of the world
	(BitLeveling; shared, no Instances).

	Two parts:
	  * its standing years: what a guild of its size does in a year, the same for everybody
	    (worked out from the guild and the year, never saved);
	  * what this life saw: a Gate it held near you and cleared, lost to a break, or was helped
	    with (life.gd.rec[guild] = { c, l, h, p, y, yp, log }). That moves its points, and so its
	    place, up or down.

		R.note(life, def, what, inc)  what = "cleared" | "helped" (a Hunter who paid its fee
		                              cleared it) | "lost"
		R.shift(life, def, points)    a war won, lost or never answered: points up or down, no Gate
		R.outcome(inc)                "cleared" | "lost" | nil, from how a Gate ended
		R.of(life, def)               { cleared, lost, helped, log = { { what, rank, place, year } } }
		R.standing(life, def)         { place, was, of, home, homeOf }: 1 is the best; was = last
		                              year's; home = its place in its own district
]]

local R = {}

local LIST = require(script.Parent:WaitForChild("GuildList"))

local function hashOf(text: string): number
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 2147483647
	end
	return h
end

local SIZE = { small = 1, mid = 2, major = 3, top = 4 }
-- (Gates in an ordinary year, by size)
local YEARLY = { small = 7, mid = 19, major = 42, top = 74 }
-- what one Gate is worth to a guild's name, by rank E to S; losing one costs half as much again
R.WORTH = { 2, 4, 9, 16, 28, 48 }
R.LOG = 4

-- (between -1 and 1, changing slowly from year to year: a guild's good and bad spells)
local function mood(def: any, year: number): number
	local k = year // 3
	local a = hashOf(def.id .. ":spell" .. k) % 201 / 100 - 1
	local b = hashOf(def.id .. ":spell" .. (k + 1)) % 201 / 100 - 1
	return a + (b - a) * ((year % 3) / 3)
end

local function yearOf(def: any, year: number): (number, number)
	local base = YEARLY[def.tier] or 7
	local cleared = math.max(1, math.floor(base * (0.75 + def.rep / 250) * (1 + 0.22 * mood(def, year)) + 0.5))
	local lost = if hashOf(def.id .. ":lost" .. year) % 100 < (if def.tier == "small" then 45 elseif def.tier == "mid" then 35 else 28) then 1 else 0
	if mood(def, year) < -0.6 then
		lost += 1
	end
	return cleared, lost
end

function R.outcome(inc: any): string?
	local o = inc and inc.outcome
	if type(o) ~= "string" then
		return nil
	end
	if string.find(o, "lost", 1, true) or string.sub(o, 1, 5) == "break" then
		return "lost"
	end
	return "cleared"
end

local function recOf(life: any, id: string): any
	local gd = type(life) == "table" and life.gd
	return gd and type(gd.rec) == "table" and gd.rec[id] or nil
end

function R.note(life: any, def: any, what: string, inc: any): boolean
	local gd = type(life) == "table" and life.gd
	if not gd or not def or (what ~= "cleared" and what ~= "helped" and what ~= "lost") then
		return false
	end
	gd.rec = if type(gd.rec) == "table" then gd.rec else {}
	local year = math.floor(tonumber(life.year) or 0)
	local r = gd.rec[def.id]
	if type(r) ~= "table" then
		r = { c = 0, l = 0, h = 0, p = 0, y = year, yp = 0, log = {} }
		gd.rec[def.id] = r
	end
	if r.y ~= year then
		r.y, r.yp = year, 0
	end
	local rank = math.clamp(math.floor(tonumber(inc and (inc.readRank or inc.rank)) or 1), 1, 6)
	local worth = R.WORTH[rank]
	if what == "lost" then
		r.l += 1
		worth = -math.floor(worth * 1.5)
	else
		r.c += 1
		if what == "helped" then
			r.h += 1
		end
	end
	-- (a life is long: what a guild did long ago weighs less and less)
	r.p = math.clamp(r.p + worth, -400, 400)
	r.yp += worth
	table.insert(r.log, 1, { w = what, r = rank, at = inc and (inc.placeName or inc.label) or nil, y = year })
	while #r.log > R.LOG do
		table.remove(r.log)
	end
	return true
end

function R.shift(life: any, def: any, points: number)
	local gd = type(life) == "table" and life.gd
	if not gd or not def then
		return
	end
	gd.rec = if type(gd.rec) == "table" then gd.rec else {}
	local year = math.floor(tonumber(life.year) or 0)
	local r = gd.rec[def.id]
	if type(r) ~= "table" then
		r = { c = 0, l = 0, h = 0, p = 0, y = year, yp = 0, log = {} }
		gd.rec[def.id] = r
	end
	if r.y ~= year then
		r.y, r.yp = year, 0
	end
	r.p = math.clamp(r.p + points, -400, 400)
	r.yp += points
end

function R.of(life: any, def: any): any
	local year = math.floor(tonumber(type(life) == "table" and life.year) or 0)
	local cleared, lost = 0, 0
	for y = math.max(1, def.founded or 1), math.max(1, year) do
		local c, l = yearOf(def, y)
		cleared += c
		lost += l
	end
	local r = recOf(life, def.id)
	local log = {}
	for _, e in (r and r.log) or {} do
		table.insert(log, { what = e.w, rank = e.r, place = e.at, year = e.y })
	end
	return { cleared = cleared + (r and r.c or 0), lost = lost + (r and r.l or 0), helped = r and r.h or 0, log = log }
end

function R.points(life: any, def: any, year: number, lastYear: boolean?): number
	local r = recOf(life, def.id)
	local own = if r then r.p - (if lastYear and r.y == year + 1 then r.yp else 0) else 0
	return (SIZE[def.tier] or 1) * 700 + (def.rep or 0) * 6 + (def.wealth or 0) * 2 + mood(def, year) * 45 + own
end

-- (every guild's place, this year's and last year's: worked out once a year and a record)
local cache: any = nil
local function stamp(life: any): string
	local n, p = 0, 0
	for id, r in (type(life) == "table" and life.gd and life.gd.rec) or {} do
		n += r.c + r.l
		p += r.p * (hashOf(id) % 997 + 1) -- (whose points: one guild's eight up and another's eight down is a change)
	end
	return string.format("%s|%d|%d|%d", tostring(type(life) == "table" and life.id), math.floor(tonumber(type(life) == "table" and life.year) or 0), n, p)
end
local function places(life: any): any
	local key = stamp(life)
	if cache and cache.key == key then
		return cache
	end
	local year = math.floor(tonumber(type(life) == "table" and life.year) or 0)
	local function order(y: number, last: boolean?): { [string]: number }
		local list, pts = table.clone(LIST), {}
		for _, g in LIST do
			pts[g.id] = R.points(life, g, y, last)
		end
		table.sort(list, function(a, b)
			if pts[a.id] ~= pts[b.id] then
				return pts[a.id] > pts[b.id]
			end
			return a.id < b.id
		end)
		local at = {}
		for i, g in list do
			at[g.id] = i
		end
		return at
	end
	cache = { key = key, now = order(year), was = order(year - 1, true) }
	return cache
end

-- its place in the world alone (the directory asks for every guild)
function R.place(life: any, def: any): number
	return places(life).now[def.id]
end

function R.standing(life: any, def: any): any
	local p = places(life)
	local home, homeOf = 1, 0
	for _, g in LIST do
		if g.home == def.home then
			homeOf += 1
			if p.now[g.id] < p.now[def.id] then
				home += 1
			end
		end
	end
	return { place = p.now[def.id], was = p.was[def.id], of = #LIST, home = home, homeOf = homeOf }
end

return R
