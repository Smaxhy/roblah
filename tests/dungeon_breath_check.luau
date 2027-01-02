--[[
	A GATE'S DUNGEON BUILT OVER MANY FRAMES (server/HunterLive/Breath, DungeonBuilder.build,
	Dungeon.enter). Built in one go it stopped the whole server each time anybody went into a Gate.
	  1. the builder by itself: no step longer than it may be (real time: printed), nothing of it in
	     the world before it is done, then hall by hall with the first one first; the same seed is the
	     same dungeon, part for part, as the one built in one go, also with two at once and a third
	     built straight in the middle of them; an error leaves nothing behind and the next one goes on;
	     a straight call is answered at once
	  2. the real server, every part of a build made to wait a frame: the Hunter stands still and safe
	     at the Gate, then is in it once; a second press is the same Gate; a friend who comes after
	     while it is built comes into it; two Hunters' Gates at once are two Gates; whoever leaves the
	     server, dies, or whose fight is gone meanwhile leaves no room behind; a build that breaks
	     still ends in a Gate, and nobody is left standing
		lune run tests/dungeon_breath_check
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Harness = require("./harness")
local realClock = os.clock

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end

local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 17, live = true })
local DB = h.require(h.serverRoot.HunterLive.DungeonBuilder)
local Breath = h.require(h.serverRoot.HunterLive.Breath)
local roblox = h.roblox
local Instance, Vector3 = roblox.Instance, roblox.Vector3
local wait = Harness.task.wait

-- everything about a dungeon that anybody could see or stand on
local function printOf(layout: any): string
	local out = {}
	for _, d in layout.model:GetDescendants() do
		if d:IsA("BasePart") then
			local p, s, c = d.CFrame.Position, d.Size, d.Color
			table.insert(out, string.format("%s %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %s", d.Name, p.X, p.Y, p.Z, s.X, s.Y, s.Z, c.R, c.G, c.B, tostring(d.Material)))
		end
	end
	for _, r in layout.rooms do
		table.insert(out, tostring(r.name) .. #r.spawns .. tostring(r.spawns[1]) .. #r.obstacles)
	end
	return table.concat(out, "\n")
end
local function specOf(seed: number, rank: number, theme: string, origin: Vector3, parent: any): any
	local stages = { { kind = "halls" }, { kind = "boss" } }
	local ok, planned = pcall(DB.plan, { rank = rank, kind = "raid", seed = seed, theme = theme, stages = stages })
	return { rank = rank, seed = seed, theme = theme, origin = origin, parent = parent, stages = if ok and type(planned) == "table" then planned else stages }
end

-- ── 1. the builder ──────────────────────────────────────────────────────────────
-- one build in a thread of its own, stepped by hand -> layout or nil, steps (s), error
local shared, slow, clockWas, waitWas = Breath.SHARE, Breath.SLOW, Breath.clock, Breath.wait
local function begin(spec: any): any
	local job = { steps = {}, done = false }
	job.co = coroutine.create(function()
		local ok, res = pcall(Breath.slowly, function()
			job.told = (job.told or 0) + 1
		end, DB.build, spec)
		job.done, job.ok, job.res = true, ok, res
	end)
	return job
end
local function go(job: any)
	local t = realClock()
	local ok, err = coroutine.resume(job.co)
	table.insert(job.steps, realClock() - t)
	if not ok then
		job.done, job.ok, job.res = true, false, err
	end
end

local function part1()
	print("1. the builder")
	Breath.wait = function()
		coroutine.yield()
	end
	local O, O2 = Vector3.new(0, 0, 0), Vector3.new(3000, 0, 0)
	for _, c in { { 41, 4, "cavern" }, { 77, 6, "throne" }, { 1203, 2, "fort" } } do
		local seed, rank, theme = c[1], c[2], c[3]
		-- (the same clock in every step: what a step costs is real)
		Breath.clock = realClock
		local world = Instance.new("Folder")
		local t = realClock()
		local straight = DB.build(specOf(seed, rank, theme, O, world))
		local whole = realClock() - t
		local plain = printOf(straight)
		local home = Instance.new("Folder")
		local job = begin(specOf(seed, rank, theme, O, home))
		local early, order, seen = false, {}, {}
		while not job.done do
			go(job)
			local m = home:GetChildren()[1]
			if m and not job.done then
				for _, r in m:GetChildren() do
					if not seen[r] then
						seen[r] = true
						table.insert(order, r.Name)
						early = early or #r:GetDescendants() == 0
					end
				end
			end
		end
		table.sort(job.steps, function(a, b)
			return a > b
		end)
		print(string.format("        %s, rank %d: in one go %.0f ms; now %d steps, the longest %.1f ms, then %.1f and %.1f", theme, rank, whole * 1000, #job.steps, job.steps[1] * 1000, (job.steps[2] or 0) * 1000, (job.steps[3] or 0) * 1000))
		check(job.ok and job.told == 1, theme .. ": built over many frames, and its Hunter told once", job.res)
		if job.ok then
			check(printOf(job.res) == plain, theme .. ": the same seed is the same dungeon, part for part")
			check(#order >= 2 and order[1] == "Room1" and not early, theme .. ": it comes into the world hall by hall, whole, the first one first", table.concat(order, " "))
			check(job.steps[1] < whole / 6, theme .. ": no step of it is near the whole", job.steps[1])
		end
	end
	-- (every part waits: as many seams as there can be)
	Breath.SHARE = 0
	local world = Instance.new("Folder")
	local a0, b0 = printOf(DB.build(specOf(5, 3, "ice", O, world))), printOf(DB.build(specOf(9, 5, "crypt", O2, world)))
	world:ClearAllChildren()
	local a, b = begin(specOf(5, 3, "ice", O, world)), begin(specOf(9, 5, "crypt", O2, world))
	local n, mid, mixed = 0, nil, false
	while not (a.done and b.done) do
		n += 1
		if not a.done then
			go(a)
		end
		if not b.done then
			go(b)
		end
		if n == 900 then
			mid = printOf(DB.build(specOf(5, 3, "ice", O, nil)))
			mixed = a.done or b.done
		end
	end
	check(a.ok and b.ok and printOf(a.res) == a0 and printOf(b.res) == b0, "two at once are each what they are alone", tostring(a.ok and b.ok) .. " " .. tostring(if a.ok then "" else a.res))
	check(mid == a0 and not mixed, "a straight call in the middle of them is answered at once, and right")
	check(#world:GetChildren() == 2, "and the two are all there is")
	-- (one breaks)
	world:ClearAllChildren()
	local bad = specOf(5, 3, "ice", O, world)
	local c1, c2 = begin(bad), begin(specOf(9, 5, "crypt", O2, world))
	local stageAt = setmetatable({}, { __index = function()
		error("broken on purpose")
	end })
	bad.stages[#bad.stages] = stageAt
	while not c1.done do
		go(c1)
		if not c2.done then
			go(c2)
		end
	end
	while not c2.done do
		go(c2)
	end
	check(not c1.ok and string.find(tostring(c1.res), "broken on purpose", 1, true), "an error in it comes out as it is", c1.res)
	check(c2.ok and printOf(c2.res) == b0 and #world:GetChildren() == 1, "nothing of it is left, and the next in line is built")
	Breath.SHARE, Breath.clock, Breath.wait, Breath.SLOW = shared, clockWas, waitWas, slow
end
part1()

-- ── 2. the real server ──────────────────────────────────────────────────────────
local hl = h.Config.hunterLive
hl.civilians = 0
hl.traffic = false
hl.cityLife = false
hl.opening = false
hl.firstDelay = 1e9
hl.events = { enabled = false }
local Live = h.require(h.serverRoot.HunterLive)
local S: any = nil
do
	local install = Live.install
	Live.install = function(s, ...)
		S = s
		return install(s, ...)
	end
end

local function driver()
	print("2. the real server")
	h.require(h.serverRoot).start()
	local D = S.HunterLive.dungeons
	local sim, HW = S.sim, S.Engine.HunterWorld
	local folder: any = nil
	-- (a clock that runs with the work: a build takes some dozens of frames, as it does in the game)
	local spent = 0
	Breath.clock = function()
		spent += Breath.SHARE / 60
		return os.clock() + spent
	end
	local waits = 0
	local sleep = Breath.wait
	Breath.wait = function()
		waits += 1
		sleep()
	end

	local RANKS = { "e", "d", "c", "b", "a", "s" }
	local number = 0
	local function hunter(name: string): any
		number += 1
		local call, p = h.addPlayer(name, 700 + number)
		wait(0.2)
		call("hello", { openingFinished = true })
		local life = sim:newLife({ seed = 5200 + number, difficulty = "normal" })
		life.first = name
		life.age, life.year, life.form = 26, 8, "hunter_" .. RANKS[4]
		life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		life.stats.vitality = sim:maxHealthOf(life)
		HW.state(life).mode = "normal"
		S.sessions[p].profile.Data.life = life
		local w = { name = name, call = call, p = p, session = S.sessions[p], life = life }
		call("hwWalk", { on = true })
		wait(0.5)
		return w
	end
	local function card(w: any): number
		local life = w.life
		local _, mode = HW.modeOf(sim, life)
		local inc = HW.spawn(life, { cfg = HW.config(S.Content), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 4 })
		inc.n = (HW.state(life).serial or 0) + 1
		inc.rank, inc.readRank = 4, 4
		HW.queueCard(sim, life, "hw_raid_B", inc, "raider")
		sim:advance(life, sim.newReport(), true)
		for i, c in sim.eventsById.hw_raid_B.choices do
			if c.go then
				return i
			end
		end
		return 1
	end
	local function goIn(w: any): any
		local job = { done = false }
		local index = card(w)
		Harness.task.spawn(function()
			job.res = w.call("choose", { index = index })
			job.done = true
		end)
		return job
	end
	local function ends(...: any)
		for _ = 1, 3000 do
			local all = true
			for _, job in { ... } do
				all = all and job.done
			end
			if all then
				break
			end
			wait()
		end
		wait(0.3)
	end
	local function halls(): number
		local n = 0
		for _, c in folder:GetChildren() do
			if string.sub(c.Name, 1, 8) == "Dungeon_" then
				n += 1
			end
		end
		return n
	end
	local function said(w: any, want: boolean): number
		local n = 0
		for _, e in h.pushes do
			if e.player == w.p and type(e.payload) == "table" and e.payload.gateWait == want then
				n += 1
			end
		end
		return n
	end
	local function rootOf(w: any): any
		return w.p.Character and w.p.Character:FindFirstChild("HumanoidRootPart")
	end

	-- one Hunter, and a second press
	local hana = hunter("Hana")
	local first = goIn(hana)
	wait(0.25)
	check(not first.done and waits > 3 and D.of(hana.p) == nil and hana.life.battle ~= nil, "while it is built the server goes on, and she is at the Gate")
	local walk = S.HunterLive.combatOf ~= nil and rootOf(hana)
	check(walk and walk.Anchored and said(hana, true) == 1, "she stands still, and is told once that it is opening")
	check(hana.life.battle.physical == true, "it is a walked one from the start (no card fight meanwhile)")
	local again = { done = false }
	Harness.task.spawn(function()
		-- (past the one-at-a-time of her requests: as the city's own way in does)
		again.res = S.HunterLive.enterDungeon(hana.p, hana.session)
		again.done = true
	end)
	ends(first, again)
	local inst = D.of(hana.p)
	check(first.res and first.res.dungeon and again.res == true and inst ~= nil, "then she is in it; the second press is the same Gate", tostring(again.res))
	if not inst then
		return
	end
	folder = inst.layout.model.Parent
	check(halls() == 1, "and only one was built", halls())
	check(said(hana, false) == 1 and hana.p.Character:GetAttribute("Dungeon") == inst.id, "her screen is let go, her body is in there")
	wait(4)
	check(not rootOf(hana).Anchored, "and she can move")
	check(inst.state == "enter" or inst.rooms[1].state ~= "wait", "the Gate goes on as ever", inst.state)

	-- two at once, and a friend who comes after one of them
	local jun, ari, mina = hunter("Jun"), hunter("Ari"), hunter("Mina")
	jun.call("crewInvite", { userId = mina.p.UserId })
	mina.call("crewRespond", { userId = jun.p.UserId, accept = true })
	local a, b = goIn(jun), goIn(ari)
	wait(0.2)
	local c = { done = false }
	Harness.task.spawn(function()
		c.res = mina.call("battleJoin", { host = jun.p.UserId, carried = true })
		c.done = true
	end)
	wait(0.1)
	check(not a.done and not b.done, "two Hunters' Gates are built at once")
	ends(a, b, c)
	local ij, ia = D.of(jun.p), D.of(ari.p)
	check(ij and ia and ij ~= ia and ij.layout.model ~= ia.layout.model and halls() == 3, "two Gates, each their own", halls())
	check(c.res and c.res.ok and D.of(mina.p) == ij, "the friend who came after while it was built is in the one she came for", c.res and c.res.error)

	-- whose fight is gone meanwhile (the Gate closed, the mod menu)
	local tae = hunter("Tae")
	local n0 = halls()
	local job = goIn(tae)
	wait(0.25)
	tae.life.battle = nil
	ends(job)
	check(job.done and D.of(tae.p) == nil and halls() == n0, "the fight is gone meanwhile: no Gate, no rooms left", halls())
	check(rootOf(tae) and not rootOf(tae).Anchored and said(tae, false) == 1, "he is let go where he stood")
	check(not next(D.slow.building) and not next(D.slow.held), "and nothing waits on him")
	job = goIn(tae)
	ends(job)
	check(D.of(tae.p) ~= nil and halls() == n0 + 1, "the next one opens for him as ever", job.res and job.res.error)

	-- a life that ends, and a connection that goes
	local sora = hunter("Sora")
	n0 = halls()
	job = goIn(sora)
	wait(0.25)
	sora.life.alive = false
	ends(job)
	check(job.done and D.of(sora.p) == nil and halls() == n0, "a life that ends meanwhile: no Gate, no rooms left", halls())
	local yuna = hunter("Yuna")
	job = goIn(yuna)
	wait(0.25)
	local had = yuna.life.battle
	h.removePlayer(yuna.p)
	ends(job)
	check(halls() == n0 and D.of(yuna.p) == nil and not next(D.slow.building), "a connection that goes meanwhile: no rooms left", halls())
	check(had and had.physical == true, "and they are put back in when they return")

	-- a build that breaks
	local build = DB.build
	local kai = hunter("Kai")
	n0 = halls()
	DB.build = function(spec: any): any
		spec = table.clone(spec)
		spec.stages = table.clone(spec.stages)
		spec.stages[#spec.stages] = setmetatable({}, { __index = function()
			error("broken on purpose")
		end })
		return build(spec)
	end
	job = goIn(kai)
	ends(job)
	DB.build = build
	local ik = D.of(kai.p)
	check(ik ~= nil and not next(D.slow.building) and not next(D.slow.held), "a build that breaks still ends in a Gate (the plain rooms), nobody stuck", job.res and job.res.error)
	wait(4)
	check(rootOf(kai) and not rootOf(kai).Anchored, "and he can move")

	-- on to the next one, out of one that is over
	local old = D.of(tae.p)
	old.done, old.state = true, "done"
	old.closeAt = os.clock() + 600
	tae.life.battle = nil
	n0 = halls()
	job = goIn(tae)
	wait(0.25)
	check(D.of(tae.p) == old and old.layout.model.Parent ~= nil, "straight on to the next Gate: the old floor is under him while it is built")
	ends(job)
	check(D.of(tae.p) ~= nil and D.of(tae.p) ~= old and old.layout.model.Parent == nil and halls() == n0, "then he is in the new one, and the old one is gone", halls())
end

Harness.run(driver, h, nil, 900)
for _, e in h.errors do
	-- (the one that was broken on purpose is said, as it should be)
	if not string.find(tostring(e), "using the plain rooms", 1, true) then
		check(false, "nothing broke", e)
	end
end

print(if failures == 0 then "all good" else failures .. " failed")
process.exit(if failures == 0 then 0 else 1)
