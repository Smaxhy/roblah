--[[
	THE TALES A LIFE IS DEALT (pack.tales; their cards are Events/Tale_*.luau, written with TaleKit).

	A tale is a short story of three to six cards that you play as much as read (Engine/Scenes). Every
	stage of a life gets one, a grown life's long middle two: the first card of it is put into a year's
	queue, and the rest follow from what you do. Which one: any that fits the life now, leaning away
	from the ones this player met in recent lives (life.stale).

	The year's director (LifeStory.direct) still decides what a year has room for, so a tale takes the
	place of something else and never makes a year longer.

	NEVER TWO IN A ROW. A card you play is a moment, whoever wrote it: a tale's, the family's. The year
	after one has none (Tales.APART), and no year has two, but for what comes straight on from it (a
	`trigger`): api.rest puts the others off once the year is decided. Only a farewell waits for nobody.
	A tale doesn't begin next to another moment either. Old cards that can be read as well as played
	(play.soft) fill the longer gaps: Scenes.plays. How often it all comes to: docs/BALANCE.md.

	THE STATE (life.tales, plain data): { rng, dealt = { [slot] = tale id }, at = { [slot] = age } },
	and life.playedAt (Engine/Scenes): the age of the last moment.
	tests/tales_check.luau plays every tale to every end and counts how many a lived life meets.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Conditions = require(Engine:WaitForChild("Conditions"))

local Tales = {}

Tales.APART = 2 -- (years from one played moment to the next, at the least)

-- the places in a life a tale can begin: from which age to which (somewhere in the first years of it)
Tales.SLOTS = {
	{ id = "child", from = 5, to = 11, spread = 3 },
	{ id = "school", from = 14, to = 18, spread = 2 },
	{ id = "young", from = 22, to = 29, spread = 3 },
	{ id = "climb", from = 31, to = 38, spread = 3 },
	{ id = "peak", from = 42, to = 52, spread = 4 },
	{ id = "old", from = 60, to = 74, spread = 4 },
}

-- id, its first card, and the slots it can take
Tales.LIST = {
	{ id = "lights", first = "tl_lights_1", slots = { "child" } },
	{ id = "soup", first = "tl_soup_1", slots = { "child" } },
	{ id = "dog", first = "tl_dog_1", slots = { "child" } },
	{ id = "exam", first = "tl_exam_1", slots = { "school" } },
	{ id = "drill", first = "tl_drill_1", slots = { "school" } },
	{ id = "sign", first = "tl_sign_1", slots = { "school" } },
	{ id = "ring", first = "tl_ring_1", slots = { "young", "climb" } },
	{ id = "key", first = "tl_key_1", slots = { "young", "climb", "peak" } },
	{ id = "loud", first = "tl_loud_1", slots = { "young", "climb" } },
	{ id = "line", first = "tl_line_1", slots = { "young", "climb" } },
	{ id = "live", first = "tl_live_1", slots = { "climb", "peak" } },
	{ id = "tree", first = "tl_tree_1", slots = { "climb", "peak" } },
	{ id = "knock", first = "tl_knock_1", slots = { "climb", "peak" } },
	{ id = "water", first = "tl_water_1", slots = { "peak" } },
	{ id = "bench", first = "tl_bench_1", slots = { "old" } },
	{ id = "hands", first = "tl_hands_1", slots = { "old" } },
	{ id = "shelf", first = "tl_shelf_1", slots = { "old" } },
} :: { any }

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483629
	end
	return h
end

function Tales.install(pack: any): any
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end
	local api: any = { SLOTS = Tales.SLOTS, LIST = Tales.LIST }
	pack.tales = api

	local function state(life: any): any
		local t = life.tales
		if type(t) ~= "table" then
			t = { rng = Rng.seed(hash(tostring(life.id) .. ":tales")), dealt = {}, at = {} }
			life.tales = t
		end
		return t
	end
	local function fits(life: any, tale: any): boolean
		local e = byId[tale.first]
		if not e or (life.history and life.history[tale.first]) then
			return false
		end
		return e.when == nil or Conditions.check(e.when, life, pack, { noChance = true }) == true
	end

	-- always played, whenever it comes
	local function played(id: any): boolean
		local e = byId[id]
		return e ~= nil and e.play ~= nil and not e.play.soft
	end
	-- was there a moment last year (or this year already)?
	function api.soon(life: any): boolean
		return life.age < (life.playedAt or -99) + Tales.APART
	end
	-- a farewell: it's this year or never
	local function urgent(id: any): boolean
		local meta = pack.family and pack.family.META and pack.family.META[id]
		return meta ~= nil and meta.act ~= nil
	end
	-- the year is decided (LifeStory.direct): one moment stays, if none was last year
	function api.rest(life: any)
		local taken, keep = false, {}
		for _, id in life.queue do
			taken = taken or (played(id) and urgent(id))
		end
		for _, id in life.queue do
			if played(id) and not urgent(id) and (taken or api.soon(life)) then
				local at = if taken then life.age + Tales.APART else (life.playedAt or 0) + Tales.APART
				table.insert(life.scheduled, { event = id, age = math.max(life.age + 1, at) })
			else
				taken = taken or played(id)
				table.insert(keep, id)
			end
		end
		life.queue = keep
	end

	-- once a year: does one begin?
	function api.year(_sim: any, life: any)
		if not life.alive or api.soon(life) then
			return
		end
		for _, s in life.scheduled do
			-- (another one is nearly here)
			if s.age <= life.age + 1 and played(s.event) then
				return
			end
		end
		local t = state(life)
		for _, slot in Tales.SLOTS do
			if t.dealt[slot.id] or life.age < slot.from or life.age > slot.to then
				continue
			end
			t.at[slot.id] = t.at[slot.id] or slot.from + Rng.int(t, 0, slot.spread)
			if life.age < t.at[slot.id] then
				continue
			end
			local list, ws = {}, {}
			for _, tale in Tales.LIST do
				if table.find(tale.slots, slot.id) and fits(life, tale) then
					table.insert(list, tale)
					table.insert(ws, (tale.weight or 1) * (if life.stale and life.stale[tale.first] then 0.12 else 1))
				end
			end
			local pick = Rng.weighted(t, ws)
			if pick then
				t.dealt[slot.id] = list[pick].id
				table.insert(life.queue, list[pick].first)
				return -- (one a year)
			end
		end
	end

	local story = pack.story
	if story then
		local year = story.year
		story.year = function(sim: any, life: any, report: any, ...)
			if year then
				year(sim, life, report, ...)
			end
			api.year(sim, life)
		end
	end
	local lifeStory = pack.lifeStory
	if lifeStory and lifeStory.direct then
		local direct = lifeStory.direct
		lifeStory.direct = function(sim: any, life: any, ...)
			direct(sim, life, ...)
			api.rest(life)
		end
	end
	return api
end

return Tales
