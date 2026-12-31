--[[
	THE SHATTERED SKY'S UPPER ROAD (Hunter/SkyRules Q08 to Q12; server/HunterLive/SkyTasks, SkyGuard, SkyDeeds, SkyLast).
		lune run tests/sky_high_check
	  1. Rimewake: the wind over Split Needle carries off whoever stands in the open, and nobody behind a fir
	  2. Snowquill: it gets up, flies at you, and its needle sticks in a fir, once in each
	  3. the Noon Works: three slips and one stamp; the latch; four pads that blow outward
	  4. the Loadbearer: asleep till somebody has read the order; two pins, four pads, one quiet beat; whoever loses goes
	     on where they were; and nobody ends it, it sits down
	  5. what lives there comes from its own two regions, at the region's rank
]]
local Rig = require("./work_rig")

Rig.run("sky_high_check", { hunters = { { "Hana", 501, 1, "fighter" } }, maxSeconds = 3000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana = t.who[1]
	local X = S.HunterLive.arcs.sky
	check(X ~= nil and X.deeds ~= nil and X.deeds.lee ~= nil, "the land is there, with the upper road's work")
	if not X or not X.deeds or not X.deeds.lee then
		return
	end
	local Land, Rules, P, Deeds, Guard = X.land, X.rules, X.play, X.deeds, X.guard
	X.whale.path.time = t.h.now
	local function run(seconds: number)
		local left = seconds
		while left > 0 do
			t.wait(0.1)
			left -= 0.1
		end
	end
	local function put(id: string, x: number, z: number)
		local I = Land.BY[id]
		X.ground.need(I.x + x, I.z + z, t.h.now())
		t.put(hana.p, Land.world(I.x + x, I.y + 3, I.z + z))
	end
	local function talk(name: string): any
		for _, f in Rules.FOLK do
			if f.name == name then
				put(f.isle, f.look[1], f.look[2])
			end
		end
		run(0.6)
		return P.talk(hana.p, name)
	end
	local function step(): (string, number)
		local a, b = P.quest(hana.p)
		return a and a.id or "none", b
	end
	local function at(): any
		return Deeds.at[hana.p]
	end
	local function near(id: string, x: number, z: number): number
		local I = Land.BY[id]
		return (t.rootPos(hana.p) * V3.new(1, 0, 1) - Land.world(I.x + x, 0, I.z + z) * V3.new(1, 0, 1)).Magnitude
	end
	-- a real blow, from where somebody can stand before it: does it land? (how far its body goes is its picture's, not
	-- its root's: `stand` studs from its middle)
	local fire = t.h.signalsOf[t.h.sharedRoot.Remotes.HunterLive].OnServerEvent
	local function lands(Z: any, name: string)
		local m = Z.m
		local root, hum = m.model.PrimaryPart, hana.p.Character:FindFirstChildOfClass("Humanoid")
		hum.MaxHealth, hum.Health = 1e6, 1e6
		local gaps = {}
		for _, stand in { root.Size.Z / 2 + 2, root.Size.Z / 2 + 5, (m.def.size or 1) * 2 + 5 } do
			m.busyUntil, m.cool = t.h.now() + 4, t.h.now() + 4
			local way = root.CFrame.LookVector * V3.new(1, 0, 1)
			local at = root.Position + way.Unit * stand
			t.put(hana.p, V3.new(at.X, Land.world(0, Land.BY[Z.def.isle].y + 3, 0).Y, at.Z))
			run(0.3)
			local was = m.hum.Health
			for _ = 1, 3 do
				fire:Fire(hana.p, "attack", { aim = { root.Position.X, root.Position.Y, root.Position.Z } })
				run(0.6)
			end
			table.insert(gaps, string.format("%.0f studs: %d", stand, was - m.hum.Health))
			check(m.hum.Health < was, name .. ": a blow lands", gaps[#gaps])
			m.hum.Health = was
		end
		print("        " .. table.concat(gaps, ", ") .. ", its root " .. tostring(root.Size))
	end
	hana.life.form = "hunter_s"
	hana.life.flags = hana.life.flags or {}
	t.walk(hana)
	local there = X.board(hana.p)
	check(there.ok, "she goes there", there.error)
	if not there.ok then
		return
	end
	run(1)
	put("I31", 110, 0)
	run(1)
	hana.life.flags.sky_quest, hana.life.flags.sky_step = 7, nil

	print("1. Rimewake")
	check(talk("Miri") == "took", "Miri sends you up into the snow")
	do
		local st = Rules.QUESTS[8].steps[1]
		for i, m in st.at do
			check(Deeds.lee("I48", m[1], m[2], st.wind), "mark " .. i .. " lies in the lee of a fir")
			check(Land.within(Land.BY.I48, m[1], m[2]) > 8, "and on the island", Land.within(Land.BY.I48, m[1], m[2]))
		end
		check(not Deeds.lee("I48", -8, -16, st.wind), "the middle is open to the wind")
		put("I48", st.from[1], st.from[2])
		run(0.4)
		check(at() ~= nil and at().phase == "calm" and at().k == 1, "still at first", at() and at().phase)
		put("I48", st.at[1][1], st.at[1][2])
		run(0.4)
		check(at().k == 2, "the first fir is read", at().k)
		local function upTo(phase: string)
			local n = 0
			while at().phase ~= phase and n < 200 do
				run(0.1)
				n += 1
			end
		end
		upTo("tell")
		check(at().phase == "tell", "it is told before it blows")
		upTo("blow")
		run(1.2)
		check(near("I48", st.at[1][1], st.at[1][2]) < 4 and at().k == 2, "behind the fir it takes nobody", near("I48", st.at[1][1], st.at[1][2]))
		upTo("calm")
		put("I48", -8, -16)
		upTo("blow")
		run(1.4)
		check(near("I48", st.at[1][1], st.at[1][2]) < 7, "in the open it takes you back to the last fir", near("I48", st.at[1][1], st.at[1][2]))
		check(hana.p.Character.Humanoid.Health > 0, "and hurts nobody")
		for i = 2, #st.at do
			put("I48", st.at[i][1], st.at[i][2])
			run(0.4)
		end
		check(select(2, step()) == 2, "all four read: on to Nel", select(2, step()))
		check(talk("Nel") == "done", "Nel sees where the air goes")
	end

	print("2. Snowquill")
	check(talk("Nel") == "took", "and sends you to Quill Pass")
	do
		local Z = Guard.of.snowquill
		local D = Z.def
		local h = hana.p.Character.Humanoid
		h.MaxHealth, h.Health = 1e6, 1e6
		for i, q in D.posts do
			local fir = false
			for _, k in Land.things(D.isle) do
				fir = fir or (k.k == "rimepine" and k.x == q[1] and k.z == q[2])
			end
			check(fir, "post " .. i .. " is a fir")
		end
		put(D.isle, 170, 46)
		run(0.6)
		check(Z.state == "still", "at the end of the road nothing moves", Z.state)
		put(D.isle, 78, 20)
		run(0.5)
		check(Z.state == "come" and Z.m ~= nil, "nearer, and the snow stands up", Z.state)
		run(D.filmTime + 1)
		check(Z.state == "fight" and Z.m.hum.MaxHealth > 5000, "and then it fights", Z.m and Z.m.hum.MaxHealth)
		do
			-- (beaten: set down on the same island, looking at it, and it gets a little of its Health back)
			local root = hana.p.Character.HumanoidRootPart
			local mh = Z.m.hum
			mh.Health = mh.MaxHealth * 0.5
			check(Z.m.onLethal(Z.m, hana.p, h) == true and X.isle[hana.p] == D.isle, "beaten, you stay on its island")
			local gap = ((root.Position - Z.m.model.PrimaryPart.Position) * V3.new(1, 0, 1)).Magnitude
			check(gap > 60 and h.Health > h.MaxHealth * 0.7, "well away from it, and on your feet", math.floor(gap))
			check(mh.Health > mh.MaxHealth * 0.6 and mh.Health < mh.MaxHealth * 0.65, "and it has caught its breath", mh.Health / mh.MaxHealth)
			mh.Health = mh.MaxHealth
			put(D.isle, 78, 20)
		end
		lands(Z, "Snowquill")
		local wide = { wide = 10 }
		local function through(i: number, behind: boolean): number
			-- (from the far side of a fir, with somebody behind it or not)
			local q = D.posts[i]
			local out = V3.new(q[1], 0, q[2]).Unit
			local from = Z.mid + V3.new(q[1], 0, q[2]) - out * 34
			local to = Z.mid + V3.new(q[1], 0, q[2]) + out * (if behind then 12 else -10)
			put(D.isle, to.X - Z.mid.X, to.Z - Z.mid.Z)
			run(0.2)
			return Z.m.onRush({ dir = out, a = wide }, from, 46)
		end
		local was = Z.m.hum.Health
		check(through(1, false) > 30 and Z.notch == 0, "nobody behind the fir: it flies on")
		local far = through(1, true)
		run(1.5)
		check(far < 34 and Z.notch == 1 and Z.m.hum.Health < was, "somebody is: its needle sticks", far)
		check(through(1, true) > 30, "each fir holds once")
		through(2, true)
		run(1.5)
		through(3, true)
		run(3)
		check(Z.state == "still" and Guard.won(hana.p, "snowquill", 0), "three needles, and it folds its wings", Z.state)
		run(1)
		check(select(2, step()) == 2 and talk("Nel") == "done", "the wind pin is Nel's to see")
	end

	print("3. the Noon Works")
	check(talk("Rusk") == "took", "Rusk has three slips")
	do
		local st = Rules.QUESTS[10].steps[1]
		check(Land.within(Land.BY.I51, st.stamp[1], st.stamp[2]) > 6, "the stamp stands on the island", Land.within(Land.BY.I51, st.stamp[1], st.stamp[2]))
		put("I51", st.at[2][1], st.at[2][2] + 6)
		run(0.4)
		local a = at()
		check(a.stamp[1] ~= a.stamp[2], "two marks on the stamp")
		local both = 0
		for i, q in a.slips do
			local n = (if q[1] == a.stamp[1] then 1 else 0) + (if q[2] == a.stamp[2] then 1 else 0)
			both += if n == 2 then 1 else 0
			check(n == (if i == a.right then 2 else 1), "slip " .. i .. " has " .. n .. " of them")
		end
		check(both == 1, "one slip has both")
		check(P.goal[hana.p].name == "The dock stamp", "first the light stands over the stamp", P.goal[hana.p].name)
		put("I51", st.stamp[1] + 6, st.stamp[2] - 6)
		run(0.4)
		check(at().seen == true and not Deeds.use(hana.p, "slip", at().right), "read; from there no box opens")
		local wrong = at().right % 3 + 1
		put("I51", st.at[wrong][1], st.at[wrong][2] + 5)
		run(0.3)
		Deeds.use(hana.p, "slip", wrong)
		run(1.5)
		check(select(2, step()) == 1, "a wrong slip falls back out")
		put("I51", st.at[at().right][1], st.at[at().right][2] + 5)
		run(0.3)
		Deeds.use(hana.p, "slip", at().right)
		run(1.6)
		check(select(2, step()) == 2, "the right one is the order", select(2, step()))
		check(talk("Rusk") == "done", "Rusk reads it")
	end
	check(talk("Rusk") == "took", "and wants a road for the air")
	do
		local st = Rules.QUESTS[11].steps
		put("I56", st[1].at[1], st[1].at[2])
		run(0.6)
		check(select(2, step()) == 2, "the latch is yours", select(2, step()))
		for i, q in st[2].at do
			put("I60", q[1] * 0.96, q[2] * 0.96)
			run(0.4)
			local n = 0
			while n < 9 and Deeds.use(hana.p, "mirror", i) do
				n += 1
			end
			check(n == 8 - st[2].start[i], "pad " .. i .. " locks when it points outward", n)
		end
		run(2)
		check(select(2, step()) == 3, "the air has a way out", select(2, step()))
		check(talk("Rusk") == "done" and hana.life.flags.sky_quest == 11, "Rusk knows")
	end

	print("4. the Loadbearer")
	do
		local Z = Guard.of.loadbearer
		local D, R = Z.def, Z.more
		local h = hana.p.Character.Humanoid
		h.MaxHealth, h.Health = 1e7, 1e7
		for i, q in D.pins do
			check(Land.within(Land.BY.I60, q[1], q[2]) > 60, "pin " .. i .. " goes into the court")
		end
		for part, list in D.moves do
			for _, id in list do
				check(t.h.require(t.h.sharedRoot.Hunter.SkyAttacks).LIST[id] ~= nil, "part " .. part .. " has " .. id)
			end
		end
		-- (what a blow of so much takes off it)
		local function blow(share: number): number
			local m = Z.m
			local was = m.hum.Health
			local much = m.guard(m, share * m.hum.MaxHealth, false, hana.life)
			m.hum.Health = was - much
			return (was - m.hum.Health) / m.hum.MaxHealth
		end
		local function health(): number
			return Z.m.hum.Health / Z.m.hum.MaxHealth
		end
		run(1.5)
		put("I60", 34, 112)
		run(1.5)
		check(Z.state == "still" and Z.asleep ~= nil and Z.asleep.model:GetAttribute("SkyRise") == 0, "it sits there asleep", Z.state)
		put("I60", 20, 40)
		run(1)
		check(Z.state == "still", "and sleeps on, whoever comes: nobody told you to wake it", Z.state)
		put("I60", 34, 112)
		check(talk("Rusk") == "took" and step() == "Q12", "Rusk asks you to tell it")
		put("I60", 34, 112)
		run(1.5)
		check(Z.asleep ~= nil and Z.state == "still", "it is there again")
		local fightMark = t.mark()
		put("I60", 20, 46)
		run(0.6)
		check(Z.state == "come" and Z.asleep == nil and Z.m ~= nil, "now it lifts its head", Z.state)
		run(D.filmTime + 1)
		check(Z.state == "fight" and R.part == 1, "part one", Z.state)
		local function holes(): number
			local n = 0
			for _, box in R.spots do
				n += if box.Parent then 1 else 0
			end
			return n
		end
		check(holes() == 2, "two holes in the floor", holes())
		lands(Z, "The Loadbearer")
		put("I60", 20, 46)
		h.MaxHealth, h.Health = 1e7, 1e7
		blow(0.9)
		check(math.abs(health() - D.parts[1]) < 0.01, "it holds till the pins are in", health())
		check(P.goal[hana.p] ~= nil and string.find(P.goal[hana.p].name, "pin") ~= nil, "the light stands over a pin", P.goal[hana.p] and P.goal[hana.p].name)
		put("I60", 90, 0)
		check(not R.pin(hana.p, 1), "not from over there")
		put("I60", D.pins[1][1], D.pins[1][2] + 5)
		run(0.3)
		check(R.pin(hana.p, 1) and not R.pin(hana.p, 1), "the dry pin sits, once")
		put("I60", D.pins[2][1], D.pins[2][2] + 5)
		run(0.3)
		check(R.pin(hana.p, 2), "the wind pin sits")
		run(D.held + 0.6)
		check(Z.state == "turn" and R.part == 2 and holes() == 0, "both: its sails go up", Z.state)
		run(D.turn + 0.5)
		check(Z.state == "fight", "part two", Z.state)
		blow(0.9)
		check(math.abs(health() - D.parts[2]) < 0.01, "it holds till the pads blow", health())
		put("I60", D.pads[1][1], D.pads[1][2])
		run(1)
		put("I60", D.pads[1][1] + 30, D.pads[1][2])
		run(0.4)
		check(not R.pads[1], "a moment is not enough")
		put("I60", D.pads[1][1], D.pads[1][2])
		run(D.press + 0.6)
		check(R.pads[1] == true, "stand on it, and it blows")
		-- (she is thrown out, and comes back: it remembers)
		put("I59", 0, 0)
		run(D.alone + 2)
		check(Z.state == "still" and R.kept ~= nil, "nobody there: it sits down again", Z.state)
		put("I60", 34, 112)
		run(D.soon + 2)
		put("I60", 20, 46)
		run(0.6)
		check(Z.state == "come", "you come back", Z.state)
		run(D.scene + 1.2)
		check(Z.state == "fight" and R.part == 2 and R.pads[1] == true and R.pins[2] == true, "and go on at the second pad", R.part)
		for i = 2, 4 do
			put("I60", D.pads[i][1], D.pads[i][2])
			run(D.press + 0.6)
			check(R.pads[i] == true, "pad " .. i .. " blows")
		end
		run(2)
		check(R.part == 3, "part three", R.part)
		put("I60", 10, 24)
		run(D.turn + 0.5)
		blow(0.9)
		check(math.abs(health() - D.shut[1]) < 0.01 and Z.state == "fight", "it cannot be ended while its chest is shut", health())
		local waited = 0
		local function opens()
			waited = 0
			while R.open <= 0 and waited < 40 do
				run(0.2)
				waited += 0.2
			end
		end
		opens()
		check(R.open > t.h.now(), "the quiet beat, and its chest is open", waited)
		-- (somebody far too strong: still three openings, and never more than so much of its Health in one)
		for k = 1, 2 do
			local before = health()
			blow(0.9)
			check(math.abs(health() - D.opens[k]) < 0.01 and before - health() <= D.once + 0.001 and Z.state == "fight", "opening " .. k .. " doesn't end it", health())
			run(0.4)
			check(R.open <= 0 and Z.m.model:GetAttribute("Slack") == nil, "and it shuts")
			blow(0.9)
			check(math.abs(health() - (D.shut[k + 1] or D.parts[3])) < 0.01, "shut, it holds again", health())
			opens()
			check(waited < 14, "the next one comes soon", waited)
		end
		check(Z.m.model:GetAttribute("Slack") == true, "all its sails hang")
		check(t.said(hana.p, fightMark, "Fit the two pins") and t.said(hana.p, fightMark, "Its chest is open"), "what to do is told as the fight's own line")
		-- (a weak Hunter's blows: it is a latch, not another wall of Health)
		for _ = 1, D.latch - 1 do
			blow(0.0004)
			run(0.2)
		end
		check(Z.state == "fight", "not at the first blow", Z.state)
		blow(0.0004)
		run(0.3)
		check(Z.state == "rest" and Z.m.hum.Health > 0, "a few blows at the latch, however weak, and it has heard you", Z.state)
		run(D.endTime + 1)
		check(Z.state == "still" and Guard.won(hana.p, "loadbearer", 0), "it sits down for good", Z.state)
		run(4)
		local sits = Z.asleep and Z.asleep.model
		check(sits and sits.Parent ~= nil and sits:GetAttribute("SkyRest") == true and sits:GetAttribute("Boss") == nil, "and stays there: the floor is not empty")
		run(1)
		check(select(2, step()) == 2 and talk("Rusk") == "done", "Rusk hears it", select(2, step()))
		check(hana.life.flags.sky_quest == 12 and hana.life.flags.sky_told == true, "all twelve are done", hana.life.flags.sky_quest)
		local mine = t.h.require(t.h.sharedRoot.Hunter.Rides).mine("fighter", 300, 0, hana.life.flags)
		check(mine.longwake == "won" and mine.rushplume == "won" and mine.driftsaber == "won", "all three beasts of the Sky are hers")
	end

	print("5. what lives there")
	for _, q in { { "I43", 5, "frost" }, { "I53", 6, "sun" } } do
		local I = Land.BY[q[1]]
		local x, z = Land.spot(q[1], 1, 24)
		put(q[1], x, z)
		run(2.5)
		local nest = P.nests[q[1]]
		local n = 0
		for _, m in nest and nest.list or {} do
			n += 1
			check(table.find(Rules.NEST.kinds[q[3]], m.kind) ~= nil and m.rank == q[2], I.name .. ": " .. tostring(m.kind), m.rank)
		end
		check(n >= 2, I.name .. " is not empty", n)
	end
end)
