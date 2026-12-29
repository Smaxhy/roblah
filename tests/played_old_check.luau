--[[
	OLD CARDS THAT ARE PLAYED NOW (Games/BitLeveling/Played.luau).
		lune run tests/played_old_check
	Every one of them is walked on the real engine, in a life that has everybody it speaks of: whatever you say, look at
	or let go by. Checked: the card exists; it's played when nothing was for three years, and read like before when
	something was; every word has its name filled in; every choice can be reached, the card's own and the ones only
	somebody who plays it gets; and none of those can be seen by somebody who just reads it.
]]

local process = require("@lune/process")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, Engine, pack = ctx.sim, ctx.Engine, ctx.pack
local Util = Engine.Util
local Party = Loader.require(ctx.root.Engine.Party)
local Played = Loader.require(ctx.root.Games.BitLeveling.Played)
local failed, checks = 0, 0
local function check(name: string, ok: any, more: any?)
	checks += 1
	if not ok then
		failed += 1
		print("  FAIL  " .. name .. (if more == nil then "" else "  (" .. tostring(more) .. ")"))
	end
end

for id in Played.missing do
	check(id .. " is still a card", false)
end
for id in Played.more do
	check(id .. " has a way to be played", Played.list[id] ~= nil)
end

-- somebody with a family, a sister or brother, a licence and a long life behind them
local function person(hunter: boolean): any
	local l = V.startLife(ctx, V.newProfile("Seo"), 4711, nil)
	l.age, l.year = 44, 44
	l.queue, l.scheduled, l.pending, l.playedAt, l.play = {}, {}, nil, nil, nil
	for k, v in l.stats do
		if type(v) == "number" then
			l.stats[k] = math.max(v, 60)
		end
	end
	l.stats.money = 300
	for _, kind in { "mother", "father", "sibling", "friend" } do
		if not sim:firstRelation(l, kind) then
			sim:addRelation(l, { kind = kind, bond = 60, age = if kind == "mother" or kind == "father" then 70 else 40 })
		end
	end
	if hunter then
		l.form = "hunter_b"
		l.flags.licensed = true
	end
	l.flags.ls_peak_done = true
	l.stats.charisma = 98 -- (one answer asks for a silver tongue)
	-- (the memorial is always for somebody of the party)
	local friend = sim:firstRelation(l, "friend")
	Party.queueCard(sim, l, "memorial", friend)
	l.queue, l.sceneRel = {}, friend.id
	return l
end

local function bare(text: any): boolean
	return type(text) == "string" and (string.find(text, "[{}]") ~= nil or string.find(text, "nil", 1, true) ~= nil and string.find(text, "%f[%a]nil%f[%A]") ~= nil)
end
-- every piece of text a view carries
local function words(v: any, out: { string }, depth: number)
	if type(v) == "string" then
		table.insert(out, v)
	elseif type(v) == "table" and depth < 8 then
		for _, x in v do
			words(x, out, depth + 1)
		end
	end
end

local n = 0
for id, play in Played.list do
	local e = sim.eventsById[id]
	if not e then
		continue
	end
	n += 1
	check(id .. ": is played", e.play == play and play.soft == true)
	local met: { [number]: boolean } = {}
	local wrong: { [string]: boolean } = {}
	local steps = 0
	local seen: { [string]: boolean } = {}
	local function walk(life: any, hunter: boolean)
		local st = life.play
		local key = tostring(hunter)
		if type(st) == "table" and st.id == id then
			local spots = {}
			for s in st.seen or {} do
				table.insert(spots, tostring(s))
			end
			table.sort(spots)
			key ..= "|" .. tostring(st.node) .. "|" .. tostring(st.warm) .. "|" .. table.concat(spots, ",") .. "|" .. table.concat(st.picks or {}, ",")
		end
		if seen[key] or steps > 1500 then
			return
		end
		seen[key] = true
		steps += 1
		local view = sim:cardView(life).pending
		local all = {}
		words(view, all, 0)
		for _, w in all do
			if bare(w) then
				wrong[w] = true
			end
		end
		local list = {}
		for _, c in view.choices do
			if c.enabled then
				table.insert(list, c.index)
			end
		end
		check(id .. ": there's something to press", #list > 0)
		for _, i in list do
			local l = Util.deepCopy(life)
			local r, why = sim:choose(l, i)
			if not r then
				check(id .. " #" .. i .. ": can be pressed", false, why)
			elseif r.step then
				walk(l, hunter)
			else
				-- (which of the card's own choices it ended in, by the words it left)
				for _, en in r.entries do
					if en.kind == "event" and en.choice then
						for k, c in e.choices do
							if sim:render(life, c.label) == en.choice then
								met[k] = true
							end
						end
						if bare(en.text) or bare(en.title) then
							wrong[tostring(en.text)] = true
						end
					end
				end
			end
		end
	end
	for _, hunter in { true, false } do
		local l = person(hunter)
		l.pending = id
		check(id .. ": is played after three quiet years", Engine.Scenes.plays(sim, l, e))
		walk(l, hunter)
	end
	for w in wrong do
		check(id .. ": every name is filled in", false, w)
	end
	for k, c in e.choices do
		-- (a talk's own answer stands in for a choice that asks for something)
		if not (c.requires and play.kind == "talk") then
			check(id .. ": '" .. tostring(c.label) .. "' can happen", met[k])
		end
	end
	-- read like before
	local l = person(true)
	l.playedAt = l.age - 1
	l.pending = id
	check(id .. ": is read when something was played last year", not Engine.Scenes.plays(sim, l, e))
	local shown = sim:cardView(l).pending.choices
	local own = 0
	for _, c in e.choices do
		own += if c.played then 0 else 1
	end
	check(id .. ": somebody who reads it sees its own choices only", #shown <= own and #shown >= 2, #shown .. " of " .. own)
end

print(string.format("played old cards: %d cards, %d checks, %d FAILED", n, checks, failed))
process.exit(if failed > 0 then 1 else 0)
