--[[
	A CLASS'S OWN TRIALS, WALKED (Games/BitLeveling/ClassTrials, server/HunterLive/ClassTrial):
	  1. the data: three each, 3 to 5 halls and a keeper, every goal and rule known, every hall says
	     what it asks and what to do if it felled you
	  2. each is walked start to finish on the live server: every hall wakes, its goal can be met,
	     the keeper's guards change with its phases, the class is upgraded, the crowning is sent
	     once, the free fight comes and goes, and nothing in it can hurt you
	  3. falling: alive, told what felled you, one try used, and the next try starts after the halls
	     you took; three tries a year
	  4. a guard shut takes a fifth, open takes all of it
	Run: lune run tests/class_trial_check
]]
local Rig = require("./work_rig")
Rig.run("class_trial_check", { hunters = { { "Kai", 611, 6, "fighter" }, { "Mira", 612, 6, "mage" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local D = S.HunterLive.dungeons
	local CT = t.h.require(t.h.serverRoot.HunterLive.ClassTrial)
	local All = t.h.require(t.h.sharedRoot.Games.BitLeveling.ClassTrials)
	local GOALS = { duel = true, hold = true, chain = true, clear = true }
	print("1. the data")
	do
		local holes, names = {}, {}
		for class, set in All do
			if #set ~= 3 then
				table.insert(holes, class .. " has " .. #set)
			end
			for tier, d in set do
				local n = #d.stages - 1
				local who = class .. " " .. tier
				if n ~= tier + 2 or d.trial.tier ~= tier or #d.keeper < 2 or not d.crown then
					table.insert(holes, who .. ": " .. n .. " halls")
				end
				for i, s in d.stages do
					if names[s.name] then
						table.insert(holes, who .. ": " .. s.name .. " twice")
					end
					names[s.name] = true
					if i <= n and not (GOALS[s.goal] and s.say and s.tip and (not s.rule or CT.ASK[s.rule] or s.rule == "mix")) then
						table.insert(holes, who .. ": hall " .. i)
					end
				end
				for i, p in d.keeper do
					if not (p.rule and p.say and p.tip) then
						table.insert(holes, who .. ": phase " .. i)
					end
				end
			end
		end
		check(#holes == 0, "every trial is whole", table.concat(holes, "; "))
	end
	local kai = t.who[1]
	local U = S.HunterLive.upgrades
	local function open(w: any, tier: number): any
		D.leave(w.p)
		t.wait(8)
		local l = w.life
		l.battle, l.battleWith, l.battleDone, l.pending, l.run = nil, nil, nil, nil, nil
		l.queue = {}
		l.flags["up_ready_" .. tier] = true
		t.walk(w)
		local report, err = sim:forceEvent(l, "bl_trial_" .. tier)
		if not report then
			check(false, "the card comes up", err)
			return nil
		end
		local view = sim:view(l)
		w.card = view.pending and view.pending.text or ""
		l.flags["up_ready_" .. tier] = true
		local r = w.call("choose", { index = 1 })
		t.wait(1)
		local inst = D.of(w.p)
		if not inst then
			check(false, "the Gate opens", r and (r.error or r.toast))
		end
		return inst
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
	local function walk(w: any, inst: any, stopAt: number?): string
		local seen, rules = {}, {}
		local hitAt = 0
		for _ = 1, 1500 do
			if inst.done or (stopAt and inst.at >= stopAt) then
				break
			end
			local room = inst.rooms[inst.at]
			if seen[#seen] ~= inst.at then
				table.insert(seen, inst.at)
			end
			t.put(w.p, room.layout.center + V.new(0, 3, 0))
			local h = w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
			if h then
				h.Health = h.MaxHealth
			end
			t.wait(0.5)
			hitAt += 1
			if room.kind == "boss" and inst.boss then
				local b = inst.boss
				rules[tostring(b.trialPhase) .. ":" .. tostring(b.m.trialRule)] = true
				if hitAt % 3 == 0 then
					if room.hand and D.hpOf(room.hand) > 0 then
						room.hand.hum.Health = 0
					elseif (b.m.inertUntil or 0) < os.clock() then
						b.m.hum.Health = math.max(0, D.hpOf(b.m) - b.m.hum.MaxHealth * 0.06)
					end
				end
			else
				local l = alive(room)
				if l[1] and hitAt % 2 == 0 then
					l[1].hum.Health = 0
				end
			end
		end
		w.rules = rules
		return table.concat(seen, ",")
	end
	local st = S.HunterLive.progress.stateOf(kai.session)
	print("2. walked")
	for tier = 1, #All.fighter do
		st.up = { fighter = tier - 1 }
		U.sync(kai.p, kai.session)
		local inst = open(kai, tier)
		if not inst then
			return
		end
		local def = All.fighter[tier]
		check(inst.storyDef ~= nil and inst.storyDef.title == def.title and #inst.rooms == #def.stages, def.title .. ": a Fighter walks their own", inst.title)
		check(string.find(kai.card, "Tries left this year", 1, true) ~= nil, "its card says how many tries are left")
		-- (view: this test's Hunter has charted nothing, so the step's own checks are stood in for)
		local view0 = U.view
		U.view = function(s)
			local v = view0(s)
			v.next, v.cap = tier, 3
			return v
		end
		local n0 = #t.h.pushes
		local order = walk(kai, inst)
		local want = {}
		for i = 1, #def.stages do
			table.insert(want, tostring(i))
		end
		check(inst.state == "won" and order == table.concat(want, ","), "every hall in order, and the keeper falls", tostring(inst.state) .. " " .. order)
		local kinds = 0
		for _ in kai.rules or {} do
			kinds += 1
		end
		check(kinds >= #def.keeper, "the keeper's guard changed with its phases", kinds)
		U.view = view0
		check((st.up.fighter or 0) == tier, "the class is upgraded", st.up.fighter)
		local crowned, rose = 0, 0
		for i = n0 + 1, #t.h.pushes do
			local p = t.h.pushes[i].payload
			if type(p) == "table" and p.fx == "cine" and p.kind == "crowning" and t.h.pushes[i].player == kai.p then
				crowned += 1
			elseif type(p) == "table" and p.fx == "classUp" then
				rose += 1
			end
		end
		check(crowned == 1 and rose == 0, "the crowning is sent once, and nothing over it", crowned .. " and " .. rose)
		t.wait(CT.CROWN[tier] + 4)
		local last = inst.rooms[#inst.rooms]
		local foes = #alive(last)
		local h = kai.p.Character:FindFirstChildOfClass("Humanoid")
		local before = h.Health
		local m = alive(last)[1]
		if m then
			S.HunterLive.buffs.strikePlayer(m, kai.p, h.MaxHealth)
		end
		check(foes > 0 and h.Health == before and kai.life.alive, "one free fight, and nothing in it hurts", foes .. " foes")
		t.wait(50)
		check(#alive(last) == 0 or D.of(kai.p) == nil, "and it ends by itself")
	end
	print("3. falling")
	do
		st.up = { fighter = 0 }
		kai.life.flags.up_tries, kai.life.flags.up_try_age = nil, nil
		local tries = {}
		for k = 1, 3 do
			local inst = open(kai, 1)
			if not inst then
				return
			end
			if k == 1 then
				check(inst.at == 1, "the first try starts at the first hall", inst.at)
			elseif k == 2 then
				check(inst.at == 3, "the next one after the two that were taken", inst.at)
				t.wait(1)
				local root = kai.p.Character.PrimaryPart
				local c = inst.rooms[2].layout.center
				check((V.new(root.Position.X - c.X, 0, root.Position.Z - c.Z)).Magnitude < 30, "standing where they left off")
			end
			walk(kai, inst, 3)
			t.put(kai.p, inst.rooms[inst.at].layout.center + V.new(0, 3, 0))
			t.wait(3)
			local n0 = #t.h.pushes
			D.onDown(kai.p)
			t.wait(1)
			check(kai.life.alive and inst.state == "lost", "try " .. k .. ": carried out alive")
			if k == 1 then
				check(t.said(kai.p, n0, "stopped you."), "and told what felled them and what to do")
			end
			t.wait(8)
			U.sync(kai.p, kai.session)
			table.insert(tries, tostring(CT.left(kai.life.flags, kai.life.age)))
		end
		check(table.concat(tries, ",") == "2,1,0", "three tries a year", table.concat(tries, ","))
		check(CT.left(kai.life.flags, kai.life.age + 1) == 3, "and three again the next")
	end
	print("4. guards")
	do
		kai.life.flags.trial_at_fighter_1 = nil
		local inst = open(kai, 1)
		t.put(kai.p, inst.rooms[1].layout.center + V.new(0, 3, 0))
		t.wait(6)
		local m = alive(inst.rooms[1])[1]
		check(m ~= nil and m.trialRule == "answer", "the first rung opens to an answer", m and m.trialRule)
		if m then
			local w = kai.session and S.HunterLive.walking and S.HunterLive.walking[kai.p]
			local shut = select(1, m.guard(m, 100, false, kai.life))
			m.trialOpen = os.clock() + 100
			local full = select(1, m.guard(m, 100, false, kai.life))
			check(math.abs(shut - 20) < 0.01 and full == 100, "shut, a fifth of a blow; open, all of it", shut .. " " .. full)
			local _ = w
		end
		D.leave(kai.p)
		t.wait(8)
		-- a class with none of its own still has the three sealed Gates
		if not All.mage then
			local other = open(t.who[2], 1)
			check(other and other.storyDef == nil and other.story == "trial_1", "a class with no trials of its own walks the sealed Gates")
		end
	end
end)
