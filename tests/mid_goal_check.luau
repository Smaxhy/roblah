--[[
	WHAT NEXT GOAL SAYS IN THE MIDDLE OF THE ROAD (Games/BitLeveling/Opening.midGoal): the Association's
	jobs, the better licences, a sponsor, a waiting Journal reward and a legendary weapon are each said once
	they're within reach, and none of them once it's done or while the next rank is close.
	Run: lune run tests/mid_goal_check
]]
local Rig = require("./work_rig")
Rig.run("mid_goal_check", { hunters = { { "Mina", 501, 3, "fighter" } } }, function(t)
	local check = t.check
	local Op = t.h.require(t.h.sharedRoot.Games.BitLeveling.Opening)
	local W = t.W
	local life = t.who[1].life
	local real = t.sim.pack.journey
	local jr = { ready = 0 }
	t.sim.pack.journey = { summary = function() return jr end }
	local function say(cleared: number): any
		return Op.midGoal(life, cleared, t.sim)
	end
	life.work = nil
	check(say(3) == nil, "nothing in the first Gates: the next rank is enough")
	local g = say(5)
	check(g and g.id == "job", "then: there are jobs", g and g.text)
	life.work = { rep = 8, grade = 0, done = 1, kinds = {} }
	g = say(5)
	check(g and g.id == "rep" and math.abs(g.progress - 8 / W.EXAMS[1].rep) < 0.01, "how far the better license is", g and g.why)
	life.work.rep = 20
	g = say(5)
	check(g and g.id == "licence1", "its exam, once the reputation is there", g and g.why)
	life.work.grade, life.work.rep = 1, 40
	g = say(5)
	check(g and g.id == "sponsor", "a sponsor, once people know the name", g and g.why)
	life.work.sponsor = "brightcup"
	life.work.rep = 95
	g = say(5)
	check(g and g.id == "licence2", "the Senior License", g and g.why)
	life.work.grade = 2
	check(say(5) == nil, "and then no more of it")
	jr.arm = { title = "The Strike Team", text = "Clear 6 C-rank Gates" }
	g = say(6)
	check(g and g.id == "arm" and string.find(g.why, "Clear 6 C-rank Gates", 1, true), "a legendary weapon at the end of a quest", g and g.why)
	jr.ready = 2
	g = say(5)
	check(g and g.id == "claim", "a reward that lies waiting comes first", g and g.why)
	-- the real Journal: every open quest that gives a weapon has words for it
	t.sim.pack.journey = real
	local ok, s = pcall(real.summary, t.sim, life)
	check(ok, "the Journal's own summary reads", s)
	local J, Q, n, bad = t.h.require(t.h.sharedRoot.Games.BitLeveling.Journey), t.h.require(t.h.sharedRoot.Games.BitLeveling.JourneyQuests), 0, nil
	for _, q in Q.list or {} do
		if J.givesArm(q) then
			n += 1
			if not (q.goals and q.goals[1] and type(q.goals[1][4]) == "string") then
				bad = q.id
			end
		end
	end
	check(n >= 5 and not bad, string.format("%d quests end in a weapon, and each says what it asks", n), bad)
	-- on the strip itself, for a C-rank with thirteen Gates to go: the next rank one time in three, and always at the end
	t.sim.pack.journey = { summary = function() return { ready = 0 } end }
	life.work, life.age, life.pending, life.queue = nil, 16, nil, {}
	local gw = t.HW.state(life)
	gw.history = { { year = life.year, role = "raided", won = true, kind = "raid" } }
	local function strip(won: number): string
		gw.counts.won, gw.counts.raids = won, won
		life.jr = life.jr or {}
		life.jr.c = life.jr.c or {}
		life.jr.c.w = { won }
		local goal = t.sim.pack.opening.nextGoal(t.sim, life, { level = 20 })
		return goal and goal.id or "nothing"
	end
	local said = {}
	for won = 9, 21 do
		table.insert(said, strip(won))
	end
	local line = table.concat(said, " ")
	check(line == "rankup job job rankup job job rankup job job rankup rankup rankup rankup", "from C-rank to B-rank the strip says both, by turns", line)
	-- one tap on it: into the city, with the board open
	local hana = t.who[1]
	hana.call("hwWalk", { on = false })
	t.wait(0.5)
	life.pending, life.queue = nil, {}
	local since = t.mark()
	local r = hana.call("hwWalk", { on = true, to = "jobs" })
	t.wait(2)
	local tab = nil
	for _, d in t.fxTo(hana.p, "openAssoc", since) do
		tab = d.assocTab
	end
	check(r and r.ok and tab == "jobs", "a tap on it goes into the city, and the board comes up", tab)
	check(r and hana.call("hwWork", { op = "view" }).ok ~= false, "with jobs on it")
end)
