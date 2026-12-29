--[[
	COMING BACK TO A GATE (server/HunterLive/GateSeats; WithFriends' backTo; Progress.halls), played on the whole
	server: three friends in a C-rank Gate, one of them loses the connection and comes back.
		lune run tests/gate_back_check
	  1. in time        the title's first button says whom they go back to; one press and they stand beside them,
	                    with their own Health and potions, what they had picked up and opened; the clear pays them once
	  2. twice in a row, and the second time they had led it; at the boss's door too
	  3. they were down   on their feet again, only just: never a death
	  4. too late       the Gate is won meanwhile: the button is gone, one line, the XP for their halls, once
	  5. lost, or walked out of, meanwhile
	  6. it ends while they are on the title
	  7. they take another Gate instead: their halls are paid, and the old place is free
	  8. another server, where nobody knows that Gate; a save somebody has tampered with
	  9. a friend they were with, out in the city: the same button
	 10. the friends are on another server (server/FriendServers): the button is there too, one press goes to
	     that server, and the other half of the press is done there. In Studio: one friendly line
	Exit code 1 on any failure.
]]
local Rig = require("./work_rig")
local GateRig = require("./gate_rig")

Rig.run("gate_back_check", { maxSeconds = 20000, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" } } }, function(t)
	local check, S, h, HW = t.check, t.S, t.h, t.HW
	local D = S.HunterLive.dungeons
	local X = D.seats
	local Vector3 = t.Vector3
	local mina, kai, jun = t.who[1], t.who[2], t.who[3]
	local R = GateRig(t)
	local XP = R.XP
	h.befriend(501, 502)
	h.befriend(501, 503)
	h.befriend(502, 503)

	local function hum(w: any): any
		return w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	-- (the line about a Gate that ended without them, and every change of the button)
	local function told(w: any, since: number): ({ string }, any)
		local over, back = {}, nil
		for _, d in t.pushesTo(w.p, since) do
			if type(d) == "table" then
				if d.gateOver then
					table.insert(over, d.gateOver)
				end
				if d.backTo ~= nil then
					back = d.backTo
				end
			end
		end
		return over, back
	end
	-- (what the app gets as the title comes up)
	local function title(w: any): any
		local r = w.call("hello", { openingFinished = true })
		return r and r.backTo
	end

	print("1. in time")
	;(function()
		local inst, before = R.start(kai, { mina, jun })
		if not inst then
			return
		end
		local w = S.HunterLive.combatOf and t.L and t.L.walking[mina.p]
		local chest = D.spawnChest(inst, inst.rooms[1].layout.center, inst.rooms[1].layout.floorY, false)
		check(D.openChest(chest, mina.p), "Mina opens a chest")
		hum(mina).Health = hum(mina).MaxHealth * 0.6
		D.potion(mina.p)
		local left = mina.p.Character:GetAttribute("Potions")
		hum(mina).Health = hum(mina).MaxHealth * 0.4
		local atDrop = R.books(mina)
		h.removePlayer(mina.p)
		t.wait(1)
		check(not inst.done and inst.host == kai.p, "Mina's connection goes; Kai and Jun fight on")
		check(h.saved.Player_501.life.gateSeat ~= nil, "her place is written on her life")
		check(R.toHall(inst, 3, { kai, jun }), "they are in hall 3 by the time she is back")
		R.again(mina)
		-- (a crystal of the hall before may lie right where she comes in: picked up, it is loot of the fight and no
		-- pay for the way back, so none lies there now)
		for _, c in require("./loader").globals.workspace:GetDescendants() do
			if c.Name == "ManaCrystal" then
				c:Destroy()
			end
		end
		local b = title(mina)
		check(b and b.gate == true and b.name == "Kai" and string.find(b.line, "hall 3 of " .. #inst.rooms, 1, true) ~= nil, "her title says GO BACK TO KAI, and where they are", b and (b.name .. ": " .. b.line))
		local m = t.mark()
		local r = mina.call("frBack", {})
		t.wait(0.5)
		check(r and r.ok and D.of(mina.p) == inst and inst.players[mina.p] == "in", "one press, and she is in it", r and r.error)
		local a, c = t.rootPos(mina.p), t.rootPos(kai.p)
		check(a and c and (a - c).Magnitude < 30, "beside Kai", a and c and (a - c).Magnitude)
		check(math.abs(hum(mina).Health / hum(mina).MaxHealth - 0.4) < 0.08, "with the Health she had", hum(mina).Health .. " of " .. hum(mina).MaxHealth)
		check(mina.p.Character:GetAttribute("Potions") == left, "and the potions she had", tostring(mina.p.Character:GetAttribute("Potions")) .. " / " .. tostring(left))
		check(R.lines(jun, m, "Mina is back.") == 1 and R.lines(kai, m, "Mina is back.") == 1 and R.lines(mina, m, "You're back in.") == 1, "one line each")
		check(mina.life.gateSeat == nil and mina.life.battleWith == tostring(kai.life.id), "her ticket is used, and it is her fight again")
		check(not D.openChest(chest, mina.p), "the chest she opened stays opened")
		check(R.same({ xp = atDrop.xp, crystals = atDrop.crystals, money = atDrop.money, raids = atDrop.raids }, { xp = R.books(mina).xp, crystals = R.books(mina).crystals, money = R.books(mina).money, raids = R.books(mina).raids }), "nothing was paid for the way back", R.said(R.books(mina)))
		local again = mina.call("frBack", {})
		check(again and not again.ok, "a second press does nothing", again and again.error)
		check(R.toEnd(inst, { kai, mina, jun }), "the three of them go through the rest of it")
		local plate = R.paid(inst, { kai, mina, jun }, before)
		local mine = 0
		for _, x in plate do
			mine += if x.userId == 501 then 1 else 0
		end
		check(mine == 1 and #plate == 3 and R.row(plate, mina).state == "in" and R.row(plate, mina).chests >= 1, "one row for her on the results, with what she did before", mine .. " of " .. #plate .. ", chests " .. tostring(R.row(plate, mina).chests))
		local crew = S.Crews.crewOf(501)
		check(crew and table.find(crew.members, 502) ~= nil, "and she is in their party again")
		R.home(inst, { kai, mina, jun })
		local _ = w
	end)()

	print("2. twice, the second time as the leader; and at the boss")
	;(function()
		local inst, before = R.start(mina, { kai, jun })
		if not inst then
			return
		end
		h.removePlayer(mina.p, true)
		t.wait(0.5)
		R.again(mina)
		check(inst.host == kai.p and (mina.call("frBack", {}) or {}).ok == true and D.of(mina.p) == inst, "she led it, and comes back to Kai's Gate")
		check(R.toHall(inst, 3, { mina, kai, jun }), "hall 2 is cleared together")
		h.removePlayer(mina.p)
		t.wait(0.5)
		check(R.toHall(inst, #inst.rooms, { kai, jun }), "the others reach the boss")
		for _ = 1, 60 do
			for k, w in { kai, jun } do
				t.put(w.p, inst.rooms[#inst.rooms].layout.center + Vector3.new(k * 3, 3, 0))
			end
			if inst.state == "boss" then
				break
			end
			t.wait(0.5)
		end
		R.again(mina)
		local b = title(mina)
		check(inst.state == "boss" and b ~= nil and string.find(b.line, "at the boss", 1, true) ~= nil, "her place is kept at the boss too", b and b.line or inst.state)
		check((mina.call("frBack", {}) or {}).ok == true and D.of(mina.p) == inst, "and she is back in")
		check(R.toEnd(inst, { mina, kai, jun }), "they put him down together")
		R.paid(inst, { mina, kai, jun }, before)
		R.home(inst, { mina, kai, jun })
	end)()

	print("3. down when it happened")
	;(function()
		local inst, before = R.start(kai, { mina, jun })
		if not inst then
			return
		end
		R.fall(mina)
		check(inst.players[mina.p] == "down", "Mina is down")
		h.removePlayer(mina.p)
		t.wait(45) -- (longer than anybody has to help her up)
		for _, w in { kai, jun } do
			hum(w).Health = hum(w).MaxHealth
		end
		R.again(mina)
		check(mina.life.alive == true, "a lost connection is never a death")
		local r = mina.call("frBack", {})
		check(r and r.ok and inst.players[mina.p] == "in" and hum(mina).Health > 0 and hum(mina).Health <= hum(mina).MaxHealth * 0.25, "back on her feet, only just", r and r.error or hum(mina).Health)
		check(R.toEnd(inst, { kai, mina, jun }), "through the rest of it")
		R.paid(inst, { kai, mina, jun }, before)
		R.home(inst, { kai, mina, jun })
	end)()

	print("4. too late: it is won")
	;(function()
		local inst, before = R.start(kai, { mina, jun })
		if not inst then
			return
		end
		h.removePlayer(mina.p)
		check(R.toEnd(inst, { kai, jun }) and inst.state == "won", "the others clear it without her")
		R.paid(inst, { kai, jun }, before)
		local m = t.mark()
		R.again(mina)
		local b = title(mina)
		check(b == nil or b.gate ~= true, "no button for a Gate that is over", b and b.line)
		t.wait(2.5)
		local over = told(mina, m)
		check(#over == 1 and string.find(over[1], "Kai and Jun cleared that Gate.", 1, true) ~= nil, "one line: how it ended, and who finished it", table.concat(over, " | "))
		local a = R.books(mina)
		local gain = a.xp - before[mina].xp
		check(gain >= math.floor(XP.gate[3] * XP.gateFled) and gain < XP.gate[3], "the XP for her hall", gain)
		check(#over == 1 and string.find(over[1], tostring(gain) .. " XP", 1, true) ~= nil, "and the line says how much", over[1])
		check(a.raids == before[mina].raids and a.won == before[mina].won and a.gates == before[mina].gates, "it's no clear, and nothing she ran from")
		t.wait(10)
		title(mina)
		t.wait(2.5)
		check(#(told(mina, m)) == 1 and R.books(mina).xp == a.xp and mina.life.gateSeat == nil, "once, however often she looks")
		local r = mina.call("frBack", {})
		check(r and (not r.ok or D.of(mina.p) == nil), "and no way back into it", r and r.error)
		h.removePlayer(mina.p)
		R.again(mina)
		t.wait(2.5)
		check(R.books(mina).xp == a.xp, "nor again after the next visit")
		R.home(inst, { kai, jun })
	end)()

	print("5. walked out of, or lost, meanwhile")
	;(function()
		local inst, before = R.start(kai, { mina, jun })
		if not inst then
			return
		end
		h.removePlayer(mina.p)
		D.leave(jun.p)
		D.leave(kai.p)
		check(inst.done, "the others walk out of it")
		local m = t.mark()
		R.again(mina)
		title(mina)
		t.wait(2.5)
		local over = told(mina, m)
		check(#over == 1 and string.find(over[1], "Kai walked out of that Gate.", 1, true) ~= nil, "she is told", over[1])
		check(R.books(mina).xp > before[mina].xp, "and her hall counts")
		t.wait(8)
		inst, before = R.start(kai, { mina, jun })
		if not inst then
			return
		end
		h.removePlayer(mina.p)
		R.fall(jun)
		R.fall(kai)
		t.wait(0.5)
		for _ = 1, 120 do
			if inst.done then
				break
			end
			t.wait(0.5)
		end
		check(inst.done and inst.state == "lost", "the others fall in it", inst.state)
		m = t.mark()
		R.again(mina)
		title(mina)
		t.wait(2.5)
		over = told(mina, m)
		check(#over == 1 and string.find(over[1], "That Gate was lost.", 1, true) ~= nil and mina.life.alive == true, "she is told, and lives", over[1])
		t.wait(8)
	end)()

	print("6. it ends while she looks at the title")
	;(function()
		local inst, before = R.start(kai, { mina, jun })
		if not inst then
			return
		end
		h.removePlayer(mina.p)
		R.again(mina)
		check((title(mina) or {}).gate == true, "the button is there")
		local m = t.mark()
		check(R.toEnd(inst, { kai, jun }) and inst.state == "won", "the others clear it")
		t.wait(2.5)
		local over, back = told(mina, m)
		check(back == false and #over == 1, "the button goes, and the line comes, by itself", tostring(back) .. " " .. #over)
		check(R.books(mina).xp > before[mina].xp and mina.life.gateSeat == nil, "her hall is paid")
		R.home(inst, { kai, jun })
	end)()

	print("7. another Gate instead")
	;(function()
		local inst, before = R.start(kai, { mina, jun })
		if not inst then
			return
		end
		h.removePlayer(mina.p)
		R.again(mina)
		local atHome = R.books(mina)
		t.walk(mina)
		local mine = R.enter(mina, {})
		check(mine ~= nil and mine ~= inst, "she goes into a Gate of her own")
		t.wait(1.5)
		check(mina.life.gateSeat == nil and R.books(mina).xp > atHome.xp and X.seats[501] == nil, "her halls in the other one are paid, and her place there is free", R.said(R.books(mina)))
		local xp = R.books(mina).xp
		check(R.toEnd(inst, { kai, jun }), "the others clear theirs")
		R.paid(inst, { kai, jun }, before)
		t.wait(2.5)
		check(R.books(mina).xp == xp and mina.life.battle ~= nil, "nothing more for her from that one, and her own fight goes on")
		R.home(inst, { kai, jun })
		check(R.toEnd(mine, { mina }) and mine.state == "won", "hers is won")
		R.home(mine, { mina })
	end)()

	print("8. another server; a save that was changed")
	;(function()
		local inst = R.start(kai, { mina, jun })
		if not inst then
			return
		end
		h.removePlayer(mina.p)
		local save = h.saved.Player_501
		save.life.gateSeat.job, save.life.gateSeat.key = "another-server", "another-server/1/501/1/1"
		R.again(mina)
		local xp = R.books(mina).xp
		check((title(mina) or {}).gate ~= true, "a Gate this server has never heard of: no button that leads nowhere")
		t.wait(3)
		check(mina.life.gateSeat == nil and R.books(mina).xp > xp, "her halls are paid")
		h.removePlayer(mina.p)
		for _, bad in { "a word", { key = 5 }, { key = "k", job = "j", rank = 99, rooms = 3, t = 1 }, { key = "k", job = "", rank = 3, rooms = 3, halls = 1e9, t = os.time() } } do
			h.saved.Player_501.life.gateSeat = bad
			h.saved.Player_501.lastWith = bad
			R.again(mina)
			check(type(mina.life.gateSeat) ~= "string" and (mina.life.gateSeat == nil or mina.life.gateSeat.halls <= mina.life.gateSeat.rooms), "a ticket that isn't one is thrown away as the save opens")
			title(mina)
			t.wait(2.5)
			check(mina.life.gateSeat == nil and mina.life.alive == true, "and she can play")
			h.removePlayer(mina.p)
		end
		R.again(mina)
		D.leave(kai.p)
		D.leave(jun.p)
		t.wait(8)
		R.home(inst, { kai, jun })
	end)()

	print("9. a friend out in the city")
	;(function()
		-- (Jun came out of that Gate too and stood about in the street: a friend of hers as well, and with him nearer to
		-- her than Kai her button said GO BACK TO JUN, rightly. He goes home first)
		jun.call("hwWalk", { on = false })
		for _, w in { mina, kai } do
			R.begin(w)
			t.walk(w)
		end
		t.wait(2)
		t.put(mina.p, t.rootPos(kai.p) + Vector3.new(6, 0, 0))
		t.wait(8)
		h.removePlayer(mina.p)
		R.again(mina)
		local b = title(mina)
		check(b ~= nil and b.name == "Kai" and b.gate ~= true, "her title says GO BACK TO KAI", b and b.line)
		local r = mina.call("frBack", {})
		t.wait(1)
		local a, c = t.rootPos(mina.p), t.rootPos(kai.p)
		check(r and r.ok and a and c and (a - c).Magnitude < 40, "one press, and she stands by him in the street", r and r.error or (a and c and (a - c).Magnitude))
		h.removePlayer(kai.p)
		h.removePlayer(mina.p)
		R.again(mina)
		b = title(mina)
		check(b == nil, "he has gone home: no button", b and string.format("%s | gate %s | %s", tostring(b.name), tostring(b.gate), tostring(b.line)))
		local _ = HW
	end)()

	print("10. on another server")
	;(function()
		-- (Roblox's own services, stood in for: notes on where everybody is, and the way over)
		local notes: { [string]: any } = {}
		local map = {
			SetAsync = function(_, key, v)
				notes[key] = v
			end,
			GetAsync = function(_, key)
				return notes[key]
			end,
			UpdateAsync = function(_, key, fn)
				notes[key] = fn(notes[key])
			end,
			RemoveAsync = function(_, key)
				notes[key] = nil
			end,
		}
		local went: { any } = {}
		local studio = S.FriendServers
		local Real = h.require(h.serverRoot.FriendServers)
		local guid = 0
		local F = Real.install(S, {
			studio = false, placeId = 77, jobId = "here", newOptions = function(dest)
				return dest
			end,
			TeleportService = { TeleportInitFailed = { Connect = function() end }, TeleportAsync = function(_, place, list, o)
				table.insert(went, { place = place, who = list[1].UserId, job = o.job, own = o.own })
			end },
			MemoryStoreService = { GetHashMap = function()
				return map
			end },
			MessagingService = { PublishAsync = function() end },
			HttpService = { GenerateGUID = function()
				guid += 1
				return "guid-" .. guid
			end },
		})
		check(F.jobId == "here" and F.placeId == 77, "it says which server this is")

		R.again(kai) -- (he had gone home)
		-- a Gate here writes itself on the note of whoever is in it, and goes from it when it's over
		local inst = R.start(kai, { mina, jun })
		if not inst then
			return
		end
		h.removePlayer(mina.p)
		t.wait(1)
		check(notes["502"] and notes["502"].gate == inst.id and notes["502"].job == "here", "Kai's note says which Gate he is in, for Mina wherever she comes back")
		local save = h.saved.Player_501.life.gateSeat
		check(save and save.with and save.with[1] and save.with[1].id == 502, "and her save says whom to look for")
		D.leave(jun.p)
		D.leave(kai.p)
		t.wait(1)
		check(notes["502"] and notes["502"].gate == nil, "the Gate is over: his note says so at once")
		t.wait(8)

		-- she comes back on another server than the one the Gate is on
		local function elsewhere(gate: number?)
			local x = h.saved.Player_501.life.gateSeat
			x.job, x.key, x.inst = "there", "there/5/501/1/1", 5
			x.t = os.time()
			notes["502"] = { job = "there", place = 77, city = "Seoul", name = "Kai", gate = gate, t = os.time() }
		end
		elsewhere(5)
		local m = t.mark()
		R.again(mina)
		title(mina)
		t.wait(3)
		local over, back = told(mina, m)
		check(#over == 0 and type(back) == "table" and back.name == "Kai" and back.gate == true, "the Gate stands on the other server: GO BACK TO KAI comes up", back and back.line)
		check(type(mina.life.gateSeat) == "table", "and her place isn't given up")
		local r = mina.call("frBack", {})
		check(r and r.ok and r.teleporting and #went == 1 and went[1].who == 501 and went[1].job == "there" and went[1].place == 77, "one press, and she is on her way there", r and r.error or #went)
		local out = h.saved.Player_501
		h.removePlayer(mina.p)
		out = h.saved.Player_501
		check(out.trip and out.trip.back == true and type(out.life.gateSeat) == "table", "her save says what the press was, and still holds her place")
		-- (the other side of it: this server stands in for that one)
		R.again(mina)
		check(mina.p:GetAttribute("Arrived") == "back" and mina.session.profile.Data.trip == nil, "there, no title comes in between")

		-- it is over over there
		h.removePlayer(mina.p)
		if type(h.saved.Player_501.life.gateSeat) ~= "table" then
			check(false, "(her place is still in her save)")
			return
		end
		elsewhere(nil)
		t.wait(21) -- (a server remembers a note for 20 seconds)
		m = t.mark()
		R.again(mina)
		local xp = R.books(mina).xp
		check((title(mina) or {}).gate ~= true, "that Gate is over over there: no button")
		t.wait(3)
		over = told(mina, m)
		check(#over == 1 and mina.life.gateSeat == nil and R.books(mina).xp > xp, "her halls are paid here", over[1])

		-- the friend she was with is out in the city, on the other server
		h.removePlayer(mina.p)
		h.saved.Player_501.lastWith = { id = 502, name = "Kai", t = os.time() }
		h.removePlayer(kai.p)
		notes["502"] = { job = "there", place = 77, city = "Seoul", name = "Kai", t = os.time() }
		t.wait(21)
		m = t.mark()
		R.again(mina)
		title(mina)
		t.wait(3)
		over, back = told(mina, m)
		check(type(back) == "table" and back.name == "Kai" and back.line == "In Seoul, on another server.", "a friend in the city over there: the button says so", back and back.line)
		r = mina.call("frBack", {})
		check(r and r.ok and r.teleporting and #went == 2 and went[2].job == "there", "and one press goes there", r and r.error)
		h.removePlayer(mina.p)
		-- (somebody she isn't friends with any more, or a server nobody can join: nothing)
		h.saved.Player_501.lastWith = { id = 502, name = "Kai", t = os.time() }
		notes["502"] = { job = "there", place = 77, city = "Seoul", vip = true, name = "Kai", t = os.time() }
		t.wait(21)
		R.again(mina)
		title(mina)
		t.wait(3)
		check(mina.call("frBackTo", {}).backTo == false, "a private server: no button that leads nowhere")

		-- Studio: nobody can be moved; one line says so and she plays on
		h.removePlayer(mina.p)
		S.FriendServers = studio
		h.saved.Player_501.lastWith = { id = 502, name = "Kai", t = os.time() }
		R.again(mina)
		check(title(mina) == nil and mina.call("frBackTo", {}).backTo == false, "in Studio: no button for another server")
		local why = studio.send({ mina.p }, { job = "there", place = 77 }, {})[mina.p]
		check(type(why) == "string" and string.find(why, "only works in the published game", 1, true) ~= nil and S.moving[mina.p] == nil, "and a trip says so in one line, at once", why)
	end)()
end)
