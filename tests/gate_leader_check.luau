--[[
	A GATE GOES ON WHEN ITS LEADER IS GONE (server/HunterLive/GatePass; Engine/Battle pass and part;
	server/Battles fightWith, fightOut, fightOver), played on the whole server: three friends walk a C-rank
	Gate, hall by hall to its boss, and one of them is out of it before the end.
		lune run tests/gate_leader_check
	  1. the leader walks out in hall 2    the next one leads, one line says so; the others clear every hall
	                                       and the boss, and each has their own pay; whoever walked out has had
	                                       theirs, once, and is in another Gate of that kind while this one is
	                                       still being fought
	  2. the leader falls for good         their life is over, the Gate isn't
	  3. the leader falls on Easy          one of two lives: outside, alive, and the Gate goes on
	  4. the leader loses the connection   whichever listener hears it first
	  5. two people                        the same three ways, and the last one out closes the Gate
	  6. a friend who doesn't lead         the same three ways: nothing changes hands
	  7. one leader after another          the last of three brings it home
	  8. down as the boss falls            up again beside the others, with the same pay and the boss's hoard
	  In every case: nobody is left in a fight that is over (their life, their save, the server's list), and
	  nobody is paid twice.
	Exit code 1 on any failure.
]]
local Rig = require("./work_rig")
local GateRig = require("./gate_rig")

Rig.run("gate_leader_check", { maxSeconds = 20000, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" } } }, function(t)
	local check, S, h, sim, HW = t.check, t.S, t.h, t.sim, t.HW
	local D = S.HunterLive.dungeons
	local G = D.group
	local Vector3 = t.Vector3
	local mina, kai, jun = t.who[1], t.who[2], t.who[3]
	local three = { mina, kai, jun }
	local R = GateRig(t)
	local CARD, XP = R.CARD, R.XP
	local begin, again, books, same, said, lines, free = R.begin, R.again, R.books, R.same, R.said, R.lines, R.free
	local enter, toHall, toEnd, fall, home, paid, row, start = R.enter, R.toHall, R.toEnd, R.fall, R.home, R.paid, R.row, R.start
	local function walksOut(_inst: any, w: any)
		D.leave(w.p)
	end

	print("1. the leader walks out")
	;(function()
		local inst, before = start(mina, { kai, jun })
		if not inst then
			return
		end
		local m = t.mark()
		walksOut(inst, mina)
		t.wait(0.5)
		check(not inst.done and D.of(kai.p) == inst and D.of(jun.p) == inst and D.of(mina.p) == nil, "Mina is out, Kai and Jun fight on")
		check(inst.host == kai.p and inst.hostLife == kai.life and kai.life.battle == inst.battle and jun.life.battleWith == tostring(kai.life.id), "it's Kai's Gate now")
		check(lines(jun, m, "Kai leads now.") == 1 and lines(kai, m, "You lead now.") == 1 and lines(jun, m, "leads now") + lines(jun, m, "fight on") == 1, "one line each: Kai leads now")
		local ok, why = free(mina)
		check(ok, "nothing of that Gate is left on Mina", why)
		local out = books(mina)
		check(out.raids == before[mina].raids + 1 and out.won == before[mina].won and out.gates == before[mina].gates and out.wins == before[mina].wins, "it's on her record as one she pulled out of", said(before[mina]) .. "  ->  " .. said(out))
		check(out.xp > before[mina].xp and out.xp <= before[mina].xp + math.ceil(XP.gate[3] * XP.gateFled * 1.5), "with the XP of a Gate left early", out.xp - before[mina].xp)
		local plates = 0
		for _, d in t.pushesTo(mina.p, m) do
			plates += if type(d) == "table" and d.fx == "groupResults" then 1 else 0
		end
		check(plates == 1, "she has her results at once", plates)
		local guilds = sim.pack.hunterWorld.guilds
		local id, no = guilds.raidCard(sim, mina.life, { rank = 3, readRank = 3, n = 900, year = mina.life.year, placeName = "the yard" }, { route = "open" })
		check(id ~= nil or not string.find(tostring(no), "Another raid", 1, true), "and no old card in the way of the next one", no)
		-- (put it back: she takes a whole Gate of her own of that same kind, while theirs goes on)
		mina.life.queue, mina.life.gw.byEvent, mina.life.flags["hw_on_" .. CARD] = {}, {}, nil
		local mine = enter(mina, {})
		check(mine ~= nil and mine ~= inst and not inst.done, "Mina is in another C-rank Gate while theirs is still being fought")
		local atHers = books(mina)
		check(toEnd(inst, { kai, jun }), "Kai and Jun go through the rest of it")
		local plate = paid(inst, { kai, jun }, before, nil)
		check(row(plate, mina).state == "fled" and row(plate, kai).me == true and row(plate, jun).state == "in", "the results name all three, and who pulled out")
		check(same(atHers, books(mina)) and mina.life.battle ~= nil and mine and not mine.done, "their boss's end leaves Mina's own Gate, and her pay, alone", said(atHers) .. "  ->  " .. said(books(mina)))
		check(HW.state(jun.life).history[#HW.state(jun.life).history].with == "Kai", "Jun's record says it was with Kai")
		check(toEnd(mine, { mina }) and mine.state == "won", "and hers is won too", mine and mine.state)
		home(mine, { mina })
		home(inst, { kai, jun })
	end)()

	print("2. the leader falls for good")
	;(function()
		local inst, before = start(mina, { kai, jun })
		if not inst then
			return
		end
		local m = t.mark()
		fall(mina)
		check(inst.players[mina.p] == "down" and inst.host == mina.p, "down, she still leads it: somebody can help her up")
		for _ = 1, 100 do
			t.put(kai.p, inst.rooms[2].layout.center + Vector3.new(0, 3, 0))
			for _, p in { kai.p, jun.p } do
				local hum = p.Character:FindFirstChildOfClass("Humanoid")
				hum.Health = hum.MaxHealth -- (they hold out meanwhile)
			end
			if inst.players[mina.p] ~= "down" then
				break
			end
			t.wait(0.5)
		end
		check(not mina.life.alive, "nobody reaches her, and her life is over")
		check(not inst.done and inst.host == kai.p and kai.life.battle == inst.battle, "the Gate isn't: Kai leads it")
		check(lines(jun, m, "Kai leads now.") == 1 and lines(jun, m, "Mina fell") == 1, "one line says both", lines(jun, m, "Kai leads now."))
		check(toEnd(inst, { kai, jun }), "Kai and Jun go through the rest of it")
		local plate = paid(inst, { kai, jun }, before, nil)
		check(row(plate, mina).name == "Mina" and row(plate, mina).state ~= "in", "the results still name her", row(plate, mina).state)
		check(mina.life.battle == nil and mina.life.battleWith == nil, "her life isn't in a fight")
		t.wait(8)
		home(inst, { kai, jun })
	end)()

	print("3. the leader falls on Easy: one of two lives")
	;(function()
		local inst, before = start(mina, { kai, jun }, mina)
		if not inst then
			return
		end
		fall(mina)
		for _ = 1, 100 do
			for _, p in { kai.p, jun.p } do
				local hum = p.Character:FindFirstChildOfClass("Humanoid")
				hum.Health = hum.MaxHealth
			end
			if inst.players[mina.p] ~= "down" then
				break
			end
			t.wait(0.5)
		end
		check(mina.life.alive and sim:livesOf(mina.life).left == 1 and D.of(mina.p) == nil, "she is outside, alive, with one life left")
		local ok, why = free(mina)
		check(ok and not inst.done and inst.host == kai.p, "free of it, and Kai leads", why)
		local body = mina.p.Character and mina.p.Character:FindFirstChildOfClass("Humanoid")
		check(body and body.Health > body.MaxHealth * 0.2, "on her feet, not at death's door", body and body.Health .. " of " .. body.MaxHealth)
		local atOut = books(mina)
		check(atOut.raids == before[mina].raids + 1 and atOut.won == before[mina].won, "one Gate on her record, not won", said(atOut))
		check(toEnd(inst, { kai, jun }), "Kai and Jun go through the rest of it")
		paid(inst, { kai, jun }, before, nil)
		check(same(atOut, books(mina)), "nothing more for Mina at the end", said(books(mina)))
		home(inst, { kai, jun })
	end)()

	print("4. the leader loses the connection")
	for _, turned in { false, true } do
		(function()
			local inst, before = start(mina, { kai, jun })
			if not inst then
				return
			end
			local m = t.mark()
			h.removePlayer(mina.p, turned)
			t.wait(0.5)
			check(not inst.done and D.of(kai.p) == inst and D.of(jun.p) == inst and inst.host == kai.p and kai.life.battle == inst.battle, "Kai and Jun fight on, and Kai leads" .. (if turned then " (heard the other way round)" else ""))
			check(lines(jun, m, "Kai leads now.") == 1 and not t.said(jun.p, m, "over for you"), "one line, and nobody is told the fight is over")
			local ok, why = free(mina)
			check(ok, "her save isn't in a fight", why)
			check(h.saved.Player_501.life.alive == true, "and she isn't dead for it")
			check(toEnd(inst, { kai, jun }), "Kai and Jun go through the rest of it")
			paid(inst, { kai, jun }, before, nil)
			home(inst, { kai, jun })
			again(mina)
			check(mina.life.alive and mina.life.battle == nil and mina.life.battleWith == nil, "she can come back to her life")
			t.walk(mina)
			check(D.of(mina.p) == nil, "and walks the city")
		end)()
	end

	print("5. two people")
	;(function()
		for _, how in { "walks out", "falls for good", "loses the connection" } do
			local inst, before = start(mina, { kai })
			if not inst then
				return
			end
			if how == "walks out" then
				walksOut(inst, mina)
			elseif how == "loses the connection" then
				h.removePlayer(mina.p)
			else
				fall(mina)
				for _ = 1, 100 do
					local hum = kai.p.Character:FindFirstChildOfClass("Humanoid")
					hum.Health = hum.MaxHealth
					if inst.players[mina.p] ~= "down" then
						break
					end
					t.wait(0.5)
				end
			end
			t.wait(0.5)
			check(not inst.done and inst.host == kai.p and kai.life.battle == inst.battle, "the leader of two " .. how .. ": Kai goes on alone")
			check(toEnd(inst, { kai }), "Kai goes through the rest of it")
			paid(inst, { kai }, before, nil)
			t.wait(8)
			home(inst, { kai })
			if how == "loses the connection" then
				again(mina)
			end
		end
		-- both of them out before the boss: it closes behind the last one
		local inst = start(mina, { kai })
		if not inst then
			return
		end
		walksOut(inst, mina)
		walksOut(inst, kai)
		check(inst.done and inst.state == "fled", "both walk out: the Gate is over", inst.state)
		t.wait(8)
		check(D.instances[inst.id] == nil and D.of(kai.p) == nil and D.of(mina.p) == nil, "and it closes")
		local a, b = free(mina), free(kai)
		check(a and b, "neither of them is left in a fight", tostring(a) .. tostring(b))
		check(HW.state(kai.life).counts.raids == 1 and (HW.state(kai.life).counts.won or 0) == 0 and HW.state(mina.life).counts.raids == 1, "one Gate pulled out of on each record")
	end)()

	print("6. a friend who doesn't lead")
	;(function()
		for _, how in { "walks out", "falls for good", "loses the connection" } do
			local inst, before = start(mina, { kai, jun })
			if not inst then
				return
			end
			local m = t.mark()
			if how == "walks out" then
				walksOut(inst, kai)
			elseif how == "loses the connection" then
				h.removePlayer(kai.p)
			else
				fall(kai)
				for _ = 1, 100 do
					for _, w in { mina, jun } do
						local hum = w.p.Character:FindFirstChildOfClass("Humanoid")
						hum.Health = hum.MaxHealth
					end
					if inst.players[kai.p] ~= "down" then
						break
					end
					t.wait(0.5)
				end
			end
			t.wait(0.5)
			check(not inst.done and inst.host == mina.p and mina.life.battle == inst.battle and jun.life.battleWith == tostring(mina.life.id), "Kai " .. how .. ": Mina still leads, Jun is still with her")
			check(lines(jun, m, "leads now") == 0 and lines(jun, m, "Kai") >= 1, "they are told about Kai, and not that somebody leads")
			local ok, why = free(kai)
			check(ok or not kai.life.alive, "Kai is free of it", why)
			local atOut = if how == "walks out" then books(kai) else nil
			check(toEnd(inst, { mina, jun }), "Mina and Jun go through the rest of it")
			paid(inst, { mina, jun }, before, nil)
			if atOut then
				check(same(atOut, books(kai)), "nothing more for Kai at the end", said(atOut) .. "  ->  " .. said(books(kai)))
				check(HW.state(kai.life).history[#HW.state(kai.life).history].with == "Mina", "his record says it was with Mina")
			end
			t.wait(8)
			home(inst, { mina, jun })
			if how == "loses the connection" then
				again(kai)
			end
		end
	end)()

	print("7. one leader after another")
	;(function()
		local inst, before = start(mina, { kai, jun })
		if not inst then
			return
		end
		walksOut(inst, mina)
		check(inst.host == kai.p and toHall(inst, 3, { kai, jun }), "Mina walks out in hall 2: Kai leads into hall 3")
		h.removePlayer(kai.p)
		t.wait(0.5)
		check(not inst.done and inst.host == jun.p and jun.life.battle == inst.battle and jun.life.battleWith == nil, "Kai's connection goes: Jun leads")
		check(toEnd(inst, { jun }), "Jun goes through the rest of it")
		paid(inst, { jun }, before, nil)
		local a, b = free(mina), free(kai)
		check(a and b, "neither of the two before is left in a fight")
		home(inst, { jun })
		-- (and all three can be asked along again: the server's list of who is in whose fight is empty)
		again(kai)
		for _, w in three do
			begin(w)
			t.walk(w)
		end
		local two = enter(jun, { mina, kai })
		check(two ~= nil and G.isGroup(two), "and the three of them go into the next one together")
		if two then
			check(toEnd(two, { mina, kai, jun }) and two.state == "won", "and clear it", two.state)
			home(two, { mina, kai, jun })
		end
	end)()

	print("8. down as the boss falls")
	;(function()
		local inst, before = start(mina, { kai, jun })
		if not inst then
			return
		end
		check(toHall(inst, #inst.rooms, { mina, kai, jun }), "all three stand in the boss's hall")
		local m = t.mark()
		fall(kai)
		check(inst.players[kai.p] == "down" and not inst.done, "Kai is down, the boss is not")
		check(toEnd(inst, { mina, jun }), "Mina and Jun finish it")
		local ch = kai.p.Character
		local body = ch and ch:FindFirstChildOfClass("Humanoid")
		check(D.of(kai.p) == inst and inst.players[kai.p] == "in" and body and body.Health >= body.MaxHealth * 0.3, "Kai is on his feet beside them", tostring(inst.players[kai.p]) .. ", " .. tostring(body and body.Health))
		local plate = paid(inst, { mina, kai, jun }, before, nil)
		check(row(plate, kai).state == "in", "and nobody's results call him down", row(plate, kai).state)
		check(lines(jun, m, "back up") == 0 and lines(mina, m, "back up") == 0, "no line says that somebody helped him")
		home(inst, { mina, kai, jun })
	end)()
end)
