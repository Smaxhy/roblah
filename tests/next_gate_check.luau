--[[
	FROM ONE GATE TO THE NEXT, on the whole server: one press takes a lone Hunter into a Gate, a cleared
	Gate has a light straight into the next, EXIT comes out by the Gate walked into, and the taxi
	stops at the nearest one (server/HunterLive/NextGate). Prints the seconds, studs and presses.
		lune run tests/next_gate_check          one Hunter
		lune run tests/next_gate_check party    two: the leader's press takes whoever said yes
]]
local PARTY = require("@lune/process").args[1] == "party"
local Rig = require("./work_rig")
Rig.run("next_gate_check", { hunters = if PARTY then { { "Hana", 501, 3, "fighter" }, { "Jun", 502, 3, "mage" } } else { { "Hana", 501, 3, "fighter" } }, maxSeconds = 900 }, function(t)
	local h, S, check, wait = t.h, t.S, t.check, t.wait
	local hana = t.who[1]
	local p = hana.p
	local D, G = S.HunterLive.dungeons, S.HunterLive.gates
	local V3 = t.Vector3
	local function flat(a: any, b: any): number
		return V3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- (what the hall asks for, this bot can't do: tests/gate_goals_check plays the goals)
	D.forceGoal = "clear"
	local crossed, lastK = 0, nil
	local function clear(): any
		local inst = D.of(p)
		for _ = 1, 900 do
			if inst.done then
				break
			end
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			hum.Health = hum.MaxHealth
			local room = inst.rooms[inst.at]
			local c = room.layout.center
			local out = room.layout.exitCF
			if room.task and room.task.id == "sleepers" and out then
				if room.state == "active" and room.task.k ~= lastK then -- (counted as it begins: a hall may wait a moment first)
					crossed += 1
					lastK = room.task.k
				end
				-- (in by the door, then past them to the far one)
				t.put(p, if room.state == "active" then out.Position + out.LookVector * 8 + V3.new(0, 3, 0) else (room.layout.near or c):Lerp(c, 0.3) + V3.new(0, 3, 0))
			else
				t.put(p, V3.new(c.X, (room.layout.floorY or c.Y) + 3, c.Z))
			end
			if room.state == "active" and not room.holdUntil then
				for _, m in table.clone(room.monsters) do
					if D.hpOf(m) > 0 and not (room.task and not room.task.awake) then
						m.hum.Health = 0
					end
				end
			end
			wait(0.3)
		end
		if not inst.done then
			local room = inst.rooms[inst.at]
			local left = 0
			for _, m in room.monsters or {} do
				left += if D.hpOf(m) > 0 then 1 else 0
			end
			print(string.format("  (never cleared: hall %s of %d, %s, %s, %d monsters up, goal %s)", tostring(inst.at), #inst.rooms, tostring(room.state), tostring(room.event), left, tostring(room.task and room.task.id)))
		end
		return inst
	end
	local function light(name: string): any
		return t.named(name)[1]
	end
	-- off to its side, then into its middle
	local function walkInto(ring: any)
		local at = ring.CFrame.Position
		t.put(p, at + V3.new(0, -3, 14))
		wait(0.6)
		t.put(p, at + V3.new(0, -3, 0))
		wait(1.2)
	end
	t.walk(hana)
	check(G and G.next, "the next Gate's hands are in")
	if PARTY then
		local jun = t.who[2]
		t.walk(jun)
		local first = S.HunterLive.spawn({ site = S.HunterLive.sites[1], rank = 3, kind = "gate" })
		t.put(p, first.pos + V3.new(22, 3, 0))
		local since = t.mark()
		hana.call("hwRespond", { id = first.id })
		check(#t.fxTo(p, "raidChoice", since) == 1, "somebody else is here: who comes along is asked")
		hana.call("raidChoice", { mode = "solo" })
		wait(0.5)
		S.raidOffers[jun.p] = { host = p.UserId, battle = hana.life.battle, untilTime = t.h.now() + 40 }
		local j = jun.call("battleJoin", { host = p.UserId, carried = true })
		wait(0.5)
		check(D.of(jun.p) ~= nil and D.of(jun.p) == D.of(p), "two in one Gate", j.error)
		-- (one of them stays by the door the whole way: the other can finish it alone)
		local a = clear()
		check(a and a.done, "one of them clears it while the other stands at the entrance", a and a.at)
		for _, w in { hana, jun } do
			w.life.pending, w.life.queue = nil, {}
		end
		local ok, why = G.next.go(jun.p, a.nextGate)
		check(not ok and D.of(jun.p) == a and D.of(p) == a, "one of the party says yes: nobody is moved yet", why)
		-- (the next one: halls asleep, to walk past. One gets over, the other stands at the entrance)
		D.forceGoal, D.forceLayout = "sleepers", "linear"
		ok, why = G.next.go(p, a.nextGate)
		wait(1)
		D.forceGoal, D.forceLayout = "clear", nil
		local b = D.of(p)
		check(ok and b and b ~= a, "the leader's press goes on", why)
		check(D.of(jun.p) == b, "and takes whoever said yes")
		clear()
		check(b and b.done and crossed > 0, string.format("%d halls crossed on tiptoe while the other stands still: nobody is held up", crossed), b and b.at)
		for _, w in { hana, jun } do
			w.life.pending, w.life.queue = nil, {}
		end
		G.next.go(p, b.nextGate)
		wait(1)
		check(D.of(p) ~= b and D.of(jun.p) == b, "whoever said nothing stays where they are, by the EXIT")
		return
	end
	-- 1. one press
	local home = t.rootPos(p)
	local inc = S.HunterLive.spawn({ site = S.HunterLive.sites[1], rank = 3, kind = "gate" })
	check(inc, "a C-rank Gate opens")
	t.put(p, inc.pos + V3.new(22, 3, 0))
	local since = t.mark()
	local r = hana.call("hwRespond", { id = inc.id })
	wait(0.5)
	check(r.ok and D.of(p) ~= nil, "alone on the server, one press goes straight in", r.error)
	check(#t.fxTo(p, "raidChoice", since) == 0, "nobody asks who comes along when nobody could")
	r = hana.call("raidChoice", { mode = "solo" })
	check(r.ok ~= false, "an answer to the question that wasn't asked does no harm", r.error)
	-- 2. the lights
	local a = clear()
	local ended = t.h.now()
	check(a.state == "won", "the Gate is cleared", a.state)
	-- (ONE way out: the owner saw two exits at the end of a Gate. The next Gate is a second answer at the same light)
	local nxt = light("NextGate")
	check(nxt ~= nil, "a cleared Gate has a way straight into the next Gate")
	check(#t.named("ExitGate") == 1 and nxt ~= nil and nxt.ClassName == "ProximityPrompt" and nxt.Parent == light("ExitGate"), "at its one and only EXIT, not a second light", #t.named("ExitGate") .. ", " .. tostring(nxt and nxt.ClassName))
	check(#t.named("WayOut") == 0 and #a.lights == 1, "and the door they came in by is gone", #t.named("WayOut") .. ", " .. #a.lights)
	if nxt then
		local want = a.nextGate
		local words = nxt.ActionText .. "\n" .. nxt.ObjectText
		local pull = G.next.pull(p)
		check(string.find(words, "Next Gate", 1, true) and string.find(words, "RANK", 1, true) and nxt.KeyboardKeyCode ~= a.exitPrompt.KeyboardKeyCode, "it says what it is, on a key of its own", words)
		local view = G.next.view(p, a)
		check(view and pull and view.pull == pull, "and the results say what one more brings: " .. tostring(pull), view and view.pull)
		check(G.next.streak({ clears = { streak = 1 } }) == "2 IN A ROW: +5% CRYSTALS" and G.next.streak(nil) == nil, "a second in a row pays more, and says so")
		check(want and want ~= inc and want.readRank <= 3 and want.readRank >= 2, "of about their own rank, and not this one again", want and (tostring(want.readRank) .. " " .. tostring(want == inc)))
		check(want and (want.kind or "gate") == "gate", "and an ordinary one")
		p.Character:FindFirstChildOfClass("Humanoid").Health = 5
		hana.life.pending, hana.life.queue = nil, {}
		since = t.mark()
		a.nextPrompt.Triggered:Fire(p)
		wait(1.8)
		local b = D.of(p)
		check(b and b ~= a, "one press takes them straight into the next Gate")
		check(not hana.life.battle or b, "with its own fight")
		local hum = p.Character:FindFirstChildOfClass("Humanoid")
		check(hum.Health >= hum.MaxHealth * 0.9, "whole again")
		print(string.format("  one Gate to the next: %.1f s, 1 press, 0 studs in the city", t.h.now() - ended))
		-- 3. out by EXIT: where they went in
		if b and b ~= a then
			clear()
			hana.life.pending, hana.life.queue = nil, {}
			walkInto(light("ExitGate"))
			check(D.of(p) == nil, "walking into the EXIT light lets them out, with no key pressed")
			local at = t.rootPos(p)
			check(at and flat(at, want.pos) < 47, "EXIT comes out by the Gate they went into", at and math.floor(flat(at, want.pos)))
			check(at and flat(at, want.pos) > 8, "and clear of its light")
			print(string.format("  (its Gate stood %d studs from home)", flat(want.pos, home)))
		end
	end
	-- 4. the taxi
	wait(12)
	hana.life.pending, hana.life.queue = nil, {}
	local list = hana.call("hwTravel", { list = true })
	local has = false
	for _, s in list.stops or {} do
		has = has or s.id == "gate"
	end
	check(has, "the taxi has the nearest Gate on its list")
	r = hana.call("hwTravel", { to = "gate" })
	wait(0.5)
	local near = math.huge
	for _, i in S.HunterLive.incidents do
		near = math.min(near, flat(t.rootPos(p), i.pos))
	end
	check(r.ok and near < 47, "and drops them at one", tostring(r.error) .. " " .. tostring(near))
	-- 4b. NEXT GOAL on the life screen: one press, and you stand in front of a Gate
	hana.life.pending, hana.life.queue = nil, {}
	hana.call("hwWalk", { on = false })
	wait(9)
	r = hana.call("hwWalk", { on = true, to = "gate" })
	wait(0.5)
	near = math.huge
	for _, i in S.HunterLive.incidents do
		if t.rootPos(p) and G.next.fits(hana.life, i, 3) then
			near = math.min(near, flat(t.rootPos(p), i.pos))
		end
	end
	check(r.ok and near < 47 and near > 8, "from your life straight to a Gate you can go into", tostring(r.error) .. " " .. tostring(near))
	check(r.toast and string.find(r.toast, "RANK", 1, true) ~= nil, "and it says which: " .. tostring(r.toast))
	-- 5. the first ten levels, on the live server: a star, a cape, the recruit's set
	local life, Prog = hana.life, S.HunterLive.progress
	life.flags.class_fighter = true
	life.gear = { weapon = "w_jr_licence_blade_1" }
	hana.session.profile.Data.hlProg = nil
	since = t.mark()
	for _ = 1, 40 do
		if Prog.xpOf(hana.session) >= 800 then
			break
		end
		Prog.grant(p, hana.session, 30, "kill")
	end
	check(Prog.xpOf(hana.session) >= 800, "ten levels", Prog.xpOf(hana.session))
	check(string.find(tostring(life.gear.weapon), "w_jr_licence_blade_2", 1, true) == 1, "level 2: the weapon in hand has its second star", life.gear.weapon)
	local on = 0
	for _, id in life.gear do
		if string.find(id, "recruit_s", 1, true) or id == "wr_rookie_rain_cape" then
			on += 1
		end
	end
	check(on == 4, "the cape and the recruit's set are on", on)
	-- 6. a rank that's earned: the letter comes with the Gate, and NEXT GOAL knows
	local HW = S.Engine.HunterWorld
	life.form = "hunter_e"
	HW.state(life).counts.raids, HW.state(life).counts.won = 2, 2
	life.stats.strength = math.max(life.stats.strength or 0, 60)
	life.flags.leveler, life.flags.hw_reassess_waiting = nil, nil
	life.pending, life.queue = nil, {}
	check(HW.reassess(S.sim, life) == nil, "two Gates cleared: not yet")
	local word = S.Content.opening.rankUp(S.sim, life)
	check(word and word.rank == 2 and word.left == 1, "NEXT GOAL says how far D-rank is", word and word.text)
	HW.state(life).counts.won = 3
	check(HW.reassess(S.sim, life) == "aw_reassess_D", "the third: D-rank's letter")
	local goal = S.Content.opening.nextGoal(S.sim, life, nil)
	check(goal.id == "letter", "and NEXT GOAL says to open it", goal.id)
end)
