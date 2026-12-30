--[[
	A QUIET DAY ON JEJU (server/HunterLive/IslandDay, client/IslandDayView; Games/BitLeveling/IslandArcs DAY).
		lune run tests/island_day_check
	  1. the courses: every ring stands free, the way between two of them is clear of rock and of everything solid,
	     the ring road can be ridden round, the medals can be won by who they are for
	  2. the day boat: any rank, from the city; the island goes up when somebody asks; who may not come
	  3. the races: 3-2-1, rings in order, a heat of two, medals, what they pay (once a day), the board; out of it
	  4. the stamp book: ten places, once a life, a weapon at the end
	  5. the sea closes: everybody comes home, nothing stays behind; an arc takes over
	  6. the racer's screen: rings, countdown, split times, gone afterwards
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_day_check", { hunters = { { "Hana", 501, 1, "fighter" }, { "Ari", 503, 5, "mage" }, { "Bo", 504, 3, "tanker" } }, maxSeconds = 4000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana, ari, bo = t.who[1], t.who[2], t.who[3]
	local A = S.HunterLive.arcs
	local R = A.islands
	local D = R.day
	local Day = t.h.require(t.h.serverRoot.HunterLive.IslandDay)
	local Ladder = t.h.require(t.h.sharedRoot.Hunter.Ladder)
	local Data = R.data
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	check(D ~= nil, "the quiet days are there")

	print("1. the day boat")
	check(D.open("jeju") and not D.open("saltwind"), "boats sail to Jeju between arcs, none to Saltwind")
	local r = hana.call("hwTravel", { to = "jeju" })
	check(not r.ok, "nobody sails from inside a life", r.error)
	for _, w in t.who do
		t.walk(w)
		-- (what the harbormaster asks of a first visit has a test of its own: island_first_check)
		w.life.flags.first_jeju = true
	end
	local line = nil
	for _, s in hana.call("hwTravel", { list = true }).stops do
		line = if s.id == "jeju" then s.line else line
	end
	check(line ~= nil and string.find(line, "quiet day", 1, true) ~= nil, "the taxi's list says so", line)
	r = hana.call("hwTravel", { to = "jeju" })
	check(r.ok and r.wait, "an E-rank asks for the boat, and it is made ready", r.error)
	local n = 0
	while not (D.visit and D.visit.dressed and D.visit.ashore[hana.p]) and n < 200 do
		t.wait(0.5)
		n += 1
	end
	local v = D.visit
	check(v ~= nil and v.dressed and R.on(t.rootPos(hana.p)) == "jeju", "she steps ashore by herself, " .. n / 2 .. " s later")
	r = ari.call("hwTravel", { to = "jeju" })
	check(r.ok and r.moved and R.on(t.rootPos(ari.p)) == "jeju", "the next one doesn't have to wait", r.error)
	r = A.board(bo.p, "jeju")
	check(r.ok and r.moved, "and a third, by the harbor", r.error)
	check(not A.board(bo.p, "jeju").ok, "who is there can't sail there")
	t.wait(2)
	check(R.on(t.rootPos(bo.p)) == "jeju" and R.run == nil, "the coastguard leaves them alone; it is no arc")
	check(S.HunterLive.events.bigFree(vnow()), "and nothing in the city waits for it")
	local names = {}
	for _, f in Data.DAY.jeju.folk do
		names[f[1]] = #t.named(f[1])
	end
	local all = true
	for _, k in names do
		all = all and k == 1
	end
	check(all, "the people who live there are out")

	print("2. the courses")
	local solid = {}
	for _, p in v.root:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Water" and p.Name ~= "Sea" then
			table.insert(solid, p)
		end
	end
	for key, c in v.course do
		local worst, bad, least, steep = nil, 0, math.huge, 0
		-- (parts near the course only)
		local pts = { v.at(c.def.at[1], c.def.at[2], 6) }
		for _, q in c.rings do
			table.insert(pts, q.at)
		end
		local near = {}
		for _, p in solid do
			local at, half = p.CFrame.Position, p.Size.Magnitude / 2
			for k = 2, #pts do
				local a, b = pts[k - 1], pts[k]
				local u = math.clamp((at - a):Dot(b - a) / math.max(1, (b - a):Dot(b - a)), 0, 1)
				if (a:Lerp(b, u) - at).Magnitude < half + 6 then
					table.insert(near, p)
					break
				end
			end
		end
		-- in the air: a straight line from ring to ring meets nothing (6 studs of room round a flyer)
		if c.def.fly then
			for k = 2, #pts do
				local a, b = pts[k - 1], pts[k]
				local steps = math.ceil((b - a).Magnitude / 4)
				for s = if k == 2 then steps else 0, steps do
					local at = a:Lerp(b, s / steps)
					local o = at - v.origin
					least = math.min(least, o.Y - v.land.top(o.X, o.Z))
					for _, p in near do
						local q = p.CFrame:PointToObjectSpace(at)
						if math.abs(q.X) < p.Size.X / 2 + 5 and math.abs(q.Y) < p.Size.Y / 2 + 5 and math.abs(q.Z) < p.Size.Z / 2 + 5 then
							bad += 1
							worst = p.Name .. " by ring " .. (k - 1) .. " at " .. tostring(o)
							break
						end
					end
				end
			end
			check(bad == 0, key .. ": the air between the rings is free (" .. math.floor(least) .. " studs over the ground at the least)", worst)
		else
			-- on the ground: along the road's own line, no step a mount can't take, and no wall
			local way = c.def.way
			local far = 0
			for k = 2, #way do
				local a, b = V3.new(way[k - 1][1], 0, way[k - 1][2]), V3.new(way[k][1], 0, way[k][2])
				local steps = math.ceil((b - a).Magnitude / 3)
				local was = nil
				for s = 0, steps do
					local o = a:Lerp(b, s / steps)
					local y = v.land.floor(o.X, o.Z)
					if was and math.abs(y - was) > steep then
						steep = math.abs(y - was)
						worst = "a step of " .. y - was .. " at " .. tostring(o)
					end
					was = y
					local at = v.origin + V3.new(o.X, y + 5, o.Z)
					for _, p in near do
						local q = p.CFrame:PointToObjectSpace(at)
						if math.abs(q.X) < p.Size.X / 2 + 1 and math.abs(q.Y) < p.Size.Y / 2 and math.abs(q.Z) < p.Size.Z / 2 + 1 then
							bad += 1
							worst = p.Name .. " at " .. tostring(o)
							break
						end
					end
					far = math.max(far, y)
				end
			end
			check(bad == 0 and steep < 4, key .. ": the road is free all the way round (steepest step " .. string.format("%.1f", steep) .. ")", worst)
		end
		check(#c.rings >= 18 and c.long / #c.rings < 320, string.format("%s: %d rings over %d studs; gold %s, silver %s, bronze %s", key, #c.rings, c.long, Day.clock(c.par[1]), Day.clock(c.par[2]), Day.clock(c.par[3])))
	end
	-- who can win what: the fastest flyer without a boost, the best mount, the quickest runner on foot
	local sky, road = v.course.sky.def.par, v.course.road.def.par
	check(sky[1] <= Ladder.FLY_SPEED[4] * 1.65 and sky[1] > Ladder.FLY_SPEED[1] and sky[3] <= Ladder.FLY_SPEED[1], "sky: gold needs speed, bronze is there for the first wings")
	check(road[1] <= 64 and road[3] <= 28 and road[2] < 45, "road: gold for a good mount, bronze for the quickest feet")

	print("3. the races")
	local function pushes(w: any, since: any): { any }
		local out = {}
		for _, d in t.fxTo(w.p, "day", since) do
			table.insert(out, d.day)
		end
		return out
	end
	-- somebody who goes from ring to ring at this speed, from the moment of GO
	local function runs(list: { any }, key: string, most: number)
		local c = v.course[key]
		local from = vnow()
		while vnow() - from < most do
			local going = false
			for _, o in list do
				local q = D.racers[o.w.p]
				if q then
					going = true
					if vnow() >= q.heat.at then
						o.gone = (o.gone or 0) + o.speed * 0.1
						local left = o.gone
						local at = c.rings[#c.rings].at + c.rings[#c.rings].dir * 20
						local a = v.at(0, 640, 4)
						for _, ring in c.rings do
							local d = (ring.at - a).Magnitude
							if left <= d then
								at = a:Lerp(ring.at, left / d)
								break
							end
							left -= d
							a = ring.at
						end
						t.put(o.w.p, at)
					end
				end
			end
			D.tick(vnow())
			if not going then
				break
			end
			t.wait(0.1)
		end
	end
	check(not D.join(hana.p, "sky").ok, "without wings: no sky race")
	local m = t.mark()
	t.put(hana.p, v.at(-30, 646, 4))
	t.put(bo.p, v.at(-26, 646, 4))
	local money = { hana.life.money, bo.life.money }
	check(D.join(hana.p, "road").ok, "she presses the board")
	t.wait(2)
	check(D.join(bo.p, "road").ok and D.racers[bo.p].heat == D.racers[hana.p].heat, "who presses while it counts starts with her")
	local first = pushes(hana, m)[1]
	check(first ~= nil and #first.rings == #v.course.road.rings and first.count > 5, "her screen is told the course and the start")
	local card = D.view(hana.p)
	check(card.sub == "Ring Road Race" and card.mine.of == 2 and string.find(card.objective, "Get ready", 1, true) ~= nil, "her card says so")
	runs({ { w = hana, speed = 58 }, { w = bo, speed = 40 } }, "road", 260)
	t.wait(1)
	check(D.racers[hana.p] == nil and D.racers[bo.p] == nil, "both are through")
	local last = {}
	for k, w in { hana, bo } do
		for _, d in pushes(w, m) do
			last[k] = if d.done then d else last[k]
		end
	end
	check(last[1] and last[1].medal == "gold" and last[2] and last[2].medal == "silver", "58 studs a second is gold, 40 is silver", last[1] and last[1].done)
	check(hana.life.money > money[1] and bo.life.money > money[2], "and they are paid (" .. hana.life.money - money[1] .. ", " .. bo.life.money - money[2] .. ")")
	check(t.said(hana.p, m, "RING ROAD RACE: GOLD") and t.said(bo.p, m, "#2 of 2"), "with the time and the place on the screen")
	check(D.best.road[1].name == "Hana" and #D.best.road == 2, "the board has them both, her first")
	-- a second gold on the same day pays nothing more; after a silver, gold pays the difference
	money = { hana.life.money, bo.life.money }
	D.join(hana.p, "road")
	D.join(bo.p, "road")
	runs({ { w = hana, speed = 60 }, { w = bo, speed = 59 } }, "road", 260)
	t.wait(1)
	check(hana.life.money == money[1] and bo.life.money > money[2], "the same medal pays once a day, a better one the rest")
	check(#D.best.road == 2 and D.best.road[1].t <= D.best.road[2].t, "one line a Hunter on the board")
	-- rings in their order only
	D.join(hana.p, "road")
	t.wait(Day.COUNT + 0.5)
	t.put(hana.p, v.course.road.rings[3].at)
	D.tick(vnow())
	t.wait(0.2)
	D.tick(vnow())
	check(D.racers[hana.p] and D.racers[hana.p].k == 1, "a ring out of turn doesn't count")
	m = t.mark()
	t.put(hana.p, v.course.road.rings[12].at)
	D.tick(vnow())
	check(D.racers[hana.p] == nil and t.said(hana.p, m, "left the course"), "far off the course it is over")
	-- in the air
	ari.p.Character:SetAttribute("CanFly", true)
	m = t.mark()
	check(D.join(ari.p, "sky").ok, "a Mage takes the sky race")
	runs({ { w = ari, speed = 70 } }, "sky", 260)
	last = {}
	for _, d in pushes(ari, m) do
		last[1] = if d.done then d else last[1]
	end
	check(last[1] and last[1].medal == "silver", "70 studs a second in the air is silver", last[1] and last[1].medal)

	print("4. the stamp book")
	check(v.of == 10, "ten places", v.of)
	m = t.mark()
	local xp0 = hana.life.money
	local stash = #(hana.life.stash or {})
	local had = D.stamps(hana.p)
	for _, name in v.stampNames do
		t.put(hana.p, v.places[name] + V3.new(8, 2, 0))
		t.wait(1.3)
	end
	check(D.stamps(hana.p) == 10, "she has been everywhere (" .. had .. " of them by racing past)", D.stamps(hana.p))
	check(hana.life.money > xp0 and (#(hana.life.stash or {}) > stash or t.said(hana.p, m, "STAMP BOOK")), "the full book pays, with a weapon")
	check(t.said(hana.p, m, "STAMP 10 OF 10"), "each one is told")
	money = hana.life.money
	t.put(hana.p, v.places.Falls)
	t.wait(2.5)
	check(hana.life.money == money, "and never twice")
	check(string.find(D.view(hana.p).objective, "full", 1, true) ~= nil and D.view(bo.p).marks ~= nil, "the card knows; another's book is their own")
	-- nothing out there kills
	local ok = R.fell(bo.p, bo.p.Character:FindFirstChildOfClass("Humanoid"))
	check(ok and R.on(t.rootPos(bo.p)) == "jeju", "a fall ends in the village, not in the city")

	print("5. home")
	check(R.home(bo.p) and R.on(t.rootPos(bo.p)) == nil, "the boat home")
	t.wait(1.5)
	local run = nil
	D.join(hana.p, "road")
	check(S.HunterLive.events.start("jeju", { wait = 2, rank = 6 }) ~= nil, "an arc is called while people are out there")
	run = R.run
	check(D.visit == nil and R.on(t.rootPos(hana.p)) == nil and R.on(t.rootPos(ari.p)) == nil, "everybody is brought home first")
	check(next(D.racers) == nil and not D.open("jeju"), "no race goes on, and the day boats stay in")
	for _ = 1, 90 do
		if run.ev then
			break
		end
		t.wait(1)
	end
	check(run.ev ~= nil and #t.named("Island_jeju") == 1, "one island stands, the arc's", #t.named("Island_jeju"))
	local left = #t.named("DayBoat") + #t.named("RaceBoard_road") + #t.named("Ranger Oh")
	check(left == 0, "nothing of the quiet day is left", left)
	R.stop()
	t.wait(20)
	-- the sea closes by the calendar
	check(D.open("jeju"), "afterwards the boats sail again")
	A.board(ari.p, "jeju")
	for _ = 1, 200 do
		if D.visit and D.visit.ashore[ari.p] then
			break
		end
		t.wait(0.5)
	end
	check(D.visit ~= nil and D.visit.ashore[ari.p] == true, "and somebody takes one")
	m = t.mark()
	D.step(R.now(), { phase = "build", left = 100 })
	local shut = D.visit == nil
	check(not R.auto or shut, "with the calendar's next arc near, they are brought back")
	if D.visit then
		R.home(ari.p)
		D.visit.seen = R.now() - Data.DAY.alone - 5
		t.wait(2)
	end
	check(D.visit == nil, "with nobody there, the island is taken down again")
	t.wait(25)
	check(#t.named("Island_jeju") == 0, "all of it", #t.named("Island_jeju"))
end)
