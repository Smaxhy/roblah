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
	  In every case: nobody is left in a fight that is over (their life, their save, the server's list), and
	  nobody is paid twice.
	Exit code 1 on any failure.
]]
local Rig = require("./work_rig")

Rig.run("gate_leader_check", { maxSeconds = 20000, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" } } }, function(t)
	local check, S, h, sim, HW = t.check, t.S, t.h, t.sim, t.HW
	local D = S.HunterLive.dungeons
	local G = D.group
	D.forceGoal = "clear" -- (this check is about who is in it; the goals: tests/gate_goals_check)
	local Prog = S.HunterLive.progress
	local XP = t.h.require(t.h.sharedRoot.Hunter.Progression).XP
	local Vector3 = t.Vector3
	local mina, kai, jun = t.who[1], t.who[2], t.who[3]
	local three = { mina, kai, jun }
	local CARD = "hw_raid_C"

	-- (a guild's deed for a Gate cleared: whoever it is counted for)
	local deeds: { [number]: number } = {}
	do
		local inner = S.guildDeed
		S.guildDeed = function(p: any, n: any, ...)
			deeds[p.UserId] = (deeds[p.UserId] or 0) + 1
			return inner and inner(p, n, ...)
		end
	end

	-- ── a Hunter, new for each Gate ──
	local seed = 0
	local function begin(w: any, difficulty: string?)
		seed += 1
		local life = sim:newLife({ seed = 7000 + seed, difficulty = difficulty or "normal" })
		life.first = w.name
		life.age, life.year, life.form = 26, 8, "hunter_c"
		life.flags.awakened, life.flags.licensed = true, true
		life.flags["class_" .. w.class] = true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			life.stats[key] = math.floor(sim:statCap(life, key) * 0.5)
		end
		life.stats[sim.vital] = sim:maxHealthOf(life)
		life.money = 5000
		HW.state(life).mode = "normal"
		w.session.profile.Data.life = life
		w.life = life
		return life
	end
	-- (back on the server: a new Player, the same save)
	local function again(w: any)
		local call, p = h.addPlayer(w.name, w.p.UserId)
		w.call, w.p = call, p
		t.wait(0.2)
		call("hello", { openingFinished = true })
		for _ = 1, 50 do
			if S.sessions[p] then
				break
			end
			t.wait(0.2)
		end
		w.session = S.sessions[p]
		w.session.openingFinished = true
		w.life = w.session.profile.Data.life
	end

	-- ── what a life and an account have to show for it ──
	local function books(w: any): any
		local c = HW.state(w.life).counts
		local st = Prog.stateOf(w.session)
		return {
			raids = c.raids or 0, won = c.won or c.raids or 0, gates = st.stats.gates or 0, xp = st.xp, deeds = deeds[w.p.UserId] or 0,
			crystals = w.life.mats and w.life.mats.crystals or 0, wins = tonumber(w.life.flags.raidWins) or 0, money = w.life.money,
		}
	end
	local function same(a: any, b: any): boolean
		for k, v in a do
			if b[k] ~= v then
				return false
			end
		end
		return true
	end
	local function said(b: any): string
		return string.format("raids %d won %d gates %d xp %d deeds %d crystals %d wins %d", b.raids, b.won, b.gates, b.xp, b.deeds, b.crystals, b.wins)
	end
	local function lines(w: any, since: number, words: string): number
		local n = 0
		for _, d in t.pushesTo(w.p, since) do
			if type(d) == "table" and d.fx == "story" and type(d.line) == "string" and string.find(d.line, words, 1, true) then
				n += 1
			end
		end
		return n
	end
	-- (nothing of a fight that is over on a life, in its save, or in the server's list)
	local function free(w: any): (boolean, string)
		local bad = {}
		local save = h.saved["Player_" .. w.p.UserId]
		for name, life in { life = w.life, save = save and save.life or nil } do
			if life then
				if life.battle then table.insert(bad, name .. ".battle") end
				if life.battleWith then table.insert(bad, name .. ".battleWith") end
				if life.flags and life.flags["hw_on_" .. CARD] then table.insert(bad, name .. " card flag") end
				if life.gw and life.gw.byEvent and life.gw.byEvent[CARD] then table.insert(bad, name .. " card") end
			end
		end
		return #bad == 0, table.concat(bad, ", ")
	end

	-- ── into a Gate, and through it ──
	local function enter(host: any, friends: { any }): any
		local life = host.life
		local cfg = HW.config(S.Content)
		local _, mode = HW.modeOf(sim, life)
		local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 3 })
		inc.n = (HW.state(life).serial or 0) + 1
		HW.state(life).serial = inc.n
		inc.rank, inc.readRank, inc.kind = 3, 3, nil
		HW.queueCard(sim, life, CARD, inc, "raider")
		sim:advance(life, sim.newReport(), true)
		local go = nil
		for i, c in sim.eventsById[CARD].choices do
			if c.go then
				go = i
			end
		end
		local r = host.call("choose", { index = go })
		local inst = D.of(host.p)
		if not inst then
			check(false, host.name .. " walks into a C-rank Gate", r and r.error)
			return nil
		end
		for _, w in friends do
			S.raidOffers[w.p] = { host = host.p.UserId, battle = host.life.battle, untilTime = os.clock() + 60 }
			local rj = w.call("battleJoin", { host = host.p.UserId, carried = true })
			if D.of(w.p) ~= inst then
				check(false, w.name .. " goes in after " .. host.name, rj and rj.error)
				return nil
			end
		end
		t.wait(0.5)
		return inst
	end
	local function clear(inst: any, index: number, players: { any }): boolean
		local room = inst.rooms[index]
		for _ = 1, 400 do
			if room.state == "cleared" or inst.done then
				return true
			end
			for k, w in players do
				t.put(w.p, room.layout.center + Vector3.new((k - 2) * 3, 3, 0))
			end
			for _, list in { room.monsters or {}, room.side and room.side.monsters or {} } do
				for _, m in list do
					if D.hpOf(m) > 0 then
						m.hum.Health = 0
					end
				end
			end
			t.wait(0.5)
		end
		return room.state == "cleared"
	end
	local function toHall(inst: any, index: number, players: { any }): boolean
		for i = inst.at, index - 1 do
			if not clear(inst, i, players) then
				return false
			end
		end
		return inst.at == index and not inst.done
	end
	local function toEnd(inst: any, players: { any }): boolean
		for i = inst.at, #inst.rooms do
			if not clear(inst, i, players) then
				return false
			end
		end
		t.wait(0.5)
		return inst.done
	end
	local function fall(w: any)
		local hum = w.p.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = 0
		D.onDown(w.p)
	end
	-- (everybody home: the ones still in it walk out, and it is gone)
	local function home(inst: any, players: { any })
		for _, w in players do
			if D.of(w.p) then
				D.leave(w.p)
			end
		end
		t.wait(0.5)
		check(D.instances[inst.id] == nil, "the last one out closes the Gate")
		local bad = ""
		for _, w in players do
			local ok, why = free(w)
			if not ok then
				bad ..= w.name .. ": " .. why .. "  "
			end
		end
		check(bad == "", "and nobody is left in a fight that is over", bad)
	end

	-- each of them still in it when the boss fell: a win on the life and the account, the crystals, the guild's deed
	local function paid(inst: any, players: { any }, before: any, with: string?)
		check(inst.state == "won", "they clear every hall and the boss is down", tostring(inst.state) .. " at " .. tostring(inst.at) .. " of " .. #inst.rooms)
		for _, w in players do
			local b, a = before[w], books(w)
			local hist = HW.state(w.life).history
			local last = hist[#hist] or {}
			check(a.raids == b.raids + 1 and a.won == b.won + 1 and last.won == true and a.gates == b.gates + 1 and a.deeds == b.deeds + 1 and a.wins == b.wins + 1 and a.crystals > b.crystals and a.xp >= b.xp + XP.gate[3],
				w.name .. " has it on the record once, the crystals, the XP and the guild's deed", said(b) .. "  ->  " .. said(a))
			if with then
				check(last.with == with, w.name .. "'s record says who it was with", last.with)
			end
		end
		local plate = nil
		for _, d in t.pushesTo(players[1].p) do
			plate = if type(d) == "table" and type(d.dungeon) == "table" and d.dungeon.results then d.dungeon.results else plate
		end
		return plate or {}
	end
	local function row(plate: any, w: any): any
		for _, r in plate do
			if r.userId == w.p.UserId then
				return r
			end
		end
		return {}
	end

	-- ── THE ONE WHO IS OUT OF IT, three ways ──
	local function walksOut(inst: any, w: any)
		D.leave(w.p)
	end
	local function start(host: any, friends: { any }, easy: any?): (any, any)
		for _, w in three do
			begin(w, if w == easy then "easy" else "normal")
			t.walk(w)
		end
		local inst = enter(host, friends)
		if not inst then
			return nil, nil
		end
		local all = { host }
		for _, w in friends do
			table.insert(all, w)
		end
		check(toHall(inst, 2, all), "hall 1 is cleared, and they are in hall 2")
		local before = {}
		for _, w in all do
			before[w] = books(w)
		end
		return inst, before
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
end)
