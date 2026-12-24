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
Rig.run("class_trial_check", { maxSeconds = 30000, hunters = { { "Kai", 611, 6, "fighter" }, { "Mira", 612, 6, "mage" }, { "Noa", 613, 6, "assassin" }, { "Bram", 614, 6, "tanker" }, { "Isla", 615, 6, "ranger" }, { "Wren", 616, 6, "healer" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local D = S.HunterLive.dungeons
	local CT = t.h.require(t.h.serverRoot.HunterLive.ClassTrial)
	local All = t.h.require(t.h.sharedRoot.Games.BitLeveling.ClassTrials)
	local GOALS = { duel = true, hold = true, chain = true, clear = true, seals = true, lamps = true, marks = true, guard = true, tend = true }
	local ORDER = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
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
		for _, class in ORDER do
			if not All[class] then
				table.insert(holes, class .. " has none")
			end
		end
		check(#holes == 0, "every trial is whole", table.concat(holes, "; "))
	end
	local kai = t.who[1]
	local U = S.HunterLive.upgrades
	local function open(w: any, tier: number, card: string?): any
		D.leave(w.p)
		t.wait(8)
		local l = w.life
		l.battle, l.battleWith, l.battleDone, l.pending, l.run = nil, nil, nil, nil, nil
		l.queue = {}
		l.flags["up_ready_" .. tier] = true
		t.walk(w)
		local report, err = sim:forceEvent(l, card or "bl_trial_" .. tier)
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
		for _ = 1, 4000 do
			if inst.done or (stopAt and inst.at >= stopAt) then
				break
			end
			local room = inst.rooms[inst.at]
			if seen[#seen] ~= inst.at then
				table.insert(seen, inst.at)
			end
			if not (room.trial and room.trial.goal == "lamps") then
				t.put(w.p, room.layout.center + V.new(0, 3, 0))
			end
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
					else
						b.m.hum.Health = math.max(0, D.hpOf(b.m) - b.m.hum.MaxHealth * 0.06)
					end
				end
			else
				local l, T = alive(room), room.trial
				local goal = T and T.goal
				local one = l[1]
				if goal == "seals" and one and T.spot then
					one.model:PivotTo(t.h.roblox.CFrame.new(T.spot + V.new(0, 3, 0)))
				elseif goal == "marks" then
					one = if T.mark and D.hpOf(T.mark) > 0 then T.mark else nil
					if require("@lune/process").env.SHOW then
print("        marks", T.kills, #l, inst.state, T.mark ~= nil, T.until_, T.sent, os.clock(), room.err)
						for k = math.max(1, (T.seenPush or #t.h.pushes)), #t.h.pushes do
							local q = t.h.pushes[k].payload
							if type(q) == "table" and T.kills == 0 and T.sent < 6 then
								print("          push", q.fx, q.kind, q.amount, q.what, q.line, q.id, q.ev)
							end
						end
						T.seenPush = #t.h.pushes + 1
						for _, x in room.monsters do
							print("          foe", x.kind, x.gone, x.fallen, pcall(function() return math.floor(x.hum.Health), math.floor(x.hum.MaxHealth), x.model.PrimaryPart.Position, x.lastBy, x.lastHurt end))
						end
					end
				elseif goal == "lamps" then
					local ww = S.HunterLive.power.playHelpers.walking[w.p]
					ww.dodgeUntil = math.huge -- (a good player: never seen)
					for _, x in T.lamps do
						if x.on then
							t.put(w.p, x.at + V.new(1, 3, 0))
							break
						end
					end
				elseif goal == "tend" then
					for _, b in T.beds do
						b.hum.Health = 100
					end
				end
				if one and hitAt % 2 == 0 and D.hpOf(one) > 0 then
					one.hum.Health = 0
				end
			end
		end
		w.rules = rules
		return table.concat(seen, ",")
	end
	local me = kai
	local only = require("@lune/process").args[1]
	print("2. walked")
	for c, class in ORDER do
	  if only and only ~= class then
		continue
	  end
	  local kai = t.who[c]
	  local st = S.HunterLive.progress.stateOf(kai.session)
	  for tier = tonumber(require("@lune/process").args[2]) or 1, tonumber(require("@lune/process").args[2]) or 3 do
		st.up = { [class] = tier - 1 }
		U.sync(kai.p, kai.session)
		local inst = open(kai, tier)
		if not inst then
			return
		end
		local def = All[class][tier]
		check(inst.storyDef ~= nil and inst.storyDef.title == def.title and #inst.rooms == #def.stages, def.title .. ": they walk their own", inst.title)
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
		check((st.up[class] or 0) == tier, "the class is upgraded", st.up[class])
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
		D.leave(kai.p)
	  end
	end
	if only == nil or only == "guards" then
	local st = S.HunterLive.progress.stateOf(me.session)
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
			local w = kai.session and S.HunterLive.power.playHelpers.walking[kai.p]
			local shut = select(1, m.guard(m, 100, false, kai.life))
			m.trialOpen = math.huge
			local full = select(1, m.guard(m, 100, false, kai.life))
			check(math.abs(shut - 20) < 0.01 and full == 100, "shut, a fifth of a blow; open, all of it", shut .. " " .. full)
			local _ = w
		end
		D.leave(kai.p)
		t.wait(8)
		-- what every other guard opens to (each on one foe, shut and then open)
		local w = S.HunterLive.power.playHelpers.walking[kai.p]
		local root = kai.p.Character.PrimaryPart
		local def = { fake = true }
		local function try(rule: string, ready: (any) -> ()): (number, number)
			local x = D.classTrial.testGuard(kai.p, rule)
			if not x then
				return 0, 0
			end
			w.turnedAt, w.gaveAt, w.lastDash, w.counterStr, x.byMove, x.trialSpot, w.blowEnd = -100, -100, -100, 0, false, nil, nil
			kai.p.Character:SetAttribute("String", "")
			local r = x.model.PrimaryPart.Position
			t.put(kai.p, V.new(r.X, r.Y, r.Z) + x.model.PrimaryPart.CFrame.LookVector * 6)
			x.trialStruck = os.clock() + 1e6
			local shut = select(1, x.guard(x, 100, false, kai.life))
			ready(x)
			local open_ = select(1, x.guard(x, 100, false, kai.life))
			S.HunterLive.npcs.removeMonster(x)
			return shut, open_
		end
		local ways: { [string]: (any) -> () } = {
			cast = function(x)
				x.byMove = true
			end,
			block = function()
				w.turnedAt = math.huge
			end,
			gift = function()
				w.gaveAt = math.huge
			end,
			dash = function()
				w.lastDash = math.huge
			end,
			answer = function()
				w.counterStr = math.huge
			end,
			quiet = function(x)
				x.trialStruck = -1e6
			end,
			far = function(x)
				t.put(kai.p, x.model.PrimaryPart.Position + V.new(40, 0, 0))
			end,
			back = function(x)
				local r = x.model.PrimaryPart
				t.put(kai.p, r.Position - r.CFrame.LookVector * 6)
			end,
			seal = function(x)
				x.trialSpot = x.model.PrimaryPart.Position
			end,
		}
		local wrong = {}
		for rule, ready in ways do
			local a, b = try(rule, ready)
			if math.abs(a - 20) > 0.01 or b ~= 100 then
				table.insert(wrong, string.format("%s %.0f %.0f", rule, a, b))
			end
		end
		local _ = root, def
		check(#wrong == 0, "each guard opens to its own way in, and to nothing else", table.concat(wrong, ", "))
	end
	end
	print("5. after the crown")
	if only == nil or only == "after" then
		local w = kai
		local st = S.HunterLive.progress.stateOf(w.session)
		local Crown = t.h.require(t.h.sharedRoot.Games.BitLeveling.CrownGates)
		local view0, tier0, cap0 = U.view, U.tierOf, U.cap
		local class = S.HunterLive.classKeyOf and S.HunterLive.classKeyOf(w.session) or "fighter"
		st.up = { [class] = 3 }
		U.tierOf = function()
			return 3
		end
		local A = U.after
		w.life.flags.up_monarch = true
		local turnNow = select(2, Crown.week(os.time()))
		local def = Crown.weeks[turnNow]
		local r = w.call("hwCrownGate", {})
		check(type(r) == "table", "the class page's button answers", r and (r.error or r.toast))
		local inst = open(w, 3, "bl_crown_gate")
		check(inst ~= nil and inst.storyDef and type(inst.storyDef.crownGate) == "number", "the week's own Gate opens", inst and inst.title)
		if inst then
			local order = walk(w, inst)
			check(inst.state == "won" and order == "1,2,3", "walked in one go", tostring(inst.state) .. " " .. order)
			check(inst.trialTook ~= nil and not inst.freeUntil and w.life.flags["trial_at_" .. class .. "_3"] == nil, "timed, no hall kept, no second crowning", inst.trialTook)
			A.record(w.p, 300)
			A.record(w.p, 280)
			A.record(w.p, 290)
			local v = A.view(w.p)
			check(v.best ~= nil and v.best <= 280 and v.place == 1 and v.top[1].you == true, "the best time is on the board", v.best)
			D.leave(w.p)
		end
		-- every oath is kept by the Gate itself
		local pick = D.classTrial.pick
		local kept = {}
		for i, wk in Crown.weeks do
			local own = table.clone(wk)
			own.safe, own.rooms, own.class, own.once = true, wk.stages, class, true
			D.classTrial.pick = function()
				return own
			end
			local g = open(w, 3, "bl_crown_gate")
			if g then
				t.put(w.p, g.rooms[1].layout.center + V.new(0, 3, 0))
				t.wait(4)
				table.insert(kept, wk.oath.id .. "=" .. #alive(g.rooms[1]) .. (if wk.oath.id == "potions" then tostring(D.potion(w.p)) else ""))
				D.leave(w.p)
			end
		end
		D.classTrial.pick = pick
		check(#kept == 4 and string.find(table.concat(kept, " "), "potions=%d+false") ~= nil, "each week's Gate opens, with its oath", table.concat(kept, " "))
		local rival = open(w, 3, "bl_rival")
		check(rival ~= nil and rival.storyDef and rival.storyDef.rival == true, "another Monarch's Gate opens", rival and rival.title)
		if rival then
			t.put(w.p, rival.rooms[1].layout.center + V.new(0, 3, 0))
			t.wait(12)
			local b = rival.boss and rival.boss.m
			check(b ~= nil and b.kind == "npc_hunter" and b.model:GetAttribute("Reign") == rival.storyDef.hunter.reign, "a Hunter with a crown of their own", b and b.kind)
			if b then
				local h = w.p.Character:FindFirstChildOfClass("Humanoid")
				local hurt = 0
				for _ = 1, 40 do
					local before = h.Health
					t.wait(0.5)
					hurt += math.max(0, before - h.Health)
					h.Health = h.MaxHealth
				end
				check(hurt > 0, "and they come for you", hurt)
			end
			local order = walk(w, rival)
			check(rival.state == "won" and order == "1", "and can be beaten", tostring(rival.state) .. " " .. order)
			D.leave(w.p)
		end
		U.view, U.tierOf, U.cap = view0, tier0, cap0
	end
end)
