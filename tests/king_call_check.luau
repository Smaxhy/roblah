--[[
	ONE OF THE FOUR COMES WHEN YOU CALL (server/HunterLive/Measure/KingCall; Games/BitLeveling/MeasureEnd CALL), on the live
	server, in real Gates and in the street:
	  1. who may: only whoever let everybody go; once a UTC day; all four in their order, the one of the pact first
	  2. in a Gate, two of you: a boss has to be up; both see it come, hear it and see its blow; the boss loses a fixed
	     share of its full Health, what else is in the circle goes; then it is gone and nothing of it is left
	  3. twice on one day: no. After going out and coming back: no. The next day: yes, and it is the next one
	  4. it never lands the last blow, one of them a boss, and it waits for a boss that can't be hurt just now
	  5. how strong whoever called is changes nothing
	  6. not in a trial, an exam or a story's own Gate; and a refusal never costs the day
	  7. in the street: a smaller share of what a whole crowd is fighting, and never the one who is being fought
	  8. THE STONE IN THE PLAZA (HunterLive/LifeMarks, MeasureEnd.wall; how it is built: tests/end_wall_check): each of
	     the three endings has its line and your name on it, only you are told of it, it is there again after coming
	     back, the next life finds it too, and it stands in nobody's way
	  9. THE LAST STEP (Measure/init M.arrive; the film itself: tests/last_step_check): sent the first time into the last
	     Gate, with who came along that morning, never twice and never on the way into the raid
	Run: lune run tests/king_call_check          (part=gate | street | wall | step)
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local GateRig = require("./gate_rig")
local only = nil
for _, a in process.args do
	only = string.match(a, "^part=(.+)$") or only
end
Rig.run("king_call_check", { maxSeconds = 20000, hunters = { { "Kai", 761, 6, "fighter" }, { "Mira", 762, 6, "mage" }, { "Noa", 763, 6, "assassin" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local HL = S.HunterLive
	local D = HL.dungeons
	local Arc = t.h.require(t.h.sharedRoot.Games.BitLeveling.MeasureArc)
	local E, C = Arc.last, Arc.last.CALL
	local kai, mira = t.who[1], t.who[2]
	local tell = HL.upgrades.measure.call.tell
	local R = GateRig(t)
	t.h.befriend(kai.p.UserId, mira.p.UserId)
	-- (R.start gives everybody a new life: what the story wrote on the old one goes along)
	local function start(host: any, friends: { any }): any
		local kept = {}
		for _, w in t.who do
			kept[w] = {}
			for k, v in w.life.flags do
				if string.match(k, "^t[ek]_") then
					kept[w][k] = v
				end
			end
		end
		local inst = R.start(host, friends)
		for w, f in kept do
			for k, v in f do
				w.life.flags[k] = v
			end
		end
		return inst
	end
	-- (why not: by its words, so that no refusal passes for another)
	local WHY = { boss = "They only come for a boss.", today = "One of them was here today.", one = "One of them has been here for this one.", down = "It's nearly down.", yours = "This one is yours to do." }
	local function no(w: any, why: string, msg: string)
		local day = w.life.flags.te_call_day
		local r = w.call("hwKingCall", {})
		check(r and r.ok == false and type(r.error) == "string" and string.sub(r.error, 1, #WHY[why]) == WHY[why] and w.life.flags.te_call_day == day, msg .. ", and it costs no day", r and r.error)
	end
	local function out(...)
		for _, w in { ... } do
			if D.of(w.p) then
				D.leave(w.p)
			end
			local l = w.life
			l.battle, l.battleWith, l.battleDone, l.pending, l.run, l.queue = nil, nil, nil, nil, nil, {}
		end
		t.wait(1)
	end
	local function well()
		for _, w in t.who do
			local h = w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
			if h then
				h.Health = h.MaxHealth
			end
		end
	end
	-- (Gates that are yours to do)
	local GATES = { { "a rank exam", "rank_exam_D" }, { "a practice Gate", "practice_C" }, { "a class trial", "trial_1" }, { "an act of the Measure", "measure_1" } }
	local function call(w: any): any
		return w.call("hwKingCall", {})
	end
	local function seen(w: any, since: number, how: string): any
		for _, d in t.pushesTo(w.p, since) do
			if type(d) == "table" and d.fx == "kingCall" and d.how == how then
				return d
			end
		end
		return nil
	end
	local function said(w: any, since: number, line: string): boolean
		for _, d in t.pushesTo(w.p, since) do
			if type(d) == "table" and d.fx == "story" and d.line == (string.gsub(line, "{you}", kai.p.DisplayName)) then
				return true
			end
		end
		return false
	end
	local function kings(): number
		local n = 0
		for _, x in t.h.dm:GetService("Workspace"):GetDescendants() do
			if x:IsA("Model") and x:GetAttribute("King") and x:GetAttribute("Ally") then
				n += 1
			end
		end
		return n
	end

	print("1. who may")
	do
		local f = kai.life.flags
		f.te_free = nil
		local r = call(kai)
		check(r and r.ok == false, "nobody comes for a Hunter who let nobody go", r and r.error)
		t.wait(2.5)
		f.te_free = true
		f.tk_with_isaura = true
		local day = 86400 * 20000
		local order, life = {}, kai.life
		for n = 0, 4 do
			check(E.mayCall(life, day + n * 86400), "day " .. n .. ": one will come")
			table.insert(order, (E.caller(life, Arc.kings.ORDER, Arc.kings.king(life))))
			E.noteCall(life, false, day + n * 86400)
			check(not E.mayCall(life, day + n * 86400 + 86399), "and not a second time before midnight")
		end
		check(table.concat(order, " ") == "isaura marrowen saverne corrow isaura", "the one of the pact first, and then the others in turn", table.concat(order, " "))
		local id, skipped = E.caller(life, Arc.kings.ORDER, "isaura", "marrowen")
		check(id == "saverne" and skipped, "the one who is being fought steps back", id)
		for _, k in Arc.kings.ORDER do
			check(type(E.CALLS[k]) == "string" and #E.CALLS[k] < 80, k .. " has a line of its own, a short one")
		end
		check(C.boss <= 0.12 and C.crowd < C.boss, "a fixed share, with a ceiling")
		f.te_calls, f.te_call_day = nil, nil
	end

	if only == nil or only == "gate" then
		-- (a Gate like any other, straight to its boss)
		local function toBoss(inst: any, who: { any }): any
			if not R.toHall(inst, #inst.rooms, who) then
				return nil
			end
			for _ = 1, 200 do
				well()
				for i, w in who do
					t.put(w.p, inst.rooms[inst.at].layout.center + V.new(i * 6 - 9, 3, 12))
				end
				if inst.boss and inst.boss.m and not inst.rooms[inst.at].holdUntil then
					return inst.boss
				end
				t.wait(0.3)
			end
			return nil
		end
		print("2. in a Gate, the two of you")
		local inst = start(kai, { mira })
		check(inst ~= nil and inst.storyDef == nil, "a Gate like any other", inst and inst.kind)
		if not inst then
			return
		end
		no(kai, "boss", "with no boss up nobody comes")
		local boss = toBoss(inst, { kai, mira })
		check(boss ~= nil, "the boss is up")
		if not boss then
			return
		end
		tell(kai.p, kai.life)
		check(kai.p.Character:GetAttribute("KingCall") == "Isaura", "the slot knows whose turn it is", kai.p.Character:GetAttribute("KingCall"))
		local hum = boss.m.hum
		hum.Health = hum.MaxHealth
		-- (two of its own beside it, and one far off)
		local room = inst.rooms[inst.at]
		local c = room.layout.center
		local at = boss.m.model.PrimaryPart.CFrame.Position
		local near, far = {}, nil
		for i = 1, 3 do
			local ok, m = pcall(function()
				return HL.npcs.spawnMonster(4, V.new(at.X + (if i < 3 then i * 6 else 0), at.Y + 3, at.Z + (if i < 3 then 0 else C.circle + 30)), nil, nil, true)
			end)
			if ok and m then
				m.dungeon = boss.m.dungeon
				m.inertUntil = 0
				if i < 3 then
					table.insert(near, m)
				else
					far = m
				end
			end
		end
		local base = kings()
		local since = t.mark()
		local h0 = hum.Health
		local r = call(kai)
		check(r and r.ok and r.king == "isaura", "hold it: she comes", r and (r.error or r.king))
		check(kings() == base + 1, "she stands there", kings() - base)
		check(seen(kai, since, "come") and seen(mira, since, "come"), "both see the door")
		check(said(kai, since, E.CALLS.isaura) and said(mira, since, E.CALLS.isaura), "both hear her line")
		check(hum.Health == h0, "nothing has landed yet")
		local standsIn = false
		for _, x in inst.layout.model:GetDescendants() do
			if x:IsA("Model") and x:GetAttribute("King") == "isaura" then
				local p = x.PrimaryPart.CFrame.Position
				standsIn = math.abs(p.X - c.X) < room.layout.size.X / 2 - 3 and math.abs(p.Z - c.Z) < room.layout.size.Y / 2 - 3
			end
		end
		check(standsIn, "inside the room")
		no(kai, "today", "twice on one day: no")
		for _ = 1, 14 do
			well()
			t.wait(0.2)
			if hum.Health < h0 then
				break
			end
		end
		local took = (h0 - hum.Health) / hum.MaxHealth
		check(math.abs(took - C.boss) < 0.002, "her blow takes its share of the boss, all of it and no more", took)
		check(seen(kai, since, "blow") and seen(mira, since, "blow"), "both see it")
		local down = 0
		for _, m in near do
			down += if m.hum.Health <= 0 then 1 else 0
		end
		check(#near == 2 and down == 2, "what stood beside it is gone", down .. " of " .. #near)
		check(far and far.hum.Health > 0, "and what stood far off isn't")
		for _ = 1, 20 do
			well()
			t.wait(0.2)
		end
		check(seen(mira, since, "go") and kings() == base, "she goes home, and nothing of her is left", kings() - base)
		check(kai.p.Character:GetAttribute("KingCall") == nil, "and the slot says nothing more today", kai.p.Character:GetAttribute("KingCall"))

		print("3. out, and back in")
		mira.life.flags.te_free = true
		no(mira, "one", "one Monarch a boss: Mira's stays at home")
		out(mira, kai)
		-- (off the server and on again: a new Player, the same save)
		t.h.removePlayer(kai.p)
		t.wait(1)
		R.again(kai)
		check(E.friends(kai.life) and not E.mayCall(kai.life), "off the server and back: the day is still spent", kai.life.flags.te_call_day)
		inst = start(kai, {})
		boss = inst and toBoss(inst, { kai })
		check(boss ~= nil, "another Gate, another boss")
		if not boss then
			return
		end
		no(kai, "today", "the same day: still no")
		kai.life.flags.te_call_day -= 1

		print("4. the last blow is yours")
		hum = boss.m.hum
		hum.Health = hum.MaxHealth * 0.03
		no(kai, "down", "for a boss that is nearly down nobody comes")
		hum.Health = hum.MaxHealth * 0.07
		-- (it can't be hurt for two seconds: the blow waits)
		local guard, shut = boss.m.guard, true
		boss.m.guard = function(...)
			if shut then
				return 0, true
			end
			return hum.MaxHealth * 5 -- (an opening that makes every blow count for far more)
		end
		r = call(kai)
		check(r and r.ok and r.king == "marrowen", "the next day it is the next one", r and (r.error or r.king))
		for _ = 1, 12 do
			well()
			t.wait(0.2)
		end
		check(hum.Health > hum.MaxHealth * 0.069, "its shield is up: she waits")
		shut = false
		for _ = 1, 10 do
			well()
			t.wait(0.2)
		end
		check(hum.Health > 0 and hum.Health < hum.MaxHealth * 0.03, "and then it lands, and leaves the last of it to you", hum.Health / hum.MaxHealth)
		boss.m.guard = guard
		out(kai)

		print("5. whoever calls")
		-- (the same share, from the same boss, for a Hunter with nothing on)
		local function share(w: any): number
			local i = start(w, {})
			local b = i and toBoss(i, { w })
			if not b then
				return -1
			end
			b.m.guard = function(_m: any, n: number)
				return n
			end
			b.m.hum.Health = b.m.hum.MaxHealth
			w.life.flags.te_call_day = nil
			local q = call(w)
			if not (q and q.ok) then
				return -2
			end
			for _ = 1, 14 do
				well()
				t.wait(0.2)
				if b.m.hum.Health < b.m.hum.MaxHealth then
					break
				end
			end
			return 1 - b.m.hum.Health / b.m.hum.MaxHealth
		end
		local a = share(kai)
		out(kai)
		local gear, stats = kai.life.gear, kai.life.stats
		kai.life.gear = {}
		kai.life.stats = table.clone(stats)
		for k, v in kai.life.stats do
			if type(v) == "number" then
				kai.life.stats[k] = 5
			end
		end
		local b = share(kai)
		kai.life.gear, kai.life.stats = gear, stats
		check(math.abs(a - C.boss) < 0.002 and math.abs(a - b) < 0.002, "takes the same out of it, well armed or with bare hands", a .. " " .. b)
		out(kai)

		print("6. not where it's yours to do")
		kai.life.flags.te_call_day = nil
		R.begin(kai)
		kai.life.flags.te_free = true
		for _, g in GATES do
			out(kai)
			t.walk(kai)
			kai.life.battle = { v = 1, boss = "goblin_chief", hp = 10, maxHp = 10, phase = 1, turn = 1, fighters = {}, physical = true, story = g[2], title = g[1] }
			HL.enterDungeon(kai.p, kai.session)
			t.wait(1)
			local i = D.of(kai.p)
			check(i ~= nil and i.story == g[2], "(standing in " .. g[1] .. ")", i and i.story)
			if i then
				no(kai, "yours", "not in " .. g[1])
			end
		end
		out(kai)
	end

	if only == nil or only == "street" then
		print("7. in the street")
		local I = HL.monarch
		kai.life.flags.te_free = true
		kai.life.flags.te_call_day, kai.life.flags.te_calls = nil, 0
		kai.life.flags.tk_with_isaura = true
		out(kai, mira)
		for _, w in { kai, mira } do
			t.walk(w)
			t.put(w.p, V.new(0, 5, 0))
		end
		t.wait(2)
		no(kai, "boss", "in a quiet street nobody comes")
		-- (a rogue Hunter somebody else is after: a boss, and nobody else may touch it)
		local root = kai.p.Character.HumanoidRootPart.CFrame.Position
		local okR, rogue = pcall(function()
			return HL.npcs.spawnMonster(4, root + V.new(14, 3, 0), nil, nil, true)
		end)
		if okR and rogue then
			rogue.boss = true
			rogue.hurtBy = function()
				return false
			end
			no(kai, "boss", "and not for a fight that is somebody else's own")
			rogue.hum.Health = 0
			t.wait(1)
		end
		local ev = I.start({ lord = "isaura" })
		for i, w in { kai, mira } do
			t.put(w.p, ev.home + V.new(i * 20 - 30, 4, 24))
		end
		t.wait(1)
		I.jump("stage1")
		for _ = 1, 80 do
			t.wait(0.5)
			if ev.active and ev.proxy then
				break
			end
		end
		well()
		for i, w in { kai, mira } do
			t.put(w.p, ev.home + V.new(i * 20 - 30, 4, 24))
		end
		t.wait(0.5)
		local before = ev.tally.total
		local since = t.mark()
		local most = ev.hum.MaxHealth
		local h0 = ev.hum.Health
		local r = call(kai)
		check(r and r.ok and r.king == "marrowen", "Isaura is the one being fought: Marrowen comes", r and (r.error or r.king))
		for _ = 1, 14 do
			well()
			t.wait(0.2)
			if ev.hum.Health < h0 then
				break
			end
		end
		local took = (h0 - ev.hum.Health) / most
		check(took > 0.005 and took <= C.crowd + 0.002, "a smaller share of what a whole street is fighting", took)
		check(seen(kai, since, "blow") and seen(mira, since, "blow"), "everybody there sees it")
		check(ev.tally.total == before, "and it's on nobody's account", ev.tally.total - before)
		check(kai.life.flags.te_calls == 0, "Isaura keeps her turn for tomorrow", kai.life.flags.te_calls)
		t.wait(3)
		check(kings() == 0, "and she's gone home", kings())
		I.stop("won")
		t.wait(3)
		-- (the mod menu: again today)
		S.Config.admin = S.Config.admin or {}
		S.Config.admin.users = S.Config.admin.users or {}
		table.insert(S.Config.admin.users, kai.p.UserId)
		check(not E.mayCall(kai.life), "spent for today")
		t.wait(1.5)
		local m = kai.call("admin", { op = "measure", act = 5, to = "call" })
		check(m and m.ok and E.mayCall(kai.life), "the mod menu gives the day back", m and m.error)
	end

	if only == nil or only == "wall" then
		print("8. the stone in the plaza")
		out(kai, mira)
		R.begin(kai)
		R.begin(mira)
		local function stone(w: any, since: number): (any, boolean)
			local got, told = nil, false
			for _, d in t.pushesTo(w.p, since) do
				if type(d) == "table" and type(d.lifeMarks) == "table" then
					got, told = nil, true
					for _, m in d.lifeMarks do
						got = if m.k == "end" then m else got
					end
				end
			end
			return got, told
		end
		t.walk(kai)
		t.walk(mira)
		local since = t.mark()
		t.wait(6)
		check(stone(kai, since) == nil and stone(mira, since) == nil, "nobody has ended it: no stone")
		local spot = nil
		for _, how in E.ENDINGS do
			for _, x in E.ENDINGS do
				kai.life.flags[x] = nil
			end
			kai.life.flags[how] = true
			since = t.mark()
			t.wait(6)
			local w = stone(kai, since)
			check(w and w.how == how and string.find(w.text, string.upper(kai.life.first), 1, true) ~= nil and w.by == kai.life.first .. " " .. kai.life.last, how .. ": its line, and your name", w and w.text)
			check(stone(mira, since) == nil, "and nobody else is told")
			spot = w and w.at
		end
		since = t.mark()
		t.wait(11)
		check(select(2, stone(kai, since)) == false, "it's sent once, not over and over")
		-- (three painted marks and a grave as well: none of them pushes it out)
		local marks = kai.life.marks
		kai.life.marks = {}
		for i = 1, 3 do
			S.Content.marks.add(sim, kai.life, { k = "wall", at = "plaza", text = "Words " .. i })
		end
		since = t.mark()
		t.wait(6)
		check(stone(kai, since) ~= nil, "whatever else you leave on the city, it stays")
		kai.life.marks = marks
		-- off the server and back
		t.h.removePlayer(kai.p)
		t.wait(1)
		R.again(kai)
		since = t.mark()
		t.walk(kai)
		t.wait(6)
		check(stone(kai, since) ~= nil, "after coming back it's still there")
		-- the next life: the name of the one before
		local by = kai.life.first .. " " .. kai.life.last
		R.begin(kai)
		kai.life.endBy, kai.life.flags.te_next_free = by, true
		since = t.mark()
		t.walk(kai)
		t.wait(6)
		local w = stone(kai, since)
		check(w and w.how == "te_free" and w.by == by, "and the next life finds the old name on it", w and w.by)
		-- in nobody's way
		if spot then
			local Map = t.h.require(t.h.serverRoot.HunterLive.Map)
			local hit = nil
			for _, p in t.h.dm:GetService("Workspace"):GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					local c, s2 = p.CFrame.Position, p.Size
					local wide = math.max(s2.X, s2.Z)
					local top, foot = c.Y + s2.Y / 2, c.Y - s2.Y / 2
					if top > spot.Y + 0.4 and foot < spot.Y + 8 and wide < 150 and math.abs(c.X - spot.X) < 7.4 + s2.X / 2 and math.abs(c.Z - spot.Z) < 3 + s2.Z / 2 and not p:FindFirstAncestorOfClass("Model"):FindFirstChildOfClass("Humanoid") then
						hit = p.Name
					end
				end
			end
			check(hit == nil, "nothing of the city stands where it stands", hit)
			local close = 1e9
			for _, list in { Map.spawns, { Map.marks.plaza } } do
				for _, q in list do
					close = math.min(close, V.new(q.X - spot.X, 0, q.Z - spot.Z).Magnitude)
				end
			end
			for _, q in Map.sites do
				close = math.min(close, V.new(q.pos.X - spot.X, 0, q.pos.Z - spot.Z).Magnitude)
			end
			check(close > 24, "no Gate opens on it and nobody arrives in it", close)
			check(math.abs(spot.X - Map.marks.plaza.X) - 7.4 > 4, "and it leaves the way across the plaza free", spot.X - Map.marks.plaza.X)
		end
	end

	if only == nil or only == "step" then
		print("9. the last step")
		out(kai, mira)
		R.begin(kai)
		local function film(id: string, since: number): any
			out(kai)
			t.walk(kai)
			kai.life.battle = { v = 1, boss = "goblin_chief", hp = 10, maxHp = 10, phase = 1, turn = 1, fighters = {}, physical = true, story = id, title = "The last Gate" }
			HL.enterDungeon(kai.p, kai.session)
			t.wait(1.5)
			local i = D.of(kai.p)
			check(i ~= nil and i.story == id, "(standing in " .. id .. ")", i and i.story)
			for _, d in t.pushesTo(kai.p, since) do
				if type(d) == "table" and d.fx == "cine" and d.kind == "measureStep" then
					return d
				end
			end
			return nil
		end
		check(film("measure_5r", t.mark()) == nil and not kai.life.flags.te_filmed, "the raid doesn't show it, and doesn't use it up")
		for _, who in E.PICKS do
			for _, x in E.PICKS do
				kai.life.flags[x] = nil
			end
			kai.life.flags[who], kai.life.flags.te_filmed = true, nil
			local d = film("measure_5", t.mark())
			check(d and d.who == who, who .. ": the stair, with who came along", d and d.who)
		end
		check(film("measure_5", t.mark()) == nil, "once in a life")
		-- (from the mod menu: the stair shows it again, and a jump to the boss leaves it out)
		for _, q in { { "boss", 0 }, { "halls", 1 }, { "boss", 0 } } do
			out(kai)
			t.walk(kai)
			kai.life.pending, kai.life.queue = nil, {}
			if q[1] == "boss" then
				kai.life.flags.te_filmed = nil
			end
			t.wait(1.5)
			local since = t.mark()
			local r = kai.call("admin", { op = "measure", act = 5, to = q[1] })
			t.wait(1.5)
			local i, n = D.of(kai.p), 0
			for _, d in t.pushesTo(kai.p, since) do
				n += if type(d) == "table" and d.fx == "cine" and d.kind == "measureStep" then 1 else 0
			end
			check(r and r.ok and i and i.story == "measure_5", "mod menu, " .. q[1] .. ": in", r and r.error)
			check(n == q[2], if q[2] == 1 then "and the film again" else "and no film on the way", n)
			check(i and (i.at == #i.rooms) == (q[1] == "boss"), "in the right room", i and i.at)
		end
		out(kai)
	end
end)
