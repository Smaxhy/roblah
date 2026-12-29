--[[
	THE CLIMB, PLAYED (Games/BitLeveling/MeasureClimb, server/HunterLive/Measure): the floors of act 4 of the
	Monarchs against the Measure, on the live server.
	  1. who gets it: whoever has done act 3 and has a crown; never before
	  2. alone, from the card to the top: each floor from the Hunter record, its flight, whoever stands on the
	     landing, the camp half way, the title, and what is at the top
	  3. what is asked there works, is marked first, and ends nobody who stands in it:
	       the Weigher, Risen    half the floor turned over: what hits you there comes off its bar
	       the Auditor, Risen    only the last blow of a string counts
	       Long and Short        apart they can be hurt, together they can't; one bar; the calls
	       the Empty Crown       only in the lamp's light; your Ultimate dropped after three blows; the warm light
	       the Gatewright        stone in front; a Gate brings you out behind it; one under you; the floor goes
	  4. again, with a friend who has no crown and carries the lamp; the mod menu's row
	Run: lune run tests/measure_act4_check          (floor=1 to floor=5: only those; part=climb | two | menu)
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local only: any, part: string? = nil, nil
for _, a in process.args do
	part = string.match(a, "^part=(.+)$") or part
	local n = string.match(a, "^floor=(%d)$")
	if n then
		only = only or {}
		only[tonumber(n)] = true
	end
end
Rig.run("measure_act4_check", { maxSeconds = 60000, hunters = { { "Kai", 741, 6, "fighter" }, { "Mira", 742, 6, "mage" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local HL = S.HunterLive
	local D = HL.dungeons
	local Arc = t.h.require(t.h.sharedRoot.Games.BitLeveling.MeasureArc)
	local Climb = Arc.climb
	-- (a boss has one size: its Gate's and its scenes' are the same number, in every act)
	do
		local Scenes = t.h.require(t.h.sharedRoot.Games.BitLeveling.BossScenes)
		local seen, odd = {}, {}
		local function walk(node: any, deep: number)
			if type(node) ~= "table" or seen[node] or deep > 5 then
				return
			end
			seen[node] = true
			local kind, scale = node.bossKind, node.bossScale
			local scene = type(kind) == "string" and Scenes.bosses[kind]
			if scene and scale and scale ~= scene.scale then
				table.insert(odd, string.format("%s %s in its Gate, %s in its scenes", kind, tostring(scale), tostring(scene.scale)))
			end
			for _, v in node do
				walk(v, deep + 1)
			end
		end
		walk(Arc, 0)
		check(#odd == 0, "a boss of these acts has one size (" .. (if #odd == 0 then "all six" else table.concat(odd, "; ")) .. ")")
	end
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
	print("1. who gets it")
	do
		check(#Climb.FLOORS == 5, "five floors")
		if not Climb.LIVE then
			print("  (the act is still off: played here all the same)")
			Climb.LIVE = true
		end
		local f = kai.life.flags
		f.tm_told, f.tm_weighed, f.td_called, f.td_paid = true, true, true, true
		f["tk_with_" .. Arc.kings.FIRST] = true
		kai.life.history.tm_date, kai.life.history.td_page = kai.life.age - 3, kai.life.age - 2
		f.upgraded_3 = true
		check(not dealt(kai).tc_go_1, "nobody who hasn't done act 3")
		f.tk_trust, f.tk_plumbed, f.upgraded_3 = true, true, nil
		kai.life.history["tk_piece_" .. Arc.kings.FIRST] = kai.life.age - 1
		check(not dealt(kai).tc_go_1, "nobody without a crown")
		local r = kai.call("hwMeasure", { act = 4 })
		check(r and r.ok == false and kai.life.pending == nil, "and the button says no", r and r.error)
		f.upgraded_3 = true
		check(dealt(kai).tc_go_1 == true, "with one, the year after act 3 brings the stair")
		kai.life.history["tk_piece_" .. Arc.kings.FIRST] = kai.life.age
		check(not dealt(kai).tc_go_1, "though not in the same year")
		kai.life.history["tk_piece_" .. Arc.kings.FIRST] = kai.life.age - 1
		local v = HL.upgrades.view(kai.session)
		check(v.measure and v.measure.climb and v.measure.climb.at == "floor", "it stands on the Hunter record", v.measure and v.measure.climb and v.measure.climb.button)
		check(Climb.card({ flags = { tc_floor_1 = true } }, 3) == "tc_go_2" and Climb.card({ flags = { tc_floor_1 = true } }, 1) == "tc_again_1", "and only what is won can be climbed again")
		check(Climb.won({ flags = { tc_floor_1 = true, tc_floor_3 = true } }) == 1, "the floors are won one after another")
	end

	-- into floor n's boss room, past its flight
	local function up(n: number, w: any): any
		local floor = Climb.FLOORS[n]
		clear(w)
		t.walk(w)
		local r = w.call("hwMeasure", { act = 4 })
		check(r and r.ok and w.life.pending == "tc_go_" .. n, "the button opens its card", r and r.error or w.life.pending)
		w.call("choose", { index = 1 })
		t.wait(1)
		local inst = D.of(w.p)
		check(inst ~= nil and inst.story == floor.id, string.format("floor %d opens: %s", n, floor.name), w.life.pending)
		return inst
	end
	local function camp(w: any)
		clear(w)
		t.walk(w)
		local r = w.call("hwMeasure", { act = 4 })
		check(r and r.ok and w.life.pending == "tc_camp", "half way there's a camp", w.life.pending)
		w.call("choose", { index = 1 })
		t.wait(0.5)
		check(Climb.pick(w.life) == "tc_oil", "one job done there, and it is kept", Climb.pick(w.life))
	end
	local function flight(n: number, w: any, inst: any)
		local room = inst.rooms[1]
		t.put(w.p, room.layout.center + V.new(0, 3, 0))
		local worst = 1
		for _ = 1, 900 do
			local h = hum(w)
			worst = math.min(worst, h.Health / h.MaxHealth)
			heal(w)
			local T = room.trial
			local goal = Climb.FLOORS[n].hall.goal
			if goal == "names" and T and T.books and T.books[T.at] then
				t.put(w.p, T.books[T.at].at + V.new(3, 3, 0))
			end
			local all = alive(room)
			if goal == "order" then
				table.sort(all, function(a, b)
					return (a.trialNumber or a.number or 0) < (b.trialNumber or b.number or 0)
				end)
			end
			for i, m in all do
				if goal ~= "order" or i == 1 then
					m.inertUntil = 0
					strike(m, m.hum.MaxHealth * 3, w.life, "a" .. #t.h.pushes)
				end
			end
			t.wait(0.3)
			if room.state == "cleared" or inst.at > 1 then
				break
			end
		end
		check(room.state == "cleared" or inst.at > 1, string.format("its flight is done (%s)", Climb.FLOORS[n].hall.goal), room.state)
		check(w.life.alive and not inst.done, "and nobody ended on it", worst)
	end
	local function meet(w: any, inst: any): any
		local room = inst.rooms[2]
		t.put(w.p, room.layout.near + V.new(0, 3, 0))
		local boss = waitFor(30, function()
			heal(w)
			if not inst.boss then
				t.put(w.p, room.layout.center + V.new(0, 3, 12))
			end
			return inst.boss
		end)
		check(boss ~= nil and boss.own == Climb.FLOORS[inst.storyDef.floor].own, "and there it stands", boss and boss.name)
		waitFor(20, function()
			heal(w)
			return not room.holdUntil
		end)
		return boss
	end
	local function fits(n0: number, w: any, room: any): (number, number)
		local n, soon = 0, 9
		for _, p in marks(n0, w) do
			n += 1
			soon = math.min(soon, tonumber(p.time or p.after or p.t) or 9)
		end
		return n, soon
	end
	-- let it do as it likes for a while, `each` asked all the time
	local function live(w: any, inst: any, secs: number, each: (() -> any)?): number
		local low = 1
		for _ = 1, math.floor(secs / 0.1) do
			local h = hum(w)
			low = math.min(low, h.Health / h.MaxHealth)
			if h.Health / h.MaxHealth < 0.5 then
				heal(w)
			end
			if inst.done or (each and each() == "stop") then
				break
			end
			t.wait(0.1)
		end
		return low
	end
	local function toHealth(boss: any, k: number)
		boss.m.hum.Health = boss.maxHp * k
	end
	local function finish(w: any, inst: any, boss: any, what: string)
		live(w, inst, 60, function()
			strike(boss.m, boss.maxHp * 0.01, w.life, "a")
			return if D.hpOf(boss.m) <= 0 then "stop" else nil
		end)
		check(D.hpOf(boss.m) <= 0, "and then it goes down: " .. what, D.hpOf(boss.m))
		waitFor(20, function()
			return inst.done
		end)
		check(inst.done and inst.state == "won", "the floor is won", inst.state)
		local n = inst.storyDef.floor
		waitFor(3, function()
			return w.life.flags["tc_best_" .. n]
		end)
		check(w.life.flags["tc_best_" .. n] ~= nil, "and it is written down how long it took", w.life.flags["tc_best_" .. n])
	end

	local FIGHT: { [number]: (any, any, any, any) -> () } = {}
	FIGHT[1] = function(w, inst, room, boss)
		local q = boss.measureRule
		check(q and q.rule == "swapped", "a half of its floor turns over", q and q.rule)
		local edges = waitFor(25, function()
			heal(w)
			return q.side
		end)
		check(edges ~= nil, "marked first, and then it is", q.side)
		local into = q.at + q.right * (q.side * 22) + V.new(0, 3, 0)
		t.put(w.p, into)
		heal(w)
		local h0, b0 = hum(w).Health, boss.m.hum.Health
		local took = boss.m.struckInTurned(w.p, 100)
		check(took == 0 and boss.m.hum.Health < b0 and hum(w).Health == h0, "in there a blow of its own comes off its own bar", b0 - boss.m.hum.Health)
		local dull = strike(boss.m, 1000, w.life, "a")
		t.put(w.p, q.at - q.right * (q.side * 22) + V.new(0, 3, 0))
		local full = strike(boss.m, 1000, w.life, "a")
		check(dull < full * 0.3, "and your own from in there do little", string.format("%.0f, %.0f", dull, full))
		check(boss.m.struckInTurned(w.p, 100) == 100, "outside of it a blow is a blow")
		live(w, inst, 12)
		toHealth(boss, 0.12)
		finish(w, inst, boss, "the Weigher")
	end
	FIGHT[2] = function(w, inst, _room, boss)
		local ww = boss.measureRule.walking[w.p]
		ww.blowEnd = nil
		local early = strike(boss.m, 1000, w.life, "blow")
		ww.blowEnd = "light"
		local last = strike(boss.m, 1000, w.life, "blow")
		ww.blowEnd = nil
		check(early < last / 10, "the last blow of a string counts, and the ones before it hardly do", string.format("%.0f, %.0f", early, last))
		live(w, inst, 14)
		toHealth(boss, 0.12)
		finish(w, inst, boss, "the Auditor")
	end
	FIGHT[3] = function(w, inst, room, boss)
		local g = boss.twins
		local s = waitFor(5, function()
			return g.s
		end)
		check(s ~= nil and D.hpOf(s) > 0, "Short is there as well")
		if not s then
			return
		end
		local n0 = #t.h.pushes
		-- apart: either of them, and one bar
		g.at, g.shortAt = room.layout.center + V.new(-34, -3, 0), room.layout.center + V.new(34, -3, 0)
		g.nextJoin, g.whole = 1e9, false
		local b0 = boss.m.hum.Health
		local a = strike(boss.m, 1000, w.life, "a")
		local b1 = boss.m.hum.Health
		s.guard(s, 1000, false, w.life)
		check(a > 0 and b0 - b1 == a and boss.m.hum.Health < b1, "hurt either and both feel it", string.format("%.0f, %.0f", b0 - b1, b1 - boss.m.hum.Health))
		-- Short comes after you
		t.put(w.p, room.layout.center + V.new(38, 3, 30))
		local d0 = flat(g.shortAt, posOf(w))
		live(w, inst, 2.5)
		check(flat(g.shortAt, posOf(w)) < d0 - 6 or flat(g.shortAt, posOf(w)) < 14, "Short can be led", string.format("%.0f -> %.0f", d0, flat(g.shortAt, posOf(w))))
		local low = live(w, inst, 16)
		local n, soon = fits(n0, w, room)
		check(n > 8, "they strike, and every blow is marked first", string.format("%d marks, the shortest %.2f s", n, soon))
		check(w.life.alive and not inst.done, "standing still in it doesn't end anybody", low)
		-- together
		g.nextJoin = 0
		local joined = waitFor(20, function()
			heal(w)
			if not g.whole then
				g.shortAt = g.at + V.new(12, 0, 0)
				t.put(w.p, g.at + V.new(14, 6, 0))
			end
			return g.whole
		end)
		local dull = strike(boss.m, 1000, w.life, "a")
		check(joined and dull < a * 0.45, "let them stand together and a blow does a third", string.format("%.0f, %.0f", dull, a))
		live(w, inst, 6, function()
			return if not g.whole then "stop" else nil
		end)
		check(not g.whole and flat(g.at, g.shortAt) > 27, "they strike as one, and it throws them apart again", flat(g.at, g.shortAt))
		-- from half they trade
		toHealth(boss, 0.45)
		live(w, inst, 9)
		check(boss.phase == 2 and g.told.trade, "from half they have traded", boss.phase)
		toHealth(boss, 0.12)
		live(w, inst, 40, function()
			strike(boss.m, boss.maxHp * 0.01, w.life, "a")
			return if g.tenth then "stop" else nil
		end)
		check(g.tenth and D.hpOf(boss.m) > 0, "the last tenth: back to back", boss.phase)
		-- (does as they call, and isn't touched)
		heal(w)
		local mid, hurt = room.layout.center, 0
		local C = t.h.require(Files.Twins).TUNE.call
		for _ = 1, 170 do
			if g.seen10 then
				break
			end
			if g.call then
				t.put(w.p, V.new(mid.X, room.layout.floorY + 3, mid.Z + (if g.call == "LONG" then C.inner - 9 else C.inner + 16)))
			end
			t.wait(0.1)
			local h = hum(w)
			if h.Health < h.MaxHealth * 0.98 and g.call then
				hurt += 1
				heal(w)
			end
		end
		check(g.seen10 and hurt <= 1, "do as they call and nothing touches you", hurt)
		finish(w, inst, boss, "both of them")
		check(D.hpOf(s) <= 0, "and Short with him")
	end
	FIGHT[4] = function(w, inst, room, boss)
		local g = boss.empty
		check(g.lampAt ~= nil and g.mine.name ~= nil, "it has your Ultimate, and there's a lamp", g.mine and g.mine.name)
		local n0 = #t.h.pushes
		-- far from the lamp's light
		g.awayAt, g.mineAt = 1e9, 1e9
		t.put(w.p, V.new(g.lampAt.X, room.layout.floorY + 3, g.lampAt.Z))
		waitFor(3, function()
			return g.carrier == w.p
		end)
		check(g.carrier == w.p, "walk up to the lamp and you have it")
		local far = V.new(g.at.X + (if g.at.X > room.layout.center.X then -48 else 48), room.layout.floorY + 3, g.at.Z + g.face.Z * 40)
		t.put(w.p, far)
		t.wait(0.4)
		local dark = strike(boss.m, 1000, w.life, "a")
		t.put(w.p, g.at + g.face * 15 + V.new(0, 3, 0))
		t.wait(0.4)
		local lit = strike(boss.m, 1000, w.life, "a")
		check(dark < lit * 0.3, "in the dark a blow finds nobody, in the light it does", string.format("%.0f, %.0f", dark, lit))
		-- your Ultimate, stopped
		g.mineAt, g.nextAt = 0, 0
		local up1 = waitFor(6, function()
			heal(w)
			return g.raising
		end)
		check(up1 ~= nil, "it raises yours")
		for _ = 1, 3 do
			strike(boss.m, 10, w.life, "a")
			t.wait(0.2)
		end
		waitFor(1, function()
			return g.dropped
		end)
		check(g.dropped == 1 and not g.cast, "three blows from in the light and it drops it", g.dropped)
		-- and not stopped
		waitFor(6, function()
			heal(w)
			return clock() >= (g.openUntil or 0)
		end)
		g.mineAt, g.nextAt = 0, 0
		waitFor(6, function()
			heal(w)
			return g.raising
		end)
		waitFor(4, function()
			return g.cast
		end)
		check(g.cast == 1, "let it, and it comes down, marked", g.cast)
		g.mineAt, g.awayAt = 1e9, 0
		local at0 = g.at
		local low = live(w, inst, 14)
		check(flat(at0, g.at) > 10, "it steps out of the light", flat(at0, g.at))
		local n, soon = fits(n0, w, room)
		check(n > 8 and w.life.alive and not inst.done, "every blow is marked first, and standing still doesn't end anybody", string.format("%d, %.2f s, down to %.2f", n, soon, low))
		toHealth(boss, 0.45)
		waitFor(20, function()
			heal(w)
			return g.snuffed
		end)
		check(g.snuffed and g.carrier == nil or g.taken and g.taken > 1, "from half it blows the lamp out: it is lit again somewhere else", g.snuffed)
		local there = g.lampAt
		waitFor(4, function()
			heal(w)
			t.put(w.p, there + V.new(0, 3, 0))
			return g.carrier == w.p
		end)
		check(g.carrier == w.p, "and it can be fetched")
		toHealth(boss, 0.12)
		live(w, inst, 40, function()
			strike(boss.m, boss.maxHp * 0.03, w.life, "a")
			return if g.tenth then "stop" else nil
		end)
		check(g.tenth and D.hpOf(boss.m) > 0, "the last tenth: which of these are you?")
		waitFor(30, function()
			heal(w)
			if g.warm then
				t.put(w.p, g.warm + V.new(0, 3, 0))
			end
			return g.seen10
		end)
		check(g.right == 3 and not g.missed, "stand in the warm one, three times, and nothing touches you", string.format("%s right, %s wrong", tostring(g.right), tostring(g.missed)))
		finish(w, inst, boss, "the Crown")
	end
	FIGHT[5] = function(w, inst, room, boss)
		local g = boss.wright
		local n0 = #t.h.pushes
		g.dropAt, g.throughAt = 1e9, 1e9
		t.put(w.p, g.at + g.face * 16 + V.new(0, 3, 0))
		t.wait(0.3)
		g.openUntil = 0
		local front = strike(boss.m, 1000, w.life, "a")
		t.put(w.p, g.at - g.face * 15 + V.new(0, 3, 0))
		local back = strike(boss.m, 1000, w.life, "a")
		check(front < back * 0.45, "stone in front of it, none behind", string.format("%.0f, %.0f", front, back))
		t.put(w.p, room.layout.center + V.new(0, 3, 0))
		waitFor(20, function()
			heal(w)
			return #g.gates > 0
		end)
		check(#g.gates > 0, "it builds a Gate", #g.gates)
		local G = g.gates[1]
		if G then
			t.put(w.p, G.at + V.new(0, 3, 0))
			waitFor(3, function()
				return g.went
			end)
			local d = V.new(posOf(w).X - g.at.X, 0, posOf(w).Z - g.at.Z)
			check(g.went == 1 and d.Unit:Dot(g.face) < 0 and (g.openUntil or 0) > clock(), "walk into it and you are behind the one who built it, and it stands open", d.Magnitude)
		end
		-- one opens under you
		waitFor(20, function()
			heal(w)
			t.put(w.p, room.layout.center + V.new(3, 3, 3))
			return #g.gates > 0
		end)
		t.put(w.p, room.layout.center + V.new(3, 3, 3))
		g.dropAt, g.nextAt, g.openUntil = 0, 0, 0
		waitFor(6, function()
			heal(w)
			return g.fell
		end)
		local s = room.layout.size
		local p = posOf(w)
		check(g.fell == 1 and math.abs(p.X - room.layout.center.X) < s.X / 2 and math.abs(p.Z - room.layout.center.Z) < s.Y / 2 and p.Y > room.layout.floorY, "stay on the one it opens under you, and you come out of another: still in the room", string.format("%.0f %.0f %.0f", p.X, p.Y, p.Z))
		g.dropAt, g.throughAt, g.nextAt = 1e9, 0, 0
		waitFor(6, function()
			heal(w)
			return g.struck
		end)
		check(g.struck == 1, "it strikes into one, and out of all of them")
		local low = live(w, inst, 14)
		local n, soon = fits(n0, w, room)
		check(n > 8 and w.life.alive and not inst.done, "every blow is marked first, and standing still doesn't end anybody", string.format("%d, %.2f s, down to %.2f", n, soon, low))
		toHealth(boss, 0.45)
		live(w, inst, 12)
		check(boss.phase == 2 and #g.gates <= 4, "from half it builds faster, never more than four", #g.gates)
		toHealth(boss, 0.12)
		live(w, inst, 40, function()
			strike(boss.m, boss.maxHp * 0.03, w.life, "a")
			return if g.tenth then "stop" else nil
		end)
		check(g.tenth and #g.gates == 4 and D.hpOf(boss.m) > 0, "the last tenth: the floor goes, and four Gates stand", #g.gates)
		heal(w)
		waitFor(20, function()
			local q = g.gates[1]
			if q then
				t.put(w.p, q.at + V.new(0, 3, 0))
			end
			return g.seen10
		end)
		check(g.stood == 1 and not g.sank, "what stands in a Gate stays standing", g.stood)
		finish(w, inst, boss, "the Gatewright")
	end

	if part == nil or part == "climb" then
		print("2. alone, to the top")
		for n = 1, 5 do
			if only and not only[n] then
				kai.life.flags["tc_floor_" .. n] = true
				kai.life.flags.tc_oil = if n >= 2 then true else nil
				continue
			end
			print(string.format("floor %d", n))
			if n == 3 and not Climb.pick(kai.life) then
				camp(kai)
			end
			local inst = up(n, kai)
			if inst then
				check(inst.theme == "stairhall" and #inst.rooms == 2, "one flight of the stair, and a landing", inst.theme)
				flight(n, kai, inst)
				local boss = meet(kai, inst)
				if boss then
					FIGHT[n](kai, inst, inst.rooms[2], boss)
					check(kai.life.flags["tc_floor_" .. n] == true, "and it is theirs")
				end
			end
		end
		if not only then
			check(Climb.won(kai.life) == 5 and kai.life.flags.title_first_up == true, "all five, and a title", Climb.won(kai.life))
			clear(kai)
			check(dealt(kai).tc_top == true, "and there is something at the top")
			local v = HL.upgrades.view(kai.session)
			check(v.measure.climb.at == "again" and string.find(v.measure.climb.text, "floor 5 in ") ~= nil, "the best times stand on the Hunter record", v.measure.climb.text)
		end
	end
	if (part == nil or part == "two") and not only then
		print("3. again, with a friend who has no crown")
		for n = 1, 5 do
			kai.life.flags["tc_floor_" .. n] = true
		end
		kai.life.flags.tc_oil = true
		mira.life.flags.licensed = true
		clear(kai)
		clear(mira)
		t.walk(kai)
		t.walk(mira)
		kai.call("crewInvite", { userId = mira.p.UserId })
		mira.call("crewRespond", { userId = kai.p.UserId, accept = true })
		local r = kai.call("hwMeasure", { act = 4, floor = 4 })
		check(r and r.ok and kai.life.pending == "tc_again_4", "every floor that is won has a button of its own", kai.life.pending)
		kai.call("choose", { index = 1 })
		t.wait(1)
		local inst = D.of(kai.p)
		check(inst ~= nil and inst.story == "measure_4_4r", "the Empty Crown again, harder", inst and inst.story)
		if inst then
			local j = mira.call("battleJoin", { host = kai.p.UserId, carried = true })
			check(j and j.ok and j.dungeon, "Mira goes up after them", j and j.error)
			t.wait(1)
			t.put(mira.p, inst.rooms[1].layout.center + V.new(6, 3, 0))
			flight(4, kai, inst)
			local boss = meet(kai, inst)
			if boss then
				local room, g = inst.rooms[2], boss.empty
				t.put(kai.p, V.new(g.lampAt.X + 3, room.layout.floorY + 3, g.lampAt.Z))
				t.put(mira.p, V.new(g.lampAt.X - 5, room.layout.floorY + 3, g.lampAt.Z))
				g.carrier, g.noTake = nil, 0
				waitFor(3, function()
					return g.carrier
				end)
				check(g.carrier == mira.p, "whoever has no crown carries the lamp", g.carrier and g.carrier.Name)
				toHealth(boss, 0.12)
				live(kai, inst, 60, function()
					heal(mira)
					if g.warm then
						t.put(kai.p, g.warm + V.new(2, 3, 0))
						t.put(mira.p, g.warm + V.new(-2, 3, 0))
					end
					strike(boss.m, boss.maxHp * 0.03, kai.life, "a")
					return if g.seen10 then "stop" else nil
				end)
				check((g.right or 0) >= 4, "both of them stand in the warm light", string.format("%s right, %s wrong", tostring(g.right), tostring(g.missed)))
				finish(kai, inst, boss, "the Crown")
				check(mira.life.flags.tc_floor_4 == nil and mira.life.flags.tc_best_4 ~= nil, "Mira has the time, and not the floor", mira.life.flags.tc_best_4)
			end
		end
		clear(mira)
		clear(kai)
	end
	if (part == nil or part == "menu") and not only then
		print("4. the mod menu")
		S.Config.admin = S.Config.admin or {}
		S.Config.admin.users = S.Config.admin.users or {}
		table.insert(S.Config.admin.users, kai.p.UserId)
		t.walk(kai)
		clear(kai)
		local function op(to: string, floor: number?): string?
			t.wait(1.5)
			local r = kai.call("admin", { op = "measure", act = 4, to = to, floor = floor })
			return if r and r.ok then nil else tostring(r and r.error)
		end
		local err = op("card")
		check(err == nil and kai.life.pending == "tc_go_1", "THE CARD: the stair", err or kai.life.pending)
		for n = 1, 5 do
			err = op("boss", n)
			local inst = D.of(kai.p)
			check(err == nil and inst and inst.story == "measure_4_" .. n and inst.at == #inst.rooms, "straight to floor " .. n, err)
			local boss = inst and meet(kai, inst)
			check(boss ~= nil and boss.own == Climb.FLOORS[n].own, "and it runs itself there too", boss and boss.own)
		end
		err = op("raid", 5)
		local inst = D.of(kai.p)
		check(err == nil and inst and inst.story == "measure_4_5r", "AGAIN: the top floor", err)
		clear(kai)
	end
end)
