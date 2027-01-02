--[[
	A YEAR WORTH PRESSING FOR (BitLeveling, ORIGINAL GAME CONTENT). The owner: "more of a reason to age up right now aging
	up seems boring". Three things, and none of them is a chore:

	1. SOMETHING FOR LATER. On nine birthdays of a life (M) you put something away for the one after: a coin jar, a blade
	   ordered from a slow smith, a letter to yourself. One card (Events/Birthdays.luau: bd_*), three ways, and it opens by
	   itself on the day, for real: what you put in decides what comes out, and how you lived meanwhile can make it better.
	2. WHAT IS COMING (api.ahead). Before you press, the life says what the next years hold and when: what opens, what you
	   put away, who in the family turns what, and the name of the next card of a story you are in.
	3. A YEAR OF YOUR OWN (api.year). Grown-ups grow as well: each year adds one to what this life puts first.

	State: life.bd = { [id] = { key, at, opens }, last = { age, title, text } } as plain values (saves).
	Before twelve nothing here speaks of a Hunter.
]]
local Engine = script.Parent.Parent.Parent:WaitForChild("Engine")
local Conditions = require(Engine:WaitForChild("Conditions"))
local Rng = require(Engine:WaitForChild("Rng"))

local B = {}
-- the birthdays, and which shelf of cards each one draws from
B.M = { 7, 14, 18, 25, 30, 40, 50, 60, 70, 80 }
-- (one puts something away, the next one opens it: with a card on every one of them each shelf was read twice a life)
B.SHELF = { [7] = "kid", [14] = "teen", [18] = "young", [30] = "grown", [50] = "old", [70] = "old" }
B.CARDS = {
	kid = { "bd_kid_1", "bd_kid_2", "bd_kid_3" },
	teen = { "bd_teen_1", "bd_teen_2", "bd_teen_3" },
	young = { "bd_young_1", "bd_young_2", "bd_young_3", "bd_young_4" },
	grown = { "bd_grown_1", "bd_grown_2", "bd_grown_3", "bd_grown_4" },
	old = { "bd_old_1", "bd_old_2", "bd_old_3", "bd_old_4" },
}
-- what an age opens. ids: the DO activities it is about (tests/birthday_check holds the two together). hunter: only for
-- who has the license; free: only who has none or may still change their mind
B.OPENS = {
	{ age = 8, text = "Train on your own", ids = { "train", "drills" } },
	{ age = 10, text = "Whole days out: arcade, pool", ids = {} },
	{ age = 12, text = "Rank Day", ids = {} },
	{ age = 14, text = "The Hunter gym and Mana drills", hunter = true, ids = { "bl_hunter_gym", "bl_mana_control" } },
	{ age = 14, text = "Your own comic, your own stream", plain = true, ids = {} },
	{ age = 15, text = "Your first paid job", ids = {} },
	{ age = 16, text = "The raid roster: Gates that pay", hunter = true, ids = { "bl_roster" } },
	{ age = 16, text = "Gigs, night markets, weekend trips", plain = true, ids = {} },
	{ age = 17, text = "Guilds may take you on", hunter = true, ids = { "bl_guild_raid" } },
	{ age = 17, text = "University", plain = true, ids = {} },
	{ age = 18, text = "Gates a rank above yours", hunter = true, ids = { "bl_roster_up" } },
	{ age = 18, text = "You're grown up: move, work, sign things", plain = true, ids = {} },
	{ age = 20, text = "You can found your own guild", hunter = true, notFlags = { "sgg_on", "sgg_own", "world_rewritten" }, ids = { "bl_found_guild" } },
	{ age = 21, text = "You can take on a rookie", hunter = true, ids = {} },
	{ age = 28, text = "You can teach at the academy", hunter = true, ids = {} },
	{ age = 40, text = "Schools ask you to speak", ids = {} },
	{ age = 50, text = "Your memoirs", ids = {} },
	{ age = 60, text = "The walking club. They're faster than you think.", ids = {} },
}
-- what a year adds to, by what the life puts first (life.loops)
B.GROWS = { home = "charisma", work = "intelligence", money = "luck", body = "strength", name = "charisma", friends = "charisma", craft = "agility" }
B.GROW_AGES = { 18, 59 }
local GAINS = { "loot", "money", "strength", "agility", "vitality", "intelligence", "charisma", "willpower", "luck", "sanity" } -- (what the day it opens says, in this order)

function B.install(pack: any)
	local Gifts = require(script.Parent:WaitForChild("Events"):WaitForChild("Birthdays_Kit")).GIFTS
	local api: any = { B = B, GIFTS = Gifts }
	pack.birthday = api
	local function nextM(age: number): number?
		for _, m in B.M do
			if m > age then
				return m
			end
		end
		return nil
	end
	local function box(life: any): any
		if type(life.bd) ~= "table" then
			life.bd = { put = {} }
		end
		life.bd.put = if type(life.bd.put) == "table" then life.bd.put else {}
		return life.bd
	end
	-- (the card's answer left a flag: bdi_<gift>. It goes into the box, with the day it opens)
	local function collect(life: any)
		for key in Gifts do
			local flag = "bdi_" .. key
			if life.flags[flag] then
				life.flags[flag] = nil
				local b = box(life)
				-- (answered late? It opens when the next birthday of the nine comes, and never the same year)
				table.insert(b.put, { key = key, at = life.age, opens = nextM(life.age) or (life.age + 5) })
			end
		end
	end
	api.collect = collect
	local function meets(sim: any, life: any, when: any): boolean
		return when == nil or Conditions.check(when, life, sim.pack, { noChance = true }) == true
	end
	local function open(sim: any, life: any, report: any, g: any)
		local def = Gifts[g.key]
		if not def then
			return
		end
		local way = if def.better and meets(sim, life, def.better.when) then def.better else def
		-- (the older it is, the more it gave away: a decade's wait is worth more than four years')
		local result = table.clone(way.result)
		local years = life.age - g.at
		for k, v in result do
			if type(v) == "number" and k ~= "sanity" and k ~= "luck" and years >= 8 then
				result[k] = math.floor(v * 1.5 + 0.5)
			end
		end
		result.log = way.text
		sim:resolveOption(life, { result = result }, report, nil, nil)
		local gains = {}
		for _, k in GAINS do
			if result[k] then
				table.insert(gains, { k = k, n = if type(result[k]) == "number" then result[k] else 1 })
			end
		end
		box(life).last = { age = life.age, title = def.title, text = way.text, gains = gains }
	end
	function api.year(sim: any, life: any, report: any)
		if not life.alive or life.ls == nil then
			return
		end
		collect(life)
		local b = box(life)
		for i = #b.put, 1, -1 do
			if life.age >= (b.put[i].opens or 0) then
				open(sim, life, report, table.remove(b.put, i))
			end
		end
		-- a year of your own
		if life.age >= B.GROW_AGES[1] and life.age <= B.GROW_AGES[2] then
			local first = life.loops and life.loops.first
			local stat = B.GROWS[if type(first) == "table" then first.key else first] or B.GROWS.work
			-- (good at that already: the year goes to whatever you are worst at)
			if (life.stats[stat] or 100) >= 60 then
				for _, k in { "strength", "agility", "vitality", "intelligence", "charisma", "willpower", "luck" } do
					if (life.stats[k] or 100) < (life.stats[stat] or 100) then
						stat = k
					end
				end
			end
			if (life.stats[stat] or 100) < 60 then
				life.stats[stat] += 1
				b.grew = { age = life.age, stat = stat }
			end
		end
		-- something for later
		if B.SHELF[life.age] and not life.skimming then
			local list = {}
			for _, id in B.CARDS[B.SHELF[life.age]] do
				local e = sim.eventsById[id]
				if e and not (life.history and life.history[id]) and meets(sim, life, e.when) then
					table.insert(list, id)
				end
			end
			if pack.variety and pack.variety.least and #list > 0 then
				list = pack.variety.least(life, list)
			end
			if #list > 0 then
				table.insert(life.queue, 1, list[Rng.int(life.ls, 1, #list)])
			end
		end
	end

	-- WHAT IS COMING: the nearest first, each { at, left, text, kind = gift | open | story | family }
	local KID = { [6] = "starts school", [12] = "has Rank Day", [18] = "is grown up" }
	function api.ahead(sim: any, life: any): { any }
		local out = {}
		if not life.alive or life.ls == nil then
			return out
		end
		local age = life.age
		local function add(at: number, text: string, kind: string)
			if at > age and #text > 0 then
				table.insert(out, { at = at, left = at - age, text = text, kind = kind })
			end
		end
		for _, g in (if type(life.bd) == "table" then life.bd.put else nil) or {} do
			local def = Gifts[g.key]
			if def then
				add(g.opens, def.wait, "gift")
			end
		end
		for key in Gifts do
			if life.flags["bdi_" .. key] then
				add(nextM(age) or age + 5, Gifts[key].wait, "gift")
			end
		end
		local shelf = nil
		for _, m in B.M do
			shelf = shelf or (m > age and B.SHELF[m] and m or nil)
		end
		if #out == 0 and shelf then
			add(shelf, if age < 7 then "A tin of your own, to put something in" else "Something to put away for later", "gift")
		end
		local opened = 0
		for _, o in B.OPENS do
			local hunter = life.flags.licensed == true
			if o.age > age and opened < 2 and not (o.hunter and not hunter) and not (o.plain and hunter) then
				local shut = o.age == 12 and life.flags.world_rewritten
				for _, f in o.notFlags or {} do
					shut = shut or life.flags[f]
				end
				if not shut then
					add(o.age, o.text, "open")
					opened += 1
				end
			end
		end
		for _, r in life.relations or {} do
			if r.alive ~= false and r.kind == "child" and type(r.age) == "number" then
				for at, word in KID do
					if at - r.age >= 1 and at - r.age <= 3 and not (at == 12 and life.flags.world_rewritten) then
						add(age + at - r.age, string.format("%s %s", tostring(r.first or "Your child"), word), "family")
					end
				end
			end
		end
		-- (a story you're in: the name of its next part, when it's near and has one without a blank in it)
		if age >= 12 then
			local best
			for _, s in life.scheduled or {} do
				local e = type(s.event) == "string" and sim.eventsById[s.event]
				if e and s.age > age and s.age <= age + 2 and not string.find(e.title or "{", "{", 1, true) and not string.find(s.event, "^hw_") and not (life.history and life.history[s.event]) and (best == nil or s.age < best.age) then
					best = { age = s.age, title = e.title }
				end
			end
			if best then
				add(best.age, "\u{201C}" .. best.title .. "\u{201D}", "story")
			end
		end
		table.sort(out, function(x, y)
			return if x.at ~= y.at then x.at < y.at else x.kind < y.kind
		end)
		while #out > 4 do
			table.remove(out)
		end
		return out
	end
	function api.view(sim: any, life: any): any
		local b = if type(life.bd) == "table" then life.bd else {}
		return {
			ahead = api.ahead(sim, life),
			opened = if b.last and b.last.age == life.age then { title = b.last.title, text = b.last.text, gains = b.last.gains } else nil,
			grew = if b.grew and b.grew.age == life.age then b.grew.stat else nil,
		}
	end
end
return B
