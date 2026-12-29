--[[
	NO DULL YEARS: what pressing +1 YEAR gives, measured over seeded lives.
		lune run tests/dull_years_check [lives a kind] [list]
	A year is DULL when nothing in it asks you anything: no card with two answers you can give.
	Also counted: cards that come twice in a life, words to read before each answer, and years
	with so many cards that they become work. Exit code 1 past the limits at the bottom.
]]

local process = require("@lune/process")
local V = require("./variety_lib")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local N = tonumber(process.args[1]) or 4
local LIST = table.find(process.args, "list") ~= nil

local BANDS = { { 1, 5 }, { 6, 11 }, { 12, 17 }, { 18, 29 }, { 30, 44 }, { 45, 59 }, { 60, 75 } }
local weights = pack.hunterWorld.awakening.rankDay.weights
local stock = table.clone(weights)
local LET = { "e", "d", "c", "b", "a", "s" }

local now: any = nil
local choose = sim.choose
sim.choose = function(self: any, life: any, index: any, approach: any)
	if now and life == now.life and life.pending then
		local e = sim.eventsById[life.pending]
		local v = sim:cardView(life)
		local open = 0
		for _, c in (v.pending and v.pending.choices) or {} do
			open += if c.enabled then 1 else 0
		end
		local y = now.years[life.age] or { cards = {} }
		now.years[life.age] = y
		-- (a moment you play asks several things inside one card: that's one card, not the same one again)
		local last = y.cards[#y.cards]
		if last and last.id == life.pending then
			last.open = math.max(last.open, open)
		else
			table.insert(y.cards, { id = life.pending, open = open, chars = utf8.len(tostring(v.pending and v.pending.text or "")) or 0, src = e and e.source })
		end
	end
	return choose(self, life, index, approach)
end

-- (what the year itself dealt: a Gate you went looking for twice is your own doing)
local direct = pack.lifeStory.direct
pack.lifeStory.direct = function(self: any, life: any)
	direct(self, life)
	if now then
		for _, id in life.queue do
			now.dealt[life.age .. id] = true
		end
	end
end

local LIVES = {}
for _, k in { "e", "c", "a", "civ" } do
	for i = 1, N do
		for j = 1, 6 do
			weights[j] = if table.find(LET, k) then (if LET[j] == k then 1 else 0) else stock[j]
		end
		local life = V.startLife(ctx, V.newProfile("Yoon"), 5000 + i * 41 + #LIVES * 17, nil)
		now = { life = life, years = {}, dealt = {}, kind = k, i = i }
		local rec = V.playLife(ctx, life, 700 + i * 11 + #LIVES, { maxAge = 75, people = true })
		now.last = rec.age
		table.insert(LIVES, now)
		now = nil
	end
end
for j = 1, 6 do
	weights[j] = stock[j]
end

local tot = { years = 0, dull = 0, cards = 0, chars = 0, twice = 0, long = 0, crowd = 0, run = 0, dealt = 0 }
local band = {}
for b in BANDS do
	band[b] = { years = 0, dull = 0, cards = 0, chars = 0 }
end
local dullAt: { [number]: number }, twice: { [string]: number }, longest = {}, {}, {}
local lens = {}
for _, L in LIVES do
	local seen, run = {}, 0
	for age = 1, L.last - 1 do
		local y = L.years[age]
		local asks, n = 0, 0
		for _, c in (y and y.cards) or {} do
			n += 1
			tot.cards += 1
			tot.chars += c.chars
			tot.dealt += if L.dealt[age .. c.id] then 1 else 0
			table.insert(lens, c.chars)
			if c.chars > 330 then
				tot.long += 1
				longest[c.id] = c.chars
			end
			if c.open >= 2 then
				asks += 1
			end
			if seen[c.id] and L.dealt[age .. c.id] and not pack.lifeStory.asksGate(c.id) then
				tot.twice += 1
				twice[c.id] = (twice[c.id] or 0) + 1
			end
			seen[c.id] = true
		end
		tot.years += 1
		tot.crowd += if n >= 5 then 1 else 0
		run = if asks == 0 then run + 1 else 0
		tot.run = math.max(tot.run, run)
		if asks == 0 then
			tot.dull += 1
			dullAt[age] = (dullAt[age] or 0) + 1
		end
		for b, r in BANDS do
			if age >= r[1] and age <= r[2] then
				local x = band[b]
				x.years += 1
				x.cards += n
				x.dull += if asks == 0 then 1 else 0
				for _, c in (y and y.cards) or {} do
					x.chars += c.chars
				end
			end
		end
	end
end
table.sort(lens)
print(string.format("%d lives, %d years", #LIVES, tot.years))
for b, r in BANDS do
	local x = band[b]
	if x.years > 0 then
		print(string.format("  %2d to %2d: %4.0f%% dull years, %.1f cards a year, %3.0f characters a card", r[1], r[2], 100 * x.dull / x.years, x.cards / x.years, x.chars / math.max(1, x.cards)))
	end
end
local cards = math.max(1, tot.cards)
print(string.format("  all: %.1f%% dull, longest run of dull years %d, %.1f cards a year, years with 5 cards or more %.1f%%", 100 * tot.dull / tot.years, tot.run, tot.cards / tot.years, 100 * tot.crowd / tot.years))
print(string.format("  dealt by the year itself: %.1f a year; the rest you went looking for. %d characters to read a year", tot.dealt / tot.years, tot.chars // tot.years))
print(string.format("  text: half the cards under %d characters, one in ten over %d, %.1f%% over 330", lens[math.ceil(#lens / 2)] or 0, lens[math.ceil(#lens * 0.9)] or 0, 100 * tot.long / cards))
print(string.format("  the same card dealt twice in a life (not Gates): %.1f%% of all cards", 100 * tot.twice / cards))
local function top(t: any, n: number): string
	local ks = {}
	for k in t do
		table.insert(ks, k)
	end
	table.sort(ks, function(a, b)
		return if t[a] == t[b] then tostring(a) < tostring(b) else t[a] > t[b]
	end)
	local out = {}
	for i = 1, math.min(n, #ks) do
		table.insert(out, tostring(ks[i]) .. "=" .. t[ks[i]])
	end
	return table.concat(out, " ")
end
print("  dullest ages: " .. top(dullAt, 14))
print("  come back: " .. top(twice, 14))
print("  longest: " .. top(longest, 14))
if LIST then
	local L = LIVES[1]
	for age = 1, L.last - 1 do
		local ids = {}
		for _, c in (L.years[age] and L.years[age].cards) or {} do
			table.insert(ids, c.id .. (if c.open < 2 then "(1)" else ""))
		end
		print(string.format("  %d: %s", age, table.concat(ids, ", ")))
	end
end
local ok = tot.dull / tot.years <= 0.08 and tot.run <= 3 and tot.twice / cards <= 0.02 and tot.long / cards <= 0.03
print(if ok then "  ok    no dull years" else "  FAIL  dull years, repeats or long cards past the limit (8% dull, runs of 3, 2% twice, 3% long)")
process.exit(if ok then 0 else 1)
