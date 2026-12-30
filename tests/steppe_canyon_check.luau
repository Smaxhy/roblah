--[[
	LANTERN CANYON OF THE HOLLOW STEPPE (server/HunterLive/SteppeCanyon, Hunter/SteppeRules.CANYON).
		lune run tests/steppe_canyon_check
	  1. ride by a great lantern and it burns, for everybody; it goes out by itself
	  2. from rim to rim on a beast is a leap: told, paid once a day; on foot, or too slow, it isn't
	  3. all four burn: something comes, told first; it eats a lantern now and then; ended, it pays and the job is done
	  4. it eats them all: it goes, and nobody is paid
	  5. down there: moths on the shelf, the chest once a day, and the wind lifts you out
	  6. the way back to the city stands right there
	  7. nothing of it stays
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("steppe_canyon_check", { hunters = { { "Hana", 501, 5, "fighter" } }, maxSeconds = 2000 }, function(t)
	local check, S = t.check, t.S
	local hana = t.who[1]
	local X = S.HunterLive.arcs.steppe
	local C = X and X.canyon
	check(C ~= nil, "it is there")
	if not C then
		return
	end
	local Land, D, walking = X.land, X.rules.CANYON, X.L.walking
	local N = Land.CANYON
	local function now(): number
		return t.h.now()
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
	local function at(x: number, z: number, up: number?)
		t.put(hana.p, Land.at(x, z, up or 3))
	end
	local function hangs(x: number, z: number, y: number)
		t.put(hana.p, Land.ORIGIN + t.Vector3.new(x, y + 3, z))
	end
	local function told(since: number, key: string): { any }
		local out = {}
		for _, d in t.fxTo(hana.p, "canyon", since) do
			if d.canyon[key] ~= nil then
				table.insert(out, d.canyon)
			end
		end
		return out
	end
	local function finish(g: any)
		g.by[hana.p] = true
		walking[hana.p].invulnUntil = now() + 5
		for _, m in table.clone(g.list) do
			m.hum.Health = 0
		end
		run(0.5)
	end
	local function rim(k: number)
		local q = N.lamps[k]
		at(q.x, q.z + q.side * 6)
	end
	t.walk(hana)
	check(X.board(hana.p).ok, "she is on the steppe")
	run(1)

	print("1. the lanterns")
	at(N.lamps[1].x, N.lamps[1].z - 60)
	run(1)
	check(C.lit() == 0, "none burns, and none does from sixty studs off")
	local had, mark = hana.life.money, t.mark()
	rim(1)
	run(0.6)
	check(C.lit() == 1 and #told(mark, "lit") == 1, "ride by and it burns", C.lit())
	check(hana.life.money > had, "and pays a little", hana.life.money - had)
	local part = C.lamps[1].part
	check(part and part.Color.R > 0.9 and part.Glow.Enabled == true, "you see it burn")
	local card = X.view(hana.p, X.here[hana.p])
	check(card.progress and card.progress.have == 1 and card.progress.need == 4, "the card counts them")
	at(N.lamps[1].x, N.lamps[1].z - 80)
	C.lamps[1].till = now() - 0.1
	run(0.6)
	check(C.lit() == 0 and part.Color.R < 0.5, "after a while it is out again")

	print("2. the leap")
	local q = Land.LEAPS[2]
	local function across(seconds: number)
		at(q.x, q.z - 54)
		C.moved(hana.p)
		run(0.4)
		t.put(hana.p, Land.at(q.x, q.z, 16))
		run(seconds)
		at(q.x, q.z + 54)
		run(0.4)
	end
	C.jumps[hana.p] = nil
	hana.p.Character:SetAttribute("Mounted", nil)
	mark = t.mark()
	across(0.8)
	check(#told(mark, "leap") == 0, "on foot it doesn't count")
	at(q.x, q.z + 150)
	run(3)
	hana.p.Character:SetAttribute("Mounted", "tiger")
	had, mark = hana.life.money, t.mark()
	across(0.8)
	check(#told(mark, "leap") == 1 and told(mark, "leap")[1].leap > 96, "on a beast's back it does", #told(mark, "leap"))
	check(hana.life.money > had, "and the first one pays", hana.life.money - had)
	at(q.x, q.z - 54)
	run(3)
	had, mark = hana.life.money, t.mark()
	across(0.8)
	check(#told(mark, "leap") == 1 and hana.life.money == had, "after that it is only told")
	at(q.x, q.z - 54)
	run(3)
	mark = t.mark()
	across(D.leap.within + 0.5)
	check(#told(mark, "leap") == 0, "whoever takes that long came another way")

	print("3. what comes for the light")
	local r = X.play.take(hana.p, "lamps")
	check(r.ok, "the job is taken", r.error)
	local w = X.play.goalOf(hana.p, X.play.jobs[hana.p])
	check(w and w.name == "A dark lantern", "it sends you to a lantern that is out", w and w.name)
	for k = 1, 3 do
		rim(k)
		run(0.5)
	end
	check(C.lit() == 3 and C.eater == nil and not C.busy, "three burn: nothing yet", C.lit())
	mark = t.mark()
	C.calm = 0
	rim(4)
	run(0.6)
	check(C.lit() == 4 and #told(mark, "come") == 1 and C.eater == nil, "all four: you hear it first")
	run(D.eater.told + 0.3)
	check(C.eater ~= nil and #C.eater.list == 1 + D.eater.n and C.eater.list[1].kind == D.eater.kind, "then it is there, with two small ones", C.eater and #C.eater.list)
	local mr = C.eater.list[1].model.PrimaryPart.CFrame.Position
	local mx, mz = Land.of(mr)
	check(Land.solid(mx, mz), "over ground, where you can fight it", string.format("%.0f, %.0f", mx, mz))
	w = X.play.goalOf(hana.p, X.play.jobs[hana.p])
	check(w and w.name == D.eater.name, "now the light points at it")
	walking[hana.p].invulnUntil = now() + 999
	run(D.eater.every)
	check(C.lit() == 3 and #told(mark, "ate") == 1, "it eats a lantern", C.lit())
	check(X.view(hana.p, X.here[hana.p]).title == D.eater.name, "the card says what it is")
	had = hana.life.money
	finish(C.eater)
	check(C.eater == nil and hana.life.money > had, "ended, it pays", hana.life.money - had)
	check(X.play.jobs[hana.p] == nil, "and the job is done")
	check(C.calm - now() > 200, "it stays away for a while")

	print("4. it wins")
	for _, l in C.lamps do
		l.till = now() + 500
	end
	had = hana.life.money
	C.calm = 0
	check(C.come(), "it comes again")
	run(D.eater.told + 0.3)
	for _ = 1, 4 do
		C.eatAt = now()
		run(0.3)
	end
	check(C.lit() == 0 and C.eater == nil and hana.life.money == had, "every lantern is dark, it is gone, and nobody is paid", C.lit())
	C.calm = now() + 9999

	print("5. down there")
	for k, s in N.way do
		hangs(s.x, s.z, s.y)
		run(0.2)
		if k == 1 then
			check(X.here[hana.p] ~= nil, "she goes down the stones")
		end
	end
	hangs(N.shelf.x - 10, N.shelf.z, N.floor)
	run(0.6)
	check(C.guards ~= nil and #C.guards.list == D.guards.n, "moths wait on the shelf", C.guards and #C.guards.list)
	local low = true
	for _, m in C.guards.list do
		local _, _, y = Land.of(m.model.PrimaryPart.CFrame.Position)
		low = low and math.abs(y - N.floor) < 20
	end
	check(low, "on it, not over the land")
	finish(C.guards)
	check(C.guards == nil, "they can be ended")
	had = hana.life.money
	check(not X.play.open(hana.p, "deep"), "the chest is out of reach from here")
	hangs(N.deep.x + 4, N.deep.z, N.deep.y)
	run(0.3)
	check(X.play.open(hana.p, "deep") and hana.life.money > had, "the chest behind them opens", hana.life.money - had)
	check(not X.play.open(hana.p, "deep"), "once a day")
	hangs(N.lift.x, N.lift.z, N.floor)
	run(0.6)
	local x, z, y = Land.of(t.rootPos(hana.p))
	check(Land.solid(x, z) and y > Land.y(x, z) - 2, "the wind lifts her out", string.format("%.0f, %.0f", x, z))

	print("6. the way back")
	at(N.home.x, N.home.z + 8)
	run(1)
	local post = nil
	for _, m in X.tiles.root:GetDescendants() do
		if m.Name == "CanyonHome" then
			post = m
		end
	end
	check(post ~= nil and Land.offTrail(N.home.x, N.home.z) > 4, "a wind gate's board stands by the trail")
	local prompt = post and post:FindFirstChildWhichIsA("ProximityPrompt", true)
	check(prompt ~= nil and prompt.ActionText == "Go back", "it offers the way back")
	check(X.home(hana.p) and not X.on(t.rootPos(hana.p)), "and she is back in the city")
	run(1)
	check(X.here[hana.p] == nil, "the steppe knows she is gone")

	print("7. nothing stays")
	C.idle(now())
	local left = 0
	for _, m in S.HunterLive.npcs.monsters do
		left += if m.kind == D.eater.kind or m.kind == D.eater.with then 1 else 0
	end
	check(left == 0, "no moth is left", left)
end)
