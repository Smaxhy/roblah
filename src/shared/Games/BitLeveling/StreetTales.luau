--[[
	STORIES THAT START IN THE STREET (pack.streetTales; BitLeveling, ORIGINAL GAME CONTENT). Somebody in
	the walked city has a "!" over them: a man on a bench with no shoes on, a woman with a phone that
	isn't hers, a front door that's been open since Tuesday. You walk up, and their card comes up right
	there, over the city (Events/Tale_Street.luau, `street = true`). You play it, you choose, and it
	comes back to you years later at home.

	For somebody who walks. A life that never goes out misses nothing it needs. One at a time; it's a
	moment like any other, so it never comes near another one, and no tale comes near it (Tales.APART);
	each once in a life, and what this player met in the last lives comes last.

		street.want(sim, life, skip?) -> want | nil    who stands there now, one of LifeStreet's sources
		                                           (skip: the keys there's no place for just here)
		street.begin(sim, life, id) -> boolean     their card is the one in front of you now
		street.here(sim, life) -> boolean          is the card in front of you one of these?
	server/HunterLive/LifePeople stands them up and says when; client/App shows the card over the city.
	THE STATE: life.tales.street = { at = age of the last one, next = who's standing there }.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Conditions = require(Engine:WaitForChild("Conditions"))
local T = require(script.Parent:WaitForChild("TaleKit"))

local StreetTales = {}

StreetTales.REST = 3 -- years from one of these to the next, at the least

-- id, its card, who stands there, the words over their head, and how: seat = on a bench, wall = by a
-- shop's door; doing = what their body does meanwhile (client/NpcPoses)
StreetTales.LIST = {
	{ id = "shoes", first = "tl_shoes_1", open = "What size are you?", seat = true, doing = "bench",
		who = T.who("Mr. Pyo", "In his good suit", 36, { figure = "masculine", hair = "k_slick", hairDye = "jet", skin = "light", eyes = "dark", build = "slim", top = "suit", topColor = "navy", bottom = "slacks" }) },
	{ id = "mum", first = "tl_mum_1", open = "It's ringing again!", doing = "film",
		who = T.who("Mrs. Dal", "By the wall", 52, { figure = "feminine", hair = "k_bob", hairDye = "dark_brown", skin = "warm", eyes = "dark", build = "regular", top = "cardigan", topColor = "plum", bottom = "long_skirt", extra = "glasses" }) },
	{ id = "open", first = "tl_open_1", open = "It's been open since Tuesday.", wall = true, doing = "window",
		who = T.who("Mrs. Gil", "Number nine", 63, { figure = "feminine", hair = "k_bun_low", hairDye = "silver", skin = "tan", eyes = "dark", build = "broad", top = "apron", topColor = "teal", bottom = "long_skirt" }) },
} :: { any }
-- by id, for their cards
StreetTales.WHO = {} :: { [string]: any }
for _, row in StreetTales.LIST do
	StreetTales.WHO[row.id] = row.who
end

function StreetTales.install(pack: any): any
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end
	local api: any = { LIST = StreetTales.LIST }
	pack.streetTales = api

	local function fits(life: any, row: any): boolean
		local e = byId[row.first]
		if not e or (life.history and life.history[row.first]) then
			return false
		end
		return e.when == nil or Conditions.check(e.when, life, pack, { noChance = true }) == true
	end
	local function state(life: any): any
		local t = pack.tales.state(life)
		t.street = t.street or {}
		return t.street
	end
	-- nothing in front of you, and no moment lately
	local function free(life: any): boolean
		if not life.alive or life.pending or #(life.queue or {}) > 0 or life.battle or life.battleWith or life.run or life.duel then
			return false
		end
		return pack.tales ~= nil and not pack.tales.soon(life) and life.age - (state(life).at or -99) >= StreetTales.REST
	end

	function api.here(_sim: any, life: any): boolean
		local e = life.pending and byId[life.pending]
		return e ~= nil and e.street == true
	end

	-- (who it is, is settled once: they don't turn into somebody else behind your back)
	function api.want(_sim: any, life: any, skip: { [string]: boolean }?): any?
		if not free(life) then
			return nil
		end
		local st = state(life)
		local one = nil
		local list, ws = {}, {}
		for _, row in StreetTales.LIST do
			if fits(life, row) and not (skip and skip["tale:" .. row.id]) then
				table.insert(list, row)
				table.insert(ws, if life.stale ~= nil and life.stale[row.first] ~= nil then 0.05 else 1)
				one = if row.id == st.next then row else one
			end
		end
		if not one then
			local i = Rng.weighted(pack.tales.state(life), ws)
			if not i then
				return nil
			end
			one = list[i]
			st.next = one.id
		end
		return { key = "tale:" .. one.id, card = one.id, name = one.who.name, who = one.who, kind = "civilian", open = one.open, seat = one.seat, wall = one.wall, doing = one.doing, a = "Talk" }
	end

	-- you walked up to them: their card is in front of you (as the engine puts one there)
	function api.begin(sim: any, life: any, id: string): boolean
		for _, row in StreetTales.LIST do
			if row.id == id and free(life) and fits(life, row) then
				table.insert(life.queue, 1, row.first)
				sim:advance(life, nil, true)
				if life.pending ~= row.first then
					local i = table.find(life.queue, row.first)
					if i then
						table.remove(life.queue, i)
					end
					return false
				end
				local st = state(life)
				st.at, st.next = life.age, nil
				return true
			end
		end
		return false
	end

	-- (after the main story's people and whoever a choice of yours brought round: they were promised.
	-- Before your own people, the last in line, who only have a word for you and are there every year)
	if pack.lifeStreet then
		local sources = pack.lifeStreet.sources
		table.insert(sources, math.max(1, #sources), api.want)
	end
	return api
end

return StreetTales
