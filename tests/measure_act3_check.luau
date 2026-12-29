--[[
	KINGS WITHOUT WORLDS, PLAYED (Games/BitLeveling/MeasureKings, server/HunterLive/Measure/Kings and Plumb): act 3 of
	the Monarchs against the Measure, from the roof to the piece of a crown, on the live server.
	  1. who gets it: whoever has brought the Auditor down, and whose roof it is: the Monarch they beat most often
	  2. trusted, alone: the card, the choice, the way in, three halls with it beside you, the Plumb Line (its lines
	     cut the floor in halves, quarters; each marked first; no blow is a whole bar; a guard doesn't stop one), the
	     pin on your ally cut loose, the last tenth, the piece for the class, the title, the crown piece on a card
	  3. made to pay: it fights for itself in the last room, and its blows are marked too
	  4. sent away: it is the third hall; it yields; at the end the pin is for you
	  5. with a friend, and the raid as often as you like; the four worlds; the mod menu's row
	  6. the invasion: a win is counted, and it has another first line for whoever knows it
	Run: lune run tests/measure_act3_check          (part=trust | pay | away | two | menu | worlds)
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local only = nil
for _, a in process.args do
	only = string.match(a, "^part=(.+)$") or only
end
Rig.run("measure_act3_check", { maxSeconds = 60000, hunters = { { "Kai", 711, 6, "fighter" }, { "Mira", 712, 6, "mage" }, { "Noa", 713, 5, "assassin" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local HL = S.HunterLive
	local D = HL.dungeons
	local Arc = t.h.require(t.h.sharedRoot.Games.BitLeveling.MeasureArc)
	local K = Arc.kings
	local Kings = t.h.require(t.h.serverRoot.HunterLive.Measure.Kings)
	local TUNE = t.h.require(t.h.serverRoot.HunterLive.Measure.Plumb).TUNE
	local kai, mira, noa = t.who[1], t.who[2], t.who[3]
	local clock = t.h.now
	local me = D.classTrial.measure
	local function hum(w: any): any
		return w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function heal(w: any)
		local h = hum(w)
		if h then
			h.Health = h.MaxHealth
		end
	end
	local function healAll(inst: any)
		for _, x in t.who do
			if inst.players[x.p] == "in" then
				heal(x)
			end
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
	-- (a blow as HunterLive's hurt lands one)
	local function strike(m: any, amount: number, life: any): number
		local through = m.guard and m.guard(m, amount, false, life) or amount
		if through > 0 then
			m.hum.Health = math.max(0, m.hum.Health - through)
		end
		return through
	end
	local function fell(m: any, w: any)
		m.inertUntil = 0
		strike(m, m.hum.MaxHealth * 3, w.life)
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
	local function walk(w: any): any
		return me.kings.walking[w.p]
	end
	-- (swings its weapon where it stands, `n` times)
	local function swing(w: any, n: number)
		for _ = 1, n do
			local x = walk(w)
			x.blowId = (x.blowId or 0) + 1
			t.wait(0.3)
			heal(w)
		end
	end
	local function setUp(w: any, king: string?, pick: string?)
		local f = w.life.flags
		for _, k in K.ORDER do
			f["tk_with_" .. k] = nil
		end
		for _, p in K.PICKS do
			f[p] = nil
		end
		f.td_paid, f.tm_weighed = true, true
		w.life.history = w.life.history or {}
		w.life.history.td_page, w.life.history.tm_date = w.life.age - 1, w.life.age - 3
		if king then
			f["tk_with_" .. king] = true
		end
		if pick then
			f[pick] = true
		end
	end

	print("1. who gets it, and who comes")
	do
		if not K.LIVE then
			print("  (the act is still off: played here all the same)")
			K.LIVE = true
		end
		local function dealt(w: any): string?
			w.life.scheduled = {}
			S.Content.story.year(sim, w.life, sim.newReport())
			for _, s in w.life.scheduled do
				if string.sub(s.event, 1, 3) == "tk_" then
					return s.event
				end
			end
			return nil
		end
		check(dealt(kai) == nil, "nobody who hasn't paid the debt")
		for _, w in t.who do
			setUp(w)
		end
		check(dealt(kai) == "tk_roof_" .. K.FIRST, "after it: somebody on the roof, and the first is fixed", dealt(kai))
		check(dealt(noa) == nil, "not below S rank", dealt(noa))
		K.beat(kai.life, "isaura")
		K.beat(kai.life, "isaura")
		K.beat(kai.life, "corrow")
		check(dealt(kai) == "tk_roof_isaura", "it is the one you have beaten most often", dealt(kai))
	end

	-- the card of where they are (the Hunter record's button), and through the door
	local function goIn(w: any, card: string?): any
		t.walk(w)
		w.life.pending = nil
		local r = w.call("hwMeasure", { act = 3 })
		check(r and r.ok and w.life.pending == (card or w.life.pending), "the button has its card", (r and r.error or "") .. " " .. tostring(w.life.pending))
		w.card = w.life.pending
		local c = w.call("choose", { index = 1 })
		if not (c and c.ok and w.life.battle) then
			check(false, "the card opens its Gate", c and c.error)
			return nil
		end
		if not D.of(w.p) then
			HL.enterDungeon(w.p, w.session)
		end
		t.wait(1)
		local inst = D.of(w.p)
		check(inst ~= nil and inst.storyDef ~= nil, "and you are standing in it", inst and inst.story)
		return inst
	end
	local function finished(room: any, inst: any, i: number): boolean
		return inst.at > i or room.state == "cleared" or inst.done == true
	end
	local function wakes(w: any, inst: any, i: number): any
		local room = inst.rooms[i]
		t.put(w.p, room.layout.center + V.new(0, 3, 4))
		waitFor(16, function()
			heal(w)
			return room.trial and room.trial.fromT
		end)
		check(room.trial ~= nil and room.trial.fromT ~= nil, "hall " .. i .. " wakes: " .. tostring(inst.storyDef.stages[i].goal), room.state)
		return room, room.trial or {}
	end
	local function ground(room: any, at: any): any
		return V.new(at.X, room.layout.floorY + 3, at.Z)
	end
	-- (what is left of a hall's foes, felled as they come)
	local function clean(w: any, inst: any, i: number)
		local room = inst.rooms[i]
		for _ = 1, 200 do
			healAll(inst)
			for _, m in alive(room) do
				if i == 3 then
					t.put(w.p, ground(room, m.model.PrimaryPart.Position))
					t.wait(0.1)
				end
				fell(m, w)
			end
			t.wait(0.3)
			if finished(room, inst, i) then
				return
			end
		end
	end

	-- ── the halls ──
	local function carry(w: any, inst: any)
		local room, T = wakes(w, inst, 1)
		if not T.left then
			return
		end
		check(#T.left == Kings.CARRY.n, "four things are left", #T.left)
		local far = 99
		for _, it in T.left do
			far = math.min(far, (V.new(it.at.X, 0, it.at.Z) - V.new(T.mid.X, 0, T.mid.Z)).Magnitude)
		end
		check(far > Kings.CARRY.ring + 4, "none of them lies where it belongs", far)
		local it = T.left[1]
		t.put(w.p, ground(room, it.at))
		waitFor(3, function()
			heal(w)
			return it.by
		end)
		check(it.by == w.p, "walk up to one and it comes with you")
		t.wait(0.3)
		check((it.parts[1].p.Position - it.at).Magnitude > 4, "over your head", it.parts[1].p.Position.Y)
		t.put(w.p, ground(room, T.mid))
		waitFor(3, function()
			heal(w)
			return it.home
		end)
		check(it.home == true and T.home == 1, "in the ring it has its color again", T.home)
		for _, x in T.left do
			if not x.home then
				t.put(w.p, ground(room, x.at))
				waitFor(4, function()
					heal(w)
					return x.by == w.p
				end)
				t.put(w.p, ground(room, T.mid))
				waitFor(4, function()
					heal(w)
					return x.home
				end)
			end
		end
		check(T.home == 4, "all four", T.home)
		for _ = 1, 80 do
			-- (what the Monarch does about the ones still standing)
			heal(w)
			t.wait(0.1)
		end
		clean(w, inst, 1)
		check(finished(room, inst, 1), "and the hall is done when nothing stands", tostring(T.sent) .. "/" .. tostring(T.want))
	end
	local function hang(w: any, inst: any)
		local room, T = wakes(w, inst, 2)
		if not T.hung then
			return
		end
		check(#T.hung == Kings.HANG.n, "its people hang on five lines", #T.hung)
		local h = T.hung[1]
		t.put(w.p, ground(room, h.at + V.new(3, 0, 0)))
		t.wait(0.6)
		swing(w, 2)
		check(h.hits == 2 and not h.cut, "a blow at its foot counts", h.hits)
		me.cast(inst, w.p, { id = "a", name = "A", kind = "aoe", radius = 12 })
		t.wait(0.4)
		check(h.hits == 4 and h.cut == true and T.down == 1, "a move counts double, and the line is cut", h.hits)
		for _, x in T.hung do
			if not x.cut then
				t.put(w.p, ground(room, x.at + V.new(3, 0, 0)))
				t.wait(0.6)
				swing(w, Kings.HANG.blows)
				t.wait(0.3)
			end
		end
		check(T.down == #T.hung, "all of them are down", T.down)
		clean(w, inst, 2)
		check(finished(room, inst, 2), "and that hall is done", tostring(T.sent) .. "/" .. tostring(T.want))
	end
	local function cut(w: any, inst: any)
		local room, T = wakes(w, inst, 3)
		if not T.normal then
			return
		end
		local m = waitFor(8, function()
			heal(w)
			return alive(room)[1]
		end)
		if m then
			local at = m.model.PrimaryPart.Position
			local side = if (at - T.at):Dot(T.normal) >= 0 then 1 else -1
			t.put(w.p, ground(room, T.at - T.normal * side * 8))
			t.wait(0.1)
			local over = strike(m, m.hum.MaxHealth * 0.2, w.life)
			t.put(w.p, ground(room, T.at + T.normal * side * 8))
			t.wait(0.1)
			local here = strike(m, m.hum.MaxHealth * 0.2, w.life)
			check(over < here * 0.1, "no blow gets over the line", string.format("%.0f against %.0f", over, here))
		else
			check(false, "somebody stands in the third hall", 0)
		end
		local n0 = #t.h.pushes
		local moves = T.moves
		waitFor(Kings.CUT.every + 4, function()
			heal(w)
			return T.moves > moves
		end)
		t.wait(Kings.CUT.warn + 0.3)
		local soon = nil
		for _, p in sent(n0, w, "telegraph") do
			if p.shape == "line" and p.source == "hazard" then
				soon = p.time
			end
		end
		check(T.moves > moves and soon and soon >= 0.9, "it moves, marked first", soon)
		clean(w, inst, 3)
		check(finished(room, inst, 3), "everybody on both sides, and the hall is done", tostring(T.fell) .. "/" .. tostring(T.want))
	end
	local function king(w: any, inst: any)
		local room, T = wakes(w, inst, 3)
		local m = T.m
		check(m ~= nil and m.model:GetAttribute("King") == inst.storyDef.king, "it stands in the third hall itself", m and m.model.Name)
		if not m then
			return
		end
		local h, big, hits, soon = hum(w), 0, 0, 9
		local n0 = #t.h.pushes
		for i = 1, 260 do
			heal(w)
			t.put(w.p, ground(room, room.layout.center + V.new(if (i // 40) % 2 == 0 then 14 else -14, 0, 16)))
			local was = h.Health
			t.wait(0.1)
			local lost = (was - h.Health) / h.MaxHealth
			if lost > 0.005 then
				big, hits = math.max(big, lost), hits + 1
			end
			if i == 130 then
				strike(m, D.hpOf(m) - m.hum.MaxHealth * 0.45, w.life)
			end
		end
		for _, p in sent(n0, w, "telegraph") do
			soon = math.min(soon, p.time)
			if process.env.SHOW then
				print("   ", p.shape, p.time, p.radius, p.inner, p.angle, p.width, p.at[1] - T.a.at.X, p.at[3] - T.a.at.Z, p.own)
			end
		end
		check((T.count or 0) >= 4 and hits >= 2, "it fights you with the blows of the street", string.format("%d moves, %d hits", T.count or 0, hits))
		check(big <= 0.4 and soon >= 0.9, "each marked first, none a whole bar", string.format("%.0f%%, %.2f s", big * 100, soon))
		strike(m, m.hum.MaxHealth * 4, w.life)
		check(D.hpOf(m) > 0 and T.yielded ~= nil, "it doesn't fall: it yields", D.hpOf(m))
		waitFor(12, function()
			heal(w)
			return finished(room, inst, 3)
		end)
		check(finished(room, inst, 3), "and lets you by", room.state)
	end

	-- ── the Plumb Line ──
	local function toBoss(w: any, inst: any): any
		local room = inst.rooms[#inst.rooms]
		for _ = 1, 100 do
			healAll(inst)
			if inst.boss and not room.holdUntil then
				return inst.boss
			end
			t.put(w.p, if inst.at >= #inst.rooms then room.layout.center + V.new(0, 3, 24) else inst.rooms[inst.at].layout.center + V.new(0, 3, 0))
			t.wait(0.5)
		end
		return inst.boss
	end
	local function plumb(w: any, inst: any, more: { any }?)
		local boss = toBoss(w, inst)
		local g = boss and boss.plumb
		check(g ~= nil and boss.own == "plumb", "the Plumb Line hangs there, and runs itself", boss and tostring(boss.own))
		if not g then
			return
		end
		local room = inst.rooms[#inst.rooms]
		local L = room.layout
		local all = { w }
		table.move(more or {}, 1, #(more or {}), 2, all)
		local pact = inst.storyDef.pact
		local a = nil
		if pact == "tk_away" then
			check(not inst.kingAlly or inst.kingAlly.gone, "nobody beside you: you sent it away")
		else
			a = waitFor(6, function()
				healAll(inst)
				local x = inst.kingAlly
				return x and x.room == room.index and x
			end)
			check(a and not a.gone and a.model.Parent ~= nil, "the Monarch stands in the last room", a and a.model.Name)
		end
		local n0 = #t.h.pushes
		-- stood in: its blows, in the open floor
		local h, big, hits, took = hum(w), 0, 0, 0
		local does: { [string]: boolean } = {}
		local ally0 = a and a.strikes or 0
		for i = 1, 420 do
			for k, x in all do
				heal(x)
				t.put(x.p, L.center + V.new(20 + k * 6 + (i // 40) % 3 * 6, 3, 14))
			end
			local was = h.Health
			t.wait(0.1)
			local lost = (was - h.Health) / h.MaxHealth
			if lost > 0.005 then
				big, hits, took = math.max(big, lost), hits + 1, took + lost
			end
			does[tostring(boss.m.model:GetAttribute("PlumbDoes"))] = true
		end
		local n = 0
		for _, id in { "drop", "stuck", "cut", "lanes", "bobs" } do
			n += if does[id] then 1 else 0
		end
		check(n == 5, "it drops, sticks, cuts, rules lanes and lets small ones fall", n)
		check(hits >= 3 and big <= 0.62 and w.life.alive, "no blow is a whole bar", string.format("%d, %.0f%% on average, %.0f%% the worst", hits, took / math.max(1, hits) * 100, big * 100))
		local soon, lines, ownMarks, kingMarks = 9, 0, 0, 0
		for _, p in sent(n0, w, "telegraph") do
			if p.own == "plumb" then
				soon = math.min(soon, p.time)
				ownMarks += 1
				lines += if p.shape == "line" then 1 else 0
			elseif type(p.own) == "string" and string.sub(p.own, 1, 5) == "king_" then
				kingMarks += 1
				soon = math.min(soon, p.time)
			end
		end
		check(ownMarks > 10 and lines >= 4 and soon >= 0.9, "each marked at least 0.9 s before", string.format("%d marks, %d lines, %.2f s", ownMarks, lines, soon))
		check((g.fell or 0) >= 1, "it comes straight down", g.fell)
		if a and pact == "tk_trust" then
			check(a.strikes > ally0, "the Monarch strikes it beside you", a.strikes)
		elseif a and pact == "tk_pay" then
			check(kingMarks >= 1, "the Monarch fights for itself, and marks its blows too", kingMarks)
		end
		-- a guard on a line
		g.nextAt, g.openUntil = clock() + 60, 0
		t.wait(3)
		n0 = #t.h.pushes
		local x = walk(w)
		healAll(inst)
		local broke0 = g.broke or 0
		me.kings.plumb.blows.cut(inst, room, boss, g, { { player = w.p, at = L.center + V.new(6, 0, 8) } }, 1)
		for _ = 1, 30 do
			local hit = nil
			for _, p in sent(n0, w, "telegraph") do
				hit = if p.shape == "line" and not hit then p else hit
			end
			if hit then
				local mid = V.new(hit.at[1] + hit.dir[1] * hit.length / 2, L.floorY + 3, hit.at[3] + hit.dir[3] * hit.length / 2)
				t.put(w.p, mid)
			end
			x.blocking, x.blockSince = true, clock() - 5
			t.wait(0.1)
			if (g.broke or 0) > broke0 then
				break
			end
		end
		check((g.broke or 0) > broke0 and x.blocking == false, "a guard doesn't stop a line: it's broken", g.broke)
		x.blocking = false
		-- quarters
		t.wait(1)
		g.nextAt = 0
		strike(boss.m, D.hpOf(boss.m) - boss.maxHp * 0.585, w.life)
		waitFor(12, function()
			healAll(inst)
			return boss.phase == 2 and not room.holdUntil
		end)
		check(boss.phase == 2, "at six tenths it cuts in quarters", boss.phase)
		-- the pin
		if a and pact == "tk_trust" then
			g.pinAt, g.nextAt, g.openUntil = clock(), 0, 0
			waitFor(20, function()
				healAll(inst)
				for k, y in all do
					t.put(y.p, L.center + V.new(30 + k * 5, 3, 30))
				end
				return g.held
			end)
			check(g.held and g.held.ally and a.pinned == true, "a line goes through your ally")
			if g.held then
				local at = g.held.at
				t.put(w.p, ground(room, at + V.new(4, 0, 0)))
				t.wait(0.5)
				swing(w, TUNE.pin.blows + 1)
				t.wait(0.4)
				check(g.held == nil and not a.pinned and a.saved == 1, "three blows at its foot, and it is loose", g.pinEnd)
				check((boss.m.exposedUntil or 0) > clock(), "and the Plumb Line stands open")
			end
			-- (and left there: out for a while, and back)
			g.pinAt, g.nextAt, g.openUntil = clock(), 0, 0
			waitFor(20, function()
				healAll(inst)
				t.put(w.p, L.center + V.new(-40, 3, 34))
				return g.held
			end)
			for _ = 1, math.ceil((TUNE.pin.hold + 1.5) * 10) do
				healAll(inst)
				t.put(w.p, L.center + V.new(-40, 3, 34))
				t.wait(0.1)
			end
			check((a.downUntil or 0) > clock(), "left on the line, it is out for a while", (a.downUntil or 0) - clock())
		elseif pact == "tk_away" then
			g.pinAt, g.nextAt, g.openUntil = clock(), 0, 0
			t.put(w.p, L.center + V.new(24, 3, 20))
			waitFor(20, function()
				healAll(inst)
				return g.held
			end)
			local root = w.p.Character:FindFirstChild("HumanoidRootPart")
			check(g.held and g.held.player == w.p and root.Anchored == true, "nobody beside you: the line is for you")
			swing(w, TUNE.pin.blows + 1)
			t.wait(0.3)
			check(g.held == nil and root.Anchored == false, "three blows, and you're loose", g.pinEnd)
		end
		-- the last tenth
		t.wait(1)
		strike(boss.m, D.hpOf(boss.m) - boss.maxHp * 0.095, w.life)
		waitFor(12, function()
			healAll(inst)
			return g.swinging
		end)
		check(g.swinging == true, "in the last tenth it swings", boss.phase)
		strike(boss.m, boss.maxHp, w.life)
		check(D.hpOf(boss.m) > 0, "nothing brings it down before it has", D.hpOf(boss.m))
		check(waitFor(20, function()
			healAll(inst)
			return g.snapped
		end), "then its line snaps, and it lies open", g.snapped)
	end
	local function down(w: any, inst: any)
		healAll(inst)
		t.wait(0.2)
		if not inst.boss then
			check(false, "there is a boss to bring down")
			return
		end
		fell(inst.boss.m, w)
		waitFor(15, function()
			return inst.done
		end)
		check(inst.done and inst.state == "won", "the Plumb Line falls, and it is won", inst.state)
		t.wait(1.5)
	end
	local function has(w: any, class: string, stars: number): boolean
		return table.find(w.life.stash or {}, string.format("w_%s_%d", K.ARM[class], stars)) ~= nil
	end
	-- straight through the halls up to `last`
	local function rush(w: any, inst: any, last: number)
		for i = 1, last do
			for _ = 1, 260 do
				healAll(inst)
				local room = inst.rooms[i]
				if finished(room, inst, i) then
					break
				end
				local T = room.trial
				local at = room.layout.center
				if T and T.left then
					for _, it in T.left do
						if it.by == w.p then
							at = T.mid
							break
						elseif not it.home then
							at = it.at
						end
					end
				elseif T and T.hung then
					for _, h in T.hung do
						at = if not h.cut then h.at + V.new(2, 0, 0) else at
					end
				elseif T and T.normal and alive(room)[1] then
					at = alive(room)[1].model.PrimaryPart.Position
				end
				t.put(w.p, ground(room, at))
				walk(w).blowId = (walk(w).blowId or 0) + 1
				t.wait(0.25)
				for _, m in alive(room) do
					fell(m, w)
				end
			end
			check(finished(inst.rooms[i], inst, i), "through hall " .. i, inst.storyDef.stages[i].goal)
		end
	end

	if only == nil or only == "trust" then
		print("2. trusted, alone")
		setUp(kai)
		kai.life.flags.tk_filmed, kai.life.flags.tk_plumbed = nil, nil
		t.walk(kai)
		local r = kai.call("hwMeasure", { act = 3 })
		check(r and r.ok and kai.life.pending == "tk_roof_isaura", "the button brings the roof", (r and r.error or "") .. tostring(kai.life.pending))
		kai.call("choose", { index = 1 })
		check(kai.life.flags.tk_trust == true and kai.life.flags.tk_with_isaura == true, "the choice is kept, and who it was")
		clear(kai)
		local n0 = #t.h.pushes
		local inst = goIn(kai, "tk_door")
		if inst then
			check(inst.theme == "kw_isaura" and #inst.rooms == 4 and inst.storyDef.pact == "tk_trust", "her finished world: three halls and the last", tostring(inst.theme) .. " " .. #inst.rooms)
			local film = 0
			for _, p in sent(n0, kai, "cine") do
				film += if p.kind == "measureRoof" then 1 else 0
			end
			check(film == 1 and kai.life.flags.tk_filmed == true, "the roof is filmed, once", film)
			carry(kai, inst)
			local a = inst.kingAlly
			check(a and not a.gone and a.strikes > 0 and table.find(HL.npcs.monsters, a.m) == nil, "it walked with you and struck, and nothing of yours can hit it", a and a.strikes)
			hang(kai, inst)
			cut(kai, inst)
			plumb(kai, inst)
			down(kai, inst)
			check(has(kai, "fighter", K.STARS), "its piece for the class", table.concat(kai.life.stash or {}, " "))
			check(kai.life.flags.title_off_the_line == true and kai.life.flags.tk_plumbed == true, "the title, and the act is done")
			clear(kai)
			kai.life.scheduled = {}
			S.Content.story.year(sim, kai.life, sim.newReport())
			local piece = false
			for _, s in kai.life.scheduled do
				piece = piece or s.event == "tk_piece_isaura"
			end
			check(piece, "and the year after: a piece of her crown")
			check(K.greets(kai.life, "isaura") == K.KINGS.isaura.says.later and K.greets(kai.life, "corrow") == nil, "she has another first line for you in the next invasion")
		end
		clear(kai)
	end
	if only == nil or only == "pay" then
		print("3. made to pay")
		kai.life.flags.tk_plumbed = nil
		setUp(kai, "corrow", "tk_pay")
		local inst = goIn(kai, "tk_door")
		if inst then
			check(inst.theme == "kw_corrow" and inst.storyDef.pact == "tk_pay", "his finished world", inst.theme)
			rush(kai, inst, 3)
			check(inst.kingAlly == nil, "nobody walks with you")
			plumb(kai, inst)
			down(kai, inst)
		end
		clear(kai)
	end
	if only == nil or only == "away" then
		print("4. sent away")
		kai.life.flags.tk_plumbed = nil
		setUp(kai, "marrowen", "tk_away")
		local inst = goIn(kai, "tk_door")
		if inst then
			check(inst.storyDef.stages[3].goal == "king", "the third hall is its own", inst.storyDef.stages[3].goal)
			rush(kai, inst, 2)
			king(kai, inst)
			plumb(kai, inst)
			down(kai, inst)
		end
		clear(kai)
	end
	if only == nil or only == "two" then
		print("5. the raid, with a friend")
		setUp(kai, "saverne", "tk_trust")
		setUp(mira)
		kai.life.flags.tk_plumbed = true
		clear(kai)
		clear(mira)
		t.walk(mira)
		kai.call("crewInvite", { userId = mira.p.UserId })
		mira.call("crewRespond", { userId = kai.p.UserId, accept = true })
		local wins = tonumber(kai.life.flags.tk_wins) or 0
		local before = 0
		for s = K.STARS, K.BEST do
			before = if has(kai, "fighter", s) then s else before
		end
		local inst = goIn(kai, "tk_again")
		check(inst and inst.story == "measure_3r", "afterwards the button opens the raid", kai.card)
		if inst then
			local r = mira.call("battleJoin", { host = kai.p.UserId, carried = true })
			check(r and r.ok and r.dungeon, "Mira goes in after them", r and r.error)
			t.wait(1)
			t.put(mira.p, inst.rooms[1].layout.center + V.new(5, 3, 0))
			rush(kai, inst, 3)
			plumb(kai, inst, { mira })
			down(kai, inst)
			check((tonumber(kai.life.flags.tk_wins) or 0) == wins + 1, "a win more", kai.life.flags.tk_wins)
			check(has(kai, "fighter", if before == 0 then K.STARS else math.min(before + 1, K.BEST)), "a star more on the piece", table.concat(kai.life.stash or {}, " "))
			check(has(mira, "mage", K.STARS), "and the friend has one for their own class", table.concat(mira.life.stash or {}, " "))
		end
		clear(kai)
		clear(mira)
	end
	if only == nil or only == "worlds" then
		print("6. the four worlds, and the street")
		local seen: { [string]: boolean } = {}
		local n = 0
		for hour = 0, 7 do
			local d = K.shape(table.clone(Arc.gates.measure_3r), kai.life, hour * 3600)
			if not seen[d.theme] then
				seen[d.theme] = true
				n += 1
			end
		end
		check(n == 4, "the raid goes round all four worlds", n)
		local was = tonumber(kai.life.flags.beat_saverne) or 0
		K.beat(kai.life, "saverne")
		check(kai.life.flags.beat_saverne == was + 1, "a win over a Monarch in the street is counted")
	end
	if only == nil or only == "menu" then
		print("7. the mod menu")
		S.Config.admin = S.Config.admin or {}
		S.Config.admin.users = S.Config.admin.users or {}
		table.insert(S.Config.admin.users, kai.p.UserId)
		t.walk(kai)
		clear(kai)
		local function op(to: string, pact: string?): string?
			t.wait(1.5)
			local r = kai.call("admin", { op = "measure", act = 3, to = to, pact = pact })
			return if r and r.ok then nil else tostring(r and r.error)
		end
		local err = op("card")
		check(err == nil and string.sub(tostring(kai.life.pending), 1, 8) == "tk_roof_", "THE CARD: the roof is up", err or kai.life.pending)
		for _, pact in { "trust", "pay", "away" } do
			err = op("halls", pact)
			local inst = D.of(kai.p)
			check(err == nil and inst and inst.story == "measure_3" and inst.storyDef.pact == "tk_" .. pact, "THE HALLS: " .. pact, err or (inst and inst.storyDef.pact))
		end
		err = op("boss")
		local inst = D.of(kai.p)
		check(err == nil and inst and inst.at == #inst.rooms, "THE PLUMB LINE: straight to it", err)
		local boss = inst and toBoss(kai, inst)
		check(boss and boss.own == "plumb" and boss.plumb ~= nil, "and it runs itself there too", boss and boss.own)
		err = op("raid")
		inst = D.of(kai.p)
		check(err == nil and inst and inst.story == "measure_3r", "THE RAID, out of the one Gate and into the next", err)
		clear(kai)
	end
end)
