--[[
	THE CLASS TRIALS, WALKED (Games/BitLeveling/TrialGates, server/HunterLive/Dungeon, Upgrades).
		lune run tests/trial_check
	The play-test: "just stuck here at class upgrades" (an A-rank mage inside the S+ trial, "8 LEFT",
	nothing to be done). The trial was built as an S-rank Gate whoever walked it, eleven monsters to
	a room.
	  1. an A-rank mage and a B-rank fighter each open the S+ trial: it is built at their own rank
	     (never under B), with small packs, and a room can be cleared in a fair number of blows
	  2. the A-rank mage walks it end to end: every room wakes in order, the way on opens, the
	     boss is there only in the last room, it can be hurt once its intro is over (3 s at most),
	     the Gate is won and the life carries the win (up_won_1: the class upgrade)
	  3. the unstuck safety: monsters put where they can't be reached (out of the room, shielded)
	     are brought out beside the Hunter, awake and hittable; a third time the pack is cleared
	     and the room opens; a boss is never cleared for you
	  4. no telegraph is left on the server's books when the Gate ends
]]
local Rig = require("./work_rig")

Rig.run("trial_check", { hunters = { { "Mira", 601, 5, "mage" }, { "Bo", 602, 4, "fighter" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local D = S.HunterLive.dungeons
	local Vector3 = t.Vector3
	local TUNE = t.Dungeon.TUNING
	-- (a typical Hunter's share of damage, by rank)
	local RANK_DMG = t.Scaling.units()

	local function open(w: any): any
		w.life.flags.up_ready_1 = true
		t.walk(w)
		local report, err = sim:forceEvent(w.life, "bl_trial_1")
		check(report ~= nil, w.name .. ": the S+ trial's card comes up", err)
		local r = w.call("choose", { index = 1 })
		check(r and r.ok and r.dungeon, w.name .. " opens the sealed Gate and is put inside it", r and r.error)
		t.wait(1)
		return D.of(w.p)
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

	print("1. the trial fits the Hunter who walks it")
	local mira, bo = t.who[1], t.who[2]
	local instB = open(bo)
	if instB then
		check(instB.rank == 4 and instB.trial ~= nil, "a B-rank Hunter's S+ trial is a B-rank Gate with the trial's numbers on top", instB.rank)
		local room = instB.rooms[1]
		t.put(bo.p, room.layout.center + Vector3.new(0, 3, 0))
		t.wait(1.5)
		local list = alive(room)
		local hp = 0
		for _, m in list do
			hp += D.hpOf(m)
		end
		local blows = hp / RANK_DMG[4]
		check(#list >= 2 and #list <= TUNE.TRIAL_PACK[1], string.format("its first hall holds %d monsters (%d at most)", #list, TUNE.TRIAL_PACK[1]))
		check(blows <= 220, string.format("the hall is %d plain blows of work for a B-rank (220 at most; it was over 400)", math.floor(blows)))
		D.leave(bo.p)
		t.wait(1)
	end
	local inst = open(mira)
	if not inst then
		return
	end
	check(inst.rank == 5 and inst.story == "trial_1", "an A-rank Hunter's S+ trial is an A-rank Gate", inst.rank)
	check(#inst.rooms == 4 and inst.rooms[4].kind == "boss", "three halls and the boss's room")

	print("2. walked end to end")
	local order, bossSeenEarly, bossHurt = {}, false, nil
	local teleMax = 0
	for _ = 1, 400 do
		if inst.done then
			break
		end
		local room = inst.rooms[inst.at]
		if order[#order] ~= inst.at then
			table.insert(order, inst.at)
		end
		t.put(mira.p, room.layout.center + Vector3.new(0, 3, 0))
		t.wait(0.5)
		local n = 0
		for _ in inst.teles or {} do
			n += 1
		end
		teleMax = math.max(teleMax, n)
		for _, m in alive(room) do
			if m.boss and room.kind ~= "boss" then
				bossSeenEarly = true
			end
			if m.boss and bossHurt == nil then
				-- (its intro: no blow lands for 3 s at most, then every blow does)
				local waited = 0
				local took = select(1, D.guardHit(m, 100, false))
				while took <= 0 and waited < 6 do
					t.wait(0.25)
					waited += 0.25
					took = select(1, D.guardHit(m, 100, false))
				end
				bossHurt = waited <= 3.3 and took > 0
				check(bossHurt, string.format("the boss can be hurt %.2f s after it wakes (3 s at most)", waited))
			end
			m.hum.Health = 0
		end
		t.wait(0.5)
	end
	check(inst.done and inst.state == "won", "the trial is cleared", tostring(inst.state))
	check(table.concat(order, ",") == "1,2,3,4", "its rooms wake in order: 1, 2, 3, the boss", table.concat(order, ","))
	check(not bossSeenEarly and bossHurt ~= nil, "the boss is only in the last room")
	t.wait(2)
	check(mira.life.flags.up_won_1 == true, "the life carries the win: the class upgrade (up_won_1)")
	local left = 0
	for _ in inst.teles or {} do
		left += 1
	end
	check(left == 0, string.format("no marked blow is left on the books when it ends (%d at most at once)", teleMax), left)
	D.leave(mira.p)
	t.wait(1)

	print("3. the unstuck safety")
	TUNE.UNSTUCK_AFTER = 3
	mira.life.flags.up_tried_1, mira.life.flags.up_won_1 = nil, nil
	mira.life.pending, mira.life.battle = nil, nil
	local inst2 = open(mira)
	if not inst2 then
		return
	end
	local room = inst2.rooms[1]
	local c = room.layout.center
	t.put(mira.p, c + Vector3.new(0, 3, 0))
	t.wait(1.5)
	local list = alive(room)
	check(#list >= 2, "the first hall wakes")
	-- every one of them is out of reach: far outside the walls, and shielded like a boss mid-intro
	local function strand()
		for _, m in alive(room) do
			m.model:PivotTo(t.CFrame.new(c + Vector3.new(room.layout.size.X / 2 + 5, 2, 0)))
			m.inertUntil = os.clock() + 1e6
		end
	end
	local function nearMe(): (number, number)
		local me = t.rootPos(mira.p)
		local near, hittable = 0, 0
		for _, m in alive(room) do
			local root = m.model.PrimaryPart
			if root and (root.CFrame.Position - me).Magnitude <= 62 then
				near += 1
			end
			if select(1, D.guardHit(m, 100, false)) > 0 then
				hittable += 1
			end
		end
		return near, hittable
	end
	strand()
	local m0 = t.mark()
	local n0 = #alive(room)
	for _ = 1, 12 do
		t.put(mira.p, c + Vector3.new(0, 3, 0))
		t.wait(0.5)
		if (inst2.unstuckCount or 0) >= 1 then
			break
		end
	end
	local near, hittable = nearMe()
	check((inst2.unstuckCount or 0) >= 1 and near == n0 and hittable == n0, string.format("monsters nobody can reach are brought out beside the Hunter, awake (%d of %d near, %d hittable)", near, n0, hittable))
	check(t.said(mira.p, m0, "out into the open"), "and the Hunter is told")
	-- a blow lands: the count starts again
	local first = alive(room)[1]
	first.hum.Health = first.hum.Health - 1
	t.wait(1)
	check((room.unstuck or 0) == 0, "a blow that lands starts the count again")
	-- stuck three times running: the pack is cleared and the room opens
	local cleared = false
	for _ = 1, 60 do
		strand()
		t.put(mira.p, c + Vector3.new(0, 3, 0))
		t.wait(0.5)
		if inst2.at > 1 or #alive(room) == 0 then
			cleared = true
			break
		end
	end
	check(cleared, "stuck three times running, the pack is cleared and the way on opens")
	-- the boss is never cleared for you
	for _ = 1, 200 do
		local rm = inst2.rooms[inst2.at]
		if rm.kind == "boss" or inst2.done then
			break
		end
		t.put(mira.p, rm.layout.center + Vector3.new(0, 3, 0))
		t.wait(0.5)
		for _, m in alive(rm) do
			m.hum.Health = 0
		end
		t.wait(0.5)
	end
	local bossRoom = inst2.rooms[inst2.at]
	t.put(mira.p, bossRoom.layout.center + Vector3.new(0, 3, 0))
	t.wait(4)
	local boss = inst2.boss and inst2.boss.m
	check(boss ~= nil and D.hpOf(boss) > 0, "the boss wakes in the last room")
	if boss then
		for _ = 1, 40 do
			boss.model:PivotTo(t.CFrame.new(bossRoom.layout.center + Vector3.new(bossRoom.layout.size.X / 2 + 5, 2, 0)))
			boss.inertUntil = os.clock() + 1e6
			for _, m in alive(bossRoom) do
				if m ~= boss then
					m.inertUntil = os.clock() + 1e6
				end
			end
			t.put(mira.p, bossRoom.layout.center + Vector3.new(0, 3, 0))
			t.wait(0.5)
		end
		local root = boss.model.PrimaryPart
		check(D.hpOf(boss) > 0 and not inst2.done, "a stuck boss is never cleared for you")
		t.wait(4)
		check(root and (root.CFrame.Position - t.rootPos(mira.p)).Magnitude <= 62 and boss.inertUntil == nil, "it is brought out beside you, and can be hurt")
	end
	D.leave(mira.p)
	TUNE.UNSTUCK_AFTER = 25
end)
