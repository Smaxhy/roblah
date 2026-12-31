--[[
	THE MAIN STORIES (Games/BitLeveling/MainStories.luau, MainData_*.luau, MainGates.luau).
		lune run tests/main_story_check [lives of each kind]
	1. THE WORDS: seven beats, one turn, one last; three ends or more, each told at the end of the
	   life; what a later answer needs can be earned; every Gate, boss, place and job is real; it reads
	   short; a way without a fight in every Gate
	2. FROM THE CITY AND FROM THE YEAR BUTTON: the same cards, the same answers, the same end
	3. WHOLE LIVES: everybody gets their stories (or the Night Carnival, to its end), a civilian never has to fight, a beat a year at most,
	   a knot and two or three others in a long life, never one of the last three lives' again
	5. WHAT YOU DID, AND WHO YOU ARE: an answer comes back later in words, with your age, and in the
	   Gate; a rank hears another story; a class has a way of its own; three answers at most
	4. TWO ENDS: opposite answers end the same story differently, and leave different doors
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local V = require("./variety_lib")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local ms = pack.mainStories
local HW = require("./loader").require(ctx.root.Engine.HunterWorld)
local N = tonumber(process.args[1]) or 3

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
	return table.concat(list, "; ", 1, math.min(6, #list))
end
local function starts(s: any, p: string): boolean
	return type(s) == "string" and string.sub(s, 1, #p) == p
end

-- ── 1 ──
print("1. the words")
do
	local bad, long, beats, words = {}, {}, 0, 0
	local FIGHT = { go = true }
	for _, s in ms.DATA do
		local at = s.id
		local earned, turns, last, ends = {}, 0, 0, {}
		if #s.beats ~= 7 or not s.goal or not s.against or not s.cut or not ms.PLACE[s.place] then
			table.insert(bad, at .. ": seven beats, a goal, somebody against you, a film and a place")
		end
		for n, b in s.beats do
			beats += 1
			local id = "ms_" .. s.id .. "_" .. b.id
			turns += if b.turn then 1 else 0
			last += if b.last then 1 else 0
			if b.at and (not ms.PLACE[b.at] or not b.open or not b.who) then
				table.insert(bad, id .. ": a place needs somebody in it with something to say")
			end
			if s.knot and (b.age == nil or (n > 1 and b.age <= s.beats[n - 1].age)) then
				table.insert(bad, id .. ": a knot says how old you are")
			end
			if b.gate and (not pack.storyDungeons[b.gate] or b.civ == nil or b.win == nil or b.lose == nil) then
				table.insert(bad, id .. ": a Gate needs an inside, two ends and a way without a fight")
			end
			local got = {}
			local list = table.clone(b.choices or {})
			for _, c in { b.lo and b.lo.choice, b.hi and b.hi.choice } do
				table.insert(list, c)
			end
			for _, c in b.class or {} do
				table.insert(list, c)
			end
			for _, x in b.because or {} do
				if not earned[x[1]] then
					table.insert(bad, id .. " remembers " .. x[1] .. ", and nothing before it does that")
				end
				if not (string.find(x[2], "{at}", 1, true) or string.find(x[2], "{years}", 1, true)) or #x[2] > 110 then
					table.insert(bad, id .. ": '" .. x[2] .. "' says when, in one short line")
				end
			end
			if n > 1 and b.last and not b.because then
				table.insert(bad, id .. ": the end remembers nothing")
			end
			for _, v in { b.lo, b.hi } do
				if #v.text > 420 then
					table.insert(long, id .. " lo/hi " .. #v.text)
				end
			end
			for _, c in b.more or {} do
				table.insert(list, c)
			end
			if b.gate then
				table.insert(list, b.civ)
				table.insert(list, { "", b.win[1], b.win[2] })
				table.insert(list, { "", b.lose[1], b.lose[2] })
			end
			for _, c in list do
				local r = c[3] or {}
				local needs = if type(c[5]) == "table" then c[5] elseif c[5] then { c[5] } else {}
				for _, f in needs do
					if not earned[f] then
						table.insert(bad, id .. ": nothing before it earns " .. f)
					end
				end
				if r.f then
					got[r.f] = true
				end
				if r.ending then
					ends[r.ending] = (r.ending ~= nil)
					if not (s.told and s.told[r.ending]) then
						table.insert(bad, id .. ": nobody tells the end " .. r.ending)
					end
				elseif b.last then
					table.insert(bad, id .. ": an answer that doesn't end it")
				end
				local d = r.door
				if d and ((d.k == "job" and not pack.careers[d.id or ""]) or type(d.line) ~= "string" or type(d.name) ~= "string") then
					table.insert(bad, id .. ": door " .. tostring(d.name))
				end
				if #(c[1] or "") > 60 or #(c[2] or "") > 330 then
					table.insert(long, id .. " '" .. tostring(c[1]) .. "' " .. #(c[2] or ""))
				end
				words += #string.split(c[2] or "", " ")
			end
			for f in got do
				earned[f] = true
			end
			if #b.text > 420 or (b.ghost and #b.ghost > 420) then
				table.insert(long, id .. " " .. #b.text)
			end
			words += #string.split(b.text, " ")
		end
		local n = 0
		for _ in ends do
			n += 1
		end
		if turns ~= 1 or last ~= 1 or not s.beats[7].last or n < 3 then
			table.insert(bad, string.format("%s: %d turns, %d last, %d ends", at, turns, last, n))
		end
	end
	check(#bad == 0, #ms.DATA .. " stories, " .. beats .. " beats, " .. words .. " words, and every piece is there", first(bad))
	check(#long == 0, "short enough to read", first(long))
	local one = {}
	for id, m in ms.META do
		local e = sim.eventsById[id]
		if not e or #e.choices < 2 then
			table.insert(one, id)
		end
		local calm = false
		for _, c in (e and e.choices) or {} do
			calm = calm or (not FIGHT[c.go and "go" or ""] and (c.requires == nil or (c.requires.notFlags and not c.requires.flags)))
		end
		if not calm then
			table.insert(one, id .. " only a fight")
		end
	end
	check(#one == 0, "every card has two answers, and one that isn't a fight", first(one))
	local gates, foes = {}, {}
	for id, d in pack.storyDungeons do
		if starts(id, "ms_") then
			gates[id] = true
			for _, k in { "enter", "boss", "won", "lost", "fled" } do
				if not d.beats[k] or #d.beats[k] == 0 then
					table.insert(foes, id .. " says nothing at " .. k)
				end
			end
		end
	end
	for _, s in ms.DATA do
		for _, b in s.beats do
			if b.gate then
				gates[b.gate] = nil
			end
		end
	end
	check(next(gates) == nil and #foes == 0, "every Gate is somebody's, and has something to say", tostring((next(gates))) .. " " .. first(foes))
end

-- a life in the middle of one story, everything else out of the way
local function reader(seed: number, id: string, form: string?): any
	local life = sim:newLife({ seed = seed, birthEra = "under" })
	life.queue, life.pending, life.scheduled = {}, nil, {}
	HW.state(life)
	local s = ms.byId[id]
	life.age = s.from
	life.money = 200
	if life.age >= 16 and form then
		life.form = form
		life.flags.licensed = true
	end
	-- (a life has one long story: this one's is the story read here, not the Carnival or the Shattered Sky)
	life.cvOdds, life.syOdds = 0, 0
	pack.lifeStory.year(sim, life, nil)
	life.scheduled = {}
	life.ms = life.ms or { done = {}, n = 0 }
	for _, rel in life.relations do
		if rel.alive and (rel.kind == "mother" or rel.kind == "father" or rel.kind == "guardian" or rel.kind == "aunt" or rel.kind == "grandmother") then
			life.ms.elder = life.ms.elder or rel.id
		end
	end
	life.ms.cur, life.ms.knot = nil, nil
	life.ms[if s.knot then "knot" else "cur"] = { id = id, i = 1, due = life.age, age = life.age }
	life.ms.knotDone, life.ms.rest = 1, 99
	return life
end
-- walks one story through; how: "city" (answers where they stand) or "card"; pick(card, open) -> n
local function walk(life: any, id: string, how: string, pick: any): ({ string }, any)
	local s = ms.byId[id]
	local out, before = {}, 0
	for _ = 1, 60 do
		if #life.ms.done > 0 then
			break
		end
		life.queue, life.pending = {}, nil
		ms.year(sim, life)
		local cur = life.ms.cur or life.ms.knot
		local b = cur and s.beats[cur.i]
		local want = ms.want(sim, life)
		local card = nil
		if how == "city" and want then
			local open = {}
			for _, c in want.choices do
				table.insert(open, c.i)
			end
			local n = pick(string.sub(want.key, 6), open, want)
			card = string.sub(want.key, 6)
			local text, go = ms.answer(sim, life, card, n, { entries = {} })
			if go then
				life.pending = go.go
				sim:choose(life, go.index)
				if life.battle then
					ctx.Loader.finishBattle(sim, life)
				end
				if life.run then
					ctx.Loader.finishRun(sim, life)
				end
			elseif text == nil then
				table.insert(out, "nothing said at " .. card)
			end
			table.insert(out, card .. "#" .. n)
		else
			for i = #life.scheduled, 1, -1 do
				local x = life.scheduled[i]
				if starts(x.event, "ms_") and x.age <= life.age then
					card = x.event
					table.remove(life.scheduled, i)
				end
			end
			if card then
				life.pending = card
				local open = {}
				local v = sim:view(life)
				for _, c in v.pending.choices do
					if c.enabled then
						table.insert(open, c.index)
					end
				end
				local n = pick(card, open, v.pending)
				local r = sim:choose(life, n)
				if life.battle then
					ctx.Loader.finishBattle(sim, life)
				end
				if life.run then
					ctx.Loader.finishRun(sim, life)
				end
				table.insert(out, card .. "#" .. n)
				if not r then
					table.insert(out, "refused " .. card)
				end
			end
		end
		if card and b then
			before += 1
		end
		life.stats[pack.stats.vital or "vitality"] = 90
		life.age += 1
		life.alive = true
	end
	return out, life.ms.done[1]
end
ctx.Loader = require("./loader")

-- ── 2 ──
print("2. in the city, and with the year button")
do
	local wrong, slow, plain = {}, {}, {}
	for _, s in ms.DATA do
		for _, form in { "hunter_c", false } :: { any } do
			local function second(_card: string, open: { number }): number
				return open[math.min(2, #open)]
			end
			local a, ea = walk(reader(41, s.id, form or nil), s.id, "city", second)
			local lifeB = reader(41, s.id, form or nil)
			local b, eb = walk(lifeB, s.id, "card", second)
			if table.concat(a, " ") ~= table.concat(b, " ") or not ea or not eb or ea.e ~= eb.e then
				table.insert(wrong, s.id .. (if form then " hunter: " else " civilian: ") .. table.concat(a, " ") .. " / " .. table.concat(b, " "))
			end
			if #b ~= 7 then
				table.insert(slow, s.id .. " " .. #b)
			end
			if not form then
				for _, x in b do
					if string.find(x, "_[edcbas]#") then
						table.insert(plain, x)
					end
				end
			end
			if not pcall(serde.encode, "json", lifeB.ms) then
				table.insert(wrong, s.id .. " doesn't save")
			end
		end
	end
	check(#wrong == 0, "the same story either way, to the same end", first(wrong))
	check(#slow == 0, "seven beats each", first(slow))
	check(#plain == 0, "a civilian gets a civilian's cards", first(plain))
end

-- ── 4 ──
print("4. two ends")
do
	local same, doors = {}, 0
	local reached: { [string]: { [string]: boolean } } = {}
	for _, s in ms.DATA do
		reached[s.id] = {}
		for try = 1, 9 do
			local life = reader(60 + try, s.id, if try % 2 == 0 then "hunter_b" else nil)
			local _, e = walk(life, s.id, "card", function(card: string, open: { number })
				local last = string.find(card, "_7")
				return open[if try == 1 then 1 elseif try == 2 then #open elseif last then ((try // 2) % #open) + 1 else ((try + #card) % #open) + 1]
			end)
			if e and e.e then
				reached[s.id][e.e] = true
				doors += if life.wy and #life.wy.doors > 0 then 1 else 0
				if #ms.epilogue(sim, life) == 0 then
					table.insert(same, s.id .. " " .. e.e .. " isn't told")
				end
			end
		end
		local n = 0
		for _ in reached[s.id] do
			n += 1
		end
		if n < 3 then
			table.insert(same, s.id .. " only " .. n .. " ends")
		end
	end
	check(#same == 0 and doors > #ms.DATA, doors .. " doors left behind by the ends, and three ends or more to each", first(same))
end

-- ── 3 ──
print("3. whole lives")
do
	local weights = pack.hunterWorld.awakening.rankDay.weights
	local stock = table.clone(weights)
	local LET = { "e", "d", "c", "b", "a", "s" }
	local lives, none, crowd, again, fights, big = 0, {}, {}, {}, {}, {}
	local met: { [string]: number } = {}
	for _, kind in { "civ", "d", "a" } do
		local data = V.newProfile("Yoon")
		local past = {}
		for i = 1, N do
			for j = 1, 6 do
				weights[j] = if kind == "civ" then stock[j] else (if LET[j] == kind then 1 else 0)
			end
			local life = V.startLife(ctx, data, 300 + i * 53 + #kind, {})
			local rec = V.playLife(ctx, life, 7 + i, { maxAge = 84 })
			V.recordDeath(ctx, data, life)
			lives += 1
			local per, seen = {}, {}
			for _, c in rec.cards do
				local id = if type(c) == "table" then c.id else c
				local m = ms.META[id]
				if m then
					local age = if type(c) == "table" then c.age else 0
					per[age] = (per[age] or 0) + 1
					seen[m.story] = (seen[m.story] or 0) + 1
					if kind == "civ" and string.find(id, "_[edcbas]$") and not life.flags.licensed then
						table.insert(fights, id)
					end
				end
			end
			for age, n in per do
				if n > 2 and age > 0 then
					table.insert(crowd, kind .. " " .. n .. " at " .. age)
				end
			end
			local done = (life.ms and life.ms.done) or {}
			for _, d in done do
				met[d.id] = (met[d.id] or 0) + 1
				local b = ms.byId[d.id]
				if not b.knot then
					for k = math.max(1, #past - 2), #past do
						if past[k] and past[k][d.id] then
							table.insert(again, d.id)
						end
					end
				end
			end
			local got = {}
			for _, d in done do
				got[d.id] = true
			end
			table.insert(past, got)
			-- (one life in four has the Night Carnival for its long story instead: that one has to be told to its end)
			local carnival = pack.carnival and pack.carnival.has(life)
			-- (and some have the Shattered Sky's: the same rule)
			local sky = pack.skyStory and pack.skyStory.has(life)
			if sky and (#done > 0 or (life.age >= 64 and not life.sy.fin)) then
				table.insert(none, string.format("%s %d: the Sky's story at %s, and %d others, by %d", kind, i, tostring(life.sy.at), #done, life.age))
			end
			if carnival and (#done > 0 or (life.age >= 62 and not life.cv.fin)) then
				table.insert(none, string.format("%s %d: the Carnival at %s, and %d others, by %d", kind, i, tostring(life.cv.at), #done, life.age))
			elseif life.age >= 62 and #done < 2 and not carnival and not sky then
				table.insert(none, string.format("%s %d: %d by %d (%s)", kind, i, #done, life.age, serde.encode("json", life.ms)))
			end
			print(string.format("        %s %d: to %d, %d told: %s", kind, i, life.age, #done, table.concat((function()
				local t = {}
				for _, d in done do
					table.insert(t, d.id .. "=" .. tostring(d.e) .. "@" .. d.age)
				end
				return t
			end)(), " ")))
			table.insert(big, #done)
		end
	end
	for j = 1, 6 do
		weights[j] = stock[j]
	end
	check(#none == 0, lives .. " lives had their stories", first(none))
	check(#crowd == 0, "never crowded into one year", first(crowd))
	check(#fights == 0, "nobody without a license is sent in to fight", first(fights))
	check(#ms.DATA < 12 or #again == 0, "none of the last three lives' stories comes again", first(again))
end

-- ── 5 ──
print("5. what you did, and who you are")
do
	local Classes = ms.CLASSES
	-- the cards as this life sees them: { beat -> { text, labels } }; how a beat is answered: by[beat] = label
	local function told(seed: number, id: string, form: string?, class: string?, by: any): (any, any)
		local life = reader(seed, id, form)
		for _, c in Classes do
			life.flags["class_" .. c] = nil
		end
		if class then
			life.flags["class_" .. class] = true
		end
		local seen = {}
		walk(life, id, "card", function(card: string, open: { number }, pending: any)
			local beat = string.match(card, "^ms_%a+_(%d)")
			local labels, n = {}, nil
			for _, c in pending.choices do
				table.insert(labels, c.label)
				if by[beat] and string.find(c.label, by[beat], 1, true) and c.enabled then
					n = c.index
				end
			end
			seen[beat] = { text = pending.text, labels = labels, card = card, all = pending.choices }
			seen[beat].help = ms.enter(sim, life, tostring((ms.META[card] or {}).gate))
			seen[beat].edge = pack.lifeLoops.edge(life)
			ms.leave(life)
			return n or open[#open]
		end)
		return seen, life
	end
	local wide, lost, said, ends = {}, {}, 0, 0
	for _, s in ms.DATA do
		for _, class in Classes do
			for _, form in { "hunter_e", "hunter_c", "hunter_s" } do
				local ways = 0
				for try, by in { {}, { ["1"] = "", ["2"] = "", ["4"] = "", ["5"] = "" } } :: { any } do
					local seen = told(70 + try, s.id, form, class, by)
					for beat, x in seen do
						if string.find(x.text .. table.concat(x.labels), "{", 1, true) then
							table.insert(wide, x.card .. " shows a bare word: " .. string.sub(x.text, 1, 60))
						end
						if #x.labels > 3 or #x.labels < 2 then
							table.insert(wide, x.card .. " " .. table.concat(x.labels, " / "))
						end
						for _, c in x.all do
							if not c.enabled then
								table.insert(wide, x.card .. " shows a locked " .. c.label)
							end
						end
						local b = s.beats[tonumber(beat) :: number]
						if b.class then
							ways += if table.find(x.labels, b.class[class][1]) then 1 else 0
							for other, c in b.class do
								if other ~= class and table.find(x.labels, c[1]) then
									table.insert(lost, x.card .. ": a " .. class .. " sees " .. c[1])
								end
							end
						end
						if b.last then
							ends += 1
							said += if string.find(x.text, "%f[%a]at %a+") and string.sub(x.text, 1, 3) == "You" or string.find(string.sub(x.text, 1, 90), " at %a+") then 1 else 0
						end
					end
				end
				if not s.knot and ways == 0 then
					table.insert(lost, s.id .. ": nothing only a " .. class .. " could do")
				end
			end
		end
	end
	check(#wide == 0, "two or three answers, no bare words, and nobody is shown one they can't have", first(wide))
	check(#lost == 0, "every class has a way of its own in every story, and only that class", first(lost))
	check(said >= ends * 0.6, string.format("the last card says what you did, and when (%d of %d)", said, ends))
	-- the same story, twice: the envelope taken, and the envelope sent back
	local a = told(80, "lamps", "hunter_c", "tanker", { ["2"] = "Take it, and walk" })
	local b, lifeB = told(80, "lamps", "hunter_c", "tanker", { ["2"] = "Slide it back", ["6"] = "Hold the front" })
	check(string.find(a["6"].text, "for money. Tonight it's dark", 1, true) and string.find(b["6"].text, "forty shops are out with buckets", 1, true),
		"Lamp Street: take his money and nobody comes; send it back and the street does", a["6"].text .. " / " .. b["6"].text)
	check(string.find(b["6"].text, "at twenty-", 1, true), "and the card says when: " .. string.sub(b["6"].text, 1, 60))
	check(a["6"].help and b["6"].help and a["6"].help.line ~= b["6"].help.line, "the Gate says it too, on the way in", b["6"].help and b["6"].help.line)
	check((b["6"].edge and b["6"].edge.guardPts or 0) > (a["6"].edge and a["6"].edge.guardPts or 0), "and they really help: blows hurt less in there", serde.encode("json", b["6"].edge or {}))
	check((pack.lifeLoops.edge(lifeB) or {}).mana == (pack.lifeLoops.edge(lifeB) or {}).mana and lifeB.flags.ms_lamps_saved, "a tanker held the house up, and the story went on")
	local c = told(81, "names", "hunter_c", "healer", { ["2"] = "Tell me about the post", ["7"] = "Wipe it clean" })
	local d = told(81, "names", "hunter_c", "healer", { ["2"] = "Take the file", ["7"] = "Change the rule" })
	check(string.find(c["6"].text, "keep you quiet", 1, true) and not string.find(d["6"].text, "keep you quiet", 1, true), "The Eleventh Name: Moon's post is remembered in his Gate", c["6"].text)
	check(table.concat(c["7"].labels) ~= table.concat(d["7"].labels), "and the ends you're offered are others", table.concat(c["7"].labels, " / ") .. " || " .. table.concat(d["7"].labels, " / "))
	-- the last bus: what you said about a seat, at twenty-seven and at forty-three
	local e = told(83, "bus", "hunter_c", "tanker", { ["2"] = "Walk home", ["4"] = "Then tell", ["5"] = "There's room", ["7"] = "THERE'S ROOM" })
	local g = told(83, "bus", "hunter_c", "tanker", { ["2"] = "Get on the bus", ["4"] = "Burn the ticket", ["5"] = "It's full", ["7"] = "Nothing" })
	check(string.find(e["5"].text, "counting seats out loud", 1, true) and string.find(g["5"].text, "You burned the ticket at twenty-", 1, true), "The Last Bus: whose voice it was, told or burned, is at the wheel with you", e["5"].text .. " / " .. g["5"].text)
	check((e["5"].edge and e["5"].edge.guardPts or 0) > (g["5"].edge and g["5"].edge.guardPts or 0), "and it helps on Hill Road, or it doesn't")
	check(string.find(table.concat(e["7"].labels, "/"), "THERE'S ROOM", 1, true) and not string.find(table.concat(g["7"].labels, "/"), "THERE'S ROOM", 1, true), "nobody who said it was full can put THERE'S ROOM on the plate", table.concat(g["7"].labels, " / "))
	-- bad blades: paid not to notice, or put an end to
	local _, bird = told(84, "fake", "hunter_c", "fighter", { ["2"] = "Ask for a share", ["7"] = "Put the gold bird" })
	local _, lent = told(84, "fake", "hunter_c", "fighter", { ["2"] = "Which one in forty", ["5"] = "Lend them", ["7"] = "LENT" })
	local how, says, why = ms.blade(bird)
	check(how == "snap" and string.find(tostring(why), "to keep quiet about those, at twenty-", 1, true), "Good As New: one of them snaps in a teammate's hand in your next Gate, and you're told whose fault it is", tostring(how) .. " " .. tostring(why))
	check(ms.blade(bird) == nil and says ~= nil, "it happens once")
	local how2, _, why2 = ms.blade(lent)
	check(how2 == "lent" and string.find(tostring(why2), "stopped being sold when you were", 1, true) and ms.blade(lent) == "lent", "or theirs are lent, and hold, in every Gate from then on", tostring(why2))
	check(ms.BLADE.snap < 0.8 and ms.BLADE.lent > 1.05, "and it's a real difference to how hard they hit")
	-- the words at the end stand in the city, and the next life reads them
	local function nextLife(life: any): (any, string?)
		local data = V.newProfile("Yoon")
		data.life = life
		sim:kill(life, nil, "Old age")
		V.recordDeath(ctx, data, life)
		local after = V.startLife(ctx, data, 991, nil)
		local read: string? = nil
		local view = sim.cardView
		sim.cardView = function(self: any, l: any)
			local v = view(self, l)
			if l == after and v.pending and starts(l.pending, "mk_found_") then
				read = v.pending.text
			end
			return v
		end
		V.playLife(ctx, after, 992, { maxAge = 15 })
		sim.cardView = view
		return after, read
	end
	check(lent.marks and lent.marks[1] and lent.marks[1].text == "LENT. BRING IT BACK." and #pack.marks.list(lent) >= 1, "what you wrote stands in the city", serde.encode("json", lent.marks or {}))
	local by = tostring(lent.first) .. " " .. tostring(lent.last)
	local _, read = nextLife(lent)
	check(read and string.find(read, "LENT. BRING IT BACK.", 1, true) and string.find(read, by, 1, true) and not string.find(read, "{", 1, true), "and the next life stops at nine and reads it, with your name", tostring(read))
	local _, none = nextLife(bird)
	check(none == nil, "a life that wrote nothing leaves nothing to read", none)
	local lo, hi = told(82, "names", "hunter_e", "mage", {}), told(82, "names", "hunter_s", "mage", {})
	check(string.find(lo["2"].text, "how low it is", 1, true) and string.find(hi["2"].text, "Everybody stands up", 1, true), "an E rank is told everything, an S rank is told ten", lo["2"].card .. " " .. hi["2"].card)
end

print(if fails == 0 then "\nmain_story_check: all ok" else "\nmain_story_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
