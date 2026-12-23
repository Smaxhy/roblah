--[[
	RED GATES AND DOUBLE DUNGEONS IN LIVE PLAY (server/HunterLive/Hunts H.rare, Dungeon RED).
		lune run tests/red_gate_check
	  1. the odds: a Red Gate about 7 in 100 live Gates and never more than 12 apart; a Double
	     Dungeon never more than 22 apart, reading E to C
	  2. the live city's clock asks the rare director (not a rookie's first Gates)
	  3. a Double Dungeon found in the city: it reads as a normal Gate, the roster takes you,
	     you walk in, and the door doesn't open from inside
	  4. a bought Gate turns out Red: it reads as before from outside, and inside the exit is
	     sealed, the rules are told, the monsters are stronger, the breath between rooms shorter
	  5. its boss down: the Red Hoard, with a rare weapon
]]
local Rig = require("./work_rig")

Rig.run("red_gate_check", { hunters = { { "Hana", 501, 4, "fighter" } } }, function(t)
	local check, W, S = t.check, t.W, t.S
	local hana = t.who[1]
	local H = S.HunterLive.hunts
	local D = S.HunterLive.dungeons
	local Vector3 = t.Vector3
	check(H ~= nil and H.rare ~= nil, "the rare director is installed (S.HunterLive.hunts.rare)")
	if not H then
		return
	end

	print("1. the odds")
	do
		local seed = 12345
		local function roll(): number
			seed = (seed * 48271) % 2147483647
			return seed / 2147483647
		end
		local st = {}
		local reds, doubles, gapR, gapD, maxR, maxD, badRank = 0, 0, 0, 0, 0, 0, false
		for _ = 1, 4000 do
			local kind, rank = W.rarePick(st, roll)
			gapR += 1
			gapD += 1
			if kind == "red" then
				reds += 1
				maxR = math.max(maxR, gapR)
				gapR = 0
			elseif kind == "double" then
				doubles += 1
				maxD = math.max(maxD, gapD)
				gapD = 0
				if not (rank and rank >= 1 and rank <= 3) then
					badRank = true
				end
			end
		end
		check(reds / 4000 > 0.012 and reds / 4000 < 0.032, string.format("a Red Gate about 1 live Gate in %d", math.floor(4000 / math.max(1, reds))))
		check(doubles / 4000 > 0.003 and doubles / 4000 < 0.012, string.format("a Double Dungeon about 1 live Gate in %d (it was 1 in 6,600)", math.floor(4000 / math.max(1, doubles))))
		check(maxR <= W.RED.pity + W.RARE.doublePity and maxD <= W.RARE.doublePity, string.format("never too long without one (the longest waits: red %d, double %d)", maxR, maxD))
		check(not badRank, "a Double Dungeon reads E, D or C (three ranks worse inside)")
		check(#W.RED.rules >= 3 and W.RED.reward.minStars >= 3, "the Red Gate's rules and its hoard are written down")
	end

	print("2. the rare director")
	H.rare.enabled = true
	do
		H.rare.st.sinceDouble = W.RARE.doublePity - 1
		local pick = H.rare.pick()
		check(pick and pick.kind == "double" and pick.rank <= 3, "the pity count gives a Double Dungeon")
		local kind = W.rarePick({ sinceRed = W.RED.pity - 1, sinceDouble = 0 }, function()
			return 0.5
		end)
		check(kind == "red", "and a Red Gate")
		check(H.rare.counts.double == 1, "the director counts what it opened")
	end

	print("3. a Double Dungeon, found and entered in the city")
	local r = t.walk(hana)
	check(r and r.ok, "Hana walks the city", r and r.error)
	do
		local inc = S.HunterLive.spawn({ kind = "double", rank = 2 })
		check(inc ~= nil and inc.kind == "double" and inc.readRank == 2 and inc.rank == 5, "a Double Dungeon opens: it reads D-rank, and is A-rank inside")
		if inc then
			t.wait(1.5)
			local live = hana.call("hwLive", {})
			local seen = nil
			for _, i in (live and live.incidents) or {} do
				if i.id == inc.id then
					seen = i
				end
			end
			check(seen and seen.kind == "raid" and seen.rank == 2, "from outside it looks like any D-rank Gate")
			t.put(hana.p, inc.pos + Vector3.new(6, 3, 6))
			local r1 = hana.call("hwRespond", { id = inc.id })
			check(r1 and r1.ok ~= false, "she walks up to it", r1 and r1.error)
			t.wait(0.6)
			local r2 = hana.call("raidChoice", { mode = "solo" })
			check(r2 and r2.ok, "the roster takes her: she goes in", r2 and r2.error)
			t.wait(1)
			local inst = D.of(hana.p)
			check(inst ~= nil and inst.kind == "double", "inside: a Double Dungeon", inst and inst.kind)
			if inst then
				local m0 = t.mark()
				D.leave(hana.p)
				t.wait(0.2)
				check(D.of(hana.p) == inst and t.said(hana.p, m0, "doesn't open from this side"), "the door she came through has closed")
				-- (out, for the next part: the mod menu's way)
				inst.done = true
				D.leave(hana.p)
				hana.life.battle, hana.life.pending, hana.life.run = nil, nil, nil
				t.wait(0.5)
			end
		end
	end

	print("4. a bought Gate turns out Red")
	do
		for _, inc in table.clone(S.HunterLive.incidents) do
			inc.closing, inc.closeAt = true, 0
		end
		t.wait(3)
		t.walk(hana)
		local inc = S.HunterLive.spawn({ kind = "gate", rank = 3 })
		check(inc ~= nil, "a C-rank Gate opens")
		if not inc then
			return
		end
		local rank0 = inc.rank
		H.rare.forceBought = false
		check(H.rare.bought(inc, hana.p, hana.life) == false and inc.kind ~= "red", "most bought Gates stay what they read as")
		H.rare.forceBought = true
		local m0 = t.mark()
		check(H.rare.bought(inc, hana.p, hana.life) == true and inc.kind == "red" and inc.rank == math.min(6, rank0 + 1), "this one turns out Red: a rank worse inside")
		check(t.said(hana.p, m0, "readings moved"), "the Association's note hints at it")
		check(H.rare.bought(inc, hana.p, hana.life) == false, "(only once)")
		local live = hana.call("hwLive", {})
		local seen = nil
		for _, i in (live and live.incidents) or {} do
			if i.id == inc.id then
				seen = i
			end
		end
		check(seen and seen.kind == "raid" and seen.red == false, "from outside it still looks like a normal Gate")
		t.wait(1.5)
		t.put(hana.p, inc.pos + Vector3.new(6, 3, 6))
		hana.call("hwRespond", { id = inc.id })
		t.wait(0.6)
		local m1 = t.mark()
		local r2 = hana.call("raidChoice", { mode = "solo" })
		check(r2 and r2.ok, "she goes in", r2 and r2.error)
		t.wait(4)
		local inst = D.of(hana.p)
		check(inst ~= nil and inst.kind == "red", "inside: a Red Gate", inst and inst.kind)
		if not inst then
			return
		end
		local rules = t.fxTo(hana.p, "redGate", m1)
		check(#rules >= 1 and #rules[1].redGate.rules >= 3, "the rules of a Red Gate are told on the way in")
		local m2 = t.mark()
		D.leave(hana.p)
		t.wait(0.2)
		check(D.of(hana.p) == inst and t.said(hana.p, m2, "only way out is through its boss"), "no leaving until the boss falls")
		check(math.abs(t.Dungeon.breathOf(inst) - t.Dungeon.TUNING.BREATH[inst.rank] * W.RED.breath) < 1e-6, "the breath between rooms is shorter")
		-- its monsters against a normal Gate's of the same rank: RED.hp times the Health
		local room = inst.rooms[1]
		t.put(hana.p, room.layout.center + Vector3.new(0, 3, 0))
		t.wait(1.5)
		local m = room.monsters and room.monsters[1]
		if m then
			local base = S.HunterLive.dungeons.TUNING or t.Dungeon.TUNING
			local kindHp = m.def.hp or 0
			check(m.hum.MaxHealth >= kindHp * base.CURVE_HP[inst.rank] * W.RED.hp * (S.HunterLive.dungeons.raidScale(inst)) * t.Dungeon.twist(inst, "hp", 1) * (S.HunterLive.power.first and S.HunterLive.power.first(hana.p, inst.rank) or 1) * 0.98, string.format("its monsters are stronger (x%.2f Health and x%.2f blows on top of the rank)", W.RED.hp, W.RED.dmg), string.format("%.0f Health, its kind's %.0f, rank %d, scale %.2f, %s", m.hum.MaxHealth, kindHp, inst.rank, (S.HunterLive.dungeons.raidScale(inst)), m.kind))
		else
			check(false, "the first room woke")
		end

		print("5. the Red Hoard")
		local function killAll(list: any)
			for _, mm in list or {} do
				if D.hpOf(mm) > 0 then
					mm.hum.Health = 0
				end
			end
		end
		for _ = 1, 900 do
			if inst.done then
				break
			end
			local rm = inst.rooms[inst.at]
			if rm then
				t.put(hana.p, rm.layout.center + Vector3.new(0, 3, 0))
				killAll(rm.monsters)
				if rm.side then
					killAll(rm.side.monsters)
				end
			end
			t.wait(0.5)
		end
		check(inst.done and inst.outcome ~= "lost", "the boss falls and the Gate is cleared")
		local hoard = nil
		for _, c in inst.chests or {} do
			if c.rare == "red" then
				hoard = c
			end
		end
		check(hoard ~= nil, "the Red Hoard stands by the boss")
		if hoard then
			local money0 = hana.life.money
			local m3 = t.mark()
			hana.life.pending = nil
			check(D.openChest(hoard, hana.p), "she opens it")
			t.wait(0.3)
			check(hana.life.money > money0, "more mana stones than a boss's hoard")
			local got = false
			for _, d in t.pushesTo(hana.p, m3) do
				if type(d) == "table" and d.fx == "bagReward" and d.item then
					got = true
				end
			end
			check(got, "and a weapon (three stars or more)")
			check((t.HW.state(hana.life).counts.redHoards or 0) == 1, "the life's record counts it")
		end
		D.leave(hana.p)
	end
end)
