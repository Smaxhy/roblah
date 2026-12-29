--[[
	THE RIB ROAD OF THE HOLLOW STEPPE (server/HunterLive/SteppeBones, Hunter/SteppeRules.BONES).
		lune run tests/steppe_bones_check
	  1. under the ribs: dust first, the birds after it, from above; ended, they pay in full once a day
	  2. the breath runs down the road and carries a rider; whoever stands still or is far off feels nothing
	  3. the mother in the skull: heard first, then there; the job, the money, a rest after it
	  4. nobody dies; left alone all of it goes
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("steppe_bones_check", { hunters = { { "Hana", 501, 5, "fighter" } }, maxSeconds = 2000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana = t.who[1]
	local X = S.HunterLive.arcs.steppe
	local B = X and X.bones
	check(B ~= nil, "it is there")
	if not B then
		return
	end
	local Land, D, walking = X.land, X.rules.BONES, X.L.walking
	local function now(): number
		return Loader.globals.os.clock()
	end
	local function run(seconds: number, each: (() -> ())?)
		local left = seconds
		while left > 0 do
			t.wait(0.1)
			left -= 0.1
			if each then
				each()
			end
		end
	end
	local function put(d: number, aside: number?)
		local x, z, a = Land.boneRoad(d)
		local ax, az = Land.ashore(x + math.cos(a) * (aside or 0), z - math.sin(a) * (aside or 0), 4)
		t.put(hana.p, Land.at(ax, az, 3))
	end
	local function hum(): any
		return hana.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function told(since: number, key: string): { any }
		local out = {}
		for _, d in t.fxTo(hana.p, "bones", since) do
			if d.bones[key] ~= nil then
				table.insert(out, d.bones)
			end
		end
		return out
	end
	local function gang(): any
		return B.gangs[#B.gangs]
	end
	local function finish(g: any)
		g.by[hana.p] = true
		walking[hana.p].invulnUntil = now() + 5
		for _, m in table.clone(g.list) do
			m.hum.Health = 0
		end
		run(0.5)
	end

	t.walk(hana)
	check(X.board(hana.p).ok, "she is on the steppe")
	run(1)
	B.nextAt = now() + 1e6

	print("1. under the ribs")
	put(D.perches[1] - 200)
	run(1)
	check(#B.gangs == 0, "from outside nothing moves")
	local mark = t.mark()
	put(D.perches[1])
	run(0.7)
	check(#told(mark, "dust") == 1 and #B.gangs == 0, "dust falls, and nothing else yet")
	run(D.told + 0.3)
	local g = gang()
	check(g ~= nil and #g.list == D.birds.n, "then they come", g and #g.list)
	local high = 0
	for _, m in g.list do
		local x, z, y = Land.of(m.model.PrimaryPart.CFrame.Position)
		high = math.max(high, y - Land.y(x, z))
		check(m.kind == D.birds.kind and m.onLethal ~= nil, "a bird that never kills")
	end
	check(high > 10, "from above", high)
	local had = hana.life.money
	finish(g)
	check(#B.gangs == 0 and hana.life.money > had, "ended, they pay", hana.life.money - had)
	local first = hana.life.money - had
	run(2)
	check(#B.gangs == 0, "nobody else sits up there for a while")
	B.perches[1].calm = 0
	run(D.told + 1.2)
	had = hana.life.money
	finish(gang())
	check(hana.life.money > had and hana.life.money - had < first, "the second time today pays less", hana.life.money - had)

	print("2. the breath")
	for _, q in B.perches do
		q.calm = now() + 1e6
	end
	B.nest.calm = now() + 1e6
	local mid = 700
	put(mid)
	walking[hana.p].rush, walking[hana.p].rushEnd = nil, nil
	hana.p.Character.HumanoidRootPart.AssemblyLinearVelocity = V3.new(40, 0, 0)
	mark = t.mark()
	check(B.breathe() and not B.breathe(), "it breathes, one breath at a time")
	run(0.4)
	check(#told(mark, "breath") == 1, "you hear it before it runs")
	run(D.breath.told + (mid - D.breath.from) / D.breath.speed + 0.6, function()
		hana.p.Character.HumanoidRootPart.AssemblyLinearVelocity = V3.new(40, 0, 0)
	end)
	check((walking[hana.p].rushEnd or 0) > now() and walking[hana.p].rush == D.breath.boost, "it carries whoever rides in it")
	run(9)
	check(B.wind == nil and B.nextAt > now(), "and is over")
	walking[hana.p].rush, walking[hana.p].rushEnd = nil, nil
	put(mid, 90)
	B.breathe()
	run(D.breath.told + 13, function()
		hana.p.Character.HumanoidRootPart.AssemblyLinearVelocity = V3.new(40, 0, 0)
	end)
	check((walking[hana.p].rushEnd or 0) == 0, "beside the road nobody is carried")
	hana.p.Character.HumanoidRootPart.AssemblyLinearVelocity = V3.zero
	B.nextAt = now() + 1e6

	print("3. the mother in the skull")
	local r = X.play.take(hana.p, "bones")
	check(r.ok, "the job is taken", r.error)
	B.nest.calm = 0
	mark = t.mark()
	t.put(hana.p, Land.at(Land.SKULL.x, Land.SKULL.z, 3))
	run(0.8)
	check(#told(mark, "nest") == 1 and B.nest.gang == nil, "you hear her first")
	run(D.nest.told + 0.3)
	g = B.nest.gang
	check(g ~= nil and #g.list == 1 + D.nest.with and g.list[1].kind == D.nest.kind, "then she is there, and two with her", g and #g.list)
	-- a killing blow
	walking[hana.p].invulnUntil = 0
	hum().Health = 2
	X.L.strikePlayer(g.list[1], hana.p, 9999)
	check(hum().Health > 5 and X.on(t.rootPos(hana.p)), "a killing blow sets her back, on her feet", hum().Health)
	t.put(hana.p, Land.at(Land.SKULL.x, Land.SKULL.z, 3))
	had = hana.life.money
	finish(g)
	check(hana.life.money > had, "ended, she pays", hana.life.money - had)
	check(X.play.jobs[hana.p] == nil, "and the job is done")
	run(3)
	check(B.nest.gang == nil and B.nest.calm - now() > 200, "she is gone for a while")

	print("4. left alone")
	B.perches[2].calm = 0
	put(D.perches[2])
	run(D.told + 1)
	check(#B.gangs == 1, "birds again")
	t.put(hana.p, Land.at(-1400, -290, 3))
	run(14)
	check(#B.gangs == 0, "nobody left for them: they fly back up")
	local left = 0
	for _, m in S.HunterLive.npcs.monsters do
		left += if m.kind == D.birds.kind or m.kind == D.nest.kind then 1 else 0
	end
	check(left == 0, "none of them stays", left)
end)
