--[[
	ONE EVENING, PLAYED (docs/LEVELER.md), on the whole server: what somebody does, and everything they are told about it, in
	the order they are told it. It prints what they read, and checks that every number in it is the true one.
	  leveler   without the Authority: the day's tasks, a wall reached and broken, a level up, they leave and come back
	  heir      THE SYSTEM chose them: a trial begun and won, an ability grown, a mission done, a life ends and the next
	            one takes it up again, they leave and come back
	Run: lune run tests/leveler_evening_check [leveler | heir]
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local Gates = require("./leveler_rig")
local only = process.args[1]
-- (each on a server of its own: tests/harness is made to stand up once in a process)
if not only then
	local bad = {}
	for _, story in { "leveler", "heir" } do
		if not process.exec("lune", { "run", "tests/leveler_evening_check", story }, { stdio = "inherit" }).ok then
			table.insert(bad, story)
		end
	end
	print(if #bad == 0 then "\nleveler_evening_check: both evenings went well" else "\nleveler_evening_check FAILED: " .. table.concat(bad, ", "))
	process.exit(if #bad == 0 then 0 else 1)
end
local WHO = { leveler = { "Kai", 981, 3, "fighter" }, heir = { "Mina", 982, 6, "mage" } }

local function evening(story: string, body: (any) -> ())
	if only ~= story then
		return
	end
	Rig.run("leveler_evening_check " .. story, { maxSeconds = 90000, hunters = { WHO[story] } }, function(t)
		local S, check, h = t.S, t.check, t.h
		local HL = S.HunterLive
		local P = h.require(h.sharedRoot.Hunter.Progression)
		local e: any = { t = t, S = S, check = check, P = P, HL = HL, Lv = HL.leveler, D = HL.dungeons, who = t.who[1] }
		e.Lev = h.require(h.sharedRoot.Hunter.Leveler)
		e.A = HL.authority.Authority
		e.Data = h.require(h.sharedRoot.Hunter.Authority)
		function e.data(): any
			return e.who.session.profile.Data
		end
		function e.life(): any
			return e.data().life
		end
		function e.level(): number
			return (P.levelOf(e.data().hlProg.xp))
		end
		function e.call(a: string, p: any?): any
			t.wait(1.2)
			return e.who.call(a, p) or {}
		end
		-- what they have been told since the last look: notices, THE SYSTEM's own messages, toasts
		local mark = t.mark()
		function e.read(): { string }
			local out = {}
			for _, d in t.pushesTo(e.who.p, mark) do
				if type(d) ~= "table" then
					continue
				end
				if type(d.levNote) == "table" then
					for line in string.gmatch(d.levNote.text, "[^\n]+") do
						table.insert(out, line)
					end
				end
				if type(d.heir) == "table" then
					table.insert(out, "(key) " .. tostring(d.heir.ev) .. (if d.heir.n then " " .. tostring(d.heir.n) else "") .. (if d.heir.form then " form " .. d.heir.form else ""))
				end
				if type(d.toast) == "string" then
					table.insert(out, "(toast) " .. d.toast)
				end
				if d.fx == "levelUp" or d.levelUp then
					table.insert(out, "(level up)")
				end
			end
			mark = t.mark()
			for _, line in out do
				print("        | " .. line)
			end
			return out
		end
		function e.strip()
			local g = e.Lv.goal(e.who.session)
			if g then
				print(string.format("        strip: %s / %s (%.2f)", g.text, tostring(g.why), g.progress or 0))
			end
			return g
		end
		-- a Gate of the street, played to its end (tests/leveler_rig)
		function e.gates()
			local env = { S = S, sim = S.sim, Engine = S.Engine, roblox = t.roblox, METHODS = {}, pack = S.sim.pack, tick = function(n: number)
				t.wait(n)
			end, clock = function()
				return h.clock and h.clock() or os.clock()
			end }
			return Gates.new({ env = env, player = e.who.p, session = e.who.session })
		end
		function e.again()
			-- (out of the game, and in again: the store gives back a copy)
			local id, name = e.who.p.UserId, e.who.name
			h.removePlayer(e.who.p)
			t.wait(6)
			local call, p = h.addPlayer(name, id)
			t.wait(0.2)
			call("hello", { openingFinished = true })
			for _ = 1, 300 do
				if S.sessions[p] then
					break
				end
				t.wait(0.2)
			end
			e.who = { name = name, call = call, p = p, session = S.sessions[p], life = S.sessions[p].profile.Data.life }
			e.who.session.openingFinished = true
			mark = t.mark()
			t.walk(e.who)
			t.wait(1)
		end
		t.walk(e.who)
		body(e)
	end)
end

evening("leveler", function(e)
	local check, Lev, P = e.check, e.Lev, e.P
	local life = e.life()
	life.flags.leveler = true
	e.data().hlProg.xp = P.totalFor(48)
	local G = e.gates()
	local function window(): any
		local r = e.call("hwLeveler")
		assert(r.ok, tostring(r.error))
		return r.lev
	end
	local function show(v: any)
		print(string.format("        LEVEL %d, %d of %d walls; into %s of %s", v.level, v.walls, v.of, tostring(v.into), tostring(v.need)))
		for _, x in v.tasks do
			print(string.format("        task: %s: %s  %d/%d%s%s  +%s XP", x.name, x.say, x.have, x.need, if x.done then " DONE" else "", if x.picked then " (chosen)" else "", tostring(x.xp or x.pay)))
		end
		if v.week then
			print(string.format("        week: %s: %s %d/%d", v.week.name, v.week.say, v.week.have, v.week.need))
		end
		if v.wall then
			print(string.format("        wall: %s at %d, here %s", v.wall.name, v.wall.at, tostring(v.wall.here)))
			for _, d in v.wall.deeds do
				print(string.format("          %s %d/%d", d.say, d.have, d.need))
			end
		end
	end
	print("they open their window")
	local v = window()
	show(v)
	check(v.level == e.level() and #v.tasks == 3, "the level is the true one, and three tasks", v.level)
	e.strip()
	local pick = v.tasks[1].id
	local r = e.call("hwLevelerPick", { id = pick })
	print("        | (answer) " .. tostring(r.toast or r.error))
	check(r.ok, "one is chosen", r.error)
	e.read()

	-- (three a Gate alone can do: what the class's own string, guard or stone counts is in leveler_path_check 3)
	e.data().hlProg.lev.tasks.list = { { id = "d_halls", need = 3, have = 0 }, { id = "d_elite", need = 3, have = 0 }, { id = "d_dry", need = 1, have = 0 } }
	e.call("hwLevelerPick", { id = "d_halls" })
	print("a few Gates, as the day's tasks ask")
	local wallAt, seenWall, broke = Lev.WALLS[1].at, false, false
	local lvl = e.level()
	local ups = 0
	for i = 1, 12 do
		local xp, was = e.data().hlProg.xp, e.level()
		-- (struck now and then and with a potion, until they stand at the wall; then one rank above)
		local atWall = e.Lv.of(e.who.session).walls == 0 and e.level() >= wallAt
		local inst = G.into({ rank = if atWall then 4 else 3 })
		G.play(inst, { secs = 200, hall = if atWall or broke then nil else function(_, n)
			if n == 2 then
				G.struck(1)
			end
		end, boss = if atWall or broke then nil else function()
			local hum = e.who.p.Character:FindFirstChildOfClass("Humanoid")
			hum.Health = hum.MaxHealth * 0.4
			e.D.potion(e.who.p)
		end })
		e.t.wait(2.5)
		print(string.format("    Gate %d, rank %d: +%d XP, level %d to %d, stands at the wall: %s, held %s", i, inst.rank, e.data().hlProg.xp - xp, was, e.level(), tostring(e.Lv.of(e.who.session).walls == 0 and e.level() >= wallAt), tostring(e.data().hlProg.lev.held)))
		e.read()
		e.strip()
		G.out()
		e.read()
		local lev = e.data().hlProg.lev
		if lev.walls == 0 and e.level() >= wallAt then
			if not seenWall then
				show(window())
			end
			seenWall = true
			check(e.level() == wallAt, "at the wall the level stands still", e.level())
		end
		if e.level() > was then
			ups += e.level() - was
		end
		if lev.walls == 1 and not broke then
			broke = true
			print("    the wall is down")
			show(window())
		end
		local all = true
		for _, x in lev.tasks.list do
			all = all and x.done == true
		end
		if broke and all then
			break
		end
	end
	check(seenWall or broke, "they reached the wall")
	check(broke, "and it came down")
	check(ups > 0 and e.level() > lvl, "levels came", ups)

	print("they leave, and come back")
	local lev = e.data().hlProg.lev
	local was = { level = e.level(), xp = e.data().hlProg.xp, walls = lev.walls, over = lev.over, tasks = {} }
	for i, x in lev.tasks.list do
		was.tasks[i] = x.id .. x.have .. tostring(x.done)
	end
	e.again()
	v = window()
	show(v)
	lev = e.data().hlProg.lev
	check(v.level == was.level and e.data().hlProg.xp == was.xp and lev.walls == was.walls and lev.over == was.over, "level, walls and what they overcame: as they left them", v.level)
	local same = true
	for i, x in lev.tasks.list do
		same = same and was.tasks[i] == x.id .. x.have .. tostring(x.done)
	end
	check(same, "and the same three tasks, as far along")
	e.read()
	e.strip()
end)

evening("heir", function(e)
	local check, Data, A, P = e.check, e.Data, e.A, e.P
	e.data().hlProg.xp = P.totalFor(140)
	local G = e.gates()
	local function window(): any
		local r = e.call("hwLeveler")
		assert(r.ok, tostring(r.error))
		return r.lev.heir, r.lev
	end
	local function show(v: any)
		print(string.format("        authority %d of 5, awake %s, back %s, pick %s, +%.0f%% blows", v.step, tostring(v.awake), tostring(v.back), tostring(v.pick), (v.own or 0) * 100))
		if v.trial then
			print(string.format("        next door: %s, level %d (they: %d)", v.trial.name, v.trial.level, v.level))
		end
		for i, a in v.abilities do
			if a.form > 0 then
				print(string.format("        %s form %d, used %d", Data.ABILITIES[i].name, a.form, a.use))
			end
		end
	end
	print("THE SYSTEM falls, and it is them")
	check(A.rollWith(e.who.p, e.who.session, 1), "chosen")
	e.t.wait(2.5)
	e.read()
	local v, lev = window()
	show(v)
	check(v.step == 0 and v.awake and lev.level == e.level(), "nothing yet but the first door, at their own level", lev.level)
	e.strip()

	print("the first door")
	local r = e.call("hwHeir", { op = "trial" })
	print("        | (answer) " .. tostring(r.toast or r.error))
	check(r.ok and e.life().pending == "bl_heir_1", "its card waits in their life", r.error)
	e.read()
	local inst = G.into({ card = "bl_heir_1" })
	e.t.wait(2)
	e.read()
	r = e.call("hwHeir", { op = "use", n = 1, aim = { 0, 0, 0 } })
	print(string.format("    the lent Reading: %s", if r.ok then "ok, wait " .. tostring(r.cool) else tostring(r.error)))
	G.play(inst)
	e.t.wait(2.5)
	e.read()
	check(inst.done and v.step == 0 and e.data().authority.step == 1, "won: the Reading is theirs", e.data().authority.step)
	G.out()
	e.read()
	v = window()
	show(v)
	check(v.step == 1 and v.trial.id == "heir_2" and v.pick == 1, "one of five, and the next door")

	print("it grows: ten bosses they read, and used often enough")
	local rec = e.data().authority
	rec.use.read, rec.done.read2 = 38, 8
	for i = 1, 3 do
		inst = G.into({ rank = 6 })
		G.play(inst, { boss = function(m)
			local p = m.model.PrimaryPart.Position
			e.who.p.Character:PivotTo(e.t.CFrame.new(p + e.t.Vector3.new(0, 0, 12)))
			local hum = e.who.p.Character:FindFirstChildOfClass("Humanoid")
			hum.MaxHealth, hum.Health = 1e9, 1e9 -- (a quarter of a minute beside an S-rank boss)
			e.t.wait(15)
			local a = e.call("hwHeir", { op = "use", n = 1, aim = { p.X, p.Y, p.Z } })
			if not a.ok then
				print("    the Reading: " .. tostring(a.error or a.left))
			end
			e.t.wait(0.3)
		end })
		e.t.wait(2.5)
		print(string.format("    Gate %d: used %d, %d bosses, form %d", i, rec.use.read, rec.done.read2 or 0, rec.form.read))
		e.read()
		G.out()
		e.read()
		if rec.form.read == 2 then
			break
		end
	end
	check(rec.form.read == 2 and rec.done.read2 == 10, "form II, and the mission is done", string.format("form %d, %s bosses, used %d", rec.form.read, tostring(rec.done.read2), rec.use.read))
	v = window()
	show(v)

	print("that life ends, and another one begins")
	e.call("hwWalk", { on = false })
	r = e.call("newLife", { confirm = true, difficulty = "normal" })
	check(r.ok, "a new life", r.error)
	local life = e.life()
	check(not life.flags.sys_heir and not life.flags.leveler and e.data().authority.step == 1, "an ordinary one, and the record is there")
	local low = e.call("hwLeveler")
	check(low.ok and low.lev.only == true, "their page is there, the one of an heir", low.error)
	r = e.call("hwHeir", { op = "wake" })
	print("        | (answer) " .. tostring(r.toast or r.error))
	check(not r.ok, "not before its license")
	life.age, life.year, life.form = 20, 8, "hunter_e"
	life.flags.awakened, life.flags.licensed, life.flags.class_ranger = true, true, true
	life.pending, life.queue, life.battle = nil, {}, nil
	e.t.wait(6)
	check(life.queue[1] == "bl_heir_again" or life.pending == "bl_heir_again", "after it a card comes up", life.pending or life.queue[1])
	life.pending, life.queue = "bl_heir_again", {}
	local view = e.t.sim:view(life).pending
	print("        card: " .. tostring(view and view.title))
	for _, c in (view and view.choices) or {} do
		print("          - " .. tostring(c.label) .. ": " .. tostring(c.hint))
	end
	r = e.call("choose", { index = 1 })
	e.t.wait(5)
	e.read()
	check(life.flags.sys_heir == true and life.flags.leveler == true and e.data().authority.lives == 2, "yes: their second life on the path", e.data().authority.lives)
	e.t.walk(e.who)
	e.t.wait(2)
	e.read()
	v, lev = window()
	show(v)
	check(v.back == 1 and v.abilities[1].form == 2 and lev.level == e.level(), "the Reading is back at once, as far as it was", v.back)
	e.strip()

	print("they leave, and come back")
	e.again()
	e.read()
	v = window()
	show(v)
	check(v.awake and v.step == 1 and v.abilities[1].form == 2 and v.lives == 2, "as they left it")
end)
