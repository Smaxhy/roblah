--[[
	THE RANK EXAMS, WALKED (Games/BitLeveling/RankExams, server/HunterLive/ClassTrial, Events/RankDay):
	  1. the data: D, C and B, every hall says what it asks and what to do about it, the last stage calm
	  2. each is walked start to finish on the live server from the letter's own card: every hall wakes,
	     the goal can be met, the person at the end changes with their phases, and passing gives the
	     rank, the gold line and a weapon of the rank with two stars at least
	  3. the orb alone still gives the rank, and nothing else
	  4. falling: alive, told what to do, the rank as it was, and the letter comes again
	  5. C: the other name on the list is the life's own rival, and friends talk like friends
	  6. how strong it is: set by the rank and the difficulty, the same whoever walks in
	Run: lune run tests/rank_exam_check [D|C|B]
]]
local Rig = require("./work_rig")
local only = require("@lune/process").args[1]
Rig.run("rank_exam_check", { maxSeconds = 20000, hunters = { { "Kai", 611, 1, "fighter" }, { "Mira", 612, 2, "mage" }, { "Noa", 613, 3, "healer" }, { "Sol", 614, 2, "ranger" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local D = S.HunterLive.dungeons
	local HW = t.h.require(t.h.sharedRoot.Engine.HunterWorld)
	local Exams = t.h.require(t.h.sharedRoot.Games.BitLeveling.RankExams)
	local CT = t.h.require(t.h.serverRoot.HunterLive.ClassTrial)
	local Monsters = t.h.require(t.h.sharedRoot.Hunter.Monsters)
	local Scaling = t.h.require(t.h.sharedRoot.Hunter.Scaling)
	local FORM = { D = "hunter_d", C = "hunter_c", B = "hunter_b" }
	local RANK = { D = 2, C = 3, B = 4 }
	print("1. the data")
	do
		local holes = {}
		for _, L in { "D", "C", "B" } do
			local d = Exams.defs[L]
			if not d or #d.stages < 3 or #d.keeper < 2 or d.keeper[#d.keeper].rule ~= "none" then
				table.insert(holes, L .. " isn't whole")
				continue
			end
			for i, s in d.stages do
				if i < #d.stages and not (s.goal and s.say and s.tip and (not s.rule or CT.ASK[s.rule] or s.rule == "mix")) then
					table.insert(holes, L .. ": hall " .. i)
				end
			end
			for i, p in d.keeper do
				if not (CT.ASK[p.rule] and p.say and p.tip) then
					table.insert(holes, L .. ": phase " .. i)
				end
			end
			local c = sim.eventsById["aw_reassess_" .. L].choices
			if #c ~= 3 or c[1].story ~= "rank_exam_" .. L or not (sim.pack.storyDungeons or {})["rank_exam_" .. L] or (c[2].result or {}).form ~= FORM[L] then
				table.insert(holes, L .. ": its card")
			end
		end
		for _, L in { "A", "S" } do
			if #sim.eventsById["aw_reassess_" .. L].choices ~= 2 then
				table.insert(holes, L .. " has an exam")
			end
		end
		check(#holes == 0, "every exam is whole", table.concat(holes, "; "))
	end
	-- the letter, as the server sends it
	local function letter(w: any, L: string): any
		D.leave(w.p)
		t.wait(8)
		local l = w.life
		l.form = "hunter_" .. string.lower(string.sub("EDC", RANK[L] - 1, RANK[L] - 1))
		l.battle, l.battleWith, l.battleDone, l.pending, l.run, l.queue = nil, nil, nil, nil, nil, {}
		l.flags.hw_reassess_waiting = nil
		l.flags.leveler = nil
		local c = HW.state(l).counts
		c.raids, c.won = 60, 60
		for _, k in { "strength", "agility", "intelligence", "vitality" } do
			l.stats[k] = math.max(l.stats[k] or 0, 130)
		end
		t.walk(w)
		local id = HW.reassess(sim, l)
		if id ~= "aw_reassess_" .. L then
			check(false, L .. ": the letter comes", id)
			return nil
		end
		l.queue = {}
		local report, err = sim:forceEvent(l, id)
		if not report then
			check(false, L .. ": the card comes up", err)
		end
		return report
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
	local function walk(w: any, inst: any, stopAt: number?): (string, { [string]: boolean })
		local seen, rules, n = {}, {}, 0
		for _ = 1, 3000 do
			if inst.done or (stopAt and inst.at >= stopAt) then
				break
			end
			local room = inst.rooms[inst.at]
			if seen[#seen] ~= inst.at then
				table.insert(seen, inst.at)
			end
			t.put(w.p, room.layout.center + V.new(0, 3, 0))
			local hum = w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Health = hum.MaxHealth
			end
			t.wait(0.5)
			n += 1
			if room.kind == "boss" and inst.boss then
				local b = inst.boss
				rules[tostring(b.trialPhase) .. ":" .. tostring(b.m.trialRule)] = true
				if n % 3 == 0 then
					b.m.hum.Health = math.max(0, D.hpOf(b.m) - b.m.hum.MaxHealth * 0.06)
				end
			else
				local T = room.trial
				local one = alive(room)[1]
				if T and T.goal == "seals" and one and T.spot then
					one.model:PivotTo(t.h.roblox.CFrame.new(T.spot + V.new(0, 3, 0)))
				elseif T and T.goal == "marks" then
					one = if T.mark and D.hpOf(T.mark) > 0 then T.mark else nil
				end
				if one and n % 2 == 0 and D.hpOf(one) > 0 then
					one.hum.Health = 0
				end
			end
		end
		return table.concat(seen, ","), rules
	end
	local Weapons = t.h.require(t.h.sharedRoot.Hunter.Weapons)
	local function owned(l: any): { [string]: boolean }
		local out = {}
		for _, id in l.stash or {} do
			out[id] = true
		end
		if l.gear and l.gear.weapon then
			out[l.gear.weapon] = true
		end
		return out
	end
	local BY = { D = 1, C = 2, B = 3 }
	local strength: { [string]: number } = {}
	print("2. walked")
	for _, L in { "D", "C", "B" } do
		if only and only ~= L then
			continue
		end
		local w = t.who[BY[L]]
		if not letter(w, L) then
			continue
		end
		local l = w.life
		local n0 = math.max(1, #t.h.pushes)
		local PW = S.HunterLive.power
		local cleared = PW.gatesCleared
		PW.gatesCleared = function()
			return 20
		end
		l.stash = {}
		local before = owned(l)
		w.call("choose", { index = 1 })
		t.wait(1)
		local inst = D.of(w.p)
		check(inst ~= nil and inst.storyDef ~= nil and inst.rank == RANK[L] - 1, L .. ": the exam's own Gate opens, at the rank you're leaving", inst and inst.rank)
		if not inst then
			continue
		end
		local want = {}
		for i = 1, #Exams.defs[L].stages do
			want[i] = tostring(i)
		end
		local order, rules = walk(w, inst)
		local kinds = 0
		for _ in rules do
			kinds += 1
		end
		check(inst.state == "won" and order == table.concat(want, ","), L .. ": every hall in order, and they yield at the end", tostring(inst.state) .. " " .. order)
		check(kinds >= #Exams.defs[L].keeper, L .. ": they change with their phases", kinds)
		local b = inst.boss
		local came = nil
		for i = n0, #t.h.pushes do
			local p = t.h.pushes[i] and t.h.pushes[i].payload
			local c = type(p) == "table" and (p.cine or p)
			if type(c) == "table" and c.kind == "bossIntro" then
				came = c.staging
			end
		end
		check(came == Exams.defs[L].way, L .. ": and they come in like a person, not like the card's monster", came)
		check(b ~= nil and b.m.npcHunter == true, L .. ": a person at the end of it, not a monster", b and b.m.kind)
		strength[L] = b and b.maxHp or 0
		PW.gatesCleared = cleared
		D.leave(w.p)
		t.wait(6)
		if l.battle then
			w.call("battleEnd", {})
			t.wait(2)
		end
		check(l.form == FORM[L] and l.flags["exam_" .. L] == true and l.flags.reassessed == true and not l.flags.hw_reassess_waiting, L .. ": passed: the rank, and the gold line", tostring(l.form))
		check(not l.flags.reawakened, L .. ": and it isn't a second awakening")
		-- (the weapon: of the rank, two stars or more, in the bag or in the hand)
		local best = nil
		for id in owned(l) do
			if not before[id] then
				local def = sim.pack.gear[id]
				if def and def.slot == "weapon" then
					local _, stars = Weapons.parse(id)
					best = math.max(best or 0, stars or 0)
				end
			end
		end
		check(best ~= nil and best >= 2, L .. ": and a new weapon with two stars or more", best)
		check(l.alive, L .. ": nobody dies in an exam")
	end
	-- (a brand-new account's first seven Gates are gentler, an exam among them: Scaling.FIRST. These here
	-- have cleared more than that)
	-- 6. (a typical Hunter of the rank they are leaving needs about as long as for a boss of their own
	-- rank, a little less: the guards take their time as well. In blows of theirs, on this life's difficulty)
	if only == nil then
		local bits, bad = {}, false
		for _, L in { "D", "C", "B" } do
			local r = RANK[L] - 1
			local own = Monsters.RANK_HP[r] * 1.6 * Scaling.BOSS.hp[r] * Scaling.EASE.normal.hp[r]
			local share = (strength[L] or 0) / own
			table.insert(bits, string.format("%s %.2f", L, share))
			bad = bad or share < 0.45 or share > 0.85
		end
		check(not bad, "6. the person at the end has about two thirds of what a boss of the rank below has", table.concat(bits, ", "))
	end
	if only == nil or only == "orb" then
		print("3. the orb alone")
		local w = t.who[4]
		if letter(w, "C") then
			w.call("choose", { index = 2 })
			t.wait(1)
			check(w.life.form == "hunter_c" and not w.life.flags.exam_C and D.of(w.p) == nil, "the rank at once, and no exam on the record", w.life.form)
		end
		print("4. falling")
		w = t.who[1]
		if letter(w, "D") then
			w.call("choose", { index = 1 })
			t.wait(1)
			local inst = D.of(w.p)
			if inst then
				walk(w, inst, 2)
				t.put(w.p, inst.rooms[inst.at].layout.center + V.new(0, 3, 0))
				t.wait(3)
				local n0 = #t.h.pushes
				D.onDown(w.p)
				t.wait(1)
				check(w.life.alive and inst.state == "lost", "carried out alive", inst.state)
				check(t.said(w.p, n0, "stopped you."), "and told what to do about it")
				t.wait(8)
				if w.life.battle then
					w.call("battleEnd", {})
					t.wait(2)
				end
				check(w.life.form == "hunter_e" and not w.life.flags.hw_reassess_waiting, "still the old rank", w.life.form)
				w.life.queue = {}
				check(HW.reassess(sim, w.life) == "aw_reassess_D", "and the letter comes again after the next Gate")
			else
				check(false, "the exam opens a second time")
			end
		end
		print("5. the other name on the list")
		local me = t.who[2].life
		local name = Exams.rivalName(sim, me)
		me.flags.ls_rival_ally, me.flags.ls_rival_enemy = true, nil
		local a = Exams.pick("rank_exam_C", me, "mage", name)
		me.flags.ls_rival_ally, me.flags.ls_rival_enemy = nil, true
		local e = Exams.pick("rank_exam_C", me, "mage", name)
		me.flags.ls_rival_enemy = nil
		local n = Exams.pick("rank_exam_C", me, "mage", name)
		check(a.bossName == name and a.hunter.name == name and a.hunter.class ~= "mage", "they are your rival, of another class", name .. " " .. a.hunter.class)
		check(a.beats.won[1].line ~= e.beats.won[1].line and n.beats.won[1].line ~= e.beats.won[1].line and Exams.defs.C.beats.won[1].line == n.beats.won[1].line, "friends, enemies and neither each talk their own way")
		check(not string.find(a.keeper[1].say, "{", 1, true) and Exams.defs.C.bossName == "Your rival", "every name is filled in, and the exam itself stays as written")
	end
end)
