--[[
	THE DEBT, PLAYED (Games/BitLeveling/MeasureDebt, server/HunterLive/Measure/Ledger and Auditor): act 2 of the
	Monarchs against the Measure, from the morning's card to the reward, on the live server.
	  1. who gets it: whoever has brought the Weigher down, from rank S on (or an upgraded class); never before
	  2. alone: the morning, a choice that is kept, the way in from the Hunter record, three halls, the Auditor,
	     its piece for the class, the title, the page with four names
	  3. in each hall a move of yours is held: the key says no, and the hall done it is back and stronger; whoever
	     leaves has everything. The books are read by standing there; a different finish pays the debt double, and
	     it stops growing; every written line has a gap, is marked first, and ends nobody
	  4. the Auditor: a repeated move is dulled and answered, four different ones open it, a string of nothing but
	     the weapon is answered; the last tenth reads you back, and the opposite is the way through
	  5. with two, and the raid as often as you like; the mod menu's row
	Run: lune run tests/measure_act2_check          (part=halls | boss | two | menu)
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local only = nil
for _, a in process.args do
	only = string.match(a, "^part=(.+)$") or only
end
Rig.run("measure_act2_check", { maxSeconds = 60000, hunters = { { "Kai", 711, 6, "fighter" }, { "Mira", 712, 6, "mage" }, { "Noa", 713, 5, "assassin" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local HL = S.HunterLive
	local D = HL.dungeons
	local Arc = t.h.require(t.h.sharedRoot.Games.BitLeveling.MeasureArc)
	local Debt = Arc.debt
	local Ledger = t.h.require(t.h.serverRoot.HunterLive.Measure.Ledger)
	local TUNE = t.h.require(t.h.serverRoot.HunterLive.Measure.Auditor).TUNE
	local kai, mira, noa = t.who[1], t.who[2], t.who[3]
	local clock = t.h.now
	local function hum(w: any): any
		return w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function heal(w: any)
		local h = hum(w)
		if h then
			h.Health = h.MaxHealth
		end
	end
	local function clear(w: any)
		D.leave(w.p)
		t.wait(6)
		local l = w.life
		l.battle, l.battleWith, l.battleDone, l.pending, l.run, l.queue = nil, nil, nil, nil, nil, {}
	end
	local function alive(room: any): { any }
		local out = {}
		for _, m in room.monsters or {} do
			if D.hpOf(m) > 0 then
				table.insert(out, m)
			end
		end
		return out
	end
	-- (a blow as HunterLive's hurt lands one: `by` a move's id, or "blow" for the weapon)
	local function strike(m: any, amount: number, life: any, by: string?): number
		m.byCast, m.byBlow = if by and by ~= "blow" then { id = by } else nil, by == "blow"
		local through = m.guard(m, amount, false, life)
		m.byCast, m.byBlow = nil, false
		if through > 0 then
			m.hum.Health = math.max(0, m.hum.Health - through)
		end
		return through
	end
	local function fell(m: any, w: any, by: string?)
		m.inertUntil = 0
		strike(m, m.hum.MaxHealth * 3, w.life, by)
	end
	local function waitFor(secs: number, fn: () -> any): any
		for _ = 1, math.floor(secs / 0.1) do
			local x = fn()
			if x then
				return x
			end
			t.wait(0.1)
		end
		return nil
	end
	-- what one of them was sent since `n0`, of one kind of fx
	local function sent(n0: number, w: any, fx: string): { any }
		local out = {}
		for i = n0 + 1, #t.h.pushes do
			local q = t.h.pushes[i]
			if (q.player == nil or w == nil or q.player == w.p) and type(q.payload) == "table" and q.payload.fx == fx then
				table.insert(out, q.payload)
			end
		end
		return out
	end

	-- (Hunters who have come this far have all their moves: level 50)
	local Progression = t.h.require(t.h.sharedRoot.Hunter.Progression)
	for _, w in t.who do
		local st = w.session.profile.Data.hlProg or Progression.newState()
		st.xp = Progression.totalFor(50)
		w.session.profile.Data.hlProg = st
	end
	print("1. who gets it")
	do
		if not Debt.LIVE then
			print("  (the act is still off: played here all the same)")
			Debt.LIVE = true
		end
		local function dealt(w: any, id: string, age: number?): boolean
			w.life.scheduled = {}
			w.life.history.tm_date = w.life.age - (age or 1)
			S.Content.story.year(sim, w.life, sim.newReport())
			for _, s in w.life.scheduled do
				if s.event == id then
					return true
				end
			end
			return false
		end
		check(not dealt(kai, "td_name"), "nobody who hasn't met the Weigher")
		for _, w in t.who do
			w.life.flags.tm_told, w.life.flags.tm_weighed = true, true
		end
		check(dealt(kai, "td_name"), "after him, an S-rank Hunter's year brings it")
		check(not dealt(kai, "td_name", 0), "though not in the same year")
		check(not dealt(noa, "td_name"), "an A-rank's doesn't")
		local r = noa.call("hwMeasure", { act = 2 })
		check(r and r.ok == false and noa.life.pending == nil, "and the button says no", r and r.error)
		noa.life.flags.upgraded_1 = true
		check(dealt(noa, "td_name"), "unless the class is upgraded")
		noa.life.flags.upgraded_1 = nil
		for _, w in t.who do
			w.life.scheduled = {}
		end
		local v = HL.upgrades.view(kai.session)
		check(v.measure and v.measure.at == "again" and v.measure.debt and v.measure.debt.at == "name", "the Hunter record has both: his raid, and this", v.measure and v.measure.debt and v.measure.debt.button)
	end

	local function goIn(w: any, first: number?): any
		clear(w)
		t.walk(w)
		local r = w.call("hwMeasure", { act = 2 })
		if not (r and r.ok) then
			check(false, "the button opens its card", r and r.error)
			return nil
		end
		if w.life.pending == "td_name" then
			w.call("choose", { index = first or 1 })
			t.wait(0.5)
			w.life.pending = nil
			w.call("hwMeasure", { act = 2 })
		end
		w.card = w.life.pending
		w.call("choose", { index = 1 })
		t.wait(1)
		local inst = D.of(w.p)
		check(inst ~= nil, "GO IN opens the Gate (" .. tostring(w.card) .. ")")
		return inst
	end
	local function clerkSaid(n1: number): boolean
		for k = n1 + 1, #t.h.pushes do
			local p = t.h.pushes[k].payload
			if type(p) == "table" and type(p.denied) == "table" and string.find(tostring(p.denied.text), "The Clerk has") then
				return true
			end
		end
		return false
	end
	-- a move held, in the hall they are in
	local function holds(w: any, inst: any, i: number, want: string): any
		local room = inst.rooms[i]
		waitFor(6, function()
			return inst.measureTold and inst.measureTold[w.p]
		end)
		local slot = inst.measureTold and inst.measureTold[w.p]
		check(slot == want, string.format("hall %d: the Clerk holds a move of yours (%s)", i, want), slot)
		if slot then
			local n1 = #t.h.pushes
			t.h.sharedRoot.Remotes.HunterLive.OnServerEvent:Fire(w.p, "skill", { slot = slot })
			t.wait(0.3)
			check(clerkSaid(n1), "its key does nothing, and says who has it")
		end
		return slot
	end
	local function givenBack(w: any, inst: any, slot: string?)
		check(inst.measureTold == nil or inst.measureTold[w.p] == nil or inst.measureTold[w.p] ~= slot, "and the hall done, it is back", slot)
		if slot then
			local n1 = #t.h.pushes
			t.wait(1)
			heal(w)
			t.h.sharedRoot.Remotes.HunterLive.OnServerEvent:Fire(w.p, "skill", { slot = slot })
			t.wait(0.3)
			check(not clerkSaid(n1), "and its key works again")
		end
	end
	local function finished(room: any, inst: any, i: number): boolean
		return room.state == "cleared" or inst.at > i
	end

	local function reading(w: any, inst: any)
		local room = inst.rooms[1]
		t.put(w.p, room.layout.center + V.new(0, 3, 0))
		waitFor(12, function()
			return room.trial and room.trial.books
		end)
		local T = room.trial
		check(T and T.books and #T.books == Ledger.NAMES.books, "the Reading Room: four books stand open", T and T.books and #T.books)
		if not (T and T.books) then
			return
		end
		local slot = holds(w, inst, 1, "E")
		local open = if inst.measureHelp == "td_called" then 2 else 0
		check(T.at == 1 + open, "those you rang have read theirs already", T.at)
		-- (far from it nothing is read)
		local b = T.books[T.at]
		t.put(w.p, b.at + V.new(if b.at.X > room.layout.center.X then -30 else 30, 3, 0))
		t.wait(2)
		heal(w)
		check(b.got == 0, "from far off nothing comes back", b.got)
		for _ = 1, 120 do
			heal(w)
			local q = T.books[T.at]
			if not q then
				break
			end
			t.put(w.p, q.at + V.new(3, 3, 0))
			t.wait(0.2)
		end
		check(T.at > #T.books, "beside each in turn they all do", T.at)
		for _ = 1, 60 do
			heal(w)
			for _, m in alive(room) do
				fell(m, w)
			end
			t.wait(0.5)
			if finished(room, inst, 1) then
				break
			end
		end
		check(finished(room, inst, 1), "and the hall is done", room.state)
		givenBack(w, inst, slot)
	end
	local function interest(w: any, inst: any)
		local room = inst.rooms[2]
		t.put(w.p, room.layout.center + V.new(0, 3, 0))
		waitFor(14, function()
			heal(w)
			return room.trial and room.trial.debt
		end)
		local T = room.trial
		if not (T and T.debt) then
			check(false, "the Interest wakes", room.state)
			return
		end
		local slot = holds(w, inst, 2, "R")
		waitFor(6, function()
			return #alive(room) >= 3
		end)
		local function down(by: string): number
			local m = alive(room)[1]
			local d0, p0 = T.debt, T.paid
			if not m then
				return 0
			end
			fell(m, w, by)
			waitFor(3, function()
				return T.paid > p0
			end)
			return d0 - T.debt
		end
		down("a")
		local same = down("a")
		local other = down("b")
		check(same > 4 and same < 8 and other > 11, "a finish like the last pays once, a different one double", string.format("%.1f, %.1f", same, other))
		local d0 = T.debt
		for _ = 1, 30 do
			heal(w)
			t.wait(0.1)
		end
		check(T.debt > d0 and T.debt < d0 + 4, "it grows a little by itself", T.debt - d0)
		-- (and somebody who does nothing at all for a very long time isn't ruined by it)
		for _ = 1, 800 do
			heal(w)
			t.wait(0.1)
		end
		local top = T.debt
		t.wait(5)
		check(T.debt == top and top < Ledger.DEBT.start + Ledger.DEBT.grows * Ledger.DEBT.stops + 1, "and stops growing", top)
		for k = 1, 90 do
			heal(w)
			local m = alive(room)[1]
			if m then
				fell(m, w, "a")
			end
			t.wait(0.4)
			if finished(room, inst, 2) then
				break
			end
		end
		check(finished(room, inst, 2), "always the same way pays it as well, only later", T.debt)
		givenBack(w, inst, slot)
	end
	local function copy(w: any, inst: any)
		local room = inst.rooms[3]
		local L = room.layout
		t.put(w.p, L.center + V.new(0, 3, 0))
		waitFor(14, function()
			heal(w)
			return room.trial and room.trial.nextPage
		end)
		local T = room.trial
		if not (T and T.nextPage) then
			check(false, "the Fair Copy wakes", room.state)
			return
		end
		local slot = holds(w, inst, 3, "T")
		local n0 = #t.h.pushes
		local h = hum(w)
		local worst = 1
		-- (stands there and is written on)
		for k = 1, 160 do
			t.wait(0.1)
			worst = math.min(worst, h.Health / h.MaxHealth)
			if h.Health / h.MaxHealth < 0.3 then
				heal(w)
			end
		end
		check(w.life.alive and not inst.done, "standing still in it doesn't end anybody", worst)
		-- every line it wrote: the gap, and the warning
		local rows, soon, least, last = {}, 9, 99, nil
		for _, p in sent(n0, w, "telegraph") do
			if p.shape == "line" and p.source == "hazard" then
				-- (one line of it is sent as what is left of its gap, and then what is right of it)
				local z = math.floor(p.at[3] + 0.5)
				-- (and the next page starts on the row the last one ended on)
				local was = rows[#rows]
				if z ~= last or p.at[1] <= was[#was][1] then
					table.insert(rows, {})
					last = z
				end
				table.insert(rows[#rows], { p.at[1], p.at[1] + p.length })
				soon = math.min(soon, p.time)
			end
		end
		local n = 0
		for _, list in rows do
			n += 1
			table.sort(list, function(a, b)
				return a[1] < b[1]
			end)
			local at, gap = L.center.X - L.size.X / 2, 0
			for _, q in list do
				gap = math.max(gap, q[1] - at)
				at = math.max(at, q[2])
			end
			gap = math.max(gap, L.center.X + L.size.X / 2 - at)
			least = math.min(least, gap)
		end
		check(n >= 3 and soon >= 1.25, "line after line, each marked first", string.format("%d rows, %.2f s", n, soon))
		check(least >= 16, "and a gap in every one", least)
		for _ = 1, 90 do
			heal(w)
			local m = alive(room)[1]
			if m then
				fell(m, w)
			end
			t.wait(0.4)
			if finished(room, inst, 3) then
				break
			end
		end
		check(finished(room, inst, 3), "nine of them down, and the hall is done", tostring(T.fell) .. "/" .. tostring(T.want))
		givenBack(w, inst, slot)
	end

	local function toBoss(w: any, inst: any): any
		local room = inst.rooms[#inst.rooms]
		for _ = 1, 100 do
			heal(w)
			if inst.boss and not room.holdUntil then
				return inst.boss
			end
			if inst.at >= #inst.rooms then
				t.put(w.p, room.layout.center + V.new(0, 3, 24))
			else
				t.put(w.p, inst.rooms[inst.at].layout.center + V.new(0, 3, 0))
			end
			t.wait(0.5)
		end
		return inst.boss
	end
	local function auditor(w: any, inst: any, more: { any }?)
		local boss = toBoss(w, inst)
		local g = boss and boss.audit
		check(g ~= nil and boss.own == "auditor", "the Auditor comes out, and runs itself", boss and tostring(boss.own))
		if not g then
			return
		end
		local room = inst.rooms[#inst.rooms]
		local all = { w }
		table.move(more or {}, 1, #(more or {}), 2, all)
		local me = D.classTrial.measure
		local function away(x: any, k: number?)
			t.put(x.p, room.layout.center + V.new(38 + (k or 0) * 6, 3, 34))
		end
		local function cast(x: any, id: string, kind: string?): number
			me.cast(inst, x.p, { id = id, name = string.upper(id), kind = kind or "aoe", radius = 12 })
			return strike(boss.m, boss.maxHp * 0.002, x.life, id)
		end
		away(w)
		t.wait(1)
		-- (from here the opening is nobody's: a clean page)
		g.pages, g.openUntil, g.nextOpen = {}, 0, 0
		local n0 = #t.h.pushes
		local one = cast(w, "alpha")
		local page = g.pages[w.life]
		check(page and #page.lines == 1 and page.lines[1].name == "ALPHA", "a move is written down", page and #page.lines)
		local told = sent(n0, w, "auditPage")
		check(#told >= 1 and told[1].lines[1][1] == "ALPHA", "on your own page, on your own screen", #told)
		local a0 = g.answers or 0
		n0 = #t.h.pushes
		local two = cast(w, "alpha")
		check(two < one * (TUNE.dull + 0.1), "the same again does a third", two / one)
		check((g.answers or 0) == a0 + 1, "and is answered", g.answers)
		t.wait(0.2)
		local mark = nil
		for _, p in sent(n0, w, "telegraph") do
			if p.own == "auditor" and p.shape == "circle" then
				mark = p
			end
		end
		check(mark and mark.time >= 1, "with your own move, marked first", mark and mark.time)
		t.wait(2)
		-- four different ones
		g.openUntil, g.nextOpen, g.pages = 0, 0, {}
		for _, id in { "a", "b", "c", "d" } do
			cast(w, id)
			t.wait(0.2)
		end
		check((g.filled or 0) == 1 and (boss.m.exposedUntil or 0) > clock(), "four different moves fill the page, and it stands open", g.filled)
		local a1 = g.answers or 0
		cast(w, "a")
		check((g.answers or 0) == a1, "nothing is written while it is open")
		waitFor(TUNE.open + 1, function()
			heal(w)
			return clock() > (g.openUntil or 0)
		end)
		-- ink dries
		g.pages = {}
		cast(w, "alpha")
		for _ = 1, math.ceil((TUNE.dry[1] + 0.5) * 10) do
			for _, x in all do
				heal(x)
			end
			t.wait(0.1)
		end
		a1 = g.answers or 0
		cast(w, "alpha")
		check((g.answers or 0) == a1, "once it is dry the same move is a new one", g.answers)
		-- only the weapon
		t.wait(1.5)
		g.pages = {}
		for _ = 1, TUNE.blows do
			strike(boss.m, boss.maxHp * 0.0005, w.life, "blow")
		end
		t.wait(0.2)
		check(g.pages[w.life].strings == 1, "nothing but the weapon: it writes the string down and answers that", g.pages[w.life].strings)
		if more and more[1] then
			g.pages, g.openUntil = {}, 0
			cast(w, "alpha")
			a1 = g.answers or 0
			cast(more[1], "alpha")
			check((g.answers or 0) == a1, "a friend's page is a friend's", g.answers)
		end
		-- its own blows, stood in: nobody blow is the end
		local h, big, hits, took = hum(w), 0, 0, 0
		local does: { [string]: boolean } = {}
		for _ = 1, 450 do
			for i, x in all do
				heal(x)
				away(x, i - 1)
			end
			local was = h.Health
			t.wait(0.1)
			local lost = (was - h.Health) / h.MaxHealth
			if lost > 0.005 then
				big, hits, took = math.max(big, lost), hits + 1, took + lost
			end
			does[tostring(boss.m.model:GetAttribute("AuditorDoes"))] = true
			if inst.done then
				break
			end
		end
		local n = 0
		for _, id in { "blots", "lines", "cross", "stamp", "turn", "desk" } do
			n += if does[id] then 1 else 0
		end
		check(n >= 5, "it has five blows of its own and changes desks", n)
		check(hits >= 3 and big <= 0.62 and w.life.alive, "no blow is a whole bar", string.format("%d, %.0f%% on average, %.0f%% the worst", hits, took / math.max(1, hits) * 100, big * 100))
		check((g.moved or 0) >= 1, "it has moved", g.moved)
		-- half
		strike(boss.m, D.hpOf(boss.m) - boss.maxHp * 0.485, w.life)
		waitFor(10, function()
			for _, x in all do
				heal(x)
			end
			return boss.phase == 2 and not room.holdUntil
		end)
		check(boss.phase == 2, "at half it takes a second pen", boss.phase)
		g.pages, g.openUntil = {}, 0
		t.wait(1.5)
		away(w)
		g.openUntil = 0
		n0 = #t.h.pushes
		cast(w, "alpha", "beam")
		cast(w, "alpha", "beam")
		t.wait(1)
		local twice = 0
		for _, p in sent(n0, w, "telegraph") do
			twice += if p.own == "auditor" and p.shape == "line" and p.width == 13 then 1 else 0
		end
		check(twice == 2 * 1, "and answers twice", twice)
		-- the last tenth
		t.wait(3)
		strike(boss.m, D.hpOf(boss.m) - boss.maxHp * 0.095, w.life)
		waitFor(12, function()
			for _, x in all do
				heal(x)
			end
			return g.reading
		end)
		check(g.reading == true and #(g.list or {}) == TUNE.read.n, "the last tenth: it reads you back", boss.phase)
		strike(boss.m, boss.maxHp, w.life)
		check(D.hpOf(boss.m) > 0, "nothing brings it down before it has read", D.hpOf(boss.m))
		local struck, waited = 0, 0
		for _, x in g.list or {} do
			struck += if x then 1 else 0
			waited += if x then 0 else 1
		end
		check(struck >= 2 and waited >= 1, "some of it struck, some of it waited", struck .. " " .. waited)
		-- (the opposite, each time)
		h.Health = h.MaxHealth
		for _ = 1, math.floor((1 + TUNE.read.n * TUNE.read.beat + 0.6) * 10) do
			for i, x in all do
				away(x, i - 1)
				if boss.m.model:GetAttribute("AuditorReads") == "YOU WAITED" then
					strike(boss.m, 1, x.life, "blow")
				end
			end
			t.wait(0.1)
		end
		check((g.right or 0) == 0 and (g.wrong or 0) >= TUNE.read.n, "do the opposite and it is wrong every time", string.format("right %s wrong %s", tostring(g.right), tostring(g.wrong)))
		check(waitFor(6, function()
			return (boss.m.exposedUntil or 0) > clock() + 1
		end), "and then it has nothing left to read")
	end
	local function down(w: any, inst: any)
		for _, x in t.who do
			if inst.players[x.p] == "in" then
				heal(x)
			end
		end
		fell(inst.boss.m, w)
		waitFor(15, function()
			return inst.done
		end)
		check(inst.done and inst.state == "won", "the Auditor falls, and it is won", inst.state)
		t.wait(1.5)
	end
	local function has(w: any, class: string, stars: number): boolean
		return table.find(w.life.stash or {}, string.format("w_%s_%d", Debt.ARM[class], stars)) ~= nil
	end
	local function rush(w: any, inst: any)
		for i = 1, 3 do
			for _ = 1, 160 do
				for _, x in t.who do
					if inst.players[x.p] == "in" then
						heal(x)
					end
				end
				local room = inst.rooms[i]
				if finished(room, inst, i) then
					break
				end
				local T = room.trial
				local b = T and T.books and T.books[T.at]
				for k, x in t.who do
					if inst.players[x.p] == "in" then
						t.put(x.p, (if b then b.at else room.layout.center) + V.new(2 + k * 2, 3, 0))
					end
				end
				for k, m in alive(room) do
					fell(m, w, "m" .. k)
				end
				t.wait(0.4)
			end
		end
	end

	if only == nil or only == "halls" or only == "boss" then
		print("2. alone")
		local inst = goIn(kai)
		if inst then
			check(kai.life.flags.td_called == true and inst.measureHelp == "td_called", "the choice of that morning is kept, and is worth something in there", inst.measureHelp)
			check(inst.theme == "ledgerhall" and #inst.rooms == 4, "the Ledger Halls: three and the last desk", tostring(inst.theme) .. " " .. #inst.rooms)
			if only ~= "boss" then
				print("3. the halls")
				reading(kai, inst)
				interest(kai, inst)
				copy(kai, inst)
			else
				rush(kai, inst)
			end
			print("4. the Auditor")
			auditor(kai, inst)
			down(kai, inst)
			check(has(kai, "fighter", Debt.STARS), "its piece for the class", table.concat(kai.life.stash or {}, " "))
			check(kai.life.flags.title_paid_in_full == true and kai.life.flags.td_paid == true and not kai.life.flags.title_uncounted, "the title, and the act is done")
			clear(kai)
			kai.life.scheduled = {}
			S.Content.story.year(sim, kai.life, sim.newReport())
			local page = false
			for _, s in kai.life.scheduled do
				page = page or s.event == "td_page"
			end
			check(page, "and the year after there are four names, and a knock")
		end
	end
	if only == nil or only == "two" then
		print("5. the raid, with a friend")
		kai.life.flags.td_called, kai.life.flags.td_paid = true, true
		mira.life.flags.td_waited = true
		clear(kai)
		clear(mira)
		t.walk(mira)
		kai.call("crewInvite", { userId = mira.p.UserId })
		mira.call("crewRespond", { userId = kai.p.UserId, accept = true })
		local wins = tonumber(kai.life.flags.td_wins) or 0
		local inst = goIn(kai)
		check(kai.card == "td_again" and inst and inst.story == "measure_2r", "afterwards the button opens the raid", kai.card)
		if inst then
			local r = mira.call("battleJoin", { host = kai.p.UserId, carried = true })
			check(r and r.ok and r.dungeon, "Mira goes in after them", r and r.error)
			t.wait(1)
			t.put(kai.p, inst.rooms[1].layout.center + V.new(0, 3, 0))
			t.put(mira.p, inst.rooms[1].layout.center + V.new(5, 3, 0))
			waitFor(8, function()
				heal(kai)
				heal(mira)
				return inst.measureTold and inst.measureTold[kai.p] and inst.measureTold[mira.p]
			end)
			check(inst.measureTold and inst.measureTold[kai.p] ~= nil and inst.measureTold[mira.p] ~= nil, "each of them has one held")
			rush(kai, inst)
			auditor(kai, inst, { mira })
			down(kai, inst)
			check((tonumber(kai.life.flags.td_wins) or 0) == wins + 1, "a win more", kai.life.flags.td_wins)
			check(has(kai, "fighter", if wins > 0 then Debt.STARS + 1 else Debt.STARS), "a star more on the piece", table.concat(kai.life.stash or {}, " "))
			check(has(mira, "mage", Debt.STARS), "and the friend has one for their own class", table.concat(mira.life.stash or {}, " "))
		end
		clear(kai)
		clear(mira)
		-- out in the middle of a hall: everything is yours again
		local again = goIn(kai)
		check(again ~= nil, "and it opens again, as often as you like")
		if again then
			t.put(kai.p, again.rooms[1].layout.center + V.new(0, 3, 0))
			waitFor(8, function()
				heal(kai)
				return again.measureTold and again.measureTold[kai.p]
			end)
			local slot = again.measureTold and again.measureTold[kai.p]
			local n0 = #t.h.pushes
			D.leave(kai.p)
			t.wait(2)
			local free = false
			for i = n0 + 1, #t.h.pushes do
				local p = t.h.pushes[i].payload
				free = free or (type(p) == "table" and type(p.cooldown) == "table" and p.cooldown.slot == slot and p.cooldown.left == 0)
			end
			check(slot ~= nil and free and again.measureTold[kai.p] == nil, "whoever walks out has their move back that moment", slot)
		end
	end

	if only == nil or only == "menu" then
		print("6. the mod menu")
		S.Config.admin = S.Config.admin or {}
		S.Config.admin.users = S.Config.admin.users or {}
		table.insert(S.Config.admin.users, kai.p.UserId)
		t.walk(kai)
		clear(kai)
		local function op(to: string): string?
			t.wait(1.5)
			local r = kai.call("admin", { op = "measure", act = 2, to = to })
			return if r and r.ok then nil else tostring(r and r.error)
		end
		local err = op("card")
		check(err == nil and kai.life.pending == "td_name", "THE CARD: the morning is up", err or kai.life.pending)
		local n0 = #t.h.pushes
		err = op("halls")
		local inst = D.of(kai.p)
		check(err == nil and inst and inst.story == "measure_2" and inst.at == 1, "THE HALLS: you stand in the Ledger Halls", err)
		local film = {}
		for _, p in sent(n0, kai, "cine") do
			if p.kind == "measureClerk" then
				table.insert(film, p)
			end
		end
		check(#film == 1 and #film[1].moves >= 3 and film[1].taken ~= nil, "with the Clerk's film, your moves in it", film[1] and film[1].taken)
		err = op("boss")
		inst = D.of(kai.p)
		check(err == nil and inst and inst.at == #inst.rooms, "THE AUDITOR: straight to it", err)
		local boss = inst and toBoss(kai, inst)
		check(boss and boss.own == "auditor" and boss.audit ~= nil, "and it runs itself there too", boss and boss.own)
		err = op("raid")
		inst = D.of(kai.p)
		check(err == nil and inst and inst.story == "measure_2r", "THE RAID, out of the one Gate and into the next", err)
		clear(kai)
	end
end)
