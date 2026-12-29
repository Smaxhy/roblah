--[[
	THE MEASURE, FOUGHT (server/HunterLive/Measure/End; Games/BitLeveling/MeasureEndGate): the last boss of the arc, on
	the live server. Its cards and its three endings are another file's; the Gate is opened here by a card of the test's.
	  1. it stands in its own Gate, and nothing in the game opens that Gate yet but its own act
	  2. it reads: exactly that many blows, that far away, that many in the ring; right opens it, wrong is marked first
	  3. it takes: one move goes grey, six other blows bring it back; and nothing stays taken afterwards
	  4. it weighs: only the lower half slides, to the wall and not through it; the high side stands
	  5. it can't: blows and time fill the shout, and then one blow ends it; the ending is handed over once
	  6. no stage can be jumped, and a Hunter who does as it is said is never brought down by it
	  7. everybody on the stair: the last shout fills twice as fast. Nobody: the numbers it calls are smaller
	  8. how long it takes, for one and for two, played out from its first call to its last blow
	Run: lune run tests/measure_act5_check          (part=fight | raid | help | pace; hp=5 with pace: what if its Gate had
	that much Health, `trial.hp` in MeasureEndGate)
]]
local process = require("@lune/process")
local only: string?, whatIf: number? = nil, nil
for _, a in process.args do
	whatIf = tonumber(string.match(a, "^hp=(.+)$") or "") or whatIf
	only = string.match(a, "^part=(.+)$") or only
end
-- (what they do to it in a second, fight long, with all three upgrades: how they are dressed, and from where)
-- (typical: what most wear by then. good: three quarters of everything there is. best: all of it)
local PACE = {
	{ "Fighter, typical", 30000, true },
	{ "Fighter, good", 83600, true },
	{ "Fighter, best", 132400, true },
	{ "Mage, best", 172400, false },
}
local function want(part: string): boolean
	return only == nil or only == part
end
local Rig = require("./work_rig")
Rig.run("measure_act5_check", { maxSeconds = 60000, hunters = { { "Kai", 741, 6, "fighter" }, { "Mira", 742, 6, "mage" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local HL = S.HunterLive
	local D = HL.dungeons
	local Arc = t.h.require(t.h.sharedRoot.Games.BitLeveling.MeasureArc)
	local Files = t.h.serverRoot.HunterLive.Measure
	local kai, mira = t.who[1], t.who[2]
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
	local function posOf(w: any): any
		return w.p.Character.PrimaryPart.Position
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
	local function flat(a: any, b: any): number
		return V.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- (a blow as HunterLive's hurt lands one)
	local function strike(m: any, amount: number, life: any, by: string?): number
		m.byCast, m.byBlow = if by and by ~= "blow" then { id = by } else nil, by == "blow"
		local through = m.guard(m, amount, false, life)
		m.byCast, m.byBlow = nil, false
		if through > 0 then
			m.hum.Health = math.max(0, m.hum.Health - through)
		end
		return through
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
	local function marks(n0: number, w: any): { any }
		local out = {}
		for i = n0 + 1, #t.h.pushes do
			local q = t.h.pushes[i]
			if (q.player == nil or q.player == w.p) and type(q.payload) == "table" and q.payload.fx == "telegraph" then
				table.insert(out, q.payload)
			end
		end
		return out
	end
	local function clear(w: any)
		D.leave(w.p)
		t.wait(6)
		local l = w.life
		l.battle, l.battleWith, l.battleDone, l.pending, l.run, l.queue = nil, nil, nil, nil, nil, {}
	end
	-- (what the year brings them)
	local function dealt(w: any): { [string]: boolean }
		local out = {}
		w.life.scheduled = {}
		S.Content.story.year(sim, w.life, sim.newReport())
		for _, x in w.life.scheduled do
			out[x.event] = true
		end
		w.life.scheduled = {}
		return out
	end
	local End = t.h.require(Files.End)
	local function heals(w: any)
		heal(w)
	end
	local function open(w: any, story: string?): any
		local card = table.clone(sim.eventsById.tc_go_5)
		card.id = "te_test"
		local ch = table.clone(card.choices[1])
		ch.story, ch.battle = story or "measure_5", "measure_end"
		card.choices = { ch }
		sim.eventsById.te_test = card
		clear(w)
		t.walk(w)
		w.life.pending = "te_test"
		local r = w.call("choose", { index = 1 })
		t.wait(1)
		return D.of(w.p), r
	end
	local function meet(w: any, inst: any): any
		-- (the last step: its clerks, the smallest number first)
		local hall = inst.rooms[1]
		t.put(w.p, hall.layout.center + V.new(0, 3, 0))
		for _ = 1, 600 do
			heals(w)
			local all = alive(hall)
			table.sort(all, function(a, b)
				return (a.trialNumber or a.number or 0) < (b.trialNumber or b.number or 0)
			end)
			if all[1] then
				all[1].inertUntil = 0
				strike(all[1], all[1].hum.MaxHealth * 3, w.life, "a" .. #t.h.pushes)
			end
			t.wait(0.3)
			if hall.state == "cleared" or inst.at > 1 then
				break
			end
		end
		check(hall.state == "cleared" or inst.at > 1, "the last step is climbed", hall.state)
		local room = inst.rooms[2]
		t.put(w.p, room.layout.near + V.new(0, 3, 0))
		local boss = waitFor(40, function()
			heals(w)
			if not inst.boss then
				t.put(w.p, room.layout.center + V.new(0, 3, 14))
			end
			return inst.boss
		end)
		waitFor(20, function()
			heals(w)
			return not room.holdUntil
		end)
		return boss
	end
	local function toHealth(boss: any, k: number)
		boss.m.hum.Health = boss.maxHp * k
	end

	do
		local f = kai.life.flags
		for _, id in { "tm_told", "tm_weighed", "td_called", "td_paid", "tk_trust", "tk_plumbed", "upgraded_3", "licensed" } do
			f[id] = true
		end
		mira.life.flags.licensed = true
	end
	local ended = 0
	local before = End.after
	End.after = function(_inst: any)
		ended += 1
	end
	local function fight()
	print("1. the last room")
	do
		local cards = {}
		for id, e in sim.eventsById do
			for _, c in e.choices or {} do
				if c.story == "measure_5" then
					table.insert(cards, id)
				end
			end
		end
		print("  cards that open it: " .. (if #cards == 0 then "none" else table.concat(cards, ", ")))
	end
	local inst, r = open(kai)
	check(inst ~= nil and inst.story == "measure_5", "the Gate opens", r and r.error)
	if not inst then
		return
	end
	local boss = meet(kai, inst)
	check(boss ~= nil and boss.own == "finish" and boss.finish ~= nil, "and the Measure stands in it, and runs itself", boss and boss.own)
	if not (boss and boss.finish) then
		return
	end
	local room, g = inst.rooms[2], boss.finish
	local mid = room.layout.center
	local floorY = room.layout.floorY
	local step = 0
	local function hit(k: number?): number
		step += 1
		return strike(boss.m, boss.maxHp * (k or 0.001), kai.life, "blow")
	end
	-- (a Hunter who watches: away from what is marked)
	local function calls(what: string): any
		return waitFor(90, function()
			heals(kai)
			return g.call and g.call.what == what and g.call or nil
		end)
	end

	print("2. it reads")
	do
		local through = strike(boss.m, boss.maxHp * 0.9, kai.life, "blow")
		check(D.hpOf(boss.m) >= boss.maxHp * End.STAGES[1], "one huge blow doesn't jump a stage", D.hpOf(boss.m) / boss.maxHp)
		check(through > 0, "but it is felt", through)
		toHealth(boss, 0.95)
		local C = calls("blows")
		check(C ~= nil and C.n >= 3 and C.n <= 6, "it calls for blows", C and C.n)
		local r0 = g.right
		for _ = 1, C.n do
			hit()
			t.wait(0.4)
		end
		check(C.got == C.n, "it counts what lands", C.got)
		waitFor(9, function()
			return g.call == nil
		end)
		check(g.right == r0 + 1 and (g.openUntil or 0) > clock(), "exactly that many: it stands open", g.right)
		C = calls("far")
		check(C ~= nil and #C.marks > 10, "it calls a distance, and draws it", C and C.n)
		r0 = g.right
		waitFor(9, function()
			t.put(kai.p, g.at + V.new(0, 3, C.n + 4))
			return g.call == nil
		end)
		check(g.right == r0 + 1, "outside the line: right", g.right)
		C = calls("ring")
		check(C ~= nil and C.n == 1, "alone, it calls ONE", C and C.n)
		r0 = g.right
		waitFor(9, function()
			t.put(kai.p, C.at + V.new(0, 3, 0))
			return g.call == nil
		end)
		check(g.right == r0 + 1, "in the ring: right", g.right)
		-- (and wrong)
		C = calls("blows")
		local w0, n0 = g.wrong, #t.h.pushes
		waitFor(9, function()
			return g.call == nil
		end)
		t.wait(0.3)
		local seen = nil
		for _, q in marks(n0, kai) do
			seen = seen or tonumber(q.time or q.after or q.t)
		end
		check(g.wrong == w0 + 1 and seen ~= nil and seen >= 0.9, "wrong: struck where they stand, marked first", seen)
		check(g.told.seen1 == true, "and the stage has been seen")
	end

	print("3. it takes")
	do
		toHealth(boss, 0.7)
		waitFor(20, function()
			heals(kai)
			return (boss.phase or 1) == 2 and not room.holdUntil
		end)
		check(boss.phase == 2, "the second stage", boss.phase)
		local T0 = waitFor(30, function()
			heals(kai)
			return g.taken[kai.p]
		end)
		local w = S.HunterLive.walking and S.HunterLive.walking[kai.p]
		check(T0 ~= nil, "a move goes grey", T0 and T0.slot)
		if w then
			check(w.measureHeld and w.measureHeld.slot == T0.slot and w.measureHeld.say ~= nil, "it can't be used, and it says why", w.measureHeld and w.measureHeld.say)
		end
		for _ = 1, End.TUNE.take.back do
			hit()
			t.wait(0.35)
		end
		check(g.taken[kai.p] == nil and g.given >= 1 and not (w and w.measureHeld), "six other blows bring it back", g.given)
		waitFor(40, function()
			heals(kai)
			return g.told.seen2
		end)
		check(g.told.seen2 == true, "and again, a little later", g.takes)
	end

	print("4. it weighs")
	do
		toHealth(boss, 0.42)
		waitFor(20, function()
			heals(kai)
			return (boss.phase or 1) == 3 and not room.holdUntil
		end)
		check(boss.phase == 3 and g.taken[kai.p] == nil, "the third stage, and nothing is still taken", boss.phase)
		local S1 = waitFor(30, function()
			heals(kai)
			return g.slide
		end)
		check(S1 ~= nil, "the floor tips")
		local c = V.new(mid.X, floorY, mid.Z)
		t.put(kai.p, c + S1.dir * 8 + V.new(0, 3, 0))
		local a0 = (posOf(kai) - c):Dot(S1.dir)
		check(math.abs(a0 - 8) < 1.5, "nobody slides before it has been shown", a0)
		local most = a0
		waitFor(12, function()
			heals(kai)
			most = math.max(most, (posOf(kai) - c):Dot(S1.dir))
			return g.slide ~= S1
		end)
		check(most > a0 + 10, "the lower half slides", most)
		check(most <= S1.half - 5, "to the wall, and not through it", most .. " of " .. S1.half)
		local S2 = waitFor(40, function()
			heals(kai)
			return g.slide ~= S1 and g.slide or nil
		end)
		check(S2 ~= nil and S2.dir ~= S1.dir, "another way the next time")
		t.put(kai.p, c - S2.dir * 14 + V.new(0, 3, 0))
		local h0 = (posOf(kai) - c):Dot(S2.dir)
		local far = 0
		waitFor(12, function()
			heals(kai)
			far = math.max(far, math.abs((posOf(kai) - c):Dot(S2.dir) - h0))
			return g.slide ~= S2
		end)
		check(far < 1.5, "the high side stands", far)
	end

	print("5. it can't")
	do
		waitFor(20, function()
			return g.told.seen3
		end)
		toHealth(boss, 0.15)
		waitFor(20, function()
			heals(kai)
			return (boss.phase or 1) == 4 and not room.holdUntil
		end)
		check(boss.phase == 4, "the last stage", boss.phase)
		strike(boss.m, boss.maxHp, kai.life, "blow")
		check(D.hpOf(boss.m) > 0 and not g.ready, "it can't be ended before the shout is full", D.hpOf(boss.m))
		local s0 = clock()
		waitFor(90, function()
			heals(kai)
			hit()
			return g.ready
		end)
		check(g.ready == true, "blows and voices fill it", string.format("%.0f s", clock() - s0))
		check(clock() - s0 > 8, "not in a moment", clock() - s0)
		check(ended == 0, "and nothing is over yet")
		t.wait(0.5)
		hit(0.0001)
		check(D.hpOf(boss.m) <= 0, "one blow, theirs", D.hpOf(boss.m))
		waitFor(20, function()
			return inst.done
		end)
		check(inst.done and inst.state == "won", "the Gate is won", inst.state)
		check(ended == 1, "and what comes after is called once", ended)
		check(kai.life.flags.tm_date == nil and next(g.taken) == nil, "nobody else's prize, and nothing taken")
	end
	clear(kai)
	end
	if want("fight") then
		fight()
	end

	if want("raid") then
		print("6. the raid, with a friend; and who came with you")
		for _, id in { "te_all", "te_few", "te_alone" } do
			kai.life.flags[id] = nil
		end
		kai.life.flags.te_few = true
		clear(mira)
		t.walk(kai)
		t.walk(mira)
		kai.call("crewInvite", { userId = mira.p.UserId })
		mira.call("crewRespond", { userId = kai.p.UserId, accept = true })
		local inst = open(kai, "measure_5r")
		check(inst ~= nil and inst.story == "measure_5r", "the raid opens", inst and inst.story)
		if inst then
			local j = mira.call("battleJoin", { host = kai.p.UserId, carried = true })
			check(j and j.ok and j.dungeon, "Mira comes in after them", j and j.error)
			t.wait(1)
			local boss = meet(kai, inst)
			local g, room = boss and boss.finish, inst.rooms[2]
			check(g ~= nil and g.back == End.TUNE.help.few, "the ones who have been in there with you: a move is back sooner", g and g.back)
			if g then
				t.put(mira.p, room.layout.near + V.new(5, 3, 0))
				toHealth(boss, 0.95)
				local two = nil
				for _ = 1, 4 do
					-- (the first ring call is for one, or for both)
					local C = waitFor(120, function()
						heal(kai)
						heal(mira)
						return g.call and g.call.what == "ring" and g.call or nil
					end)
					if not C then
						break
					end
					two = two or {}
					local r0 = g.right
					waitFor(9, function()
						heal(kai)
						heal(mira)
						t.put(kai.p, C.at + V.new(0, 3, 0))
						t.put(mira.p, C.at + V.new(if C.n == 2 then 4 else 26, 3, 0))
						return g.call == nil
					end)
					two[C.n] = g.right == r0 + 1
					if two[1] and two[2] then
						break
					end
				end
				check(two ~= nil and two[1] == true, "it calls ONE: one of them stands in, the other stays out")
				check(two ~= nil and two[2] == true, "it calls TWO: both stand in")
				toHealth(boss, 0.7)
				local both = waitFor(60, function()
					heal(kai)
					heal(mira)
					return g.taken[kai.p] and g.taken[mira.p]
				end)
				check(both ~= nil, "it takes a move from each of them")
				D.leave(mira.p)
				t.wait(1)
				check(g.taken[mira.p] == nil, "whoever leaves takes theirs with them")
			end
		end
		clear(mira)
		clear(kai)
	end

	-- who came along that morning: only the leader's own pick counts, and only one of them
	local function came(pick: string?)
		for _, id in { "te_all", "te_few", "te_alone" } do
			kai.life.flags[id] = nil
		end
		if pick then
			kai.life.flags[pick] = true
		end
	end
	if want("help") then
		print("7. everybody on the stair, or nobody")
		-- (seconds till the shout is full, with the same blow every half second; and every number it called)
		local function shout(pick: string?): (number?, any)
			came(pick)
			local inst = open(kai)
			local boss = inst and meet(kai, inst)
			local g = boss and boss.finish
			if not g then
				check(false, "the Gate opens for " .. tostring(pick))
				return nil, nil
			end
			local room = inst.rooms[2]
			local called = { blows = {}, far = {} }
			toHealth(boss, 0.95)
			for _ = 1, 9 do
				local C = waitFor(60, function()
					heals(kai)
					return g.call
				end)
				if not C then
					break
				end
				if called[C.what] then
					table.insert(called[C.what], C.n)
				end
				waitFor(12, function()
					heals(kai)
					return g.call == nil
				end)
			end
			g.told.seen1, g.told.seen2, g.told.seen3 = true, true, true
			for stage, k in { 0.7, 0.42, 0.15 } do
				toHealth(boss, k)
				waitFor(20, function()
					heals(kai)
					return (boss.phase or 1) == stage + 1 and not room.holdUntil
				end)
			end
			check(boss.phase == 4, "to its last stage", boss.phase)
			-- (counted from its first moment in there: the picture before it is not part of it)
			local from = waitFor(20, function()
				heals(kai)
				return not room.holdUntil and g.since[4] or nil
			end) or clock()
			local blows = 0
			waitFor(120, function()
				heals(kai)
				if clock() - from >= blows * 0.5 then
					blows += 1
					strike(boss.m, boss.maxHp * 0.0005, kai.life, "blow")
				end
				return g.ready
			end)
			local took = if g.ready then clock() - from else nil
			print(string.format("        %s: %d blows in %.1f s", pick or "nobody was asked", blows, took or -1))
			t.wait(0.5)
			strike(boss.m, 1, kai.life, "blow")
			waitFor(20, function()
				return inst.done
			end)
			check(inst.state == "won", "and it is won", inst.state)
			clear(kai)
			return took, called
		end
		local function mean(list: { number }): number
			local n = 0
			for _, v in list do
				n += v
			end
			return n / math.max(1, #list)
		end
		local plain, n0 = shout(nil)
		local all, n1 = shout("te_all")
		local alone, n2 = shout("te_alone")
		if plain and all and alone then
			print(string.format("        the shout is full after %.1f s; with everybody %.1f s; with nobody %.1f s", plain, all, alone))
			check(math.abs(all / plain - 0.5) < 0.08, "te_all: the shout fills twice as fast", all / plain)
			check(math.abs(alone / plain - 1) < 0.08, "te_alone: the shout is as it was", alone / plain)
			print(string.format("        blows it calls: %s; everybody %s; nobody %s", table.concat(n0.blows, " "), table.concat(n1.blows, " "), table.concat(n2.blows, " ")))
			print(string.format("        steps it calls: %s; everybody %s; nobody %s", table.concat(n0.far, " "), table.concat(n1.far, " "), table.concat(n2.far, " ")))
			check(#n0.blows >= 3 and #n0.far >= 3 and #n2.blows >= 3 and #n2.far >= 3, "each of them heard three times and more")
			check(math.abs(mean(n0.blows) - mean(n2.blows) - End.TUNE.help.blows) < 0.01, "te_alone: fewer blows", mean(n2.blows))
			check(mean(n2.far) <= mean(n0.far) - 4, "te_alone: fewer steps", mean(n2.far))
			local least = math.huge
			for _, n in n2.blows do
				least = math.min(least, n)
			end
			check(least >= 2, "and never a number too small to be one", least)
			check(mean(n1.blows) == mean(n0.blows) and mean(n1.far) == mean(n0.far), "te_all: the numbers are as they were")
		end
		came(nil)
	end

	-- HOW LONG IT TAKES. The live fight, played out by Hunters who hit as hard as a dressed Hunter does (`hits`: a
	-- second of it, from tests/scaling_rig's live blows and tests/class_trial_odds' hands, both kept here as
	-- numbers) and who do what it says four times out of five. Nobody can fall: this is about time, not about odds
	if want("pace") then
		print("8. how long it takes")
		if whatIf then
			Arc.gates.measure_5.trial.hp = whatIf
		end
		local function pace(label: string, hits: number, close: boolean, two: boolean): number?
			came(nil)
			clear(kai)
			clear(mira)
			local who = { kai }
			local inst = open(kai)
			if two and inst then
				t.walk(mira)
				kai.call("crewInvite", { userId = mira.p.UserId })
				mira.call("crewRespond", { userId = kai.p.UserId, accept = true })
				local j = mira.call("battleJoin", { host = kai.p.UserId, carried = true })
				check(j and j.ok, "Mira comes in after them", j and j.error)
				table.insert(who, mira)
				t.wait(1)
			end
			local boss = inst and meet(kai, inst)
			local g = boss and boss.finish
			if not g then
				check(false, "the fight opens for " .. label)
				return nil
			end
			local room = inst.rooms[2]
			local base = V.new(room.layout.center.X, room.layout.floorY + 3, room.layout.center.Z)
			local seed = 11
			local function luck(): number
				seed = seed * 48271 % 2147483647
				return seed / 2147483647
			end
			local from, last, stageAt, stages, call, lands, backAt = clock(), clock(), clock(), {}, nil, true, 0
			local phase, calls, right = 1, 0, 0
			for i, w in who do
				t.put(w.p, g.at + V.new(i * 6 - 9, 3, 16))
			end
			while not inst.done and clock() - from < 3000 do
				t.wait(0.2)
				local now = clock()
				local dt = now - last
				last = now
				for _, w in who do
					heals(w)
				end
				if (boss.phase or 1) ~= phase then
					stages[phase], stageAt, phase = now - stageAt, now, boss.phase
				end
				if D.hpOf(boss.m) <= 0 then
					break
				end
				local C = g.call
				if C ~= call then
					call = C
					if C then
						calls += 1
						lands = luck() < 0.8
						for i, w in who do
							if C.what == "far" and lands then
								t.put(w.p, g.at + V.new(i * 6 - 9, 3, C.n + 4))
							elseif C.what == "ring" then
								t.put(w.p, C.at + V.new(if lands == (i <= C.n) then i * 3 else 26 + i * 3, 3, 0))
							end
						end
						backAt = if C.what ~= "blows" and close then math.huge else 0
					else
						for i, w in who do
							t.put(w.p, g.at + V.new(i * 6 - 9, 3, 16))
						end
						backAt = if backAt == math.huge then now + 1 else 0
					end
				end
				if g.slide and not g.slide.answered then
					-- (up to the high side: a second of running)
					g.slide.answered = true
					for i, w in who do
						t.put(w.p, g.at - g.slide.dir * 16 + V.new(i * 3, 3, 0))
					end
					backAt = math.max(backAt, now + 1)
				end
				local stop = room.holdUntil ~= nil or now < backAt or (C and C.what == "blows" and lands and C.got >= C.n)
				if not stop then
					for _, w in who do
						-- (one of their moves is gone: a little less of everything)
						local k = if g.taken[w.p] then 0.88 else 1
						k *= if (boss.m.exposedUntil or 0) > now then boss.m.exposeMult or 1 else 1
						if C and C.what == "blows" and lands and C.got >= C.n then
							break
						end
						strike(boss.m, math.max(1, hits * dt * k), w.life, "blow")
					end
				end
			end
			stages[phase] = clock() - stageAt
			local mins = (clock() - from) / 60
			right = g.right
			local out = {}
			for i = 1, 4 do
				out[i] = string.format("%.1f", (stages[i] or 0) / 60)
			end
			print(string.format("        %-34s %5.1f minutes   (its stages %s; %d of its %d calls right; its Health %.1f million, its blows %.0f)", label, mins, table.concat(out, " + "), right, calls, boss.maxHp / 1e6, boss.m.def.dmg))
			check(D.hpOf(boss.m) <= 0, label .. ": it goes down", D.hpOf(boss.m) / boss.maxHp)
			waitFor(20, function()
				return inst.done
			end)
			clear(kai)
			if two then
				clear(mira)
			end
			return mins
		end
		for _, q in PACE do
			for _, two in { false, true } do
				pace(q[1] .. (if two then ", two of them" else ", alone"), q[2], q[3], two)
			end
		end
	end
	End.after = before
end)
