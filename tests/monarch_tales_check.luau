--[[
	WHAT HAPPENS ONLY TO THIS MONARCH (Games/BitLeveling/MonarchTales, Events/Monarch_Own).
		lune run tests/monarch_tales_check
	Every crown there is has its own story: its first card comes to that Monarch and to nobody else, each
	end of it can be reached, the good end opens the quiet way and the others don't, the Gate behind it is
	whole and no other crown's, what it gives is a relic that exists, and after it the door stays shut.
]]
local process = require("@lune/process")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, Engine, pack = ctx.sim, ctx.Engine, ctx.pack
local Tales = Loader.require(ctx.root.Games.BitLeveling.MonarchTales)
local City = Loader.require(ctx.root.Games.BitLeveling.CrownCity)
local WS = Loader.require(ctx.root.Games.BitLeveling.WorldStory)
-- (the monsters that exist, as they're written: their module wants a real Roblox)
local fs = require("@lune/fs")
local written = {}
for _, f in fs.readDir("src/shared/Hunter") do
	if string.match(f, "^Monster.*%.luau$") then
		table.insert(written, fs.readFile("src/shared/Hunter/" .. f))
	end
end
local all = table.concat(written, "\n")
local function monster(kind: string): boolean
	return string.find(all, "%f[%w_]" .. kind .. "%f[^%w_]") ~= nil
end
local failed, checks = 0, 0
local function check(name: string, ok: any, more: any?)
	checks += 1
	if not ok then
		failed += 1
		print("  FAIL  " .. name .. (if more == nil then "" else "  (" .. tostring(more) .. ")"))
	end
end
local function life(crown: string?): any
	local l = sim:newLife({ seed = 4711 })
	l.age, l.year = 30, 30
	l.queue, l.scheduled, l.pending = {}, {}, nil
	l.form = "hunter_s"
	l.flags.licensed = true
	if crown then
		l.flags.up_monarch = true
		l.flags["crown_" .. crown] = true
	end
	return l
end
local function can(l: any, id: string): boolean
	local e = sim.eventsById[id]
	return e ~= nil and (Engine.Conditions.check(e.when, l, pack, { noChance = true })) == true
end
-- every number an ending can have, for a card that is played
local function endings(l: any, id: string, each: (any, any) -> ())
	local e = sim.eventsById[id]
	for i in e.choices do
		local c = Engine.Util.deepCopy(l)
		c.pending = id
		local r, why = sim:choose(c, i)
		if r and c.pending == id and e.play and e.play.kind == "first" then
			r, why = sim:choose(c, 98) -- (that was enough)
		end
		check(id .. ": end " .. i .. " can be reached", r ~= nil and c.pending ~= id, why)
		each(i, c)
	end
end

local n, games, places, titles = 0, {}, {}, {}
for crown in City.byId do
	n += 1
	local d = Tales.rows[crown]
	check(crown .. ": has a story of its own", d ~= nil)
	if not d then
		continue
	end
	local id = "mo_" .. crown
	local l = life(crown)
	check(crown .. ": its card comes to it", can(l, id .. "_1"))
	for other in City.byId do
		if other ~= crown then
			check(crown .. ": not to " .. other, not can(life(other), id .. "_1"))
		end
	end
	check(crown .. ": nor to somebody without a crown", not can(life(nil), id .. "_1"))
	games[sim.eventsById[id .. "_1"].play.kind] = true
	endings(l, id .. "_1", function(i, c)
		local next_ = 0
		for _, s in c.scheduled do
			next_ += if s.event == id .. "_2" then 1 else 0
		end
		check(crown .. ": a year later the door, once", next_ == 1, next_)
		check(crown .. ": never the first card twice", not can(c, id .. "_1"))
		check(crown .. ": the good end, and only that one", (c.flags[id .. "_good"] == true) == (i == d.first.good), i)
		check(crown .. ": the door's card can come", can(c, id .. "_2"))
		c.pending = id .. "_2"
		local ch = sim:cardView(c).pending.choices
		local open = {}
		for _, x in ch do
			open[x.index] = x.enabled
		end
		check(crown .. ": the quiet way is open after the good end alone", open[1] and open[3] and (open[2] == true) == (i == d.first.good))
		if open[2] then
			local q = Engine.Util.deepCopy(c)
			check(crown .. ": and can be taken", sim:choose(q, 2) ~= nil and q.flags[id .. "_quiet"] and not can(q, id .. "_2"))
		end
		local w = Engine.Util.deepCopy(c)
		sim:choose(w, 3)
		local again = false
		for _, s in w.scheduled do
			again = again or s.event == id .. "_2"
		end
		check(crown .. ": not this year: it comes back", again and can(w, id .. "_2"))
	end)
	-- the Gate
	local go = sim.eventsById[id .. "_2"].choices[1]
	local gate = pack.storyDungeons and pack.storyDungeons[go.story] or Tales.gates[go.story]
	check(crown .. ": its Gate is there", gate ~= nil and #gate.stages == 3 and #gate.keeper == 2 and gate.stages[3].goal == nil)
	check(crown .. ": no other Gate has its name", not titles[gate.bossName])
	titles[gate.bossName] = true
	check(crown .. ": what waits there exists", monster(gate.bossKind), gate.bossKind)
	for _, s in gate.stages do
		check(crown .. ": and so does what stands in the way", s.kind == nil or monster(s.kind), s.kind)
	end
	for _, k in gate.keeper do
		check(crown .. ": and its other half", k.hand == nil or monster(k.hand), k.hand)
	end
	local key = (gate.stages[1].goal or "") .. "/" .. (gate.stages[2].goal or "") .. "/" .. gate.keeper[1].rule .. "/" .. gate.keeper[2].rule
	check(crown .. ": no two are played alike", places[key] == nil, tostring(places[key]) .. " " .. key)
	places[key] = crown
	local won = life(crown)
	won.flags[id] = true
	sim:applyResult(won, go.win, sim.newReport())
	local relic = WS.RELICS[id]
	check(crown .. ": a relic of its own, and the door is shut", relic and table.find(won.traits, "relic_" .. id) ~= nil and not can(won, id .. "_2"))
	check(crown .. ": and it does something", relic and next(relic.effect.stats) ~= nil)
	local lost = life(crown)
	lost.flags[id] = true
	sim:applyResult(lost, go.lose, sim.newReport())
	check(crown .. ": lost: it comes back", #lost.scheduled == 1 and can(lost, id .. "_2"))
end
check("nineteen crowns", n == 19, n)
local kinds = 0
for _ in games do
	kinds += 1
end
check("they aren't all played the same way", kinds >= 4, kinds)
-- the Gravecaller's other two
for _, id in { "mo_grave_watch", "mo_grave_school" } do
	check(id .. " comes to the Gravecaller", can(life("grave"), id))
	check(id .. " to nobody else", not can(life("edges"), id) and not can(life(nil), id))
	endings(life("grave"), id, function(_, c)
		check(id .. ": once", not can(c, id))
	end)
end
print(string.format("monarch_tales_check: %d checks, %s", checks, if failed == 0 then "all held" else failed .. " FAILED"))
process.exit(if failed == 0 then 0 else 1)
