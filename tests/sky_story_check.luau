--[[
	THE SHATTERED SKY, A LIFE'S STORY (Games/BitLeveling/SkyStory*.luau), walked in the real engine: lives are born,
	age a year at a time, get their other cards too, and answer whatever comes.
		lune run tests/sky_story_check [profiles for the share]
	1. EVERY ANSWER    until each card, answer, thing a card says back, all five ends and what becomes of all six
	                   people have been met; no life that lives long enough is left without an end
	2. THE RULES       never before fourteen; always two answers; no bare {word}; short enough to read; the six stay
	3. A LIFE CUT UP   saved and loaded at every card; ended early; thrown years ahead
	4. WHO GETS IT     whoever has been up there; about one in four; none of the two after; never with another long story
	5. WHAT IT LEAVES  the page, the paper, what the life is remembered as, the next child's card
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local sy = pack.skyStory
local PROFILES = tonumber(process.args[1]) or 24

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		if detail then
			print("        " .. tostring(detail))
		end
	end
end
local function first(list: { string }): string
	return #list .. ": " .. table.concat(list, "; ", 1, math.min(8, #list))
end
local function saved(life: any): any
	return serde.decode("json", serde.encode("json", life))
end
local function list(v: any): { any }
	return if type(v) == "table" then v else { v }
end
local order = {}
for i, c in sy.DATA do
	order[c.id] = i
end
-- everything there is to meet
local todo, met = {}, {}
local LAND = { "sky_longwake", "sky_met_breakwater", "sky_met_snowquill", "sky_told" }
for _, c in sy.DATA do
	for i in c.choices do
		todo[c.id .. "." .. i] = true
	end
	for i in c.back or {} do
		todo[c.id .. "#" .. i] = true
	end
end
for _, e in sy.ORDER do
	todo["end " .. e] = true
end
for who, t in sy.PEOPLE.TOLD do
	for _, x in t do
		todo[who .. " " .. x[1]] = true
	end
end

local odd: { [string]: { string } } = { early = {}, few = {}, bare = {}, long = {}, gone = {}, noend = {}, late = {}, crowd = {} }
local longest = 0
local function look(life: any, v: any)
	local c = sy.META[life.pending].c
	local at = c.id .. " at " .. life.age
	for i, b in c.back or {} do
		local all = true
		for _, f in list(b[1]) do
			all = all and life.flags[if string.sub(f, 1, 1) == "@" then string.sub(f, 2) else "sy_" .. f] == true
		end
		if all then
			met[c.id .. "#" .. i] = true
			if not string.find(v.pending.text, string.sub(b[2], 1, 20), 1, true) then
				table.insert(odd.bare, at .. " doesn't say: " .. b[2])
			end
		end
	end
	local words, open = v.pending.title .. " " .. v.pending.text, 0
	longest = math.max(longest, #v.pending.text)
	if #v.pending.text > 400 then
		table.insert(odd.long, at .. " " .. #v.pending.text)
	end
	for _, ch in v.pending.choices do
		words ..= " " .. ch.label
		open += if ch.enabled then 1 else 0
	end
	if open < 2 then
		table.insert(odd.few, at .. ": " .. open)
	end
	if string.find(words, "{", 1, true) or string.find(words, "  ", 1, true) then
		table.insert(odd.bare, at .. ": " .. string.sub(words, 1, 90))
	end
	if life.age < 14 then
		table.insert(odd.early, at)
	end
	if life.age - c.age > 6 then
		table.insert(odd.late, at .. " (due at " .. c.age .. ")")
	end
	for _, who in sy.PEOPLE.ORDER do
		if order[c.id] > order[sy.PEOPLE.LIFE[who].card] then
			local rel = sy.rel(life, who)
			local lost = life.flags["sy_" .. string.sub(who, 1, 1) .. "_lost"] == true
			if not rel or rel.alive == lost then
				table.insert(odd.gone, at .. ": " .. who .. (if rel then " alive=" .. tostring(rel.alive) else " isn't there"))
			end
		end
	end
end
local function rest(life: any)
	if life.run then
		Loader.finishRun(sim, life)
	end
	if life.battle then
		Loader.finishBattle(sim, life)
	end
end
-- one life: o = { pick(life, c, open) -> index, each(life) -> life?, stop(life, c) -> bool, seen = {}, maxAge }
local function live(life: any, o: any): any
	local maxAge = o.maxAge or 64
	local steps = 0
	life.flags.noDeath = nil
	while life.alive and life.age < maxAge and steps < 700 do
		steps += 1
		life.stats.vitality = math.max(life.stats.vitality, 75) -- (this is about a story, not about staying alive)
		if life.pending then
			local m = sy.META[life.pending]
			if m and o.stop and o.stop(life, m.c) then
				return life
			end
			local v = sim:cardView(life)
			if m then
				look(life, v)
				if o.seen then
					table.insert(o.seen, { m.c.id, life.age })
				end
			elseif o.card then
				o.card(life, v)
			end
			local open = {}
			for _, ch in v.pending.choices do
				if ch.enabled then
					table.insert(open, ch.index)
				end
			end
			local n = if m then o.pick(life, m.c, open) else open[(steps * 7 + life.age) % #open + 1]
			if m then
				met[m.c.id .. "." .. m.n[n]] = true
			end
			local rep, why = sim:choose(life, n)
			if not rep then
				table.insert(odd.few, tostring(life.pending) .. ": " .. tostring(why))
				break
			end
			rest(life)
		else
			local rep, why = sim:ageUp(life)
			if not rep then
				table.insert(odd.few, "can't age at " .. life.age .. ": " .. tostring(why))
				break
			end
			rest(life)
		end
		if o.each then
			life = o.each(life) or life
		end
	end
	return life
end
-- a life that has the story from fourteen on
local function born(seed: number, data: any?, kind: string?): any
	for i = 0, 60 do
		local life = V.startLife(ctx, data or V.newProfile(), seed + i * 17)
		life.flags.sky_seen = true
		if not (pack.carnival and pack.carnival.has(life)) and (life.year or 0) >= 0 then
			return life
		end
	end
	error("no life can have it")
end
local count: { [string]: number } = {}
local function rare(_life: any, c: any, open: { number }): number
	local best, least = open[1], math.huge
	for _, i in open do
		local n = count[c.id .. "." .. i] or 0
		if n < least then
			best, least = i, n
		end
	end
	count[c.id .. "." .. best] = (count[c.id .. "." .. best] or 0) + 1
	return best
end

print("1. every answer")
local lives, cards = 0, 0
for k = 1, 60 do
	local missing = 0
	for id in todo do
		missing += if met[id] then 0 else 1
	end
	if missing == 0 then
		break
	end
	local life = born(1000 + k * 101)
	if k % 2 == 0 then
		for _, f in LAND do
			life.flags[f] = true
		end
	end
	-- (every third life takes the way to the hidden end)
	local WAY = { a02 = 1, a22 = 2, a26 = 1, a28 = 1, a29 = 3 }
	local seen = {}
	life = live(life, { seen = seen, pick = function(l: any, c: any, open: { number }): number
		if k % 3 == 0 and WAY[c.id] and table.find(open, WAY[c.id]) then
			count[c.id .. "." .. WAY[c.id]] = (count[c.id .. "." .. WAY[c.id]] or 0) + 1
			return WAY[c.id]
		end
		return rare(l, c, open)
	end })
	lives += 1
	if process.args[2] then
		print(lives, life.age, #seen, life.sy and life.sy.at, life.sy and life.sy.fin, os.clock())
	end
	cards += #seen
	local per = {}
	for _, s in seen do
		per[s[2]] = (per[s[2]] or 0) + 1
		if per[s[2]] > 2 then
			table.insert(odd.crowd, "three at " .. s[2])
		end
	end
	if life.sy and life.sy.fin then
		met["end " .. life.sy.fin] = true
		for who, t in sy.PEOPLE.TOLD do
			for _, x in t do
				if life.flags["sy_" .. x[1]] then
					met[who .. " " .. x[1]] = true
				end
			end
		end
		if #sy.epilogue(sim, life) ~= 7 then
			table.insert(odd.noend, "the epilogue has " .. #sy.epilogue(sim, life) .. " lines")
		end
	elseif life.age >= 63 then
		table.insert(odd.noend, string.format("life %d at %d: %s", k, life.age, tostring(life.sy and life.sy.at)))
	end
end
local missing = {}
for id in todo do
	if not met[id] then
		table.insert(missing, id)
	end
end
table.sort(missing)
check(#missing == 0, string.format("all 45 cards, every answer, every end, every person's way (%d lives, %.0f cards each)", lives, cards / lives), first(missing))
check(#odd.noend == 0, "every life that lives long enough gets to an end", first(odd.noend))
check(#odd.late == 0, "no card comes more than six years late", first(odd.late))
check(#odd.crowd == 0, "never three in a year", first(odd.crowd))

print("2. the rules")
check(#odd.early == 0, "nothing of it before fourteen", first(odd.early))
check(#odd.few == 0, "two answers at least, always", first(odd.few))
check(#odd.bare == 0, "no bare word, and it says what you did", first(odd.bare))
check(#odd.long == 0, "short enough to read (the longest: " .. longest .. ")", first(odd.long))
check(#odd.gone == 0, "the six are in the list, and stay in it", first(odd.gone))
do
	local scenes = {}
	for _, id in pack.scenes do
		scenes[id] = true
	end
	local none = {}
	for _, c in sy.DATA do
		if not scenes[c.art] then
			table.insert(none, c.id .. " " .. c.art)
		end
	end
	check(#none == 0, "every card has a place of its own to look at", first(none))
end

print("3. a life cut up")
do
	local plain = function(_l: any, _c: any, open: { number }): number
		return open[1]
	end
	local a, b = {}, {}
	-- (a life that lives to see the end of it)
	local seed, one = 77, nil
	repeat
		seed += 1
		table.clear(a)
		one = live(born(seed), { seen = a, pick = plain })
	until one.sy.fin or seed > 90
	local two = live(born(seed), { seen = b, pick = plain, each = saved })
	check(one.sy.fin ~= nil and one.sy.fin == two.sy.fin and #a == #b, "saved and loaded at every card, it's the same story", tostring(one.sy.fin) .. " " .. tostring(two.sy.fin) .. " " .. #a .. " " .. #b)
	local said = {}
	for _, id in { "t03", "a05", "a20", "l01" } do
		local life = live(born(77), { pick = plain, stop = function(_l: any, c: any): boolean
			return order[c.id] >= order[id]
		end })
		local t = sy.epilogue(sim, life)
		said[#said + 1] = #t == 1 and t[1] or "?"
	end
	check(said[1] ~= said[2] and said[2] ~= said[4] and not table.find(said, "?"), "a life that ends in the middle says how far it got", table.concat(said, " / "))
	local life = live(born(77), { pick = plain, stop = function(_l: any, c: any): boolean
		return c.id == "a01"
	end })
	life.age += 14
	life.year += 14
	life.pending = nil
	local report = sim.newReport()
	sy.year(sim, life, report)
	check(order[life.sy.at] > order.a12 and not life.flags.sy_v_lost, "thrown fourteen years ahead, it remembers, and nobody died of it", life.sy.at)
end

print("4. who gets it")
do
	local seen, n, both, soon = 0, 0, 0, {}
	for p = 1, PROFILES do
		local data = V.newProfile()
		local ago = 9
		for k = 1, 5 do
			local life = V.startLife(ctx, data, p * 1009 + k * 31)
			life = live(life, { maxAge = 26, pick = function(_l: any, _c: any, open: { number }): number
				return open[1]
			end })
			if life.age >= 18 then
				n += 1
			end
			local ms = life.ms
			if sy.has(life) then
				seen += 1
				if ago <= 2 then
					table.insert(soon, p .. "." .. k)
				end
				ago = 0
				if (pack.carnival and pack.carnival.has(life)) or (ms and (ms.cur or ms.knot)) then
					both += 1
				end
			end
			ago += 1
			V.recordDeath(ctx, data, life)
		end
	end
	local share = seen / math.max(1, n)
	check(share > 0.1 and share < 0.32, string.format("%.0f in a hundred lives have it (%d of %d)", share * 100, seen, n))
	check(#soon == 0, "and none of the two after one", first(soon))
	check(both == 0, "never with another long story")
	local up = 0
	for i = 1, 12 do
		local life = born(5000 + i * 7)
		life = live(life, { maxAge = 15, pick = function(_l: any, _c: any, open: { number }): number
			return open[1]
		end })
		up += if sy.has(life) then 1 else 0
	end
	check(up == 12, "whoever has been up there by fourteen has it", up)
end

print("5. what it leaves")
for i, e in sy.ORDER do
	local data: any = nil
	local want = ({ seam = { a29 = 1, l01 = 1 }, weather = { a29 = 1, l01 = 2 }, street = { a29 = 2, l02 = 1 }, walk = { a29 = 2, l02 = 2 }, herd_home = { a02 = 1, a22 = 2, a26 = 1, a28 = 1, a29 = 3, l03 = 1 } })[e]
	-- (a life that lives to see the end of it: the first of up to twelve)
	local life = nil
	for try = 0, 11 do
		data = V.newProfile()
		life = live(born(300 + i + try * 10, data), { maxAge = 62, pick = function(_l: any, c: any, open: { number }): number
			return want[c.id] or open[1]
		end })
		if life.sy.told then
			break
		end
	end
	local st = life.sy
	local paper = st and st.told == true
	V.recordDeath(ctx, data, life)
	local kept = data.skyStory
	local child = V.startLife(ctx, data, 900 + i)
	local heard = child.syNext == e
	local odds = child.syOdds == 0
	local card = false
	local by = tostring(life.first) .. " " .. tostring(life.last)
	live(child, { maxAge = 14, pick = function(_l: any, _c: any, open: { number }): number
		return open[1]
	end, card = function(l: any, v: any)
		if l.pending == "sy_next_" .. e then
			card = string.find(v.pending.text, "{", 1, true) == nil and (string.find(v.pending.text, by, 1, true) ~= nil)
		end
	end })
	check(st and st.fin == e and paper and kept.e == e and heard and odds and card, "'" .. sy.ENDS[e].title .. "': a year later the paper says so, and the next child hears of it", serde.encode("json", { fin = st and st.fin, at = st and st.at, paper = paper, kept = kept, heard = heard, odds = odds, card = card }))
end

print("6. the mod menu")
do
	local Latest = Loader.require(Loader.preload(Loader.node("src/server/AdminTools", "AdminTools", nil)).Latest)
	local L = Latest.new({ S = {}, sim = sim, Content = ctx.pack, clearBusy = function(life: any)
		life.pending, life.battle, life.run = nil, nil, nil
	end })
	local data = V.newProfile()
	local life = V.startLife(ctx, data, 4242)
	local who = { data = { life = life }, target = {} }
	life.age = 12
	local no = L.ops.skyStory(who, { to = "card" })
	life.age = 31
	local why, words = L.ops.skyStory(who, { to = "card" })
	local c = sy.byId[life.sy and life.sy.at or ""]
	check(no ~= nil and why == nil and words ~= nil and c and c.age >= 29 and life.pending == "sy_" .. c.id, "a grown life starts where it would be by now", c and c.id, why)
	local v = sim:cardView(life)
	check(string.find(v.pending.text, "{", 1, true) == nil, "and the card reads well", v.pending.text)
	why = L.ops.skyStory(who, { to = "end" })
	check(why == nil and life.pending == "sy_a29", "or at its last question", life.pending)
end

if fails > 0 then
	print(string.format("sky_story_check: %d failed", fails))
	process.exit(1)
end
print("sky_story_check: all ok")
