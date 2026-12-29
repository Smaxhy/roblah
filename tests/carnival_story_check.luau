--[[
	THE NIGHT CARNIVAL (Games/BitLeveling/Carnival*.luau), walked in the real engine: lives are born, age a year
	at a time, get their other cards too, and answer whatever comes.
		lune run tests/carnival_story_check [profiles for the share]
	1. EVERY ANSWER    lives of every kind (no licence, low rank, high rank) until each card, each answer, each thing
	                   a card says back, both ends of both fights, all five ends and what becomes of all six people
	                   have been met; no life that lives long enough is left without an end
	2. THE RULES       nothing of a Hunter before twelve; a fight only for a grown Hunter with a licence, never the
	                   only answer; no bare {word}; short enough to read; the six are in the list, and stay in it
	3. A LIFE CUT UP   saved and loaded at every card; ended at every card; straight to twelve; thrown years ahead;
	                   the Gates taken away and given back; a rank or a licence that changes with the card in hand
	4. WHO GETS IT     about one life in four, none of the three after it, never with a main story; no fuller than other lives
	5. WHAT IT LEAVES  the page, the wall, the door, the paper, what the life is remembered as, and the next child's card
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local cv = pack.carnival
local PROFILES = tonumber(process.args[1]) or 40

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
local function isCv(id: any): boolean
	return type(id) == "string" and cv.META[id] ~= nil
end
local function saved(life: any): any
	return serde.decode("json", serde.encode("json", life))
end
-- (a child may meet a Hunter and hear about a Gate: Sen, C06. Nothing of it is the child's)
local WORDS = { "Hunter", "Gate", "licen", "Rank", "rank ", "guild", "Guild", "Association", "awaken", "mana ", "monster", "dungeon", "Dungeon" }
local HEARD = { c06 = { Hunter = true, Gate = true } }

local weights = pack.hunterWorld.awakening.rankDay.weights
local stock = table.clone(weights)
local RANK = { e = 1, d = 2, c = 3, b = 4, a = 5, s = 6 }

-- ── one life ──
-- a life that has the story, just born (the next one from this seed on)
local function born(seed: number, data: any?): (any, number)
	for i = 0, 200 do
		local life = V.startLife(ctx, data or V.newProfile(), seed + i * 17)
		if cv.has(life) then
			return life, seed + i * 17
		end
	end
	error("no life has the Carnival")
end
-- kind: "civ" or a rank's letter. o = { pick(life, view, open) -> index, card(life, view), stop(life) -> bool,
-- each(life) -> life (after every step), maxAge, won = bool }
local seen = { id = {}, pick = {}, back = {}, fight = {}, fin = {}, flag = {} } :: any
local odd: { [string]: { string } } = { dead = {}, hunter = {}, fight = {}, bare = {}, long = {}, gone = {}, late = {}, text = {} }
local longest = 0
local LIMIT = 460
local function look(life: any, v: any, kind: string)
	local id, m = life.pending, cv.META[life.pending]
	local c = m.c
	seen.id[c.id] = (seen.id[c.id] or 0) + 1
	for i, b in c.back or {} do
		local all = true
		for _, f in (if type(b[1]) == "table" then b[1] else { b[1] }) do
			all = all and life.flags["cv_" .. f] == true
		end
		if all then
			seen.back[c.id .. "#" .. i] = true
		end
	end
	local at = kind .. " " .. id .. " at " .. life.age
	local words = v.pending.title .. " " .. v.pending.text
	longest = math.max(longest, #v.pending.text)
	if #v.pending.text > LIMIT then
		table.insert(odd.long, at .. " " .. #v.pending.text)
	end
	local calm, fight = 0, 0
	for i, ch in v.pending.choices do
		words ..= " " .. ch.label
		if ch.enabled then
			if m.fight and i == m.fight then
				fight += 1
			else
				calm += 1
			end
		end
	end
	if calm < 2 then
		table.insert(odd.fight, at .. ": " .. calm .. " answers without a fight")
	end
	if fight > 0 and not (life.flags.licensed and life.age >= 18) then
		table.insert(odd.fight, at .. ": somebody who's no grown Hunter is asked in")
	end
	if string.find(words, "{", 1, true) or string.find(words, "  ", 1, true) then
		table.insert(odd.bare, at .. ": " .. string.sub(words, 1, 90))
	end
	if life.age < 12 then
		for _, w in WORDS do
			if string.find(words, w, 1, true) and not (HEARD[c.id] and HEARD[c.id][w]) then
				table.insert(odd.hunter, at .. ": " .. w)
			end
		end
		for _, f in { "licensed", "awakened", "aw_done", "rank_day" } do
			if life.flags[f] then
				table.insert(odd.hunter, at .. " with " .. f)
			end
		end
	end
	for _, who in cv.PEOPLE.ORDER do
		local card = cv.PEOPLE.LIFE[who].card
		if seen.order[c.id] > seen.order[card] then
			local rel = cv.rel(life, who)
			local lost = life.flags["cv_" .. who .. "_lost"]
			if not rel or (not rel.alive and not lost) or (rel.alive and lost) then
				table.insert(odd.gone, at .. ": " .. who .. (if rel then " alive=" .. tostring(rel.alive) else " isn't there"))
			end
		end
	end
end
seen.order = {}
for i, c in cv.DATA do
	seen.order[c.id] = i
end
local function fightOut(life: any, won: boolean?)
	if life.run then
		Loader.finishRun(sim, life)
	end
	if life.battle then
		if won == false then
			for _ = 1, 40 do
				if not life.battle then
					break
				end
				sim:battleAct(life, "flee", nil)
			end
		end
		Loader.finishBattle(sim, life)
	end
end
local function play(life: any, kind: string, o: any): any
	life.flags.noDeath = nil
	for j = 1, 6 do
		weights[j] = if kind == "civ" then stock[j] elseif RANK[kind] == j then 1 else 0
	end
	local plain = life.form
	local steps = 0
	while life.alive and life.age < (o.maxAge or 62) and steps < 900 do
		steps += 1
		life.stats.vitality = math.max(life.stats.vitality, 70)
		if o.stop and o.stop(life) then
			break
		end
		if kind == "civ" and life.age >= 12 and life.flags.licensed then
			life.flags.licensed, life.form = nil, plain -- (this one stays a plain citizen)
		end
		if life.pending then
			local id = life.pending
			local v = sim:cardView(life)
			local open = {}
			for _, c in v.pending.choices do
				if c.enabled then
					table.insert(open, c.index)
				end
			end
			local mine = isCv(id)
			if mine then
				look(life, v, kind)
				if o.card then
					o.card(life, v)
				end
			end
			local n = if mine and o.pick then o.pick(life, v, open) else open[(steps * 7 + life.age) % #open + 1]
			local m = cv.META[id]
			local pick = m and m.n[n]
			local won = o.won
			if type(pick) == "table" then
				if won == nil then
					won = not seen.fight[m.c.id .. " won"]
				end
				for _, s in { "strength", "agility", "vitality" } do
					life.stats[s] = if won then 100 else 60
				end
			end
			local rep, why = sim:choose(life, n)
			if not rep then
				table.insert(odd.dead, kind .. " " .. id .. " " .. n .. ": " .. tostring(why))
				break
			end
			for _, e in rep.entries do
				if mine and type(e.text) == "string" then
					if string.find(e.text, "{", 1, true) then
						table.insert(odd.bare, id .. ": " .. string.sub(e.text, 1, 80))
					end
					for _, w in if life.age < 12 then WORDS else {} do
						if string.find(e.text, w, 1, true) then
							table.insert(odd.hunter, id .. " says " .. w .. ": " .. string.sub(e.text, 1, 80))
						end
					end
				end
			end
			fightOut(life, won)
			if type(pick) == "table" then
				local as = life.flags["cv_" .. (function()
					local s = m.c.choices[pick.win].set
					return if type(s) == "table" then s[1] else s
				end)()]
				seen.fight[m.c.id .. (if as then " won" else " lost")] = true
			elseif pick then
				seen.pick[m.c.id .. "#" .. pick] = (seen.pick[m.c.id .. "#" .. pick] or 0) + 1
			end
		else
			local rep, why = sim:ageUp(life)
			if not rep then
				table.insert(odd.dead, kind .. " can't age at " .. life.age .. ": " .. tostring(why))
				break
			end
			if life.battle or life.run then
				fightOut(life)
			end
		end
		if o.each then
			life = o.each(life) or life
		end
	end
	for j = 1, 6 do
		weights[j] = stock[j]
	end
	return life
end
-- the answer that has been given least; or one that does something on the list
local function least(want: { [string]: boolean }?): any
	return function(life: any, _v: any, open: { number }): number
		local m = cv.META[life.pending]
		local best, low = open[1], math.huge
		for _, n in open do
			local pick = m.n[n]
			local count = if type(pick) == "table"
				then (if seen.fight[m.c.id .. " won"] and seen.fight[m.c.id .. " lost"] then 99 else -0.5)
				else (seen.pick[m.c.id .. "#" .. pick] or 0)
			if want and type(pick) == "number" then
				local set = m.c.choices[pick].set
				for _, f in if type(set) == "table" then set else { set } do
					count -= if want[f] then 1000 else 0
				end
			end
			if count < low then
				best, low = n, count
			end
		end
		return best
	end
end

-- ── 1 ──
print("1. every answer")
local lives, ended = {}, 0
do
	local all, backs = 0, 0
	for _, c in cv.DATA do
		all += #c.choices
		backs += #(c.back or {})
	end
	local HID = { blank_stub = true, silence = true, kept_minute = true, quiet_bow = true, third_path = true }
	local GOALS: { any } = {
		{ "civ" }, { "e" }, { "c" }, { "s" }, { "civ", { "third_path", "free_end", "hook" } }, { "b", { "third_path", "desk_end", "no_row" } },
		{ "d", { "seat_path", "rail_end" } }, { "civ", { "seat_path", "watch_end" } }, { "a", { "book_path", "rain_end" } }, { "civ", { "book_path", "desk_end" } },
		{ "d", { "trusted_key", "home_rift" } }, { "c", { "recorded_key", "home_close" } }, { "civ", { "third_path", "free_end", "no_row" } },
	}
	local kinds = { "civ", "e", "c", "b", "d", "s", "a" }
	local function missing(): { string }
		local out = {}
		for _, c in cv.DATA do
			if not seen.id[c.id] then
				table.insert(out, c.id)
			end
			for i in c.choices do
				if not seen.pick[c.id .. "#" .. i] then
					table.insert(out, c.id .. " answer " .. i)
				end
			end
			for i, b in c.back or {} do
				if not seen.back[c.id .. "#" .. i] then
					table.insert(out, c.id .. " never says '" .. string.sub(b[2], 1, 40) .. "'")
				end
			end
			for _, w in if c.fight then { " won", " lost" } else {} do
				if not seen.fight[c.id .. w] then
					table.insert(out, c.id .. " is never" .. w)
				end
			end
		end
		return out
	end
	local seed = 9000
	for i = 1, 45 do
		local g = GOALS[i] or { kinds[i % #kinds + 1] }
		if i > #GOALS and #missing() == 0 then
			break
		end
		local want = nil
		if g[2] then
			want = {}
			for _, f in g[2] do
				want[f] = true
			end
			if want.third_path then
				for f in HID do
					want[f] = true
				end
			end
		end
		local life
		life, seed = born(seed)
		seed += 17
		life = play(life, g[1], { pick = least(want) })
		table.insert(lives, life)
		if life.cv.fin then
			ended += 1
			seen.fin[life.cv.fin] = (seen.fin[life.cv.fin] or 0) + 1
			for f in life.flags do
				seen.flag[f] = true
			end
		elseif life.alive then
			table.insert(odd.dead, string.format("%s, seed %d: still at %s (due %s) at %d", g[1], seed - 17, tostring(life.cv.at), tostring(life.cv.due), life.age))
		end
	end
	local left = missing()
	local cards = 0
	for _ in seen.id do
		cards += 1
	end
	check(#left == 0, string.format("%d lives: %d cards, %d answers, %d things said back, both fights won and lost", #lives, cards, all, backs), first(left))
	local fins = {}
	for _, id in cv.ORDER do
		table.insert(fins, id .. " " .. (seen.fin[id] or 0))
		if not seen.fin[id] then
			table.insert(odd.gone, "nobody ever gets to " .. id)
		end
	end
	local fate, n = {}, 0
	for who, list in cv.PEOPLE.TOLD do
		for _, t in list do
			n += 1
			if not seen.flag["cv_" .. t[1]] then
				table.insert(fate, who .. ": " .. t[1])
			end
		end
	end
	check(#fate == 0, n .. " ways it goes for the six, all of them met", first(fate))
	check(#cv.DATA == 60 and #fins == 5 and ended == #lives - (function()
		local d = 0
		for _, l in lives do
			d += if l.alive or l.cv.fin then 0 else 1
		end
		return d
	end)(), "five ends: " .. table.concat(fins, ", ") .. "; every life that lived long enough has one", first(odd.dead))
	check(#odd.dead == 0, "and no answer is refused", first(odd.dead))
end

-- ── 2 ──
print("2. the rules")
check(#odd.hunter == 0, "nothing of a Hunter before twelve", first(odd.hunter))
check(#odd.fight == 0, "a fight is only for a grown Hunter with a license, and there are always two answers without one", first(odd.fight))
check(#odd.bare == 0, "no bare word", first(odd.bare))
check(#odd.long == 0, "short enough to read (the longest is " .. longest .. ")", first(odd.long))
check(#odd.gone == 0, "the six are in the list from the day you meet them, and nothing else takes them", first(odd.gone))

-- ── 3 ──
print("3. a life cut up")
-- (the same answers every time, whatever has been met before)
local function steady(life: any, _v: any, open: { number }): number
	local id = life.pending
	return open[(life.age + #id + string.byte(id, #id)) % #open + 1]
end
local function said(life: any): { string }
	return pack.story.epilogue(sim, life)
end
local function has(list: { string }, words: string): boolean
	for _, l in list do
		if string.find(l, words, 1, true) then
			return true
		end
	end
	return false
end
do
	-- saved and loaded after every single step
	local bad = {}
	for i, kind in { "civ", "c" } do
		local life = born(41000 + i * 900)
		life = play(life, kind, { pick = steady, each = saved, maxAge = 60 })
		if life.alive and not life.cv.fin then
			table.insert(bad, kind .. " stands at " .. tostring(life.cv.at))
		end
		if not life.alive and not life.cv.fin and life.age > 58 then
			table.insert(bad, kind .. " never ended")
		end
	end
	check(#bad == 0, "saved and loaded after every step, it goes on to its end", first(bad))

	-- ended at every card
	bad = {}
	local cuts, data = 0, V.newProfile()
	local life = born(43000)
	play(life, "b", { pick = steady, maxAge = 60, card = function(now: any)
		cuts += 1
		local gone = saved(now)
		local at = tostring(now.pending)
		sim:kill(gone, nil, "Stopped here")
		if gone.alive then
			table.insert(bad, at .. " can't be left")
			return
		end
		local told = said(gone)
		local any = false
		for _, l in told do
			any = any or string.find(l, "Night Carnival", 1, true) ~= nil or string.find(l, "a fair in the empty lot", 1, true) ~= nil
			if string.find(l, "{", 1, true) then
				table.insert(bad, at .. ": " .. l)
			end
		end
		if gone.cv.last and not any then
			table.insert(bad, at .. ": nobody says how far it got")
		end
		data.life = gone
		V.recordDeath(ctx, data, gone)
		if data.carnival and data.carnival.e then
			table.insert(bad, at .. ": it left something, and it hadn't ended")
		end
		if cuts % 9 == 0 then
			local child = V.startLife(ctx, data, 100 + cuts)
			if cv.has(child) or child.cvNext then
				table.insert(bad, at .. ": the next life has it too")
			end
			data = V.newProfile()
		end
	end })
	check(#bad == 0 and cuts > 20, cuts .. " times it ended in the middle of the story: told, and put away", first(bad))

	-- straight to twelve, as the server does it, from three ages
	bad = {}
	for i, from in { 0, 5, 9 } do
		local child = born(45000 + i * 700)
		child = play(child, "d", { pick = steady, maxAge = from })
		for _ = 1, 30 do
			if not child.pending then
				break
			end
			sim:choose(child, 1)
			fightOut(child)
		end
		local was = child.cv.at
		child.year += 11 - child.age
		child.age = 11
		if not sim:ageUp(child, true) then
			table.insert(bad, "from " .. from .. ": refused")
		end
		child = play(child, "d", { pick = steady, maxAge = 14 })
		local at = cv.byId[child.cv.at]
		if child.alive and (at.age < 13 or seen.order[at.id] <= seen.order[was]) then
			table.insert(bad, "from " .. from .. ": at " .. at.id .. " at fourteen")
		end
		for _, who in cv.PEOPLE.ORDER do
			if child.alive and not cv.rel(child, who) then
				table.insert(bad, "from " .. from .. ": never met " .. who)
			end
		end
		child = play(child, "d", { pick = steady, maxAge = 62 })
		if child.alive and not child.cv.fin then
			table.insert(bad, "from " .. from .. ": no end, at " .. tostring(child.cv.at))
		end
	end
	check(#bad == 0, "straight to twelve: the years between are remembered, and it goes on", first(bad))

	-- thrown seven years ahead, twice
	bad = {}
	do
		local far = born(47000)
		for _, age in { 15, 24, 36 } do
			far = play(far, "civ", { pick = steady, maxAge = age, stop = function(l: any)
				return l.age >= age and l.pending == nil
			end })
			if far.alive then
				far.pending, far.queue = nil, {}
				far.age += 7
				far.year += 7
			end
		end
		far = play(far, "civ", { pick = steady, maxAge = 64 })
		if far.alive and not far.cv.fin then
			table.insert(bad, "still at " .. tostring(far.cv.at))
		end
	end
	check(#bad == 0, "thrown years ahead, it catches up and ends", first(bad))

	-- the Gates taken out of the world, and put back
	bad = {}
	do
		local still = born(48000)
		still = play(still, "c", { pick = steady, maxAge = 30 })
		if still.alive then
			local at, met = nil, 0
			still.flags.world_rewritten = true
			still = play(still, "c", { pick = steady, maxAge = 31 })
			at = still.cv.at
			still = play(still, "c", { pick = steady, maxAge = 37, card = function()
				met += 1
			end })
			if met > 1 or still.cv.at ~= at and met == 0 then
				table.insert(bad, met .. " cards in a world with no Gates")
			end
			still.flags.world_rewritten = nil
			still = play(still, "c", { pick = steady, maxAge = 64 })
			if still.alive and not still.cv.fin then
				table.insert(bad, "still at " .. tostring(still.cv.at))
			end
		end
	end
	check(#bad == 0, "it waits while there are no Gates in the world", first(bad))

	-- a rank, or a licence, that changes while the card is in hand
	bad = {}
	local tried = 0
	do
		for try = 1, 3 do
			local grown = born(49000 + try * 500)
			play(grown, "c", { pick = steady, maxAge = 47, card = function(now: any)
				local id = now.pending
				if not string.find(id, "^cv_a%d+_[edcbast]$") then
					return
				end
				for _, to in { "none", "hunter_s", "hunter_e" } do
					tried += 1
					local copy = saved(now)
					copy.flags.licensed = if to == "none" then nil else true
					copy.form = if to == "none" then nil else to
					local v = sim:cardView(copy)
					local open = {}
					for i, c in v.pending.choices do
						if c.enabled and i ~= cv.META[id].fight then
							table.insert(open, c.index)
						end
					end
					if #open == 0 or not sim:choose(copy, open[1]) or copy.cv.at == cv.META[id].c.id then
						table.insert(bad, id .. " as " .. to)
					end
				end
			end })
			if tried >= 9 then
				break
			end
		end
	end
	check(#bad == 0 and tried >= 9, tried .. " cards answered by somebody whose rank had changed meanwhile", first(bad))
end

-- ── 4 ──
print("4. who gets it")
do
	local all, with, twice, old, never = 0, 0, 0, 0, 0
	for p = 1, PROFILES do
		local data, last, any = V.newProfile(), 9, false
		for n = 1, 6 do
			local life = V.startLife(ctx, data, 70000 + p * 311 + n * 7919)
			local got = cv.has(life)
			life = play(life, "civ", { pick = steady, maxAge = 7 })
			got = got or cv.has(life)
			all += 1
			with += if got then 1 else 0
			twice += if got and last <= 3 then 1 else 0
			last = if got then 1 else last + 1
			any = any or got
			if life.alive then
				sim:kill(life, nil, "Stopped here")
			end
			V.recordDeath(ctx, data, life)
		end
		never += if any then 0 else 1
	end
	local share = with / all
	check(share >= 0.18 and share <= 0.33, string.format("%d of %d lives have it: %.0f in a hundred", with, all, share * 100))
	check(twice == 0, "never one of the three lives after one that had it", twice)
	check(never <= PROFILES * 0.2, string.format("%d of %d players never saw it in six lives", never, PROFILES))
	local both = {}
	for _, life in lives do
		local ms = life.ms
		if ms and (ms.cur or ms.knot or #(ms.done or {}) > 0) then
			table.insert(both, life.id .. " has a main story too")
		end
		old += 1
	end
	check(#both == 0, "and never with a main story (" .. old .. " lives)", first(both))

	-- how full its years are, against the same kind of life without it
	local function full(kind: string, seed: number, want: boolean): (number, number, number, number)
		local life
		for i = 0, 200 do
			life = V.startLife(ctx, V.newProfile(), seed + i * 17)
			if cv.has(life) == want then
				break
			end
		end
		local n, mine, per, most = 0, 0, {}, 0
		local lastId, lastAge = nil, -1
		play(life, kind, { pick = steady, maxAge = 57, each = function(l: any)
			if l.pending and (l.pending ~= lastId or l.age ~= lastAge) and l.age >= 6 then
				lastId, lastAge = l.pending, l.age
				n += 1
				per[l.age] = (per[l.age] or 0) + 1
				most = math.max(most, per[l.age])
				mine += if isCv(l.pending) then 1 else 0
			end
			return nil
		end })
		return n, math.max(1, life.age - 5), mine, most
	end
	local sum = { [true] = { 0, 0, 0, 0 }, [false] = { 0, 0, 0, 0 } }
	for i = 1, 7 do
		for _, want in { true, false } do
			local n, years, mine, most = full(({ "civ", "c", "civ", "d", "e", "civ", "b" })[i], 81000 + i * 1300, want)
			local t = sum[want]
			t[1] += n
			t[2] += years
			t[3] += mine
			t[4] = math.max(t[4], most)
		end
	end
	local a, b = sum[true][1] / sum[true][2], sum[false][1] / sum[false][2]
	check(a <= b * 1.12, string.format("%.2f cards a year with it (%.2f of them its own), %.2f without; at most %d in one year, and %d", a, sum[true][3] / sum[true][2], b, sum[true][4], sum[false][4]))
end

-- ── 5 ──
print("5. what it leaves")
do
	local bad, seenBy, nexts = {}, {}, 0
	for _, life in lives do
		local fin = life.cv.fin
		if not fin or life.age <= life.cv.finAt then
			continue
		end
		local e = cv.ENDS[fin]
		local at = fin .. "/" .. tostring(life.cv.by)
		seenBy[at] = true
		if not life.cv.told then
			table.insert(bad, at .. ": nothing said a year on")
		end
		if e.place and not (function()
			for _, m in life.marks or {} do
				if m.at == e.place.at and m.text == e.place.text then
					return true
				end
			end
			return false
		end)() then
			table.insert(bad, at .. ": nothing on the wall")
		end
		local door = false
		for _, d in (life.wy and life.wy.doors) or {} do
			-- (a newer door to the very same place takes the older one's: Ways.open. A person's never does)
			local newer = d.k == e.door.k and d.k ~= "person" and d.id == e.door.id and d.role == e.door.role and d.age >= life.cv.finAt
			door = door or d.name == e.door.name or newer
		end
		if not door then
			table.insert(bad, at .. ": no door")
		end
		local told = said(life)
		if not has(told, e.told) then
			table.insert(bad, at .. ": the end doesn't tell it")
		end
		local n = 0
		for who in cv.PEOPLE.TOLD do
			for _, t in cv.PEOPLE.TOLD[who] do
				n += if has(told, t[2]) then 1 else 0
			end
		end
		if n ~= 6 then
			table.insert(bad, at .. ": tells of " .. n .. " of the six")
		end
	end
	local both = 0
	for _ in seenBy do
		both += 1
	end
	check(#bad == 0, "the wall, the door, the year after, and all six of them, told at the end", first(bad))
	check(both == 10, both .. " of ten ways to end it")

	-- the headline, the fate, and the next child
	bad = {}
	local fates = 0
	for _, fin in cv.ORDER do
		local e = cv.ENDS[fin]
		local last = nil
		for _, c in cv.DATA do
			last = if c.ending == fin then c else last
		end
		local data = V.newProfile("Yoon")
		local life = born(52000 + #fin * 131, data)
		life = play(life, "civ", { pick = steady, maxAge = last.age, stop = function(l: any)
			return l.age >= 30 and l.pending == nil
		end })
		if not life.alive then
			life = born(56000 + #fin * 77, data)
			life = play(life, "civ", { pick = steady, maxAge = 25 })
		end
		life.pending, life.queue = nil, {}
		life.year += last.age - life.age
		life.age = last.age
		for _, f in last.needs or {} do
			life.flags["cv_" .. f] = true
		end
		life.cv.at, life.cv.due, life.cv.last, life.cv.y = last.id, last.age, last.age - 1, last.age - 1
		local mine = nil
		life = play(life, "civ", { pick = steady, maxAge = last.age + 4, stop = function(l: any)
			if l.cv.told and mine == nil then
				mine = true
				for _, h in (l.gw and l.gw.news) or {} do
					mine = if h.text == e.after[l.cv.by][2] then "read" else mine
				end
			end
			return false
		end })
		if life.cv.fin ~= fin then
			table.insert(bad, fin .. " ended as " .. tostring(life.cv.fin))
			continue
		end
		if mine ~= "read" then
			table.insert(bad, fin .. ": not in the papers")
		end
		if life.alive then
			sim:kill(life, nil, "Old age")
		end
		local f = ctx.HW.fateOf(sim, life)
		fates += if f and f.id == e.fate[1] then 1 else 0
		data.life = life
		V.recordDeath(ctx, data, life)
		if (data.fates[e.fate[1]] or 0) == 0 then
			table.insert(bad, fin .. ": its fate isn't found")
		end
		local child, report = V.startLife(ctx, data, 600 + #fin)
		if child.cvNext ~= fin or child.cvBy ~= life.first .. " " .. life.last or cv.has(child) then
			table.insert(bad, fin .. ": the next life hears nothing")
		end
		local _ = report
		local met = false
		child = play(child, "civ", { maxAge = 15, stop = function(l: any)
			if l.pending == "cv_next_" .. fin and not met then
				met = true
				nexts += 1
				local v = sim:cardView(l)
				if string.find(v.pending.text, "{", 1, true) or (string.find(e.next, "{", 1, true) ~= nil) then
					table.insert(bad, fin .. ": " .. v.pending.text)
				end
			end
			return false
		end })
		if child.alive and not met then
			table.insert(bad, fin .. ": and never meets it")
		end
	end
	check(#bad == 0, "in the papers, found as a fate (" .. fates .. " of 5 are what the life is remembered as), and " .. nexts .. " children who meet what was left", first(bad))
end

print(string.format("carnival_story_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
