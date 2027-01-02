local Rig = require("./work_rig")
Rig.run("weekly_gate_check", { hunters = { { "Tam", 651, 2 }, { "Win", 652, 3 } } }, function(t)
	local S, check = t.S, t.check
	local a, b = t.who[1], t.who[2]
	local D, boards = S.HunterLive.dungeons, S.Leaderboards
	local Weekly = t.h.require(t.h.serverRoot.HunterLive.WeeklyGate)
	local seen = {}
	local week = boards.weekNumber()
	for i = 1, 12 do
		local d = Weekly.of(week + i)
		local _, dividers = string.gsub(d.line, "·", "")
		check(not seen[d.line] and dividers >= 1 and dividers <= 2 and d.line == Weekly.of(week + i + 12).line, "distinct week " .. i)
		seen[d.line] = true
		local m = { def = { dmg = 100 }, hum = { MaxHealth = 100, WalkSpeed = 10 } }
		Weekly.tune(d, m)
		check((m.def.dmg == 75) == (d.calm == true) and (m.def.dmg == 125) == (d.heavy == true)
			and (m.hum.MaxHealth == 75) == (d.thin == true) and (m.hum.MaxHealth == 125) == (d.shell == true)
			and (m.hum.WalkSpeed == 14) == (d.swift == true), "week " .. i .. " matches its card")
	end
	boards.weekNumber = function() return week end
	local function bag(w) return w.life.mats and w.life.mats.crystals or 0 end
	local initial = bag(a)
	local function open(w)
		local r = w.call("towerClimb", { op = "weekly", time = 0.01, reward = 800, week = -1 })
		assert(r.ok, r.error)
		local inst = assert(D.of(w.p))
		inst.entryReadyAt = 0
		for i = 1, 8 do
			D.step(inst.startedAt + i)
			if inst.boss then break end
		end
		local def = Weekly.of(week)
		assert(inst.boss and inst.tower.weekly.name == def.name and inst.rooms[1].waves[1] == (if def.pack then 4 else 2))
		if def.dry then assert(not D.potion(w.p, true)) end
		return inst
	end
	local function finish(w, inst, time)
		local room = inst.rooms[1]
		for _, m in room.monsters do m.hum.Health = 0 end
		D.step(room.wokeAt + time)
		assert(inst.tower.moveAt)
		D.step(inst.tower.moveAt + 1)
		assert(not D.of(w.p))
	end
	local ia, ib = open(a), open(b)
	check(ia.tower.seed == ib.tower.seed and ia.theme == ib.theme and ia.boss.id == ib.boss.id and ia.boss.maxHp == ib.boss.maxHp, "same challenge for different ranks")
	finish(b, ib, 55)
	finish(a, ia, 65)
	check(bag(a) == initial + 3 and not a.session.profile.Data.bests.tower, "weekly first clear, no tower credit")
	local list = boards.view("weeklyGate", a.p.UserId).entries
	check(list[1].value == 5500 and list[2].display == "1:05.00" and list[2].you, "server times and fastest first")
	finish(a, open(a), 68)
	finish(a, open(a), 51)
	list = boards.view("weeklyGate", a.p.UserId).entries
	check(list[1].you and list[1].value == 5100 and bag(a) == initial + 3, "a better time, one reward")
	check(D.tower.weekly(a.p, true), "mod practice")
	local drill = D.of(a.p)
	drill.entryReadyAt = 0
	for i = 1, 8 do
		D.step(drill.startedAt + i)
		if drill.boss then break end
	end
	finish(a, drill, 5)
	check(boards.view("weeklyGate", a.p.UserId).entries[1].value == 5100, "no practice times")
	local stale = open(a)
	week += 1
	finish(a, stale, 35)
	check(#boards.view("weeklyGate", a.p.UserId).entries == 0 and bag(a) == initial + 3, "a run crossing Monday cannot earn the new week's prize")
	finish(a, open(a), 70)
	check(bag(a) == initial + 6 and boards.view("weeklyGate", a.p.UserId).entries[1].value == 7000, "the next week pays once and uses a fresh board")
end)
