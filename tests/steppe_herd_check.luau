--[[
	THE STANDING HERD (server/HunterLive/SteppeHerd; Hunter/SteppeRules.HERD, SteppeLand.HERD).
		lune run tests/steppe_herd_check
	  1. the herd: stone horses that all look toward the Edge, none on another, none on the trail; the way round them is
	     whole, closed, on ground, and touches none of them
	  2. one of them breathes, for whoever is near; a hand on another does nothing, a hand on it wakes it
	  3. it runs round them; beside it she wins its trust and is paid, whoever stays behind is not
	  4. another one breathes after that; left alone it is stone again, and a second time today pays less
]]
local Rig = require("./work_rig")

Rig.run("steppe_herd_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Bo", 504, 4, "tanker" } }, maxSeconds = 2000 }, function(t)
	local check, S = t.check, t.S
	local hana, bo = t.who[1], t.who[2]
	local X = S.HunterLive.arcs.steppe
	local H = X and X.herd
	check(H ~= nil, "the herd is there")
	if not H then
		return
	end
	local Land, D = X.land, X.rules.HERD
	local N = Land.HERD
	local function run(seconds: number)
		local left = seconds
		while left > 0 do
			t.wait(0.1)
			left -= 0.1
		end
	end

	print("1. seventy of them")
	local close, looks = 0, 0
	for i, a in N.things do
		for k = i + 1, #N.things do
			local b = N.things[k]
			close += if (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 < 17 ^ 2 then 1 else 0
		end
		local dx, dz = Land.EDGE.x - a.x, Land.EDGE.z - a.z
		local l = math.sqrt(dx * dx + dz * dz)
		looks += if (-math.sin(a.turn) * dx - math.cos(a.turn) * dz) / l > 0.93 then 1 else 0
	end
	check(#N.things >= 70 and #N.things <= 110, "a whole herd", #N.things)
	check(close == 0, "none stands in another", close)
	check(looks == #N.things, "and all of them are on their way to the Edge", looks)
	check(#N.alive >= 20, "one of many it can be", #N.alive)
	local off, hits, jump, last = 0, 0, 0, nil
	for far = 0, N.long, 4 do
		local x, z = Land.herdAt(far)
		off += if Land.solid(x, z) then 0 else 1
		for _, a in N.things do
			hits += if (a.x - x) ^ 2 + (a.z - z) ^ 2 < 12 ^ 2 then 1 else 0
		end
		if last then
			jump = math.max(jump, math.sqrt((x - last[1]) ^ 2 + (z - last[2]) ^ 2))
		end
		last = { x, z }
	end
	local x0, z0 = Land.herdAt(0)
	local x1, z1 = Land.herdAt(N.long - 0.01)
	check(off == 0 and hits == 0 and jump < 4.5 and math.abs(x0 - x1) + math.abs(z0 - z1) < 1, "the way round them is whole and free", string.format("%d off the land, %d touched, %.1f", off, hits, jump))

	print("2. one breathes")
	for _, w in t.who do
		t.walk(w)
		check(X.board(w.p).ok, w.name .. " is on the steppe")
	end
	check(X.menu(hana.p, "herd") == nil, "the mod menu's row leads there")
	run(2)
	t.put(bo.p, Land.at(N.x - 300, N.z - 40, 4))
	local mark = t.mark()
	run(D.every * 2 + 0.5)
	local breaths = 0
	for _, d in t.fxTo(hana.p, "herd", mark) do
		breaths += if d.herd.breath == H.k then 1 else 0
	end
	check(breaths >= 2 and H.at ~= nil and H.part ~= nil, "she sees one of them breathe", breaths)
	local other = nil
	for _, k in N.alive do
		if k ~= H.k and (N.things[k].x - H.t.x) ^ 2 + (N.things[k].z - H.t.z) ^ 2 > 60 ^ 2 then
			other = N.things[k]
		end
	end
	t.put(hana.p, Land.at(other.x + 6, other.z, 4))
	run(0.3)
	check(H.wake(hana.p) ~= nil and H.run == nil, "a hand on another one does nothing")
	local card: any = { mine = {} }
	check(H.view(hana.p, card, hana.p.Character.HumanoidRootPart) and card.objective ~= nil, "the card says what to look for", card.objective)
	t.put(hana.p, Land.at(H.t.x + 7, H.t.z, 4))
	run(0.3)
	local was = H.k
	check(H.wake(hana.p) == nil and H.run ~= nil, "a hand on it wakes it")

	print("3. beside it")
	local had, hadBo = hana.life.money, bo.life.money
	local seconds, moved = 0, 0
	local before = nil
	while H.run and seconds < D.lasts do
		local at = H.where(t.h.now())
		if before then
			moved += (at - before).Magnitude
		end
		before = at
		t.put(hana.p, at + t.Vector3.new(10, 0, 0))
		run(0.2)
		seconds += 0.2
	end
	check(H.run == nil and hana.life.money > had, "she rides with it, and it trusts her", string.format("%.0f s, paid %d", seconds, hana.life.money - had))
	check(seconds >= D.need and seconds < D.need + D.start + 3 and moved > D.speed * D.need * 0.8, "after so long a ride and no sooner", moved)
	check(bo.life.money == hadBo, "whoever stayed behind gets nothing")
	local first = hana.life.money - had
	check(H.k ~= was, "another one breathes next time")

	print("4. again")
	check(H.wake(hana.p) ~= nil, "not at once")
	H.calm = 0
	t.put(hana.p, Land.at(H.t.x + 7, H.t.z, 4))
	run(0.3)
	check(H.wake(hana.p) == nil, "later it does")
	run(D.start + D.lasts + 2)
	check(H.run == nil, "nobody rides with it: it is stone again")
	H.calm = 0
	t.put(hana.p, Land.at(H.t.x + 7, H.t.z, 4))
	run(0.3)
	H.wake(hana.p)
	had = hana.life.money
	seconds = 0
	while H.run and seconds < D.lasts do
		t.put(hana.p, H.where(t.h.now()) + t.Vector3.new(10, 0, 0))
		run(0.2)
		seconds += 0.2
	end
	check(hana.life.money > had and hana.life.money - had < first, "a second time today pays less", hana.life.money - had)
	for _, w in t.who do
		X.home(w.p)
	end
	run(75)
	check(H.part == nil or H.part.Parent == nil or H.model == nil, "and nothing of it stays when everybody has left")
end)
