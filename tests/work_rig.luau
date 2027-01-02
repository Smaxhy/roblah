--[[
	A RIG for the Hunter-work checks (red_gate_check, big_hunt_check, travel_live_check,
	missions_check, arcs_live_check): the whole server on tests/harness with the live city up
	(opts.live), a few licensed Hunters walking it, and the helpers those checks share.

		local Rig = require("./work_rig")
		Rig.run("red_gate_check", { hunters = { { "Hana", 501, 4, "fighter" } }, cfg = function(hl, Config, h) end }, function(t)
			t.check(ok, msg, detail)
			t.S, t.sim, t.HW, t.W (HunterWork), t.who[i] = { name, call, p, session, life, rank }
			t.wait(seconds), t.put(p, pos), t.walk(w), t.outside(w), t.pushesTo(p, since), t.said(p, since, needle)
			t.fxTo(p, key, since)   -- pushes with payload[key] ~= nil
			t.grown(who, seed, age) -- a life of their own lived to that age, with people in it; t.answer(life) its cards
		end)
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Harness = require("./harness")
local Loader = require("./loader")

local Rig = {}

function Rig.run(name: string, opts: any, body: (any) -> ())
	local failures = 0
	local t: any = {}
	function t.check(ok: any, msg: string, detail: any?)
		print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
		if not ok then
			failures += 1
		end
	end
	local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = opts.seed or 23, live = true })
	t.h = h
	local hl = h.Config.hunterLive
	hl.civilians = opts.civilians or 0
	if not opts.traffic then hl.traffic = false end
	hl.opening = false
	-- (natural: the city keeps its own timetable: tests/city_pace_check)
	if not opts.natural then
		hl.cityLife = false
		hl.firstDelay = 1e9
		hl.events = { enabled = true, auto = false, first = 1e9 }
		hl.hunts = { auto = false }
		hl.arcs = { auto = false }
		hl.rare = false -- (a check turns the rare Gates on when it's what it checks)
	end
	if opts.cfg then
		opts.cfg(hl, h.Config, h)
	end
	local Live = h.require(h.serverRoot.HunterLive)
	local S: any = nil
	do
		local install = Live.install
		Live.install = function(s, ...)
			S = s
			return install(s, ...)
		end
	end
	do
		local Dungeon = h.require(h.serverRoot.HunterLive.Dungeon)
		Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
		t.Dungeon = Dungeon
	end
	t.W = h.require(h.sharedRoot.Games.BitLeveling.HunterWork)
	t.Scaling = h.require(h.sharedRoot.Hunter.Scaling)
	local roblox = h.roblox
	local Vector3, CFrame = roblox.Vector3, roblox.CFrame
	t.Vector3, t.CFrame, t.roblox = Vector3, CFrame, roblox
	t.wait = Harness.task.wait
	-- every instance of a name in the world
	function t.named(name: string): { any }
		local out = {}
		for _, d in h.dm:GetService("Workspace"):GetDescendants() do
			if d.Name == name then
				table.insert(out, d)
			end
		end
		return out
	end

	function t.pushesTo(player: any, since: number?): { any }
		local out = {}
		for i = (since or 0) + 1, #h.pushes do
			local e = h.pushes[i]
			if e.player == player then
				table.insert(out, e.payload)
			end
		end
		return out
	end
	function t.mark(): number
		return #h.pushes
	end
	function t.fxTo(player: any, key: string, since: number?): { any }
		local out = {}
		for _, d in t.pushesTo(player, since) do
			if type(d) == "table" and d[key] ~= nil then
				table.insert(out, d)
			end
		end
		return out
	end
	local function findText(v: any, needle: string, depth: number?): boolean
		if type(v) == "string" then
			return string.find(v, needle, 1, true) ~= nil
		end
		if type(v) ~= "table" or (depth or 0) > 8 then
			return false
		end
		for _, x in v do
			if findText(x, needle, (depth or 0) + 1) then
				return true
			end
		end
		return false
	end
	t.findText = findText
	function t.said(player: any, since: number?, needle: string): boolean
		return findText(t.pushesTo(player, since), needle)
	end
	function t.put(p: any, at: any)
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = CFrame.new(at)
		end
	end
	function t.rootPos(p: any): any
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		return root and root.CFrame.Position
	end

	-- a life lived card by card to an age, by the first answer to everything, with the people it met on the way:
	-- what sim:newLife gives has nobody in it. met(id, title) hears of every card
	function t.answer(life: any, met: ((string, string) -> ())?)
		local sim = t.sim
		for _ = 1, 40 do
			if life.battle then
				life.stats.vitality = sim:maxHealthOf(life)
				Loader.finishBattle(sim, life)
			end
			if life.run then
				Loader.finishRun(sim, life)
			end
			life.duel = nil
			if not life.pending then
				break
			end
			local id = life.pending
			local pend = sim:view(life).pending
			local n = nil
			for _, c in (pend and pend.choices) or {} do
				if c.enabled then
					n = n or c.index
				end
			end
			if met then
				met(id, tostring(pend and pend.title or id))
			end
			if not n or not sim:choose(life, n) then
				life.pending = nil
			end
		end
	end
	function t.grown(w: any, seed: number, age: number, opts: any?, met: any?): any
		local sim = t.sim
		local o = table.clone(opts or {})
		o.seed, o.difficulty = seed, o.difficulty or "normal"
		local life = sim:newLife(o)
		life.first = w.name
		w.session.profile.Data.life, w.life = life, life
		t.answer(life, met)
		for _ = 1, 60 do
			if life.age >= age or not life.alive then
				break
			end
			life.stats.vitality = sim:maxHealthOf(life)
			Loader.ageUp(sim, life)
			t.answer(life, met)
		end
		return life
	end

	local ended = false
	local function driver()
		h.require(h.serverRoot).start()
		t.check(S ~= nil and S.HunterLive ~= nil and S.HunterLive.dungeons ~= nil, "the live city stands up, with its Gates")
		if not (S and S.HunterLive) then
			ended = true
			return
		end
		t.S, t.sim, t.HW = S, S.sim, S.Engine.HunterWorld
		local sim, HW = t.sim, t.HW
		local RANKS = { "e", "d", "c", "b", "a", "s" }
		t.who = {}
		for i, spec in opts.hunters or { { "Hana", 501, 4, "fighter" } } do
			local call, p = h.addPlayer(spec[1], spec[2])
			t.wait(0.2)
			call("hello", { openingFinished = true })
			for _ = 1, 300 do -- (a full server lets them in one after the other)
				if S.sessions[p] then
					break
				end
				t.wait(0.2)
			end
			local session = S.sessions[p]
			assert(session, spec[1] .. " (" .. i .. ") was not let in")
			local life = sim:newLife({ seed = 5100 + i, difficulty = "normal" })
			life.first = spec[1]
			life.age, life.year = 26, 8
			if spec[3] > 0 then
				life.form = "hunter_" .. RANKS[spec[3]]
				life.flags.awakened, life.flags.licensed = true, true
				life.flags["class_" .. (spec[4] or "fighter")] = true
			end
			life.pending, life.queue, life.scheduled = nil, {}, {}
			for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
				life.stats[key] = math.floor(sim:statCap(life, key) * 0.5)
			end
			life.stats.vitality = sim:maxHealthOf(life)
			life.money = 5000
			HW.state(life).mode = "normal"
			session.profile.Data.life = life
			session.openingFinished = true
			t.who[i] = { name = spec[1], call = call, p = p, session = session, life = life, rank = spec[3], class = spec[4] }
		end
		function t.walk(w: any): any
			w.life.pending, w.life.battle, w.life.run = nil, nil, nil
			local r = w.call("hwWalk", { on = true })
			t.wait(0.3)
			return r
		end
		-- out by their own front door, when that's where they stand (ENTER CITY starts whoever has a home in it)
		function t.outside(w: any): boolean
			local ch = w.p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if not root or not ch:GetAttribute("AtHome") then
				return root ~= nil
			end
			local homes = t.S.HunterLive.homes
			local have = homes and homes.inside[w.p]
			for _, pp in if have then have.room.model:GetDescendants() else {} do
				if pp.Name == "LeavePrompt" and pp:IsA("ProximityPrompt") then
					pp.Triggered:Fire(w.p)
					t.wait(0.5)
					break
				end
			end
			return not ch:GetAttribute("AtHome")
		end
		local ok, err = pcall(body, t)
		if not ok then
			t.check(false, "the check ran to its end", err)
		end
		ended = true
	end
	Harness.run(driver, h, nil, opts.maxSeconds or 4000)
	-- (one that hangs is stopped by the clock: it used to say "all ok" about whatever it hadn't come to)
	if not ended and failures == 0 then
		t.check(false, "the check ran to its end", "it hung after its last line above")
	end
	for _, e in h.errors do
		print("  (harness) " .. tostring(e))
	end
	print(if failures == 0 then name .. ": all ok" else string.format("%s: %d FAILED", name, failures))
	if failures > 0 then
		process.exit(1)
	end
end

return Rig
