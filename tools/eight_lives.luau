--[[
	EIGHT LIVES IN A ROW for the same player (the owner: "story also nearly is the same every single
	life i have played"). Real engine, one profile (tests/variety_lib). Says which cards and arcs came
	back in three or more of the eight, each life's own outline, and the shares a test can hold on to.

		lune run tools/eight_lives                      two players, eight lives each
		lune run tools/eight_lives -- 4 7300 wide       players, first seed, wide: every repeated card
]]
local process = require("@lune/process")
local V = require("../tests/variety_lib")
local PLAYERS = tonumber(process.args[1]) or 2
local SEED = tonumber(process.args[2]) or 7300
local WIDE = process.args[3] == "wide"
local LIVES = 8
local ctx = V.boot()

-- an arc is a family of cards: what its ids share before the number or the last part
local function arcOf(id: string): string
	return (string.gsub(string.gsub(id, "_%d+%a?$", ""), "_[^_]+$", ""))
end
local total: { [string]: number } = {}
local titles: { [string]: string } = {}
for p = 1, PLAYERS do
	local data = V.newProfile("Han")
	local cards, arcs = {}, {}
	print(string.format("\n== PLAYER %d", p))
	for l = 1, LIVES do
		local seed = SEED * 3 + p * 104729 + l * 7919
		local life = V.startLife(ctx, data, seed, {})
		local rec = V.playLife(ctx, life, seed * 5 + 7, { people = true })
		V.recordDeath(ctx, data, life)
		local seen, seenArc, n = {}, {}, 0
		for _, c in rec.cards do
			if not seen[c.id] then
				seen[c.id] = true
				n += 1
				cards[c.id] = cards[c.id] or {}
				table.insert(cards[c.id], { life = l, age = c.age })
			end
			local a = arcOf(c.id)
			if not seenArc[a] then
				seenArc[a] = true
				arcs[a] = (arcs[a] or 0) + 1
			end
		end
		local first = {}
		for i = 1, math.min(8, #rec.cards) do
			table.insert(first, rec.cards[i].age .. ":" .. rec.cards[i].id)
		end
		print(string.format("life %d: %s, year %s, %s, to %d, rank %s, %d cards, fate %s, story %s\n    %s", l, tostring(rec.origin), tostring(rec.year), tostring(rec.district), rec.age, tostring(life.hw and life.hw.rank), n, tostring(rec.fate), table.concat(rec.stories, ","), table.concat(first, "  ")))
	end
	local function ranked(t: any, count: any)
		local list = {}
		for id, v in t do
			local n = count(v)
			if n >= 3 then
				table.insert(list, { id = id, n = n, v = v })
			end
		end
		table.sort(list, function(a, b)
			return if a.n ~= b.n then a.n > b.n else a.id < b.id
		end)
		return list
	end
	local list = ranked(cards, function(v)
		return #v
	end)
	local all = 0
	for _ in cards do
		all += 1
	end
	print(string.format("cards seen in 3+ of %d lives: %d (of %d different)", LIVES, #list, all))
	for i, x in list do
		total[x.id] = (total[x.id] or 0) + x.n
		if WIDE or i <= 60 then
			local e = ctx.sim.eventsById[x.id]
			local ages = {}
			for _, v in x.v do
				table.insert(ages, tostring(v.age))
			end
			local t = e and e.title
			print(string.format("   %d  %-28s %-16s ages %-28s %s", x.n, x.id, tostring(e and e.source), table.concat(ages, ","), tostring(if type(t) == "table" then t[1] else t)))
		end
	end
	local list2 = ranked(arcs, function(v)
		return v
	end)
	local parts = {}
	for _, x in list2 do
		table.insert(parts, x.id .. " " .. x.n)
	end
	print("arcs in 3+: " .. table.concat(parts, ", "))
end
