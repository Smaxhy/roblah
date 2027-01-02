--[[
	THE WAY DOWN (docs/DUNGEON_BENEATH.md; server/HunterLive/Beneath): found behind a boss, gone into, walked, and out
	again, on the live server.
	  1. most Gates are only Gates; who isn't strong enough is never shown it; the sure one comes
	  2. no way out, then the gate, then the way down; nobody goes: the way out is there again
	  3. down: the same life, a new Gate of four parts; the doors; the plate; the fight waits for the film
	  4. both of a party: one presses, the other has time to; a film is over when it is for both
	  5. it is won: the last film, the way out, and nobody is left anywhere
	Run: lune run tests/beneath_frame_check
]]
local Rig = require("./work_rig")
Rig.run("beneath_frame_check", { maxSeconds = 60000, hunters = { { "Kai", 941, 6, "fighter" }, { "Mira", 942, 6, "mage" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local HL = S.HunterLive
	local D = HL.dungeons
	local B = D.beneath
	local kai, mira = t.who[1], t.who[2]
	local function pushed(cue: string, n0: number, who: any?): any
		for i = n0 + 1, #t.h.pushes do
			local q = t.h.pushes[i]
			if type(q.payload) == "table" and q.payload.fx == "beneath" and q.payload.cue == cue and (not who or q.player == who.p) then
				return q.payload
			end
		end
		return nil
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
	local function heal(w: any)
		local h = w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = h.MaxHealth
		end
	end
	check(B ~= nil and B.way ~= nil, "the dungeon beneath is part of the live game")
	if not B then
		return
	end
	-- ── 1. who, and how often ──
	local level = 1000
	HL.upgrades.levelOf = function()
		return level
	end
	local function fake(plus: number?): any
		local room = { layout = { center = V.new(0, 0, 0), size = t.h.wrap and Vector2 and Vector2.new(80, 90) or nil, floorY = 0, near = V.new(0, 0, 45), height = 50 } }
		return { raid = true, kind = "raid", rank = 6, plus = plus, rooms = { room }, battle = {}, players = { [kai.p] = "in" }, layout = {} }
	end
	do
		local X = B.X
		local random = X.random
		local found, n = 0, 400
		X.random = random
		local book = B.way.bookOf(kai.life)
		local standing = X.standing
		X.standing = function()
			return { kai.p }
		end
		local longest = 0
		for _ = 1, n do
			local was = book.n or 0
			if B.way.found(fake(2)) then
				found += 1
				longest = math.max(longest, was + 1)
			end
		end
		check(found > n / 14 and found < n / 4.5, string.format("above S it is found about once in eight: %d of %d", found, n))
		check(longest <= B.Config.FIND.sure, "and by the twenty-fifth for certain", longest)
		X.random = function()
			return 0.999
		end
		book.n = 0
		level = 300
		local low = 0
		for _ = 1, 60 do
			low += if B.way.found(fake(2)) then 1 else 0
		end
		check(low == 0, "a Hunter under level " .. B.Config.FIND.level .. " never sees it", low)
		level = 1000
		local e = fake(2)
		e.rank = 3
		check(not B.way.found(e), "nor does a C-rank Gate have it")
		local red = fake(2)
		red.kind = "red"
		check(not B.way.found(red), "nor a Red Gate")
		-- the hidden quest: from A rank, in the middle of a Gate
		local rankOf, Q = X.HW.playerRank, B.Config.QUEST
		local mine, cues = 5, {}
		X.HW.playerRank = function()
			return mine
		end
		local cue = B.cue
		B.cue = function(_i: any, c: string, d: any)
			table.insert(cues, c .. " " .. tostring(d and d.say))
		end
		local function gate(rank: number): any
			local g = fake(nil)
			g.rank = rank
			return g
		end
		local life = kai.life
		life.flags = life.flags or {}
		local licensed = life.flags.licensed
		life.flags.licensed = true
		level, book.q = 1, 0
		local came = 0
		for i = 1, Q.sure do
			local g = gate(5)
			B.way.cleared(g, g.rooms[1])
			if g.sysDue then
				came = i
				B.way.boss(g)
				check(g.sysQuest and cues[#cues] == "quest QUEST", "an A-rank Hunter gets the hidden quest, before the boss at the latest", cues[#cues])
				B.way.boss(g)
				check(cues[#cues] == "quest QUEST_BOSS", "and is told once more")
				check(B.way.found(g) and g.beneath ~= nil, "that boss down, the way is there for certain, at A rank and any level")
				break
			end
		end
		check(came == Q.sure, "by the fourteenth such Gate for certain", came)
		X.random = function()
			return 0
		end
		mine = 4
		local b = gate(5)
		B.way.cleared(b, b.rooms[1])
		check(not b.sysDue, "a B-rank Hunter never gets it")
		mine = 5
		local low = gate(3)
		B.way.cleared(low, low.rooms[1])
		check(not low.sysDue, "nor does it come in a C-rank Gate")
		B.cue, X.HW.playerRank, life.flags.licensed, level = cue, rankOf, licensed, 1000
		X.random, X.standing = random, standing
		book.n = 0
	end
	-- ── 2. found ──
	local function raid(w: any): any
		local inst = t.enterGate and t.enterGate(w, { rank = 6 }) or nil
		return inst
	end
	local _ = raid
	local n0 = #t.h.pushes
	local err = B.way.enter(kai.p)
	check(err == nil, "straight down", err)
	local inst = D.of(kai.p)
	check(inst ~= nil and inst.story == "beneath_1" and #inst.rooms == 4, "a Gate of four parts", inst and inst.story)
	if not inst then
		return
	end
	check(inst.title == "No Record", "it has no record", inst.title)
	check(inst.groundAt ~= nil and inst.tiles ~= nil and inst.backAt ~= nil, "its ground is known to the fall net")
	t.wait(3)
	-- ── 3. walked ──
	local function at(w: any, to: any)
		w.p.Character:PivotTo(t.CFrame.new(to + V.new(0, 3.5, 0)))
	end
	for k = 1, 2 do
		local ok = waitFor(20, function()
			heal(kai)
			return inst.rooms[k].state == "active"
		end)
		check(ok, "stretch " .. k .. " wakes", inst.rooms[k].state)
		local foes = inst.rooms[k].trial and inst.rooms[k].trial.foes or {}
		if k ~= 2 then
			for n, m in foes do
				local top = nil
				for _, q in inst.layout.plinths or {} do
					top = if q.zone == k and q.wakes == n then q.top else top
				end
				if m.asleep then
					check(m.model:GetAttribute("SysAct") == "statue" and string.find(tostring(m.hum.HealthDisplayType), "AlwaysOff") ~= nil and string.find(tostring(m.hum.DisplayDistanceType), "None") ~= nil,
						"a statue that will wake has no name and no bar, and stands like the others")
					check(not top or (m.root or m.model.PrimaryPart).CFrame.LookVector:Dot(top.LookVector) > 0.99, "and looks where its plinth looks")
					local at = (m.root or m.model.PrimaryPart).Position
					check(not top or (at - top.Position).Magnitude < 40 and math.abs(at.X - top.X) + math.abs(at.Z - top.Z) < 0.1, "in the middle of it", top and at.X - top.X)
				end
			end
			check(inst.layout.model:GetAttribute("Stand" .. k) == #foes, "and a player's computer knows how many statues are more than stone", tostring(inst.layout.model:GetAttribute("Stand" .. k)))
		end
		check(#foes > 0, "  something lives in it: " .. #foes)
		if k == 1 then
			local still = true
			for _, m in foes do
				still = still and m.asleep == true
			end
			check(still, "  the statues stand, till you have gone past")
		end
		at(kai, inst.rooms[k + 1].layout.near)
		local done = waitFor(8, function()
			heal(kai)
			return inst.rooms[k].state == "cleared"
		end)
		check(done, "  and it is behind you once you are across")
	end
	waitFor(20, function()
		heal(kai)
		return inst.rooms[3].state == "active"
	end)
	local box = inst.layout.doorsBox
	at(kai, box.cf.Position - V.new(0, box.size.Y / 2 - 1, 0))
	local down = waitFor(8, function()
		return pushed("doors", n0, kai) ~= nil
	end)
	check(down, "the doors open")
	local film = waitFor(8, function()
		return pushed("film", n0, kai)
	end)
	check(film and film.name == "system" and film.from == nil, "the film begins, from its start", film and film.name)
	local p = kai.p.Character.PrimaryPart.Position
	local c = inst.layout.plate
	check(math.abs(p.Z - (c.Z + B.Lay.START[2])) < 12 and math.abs(p.X - c.X) < 12, "they stand where it will leave them", tostring(p - c))
	check(inst.boss ~= nil and inst.boss.own == "system", "THE SYSTEM is there, and runs itself", inst.boss and inst.boss.own)
	check(inst.rooms[4].holdUntil ~= nil, "the fight waits")
	t.wait(5)
	check(inst.rooms[4].holdUntil ~= nil, "  and goes on waiting")
	S.handlers.hwBeneath(kai.p, kai.session or S.sessions[kai.p], { n = film and film.n })
	t.wait(1.5)
	check(inst.rooms[4].holdUntil == nil, "  till it is over on their screen")
	-- ── 5. won ──
	local Authority = t.h.require(t.h.serverRoot.HunterLive.Authority)
	local rolls, roll = 0, Authority.roll
	Authority.roll = function(...)
		rolls += 1
		return roll(...)
	end
	local n1 = #t.h.pushes
	inst.boss.m.hum.Health = 0
	local last = waitFor(6, function()
		return pushed("film", n1, kai)
	end)
	check(last and last.name == "systemend", "it falls: the last film", last and last.name)
	t.wait(1)
	check(not inst.done, "nothing is over while it plays")
	S.handlers.hwBeneath(kai.p, S.sessions[kai.p], { n = last and last.n })
	local won = waitFor(6, function()
		return inst.done
	end)
	check(won and inst.state == "won", "then it is won", inst.state)
	check(inst.exitGate ~= nil, "and there is a way out")
	do
		-- (its prize)
		local life = kai.life
		local Forge = t.h.require(t.h.sharedRoot.Hunter.Forge)
		local arm, ring = nil, nil
		for _, g in life.stash or {} do
			arm = if string.find(g, "bn_last_rule", 1, true) then g else arm
			ring = if g == "wr_bn_ring" then g else ring
		end
		check(arm ~= nil and sim.pack.gear[arm] ~= nil, "their class's weapon is theirs", arm)
		ring = if life.gear.back == "wr_bn_ring" or table.find(life.wardrobe or {}, "wr_bn_ring") then "wr_bn_ring" else nil
		check(ring ~= nil and sim.pack.gear[ring] ~= nil, "and the ring it lost: worn, or in the wardrobe, never loose in the bag", ring)
		do
			local ids, attr = sim.pack.wearables.visuals(sim, { gear = { back = "wr_bn_ring" } })
			check(table.find(ids, "acc_x_bn_ring") ~= nil and string.find(attr, "bn_ring", 1, true) ~= nil, "and it shows on the body", table.concat(ids, ",") .. " / " .. attr)
		end
		check((Forge.mats(life).admin or 0) == 5, "and five shards of its core", Forge.mats(life).admin)
		check(life.flags.title_uncorrected == true and life.flags.bn_wins == 1, "and the title")
		check(rolls == 1, "one roll for the Authority", rolls)
		check(B.way.bookOf(life).won == 1, "the way down knows they have won")
		-- (a shard pays for a step nobody has the rest for, and only then)
		local cost = { money = 10, crystals = 9999, cores = 50, coreGrade = 6 }
		life.money = 1000
		local ok = Forge.afford(life, cost)
		Forge.take(life, cost)
		check(ok == true and Forge.mats(life).admin == 4 and life.money == 990, "a shard is all of the crystals and cores of a step", Forge.mats(life).admin)
	end
	D.leave(kai.p)
	t.wait(4)
	check(D.of(kai.p) == nil and kai.life.battle == nil, "and nobody is left down there")
	-- ── 4. two of them, seen before ──
	-- (and if the roll is a yes: their film, and only theirs)
	Authority.roll = function(p: any)
		return p == mira.p
	end
	local n2 = #t.h.pushes
	check(B.way.enter(kai.p, { mira.p }) == nil, "two go down")
	t.wait(2)
	check(D.of(mira.p) ~= nil and D.of(mira.p) == D.of(kai.p), "into the same place")
	local two = D.of(kai.p)
	if two and D.of(mira.p) == two then
		B.drop(two, two.rooms[4])
		two.at = 4
		for i = 1, 3 do
			two.rooms[i].state = "cleared"
		end
		local f1 = waitFor(8, function()
			return pushed("film", n2, kai)
		end)
		local f2 = pushed("film", n2, mira)
		check(f1 and f1.from == nil and f2 and f2.from == nil, "who has seen it sees all of it again, as who hasn't", f1 and f1.from)
		check(f1 and f1.again == 37.6 and f1.long == 47, "  (and is told where its end begins, for who wants them short)", f1 and f1.again)
		S.handlers.hwBeneath(kai.p, S.sessions[kai.p], { n = f1 and f1.n })
		t.wait(2)
		check(two.rooms[4].holdUntil ~= nil, "one of them is back: the fight waits for the other")
		-- (the other's computer needs a minute to build it, and shows it in three quarters of one: they see its end)
		local hold = two.rooms[4]
		t.wait(54)
		check(hold.holdUntil ~= nil, "  a minute of building")
		S.handlers.hwBeneath(mira.p, S.sessions[mira.p], { n = f2 and f2.n, begun = true })
		t.wait(44)
		check(hold.holdUntil ~= nil and not two.bnFilm.seen[mira.p], "  and from its first picture on the whole length of it, on a slow computer too")
		local boss = two.boss
		check(boss.m.inertUntil > t.h.now() and (boss.nextPattern or 0) > t.h.now(), "    nothing can be hurt and nothing strikes meanwhile")
		S.handlers.hwBeneath(mira.p, S.sessions[mira.p], { n = f2 and f2.n })
		t.wait(1.5)
		check(hold.holdUntil == nil, "  and goes on when both are")
		local n3 = #t.h.pushes
		two.boss.m.hum.Health = 0
		local e = waitFor(6, function()
			return pushed("film", n3, kai)
		end)
		-- (who began it and is never heard of again is waited for, but not for ever)
		S.handlers.hwBeneath(kai.p, S.sessions[kai.p], { n = e and e.n })
		S.handlers.hwBeneath(mira.p, S.sessions[mira.p], { n = e and e.n, begun = true })
		t.wait(12)
		check(not two.done, "the ending waits for who is still watching it")
		waitFor(30, function()
			return two.done
		end)
		check(two.done, "  and not for ever")
		t.wait(0.5)
		local function heirs(w: any): boolean
			for i = n3 + 1, #t.h.pushes do
				local q = t.h.pushes[i]
				if q.player == w.p and type(q.payload) == "table" and q.payload.fx == "beneath" and q.payload.name == "inherit" then
					return true
				end
			end
			return false
		end
		check(heirs(mira) and not heirs(kai), "whoever inherits sees it, and nobody else does")
		check((two.closeAt or 0) - t.h.now() > 60, "and the place stays open for that long", (two.closeAt or 0) - t.h.now())
		D.leave(mira.p)
		D.leave(kai.p)
		t.wait(3)
	end
end)
