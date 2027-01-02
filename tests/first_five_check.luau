-- The life screen's route to the first five Gates, including a high Rank Day
-- roll, a public door before the first heartbeat, and a return to normal goals.
local Rig = require("./work_rig")
Rig.run("first_five_check", { hunters = { { "Wren", 501, 4, "fighter" } } }, function(t)
	local w, check, sim = t.who[1], t.check, t.sim
	local live, opening = t.S.HunterLive, sim.pack.opening
	local life = t.grown(w, 7131, 0, { chosenClass = "fighter", birthEra = "under" })
	local function goal(extra: any?): any
		return opening.nextGoal(sim, life, extra)
	end
	life.flags.ot_open = true
	life.pending, life.queue = nil, {}
	check(goal().id == "year" and goal().action == "ageUp", "the first tap after the opening advances one year")
	life.age = 4
	check(goal().action == "ageUp" and string.find(goal().why, "At 5", 1, true), "the first walk is just ahead")
	life.age = 6
	check(goal().action == "openActivities", "the DO goal opens DO")
	life.age = 7
	check(goal().action == "ageUp" and string.find(goal().why, "siren", 1, true), "skipping DO does not hide the next walk")
	life.age = 10
	check(goal().action == "ageUp" and string.find(goal().why, "rival", 1, true), "the last race")
	life.age, life.year = 12, 12
	life.flags.rank_day, life.flags.awakened, life.flags.class_fighter = true, true, true
	life.form = "hunter_b"
	life.flags.rd_licence_offered, life.flags.unregistered = true, true
	check(goal().action == "getLicence", "a declined license can be picked up")
	life.flags.licensed, life.flags.unregistered = true, nil
	sim.pack.journey.state(life)
	local counts = t.HW.state(life).counts
	local extra = { level = 9, free = 8 }
	for cleared = 0, 4 do
		life.jr.c.w = { cleared, 0, 0, 0, 0, 0 }
		counts.raids, counts.won = cleared, cleared
		extra.slot = ({ [1] = "Power", [3] = "Guard" })[cleared]
		local g = goal(extra)
		check(g.action == "nextGate" and g.progress == cleared / 5 and string.find(g.why, "^" .. cleared .. " of 5 Gates cleared"), "Gate " .. (cleared + 1) .. " is one tap away even with points to spend", g.text .. " / " .. g.why)
		check(#g.text <= 25 and #g.why <= 63 and (not extra.slot or g.reward == extra.slot), "short words and only a due slot promised", g.text)
	end
	life.jr.c.w[1], counts.raids, counts.won = 5, 5, 5
	check(goal(extra).id == "points", "the normal skill tree reminder resumes after five wins")
	life.flags.hw_reassess_waiting = true
	life.jr.c.w[1], counts.raids, counts.won = 3, 3, 3
	check(goal(extra).id == "letter", "a waiting rank letter still comes first")
	life.pending = "aw_reassess_A"
	check(goal(extra).action == "ageUp", "a pending letter uses the button that reopens the card")
	life.pending = nil
	life.flags.hw_reassess_waiting = nil
	life.kid = life.kid or {}
	life.kid.again = true
	check(not goal(extra).guideStep, "returning players keep their chapter goals")
	life.kid.again = nil

	-- The shortcut should not send a beginner to the harder Gate already in town.
	life.jr.c.w[1], counts.raids, counts.won = 0, 0, 0
	counts.raids = 1 -- retreated on the first attempt, no wins
	check(goal().guideStep == 1, "an attempt alone does not advance the guide")
	local hard = live.spawn({ site = live.sites[1], rank = 4, kind = "gate", posted = true })
	local r = w.call("hwWalk", { on = true, to = "gate" })
	check(r and r.ok and string.find(r.toast or "", "E-RANK", 1, true), "the arrival message names the actual Gate", r and r.toast)
	local gate = live.gates.next.find(w.p, t.rootPos(w.p), false, nil, true)
	check(gate and gate ~= hard and gate.rank == 1 and not gate.owner and gate.key and (t.rootPos(w.p) - gate.pos).Magnitude < 47, "a B-rank beginner faces a free E-rank Gate")
	if not gate then
		return
	end
	local function doors()
		local list = {}
		for _, d in t.named("EnterGateDoor") do
			if (d.Parent.CFrame.Position - gate.pos).Magnitude < 10 then
				table.insert(list, d)
			end
		end
		return list
	end
	local first = doors()
	check(#first == 1, "the prompt is ready without a wait")
	live.gates.step()
	check(#doors() == 1 and doors()[1] == first[1], "the city update leaves the original prompt in place")
	if first[1] then
		t.put(w.p, gate.pos + t.Vector3.new(10, 3, 0))
		t.h.wrap(first[1]).Triggered:Fire(w.p)
		t.wait(1)
		local inst = live.dungeons.of(w.p)
		check(inst and inst.maiden and inst.goal.id == "pup" and #inst.rooms == 3, "the short first Gate actually opens")
		check(w.p.Character:GetAttribute("NewHunter") == 1, "the simplified HUD agrees with the dungeon")
		if inst then
			live.dungeons.finish(inst, "won")
			t.wait(0.5)
			local view = live.gates.next.view(w.p, inst)
			check(view and view.guideStep == 2, "the results point to Gate 2 after the first win", view and view.guideStep)
			check(goal().guideStep == 2, "going home gives the same step", goal().text)
			sim.pack.journey.check(sim, life, sim.newReport())
			local folded = life.jr.hn
			t.HW.addHistory(life, { role = "raided", kind = "raid", won = false })
			t.HW.addHistory(life, { role = "declined", kind = "raid", won = true })
			t.HW.addHistory(life, { role = "raided", kind = "raid", won = true })
			check(goal().guideStep == 3 and life.jr.hn == folded, "the second win counts even before the Journal refreshes", goal().guideStep)
			sim.pack.journey.check(sim, life, sim.newReport())
			check(goal().guideStep == 3 and life.jr.hn > folded, "refreshing the Journal does not count it twice", goal().guideStep)
		end
	end
end)
