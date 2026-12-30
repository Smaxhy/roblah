--[[
	WHAT A GATE ASKS OF YOU (server/HunterLive/DungeonGoals), played on the real server:
	  1. the rules: every rank has goals enough that none comes back within five Gates, each goal is
	     said in a line, and one Hunter's last goals are never chosen again
	  2. every goal, done right: walked from its first hall to its last by one Hunter; each hall says
	     what it wants, opens when it has it, and the last one pays; nothing it built is solid
	  3. the ones with a clock (or a fight behind them), done wrong: they cost their reward and never
	     hold the way shut
	  4. what it took off the boss is gone when the boss is met ("stalker")
		lune run tests/gate_goals_check [goal]
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Harness = require("./harness")
local only = process.args[1]

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end

local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 23, live = true })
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
local Goals = h.require(h.serverRoot.HunterLive.DungeonGoals)
local Dungeon = h.require(h.serverRoot.HunterLive.Dungeon)
Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
local roblox = h.roblox
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local wait = Harness.task.wait
local function clock(): number -- (the game's own: virtual)
	return h.now()
end
local LETTER = { "E", "D", "C", "B", "A", "S" }

print("1. the rules")
do
	local short, words = nil, true
	for rank = 1, 6 do
		for _, lay in { "linear", "branch", "descent", "climb", "arena", "maze", "gauntlet", "islands", "rush", "hub", "loop", "field", "shaft" } do
			local n = #Goals.fits({ rank = rank, layout = lay })
			-- (an arena or a maze suits fewer; the memory is four long)
			if n < 5 then
				short = (short or "") .. string.format(" %s %s %d", LETTER[rank], lay, n)
			end
		end
	end
	check(short == nil, "at least five goals to choose from at every rank, in every layout", short)
	local counts = {}
	for rank = 1, 6 do
		counts[rank] = LETTER[rank] .. " " .. #Goals.fits({ rank = rank, layout = "linear" })
	end
	print("        goals a chain of halls can have: " .. table.concat(counts, ", "))
	for _, id in Goals.order do
		local d = Goals.DEFS[id]
		words = words and #d.card <= 72 and #d.name <= 22
	end
	check(words and #Goals.order >= 13, string.format("%d goals, each said in one short line", #Goals.order))
	local again = 0
	for rank = 1, 6 do
		local recent, seen = {}, {}
		for g = 1, 240 do
			local id = Goals.choose({ rank = rank, layout = "linear", seed = g * 77 + rank, recent = recent })
			if table.find(recent, id) then
				again += 1
			end
			seen[id] = true
			table.insert(recent, id)
			if #recent > 4 then
				table.remove(recent, 1)
			end
		end
		local n = 0
		for _ in seen do
			n += 1
		end
		if n < #Goals.fits({ rank = rank, layout = "linear" }) then
			again += 100
			for _, id in Goals.fits({ rank = rank, layout = "linear" }) do
				if not seen[id] then
					print("        never at " .. LETTER[rank] .. ": " .. id)
				end
			end
		end
	end
	check(again == 0, "240 Gates at each rank: no goal twice within five, and every one of them comes up", again)
end

local function driver()
	h.require(h.serverRoot).start()
	if not (S and S.HunterLive and S.HunterLive.dungeons) then
		check(false, "the live city stands up")
		return
	end
	local D = S.HunterLive.dungeons
	D.SOLO_PARTNER = false
	local sim, HW = S.sim, S.Engine.HunterWorld
	local call, p = h.addPlayer("Hana", 501)
	wait(0.2)
	call("hello", { openingFinished = true })
	local session = S.sessions[p]

	local function put(at: any)
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = CFrame.new(at)
		end
	end
	local function heal()
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = hum.MaxHealth
		end
	end
	local serial = 0
	local function open(rank: number, goal: string?, child: boolean?): any?
		serial += 1
		local letter = LETTER[rank]
		local life = sim:newLife({ seed = 4100 + serial, difficulty = "normal" })
		life.first, life.age, life.year, life.form = "Hana", 26, 8, "hunter_" .. string.lower(letter)
		life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			life.stats[key] = math.floor(sim:statCap(life, key) * 0.7)
		end
		if child then -- (a Hunter of twelve, the day they get their licence)
			life.age, life.year = 12, 12
			for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
				life.stats[key] = math.floor(sim:statCap(life, key) * 0.35)
			end
		end
		life.stats.vitality = sim:maxHealthOf(life)
		HW.state(life).mode = "normal"
		HW.state(life).counts.raids = if child then 0 else 3
		session.profile.Data.life = life
		local _, mode = HW.modeOf(sim, life)
		local inc = HW.spawn(life, { cfg = HW.config(S.Content), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
		inc.n = (HW.state(life).serial or 0) + 1
		inc.rank, inc.readRank, inc.kind = rank, rank, "gate"
		inc.dungeon = ({ "cavern", "mine", "crypt", "forge", "hive", "cathedral" })[rank]
		local card = "hw_raid_" .. letter
		HW.queueCard(sim, life, card, inc, "raider")
		sim:advance(life, sim.newReport())
		local go = nil
		for i, c in sim.eventsById[card].choices do
			if c.go then
				go = i
			end
		end
		D.forceGoal = goal
		local DB = Dungeon.Builder or h.require(h.serverRoot.HunterLive.DungeonBuilder)
		local was = DB.layoutFor
		DB.layoutFor = function()
			return "linear"
		end
		local r = call("choose", { index = go })
		DB.layoutFor = was
		wait(0.3)
		local inst = D.of(p)
		if not inst then
			check(false, goal .. ": the Gate opens", r and r.error)
		end
		return inst
	end
	local function kill(list: any, but: any?)
		for _, m in list or {} do
			if m ~= but and D.hpOf(m) > 0 and (m.inertUntil or 0) < 1e8 then
				m.hum.Health = 0
			end
		end
	end
	local function open2(layout: any): any
		return Vector3.new(layout.center.X, layout.floorY + 3, layout.center.Z)
	end
	local function past(layout: any): any
		local e = layout.exitCF
		return if e then Vector3.new(e.Position.X, layout.floorY + 3, e.Position.Z) + e.LookVector * 5 else open2(layout)
	end

	-- one step of doing it RIGHT; and of doing it WRONG (or not at all)
	local RIGHT: any = {
		lamps = function(room, t)
			for _, l in t.lamps do
				if not l.lit then
					put(l.at + Vector3.new(2, 3, 0))
					break
				end
			end
			kill(room.monsters)
		end,
		thief = function(room, t)
			if t.m and D.hpOf(t.m) > 0 then
				t.m.hum.Health -= t.m.hum.MaxHealth * 0.2
			end
			kill(room.monsters, t.m)
		end,
		pup = function(room, t)
			local to = t.digs[t.dug + 1]
			if to then
				put(to + Vector3.new(0, 3, 0))
			end
			kill(room.monsters)
		end,
		stones = function(_room, t)
			local k = t.order[t.at + 1]
			if k then
				put(t.stones[k].at + Vector3.new(0, 3, 0))
			end
		end,
		captives = function(room, t)
			for _, c in t.cages do
				if not c.done then
					put(c.at + Vector3.new(5, 3, 0))
					break
				end
			end
			if t.over then
				kill(room.monsters)
			end
		end,
		hoard = function(_room, t)
			for _, l in t.piles do
				if not l.taken then
					put(l.at + Vector3.new(0, 3, 0))
					return
				end
			end
			put(t.to + Vector3.new(0, 3, 0))
		end,
		source = function(_room, t)
			if t.m and D.hpOf(t.m) > 0 then
				t.m.hum.Health -= t.m.hum.MaxHealth * 0.1
			end
		end,
		carry = function(_room, t)
			put((if t.by then t.to else t.at) + Vector3.new(0, 3, 0))
		end,
		sleepers = function(room)
			put(past(room.layout))
		end,
		seal = function(room, t)
			put(t.at + Vector3.new(0, 3, 0))
			kill(room.monsters)
		end,
		hunt = function(room, t)
			if t.m and not t.ran and D.hpOf(t.m) > 0 then
				t.m.hum.Health -= t.m.hum.MaxHealth * 0.1
			end
			kill(room.monsters, t.m)
		end,
		feud = function(_room, t)
			for _, m in t.sides[1] do
				if D.hpOf(m) > 0 then
					m.hum.Health = 0
				end
			end
			if t.turned then
				kill(t.sides[2])
			end
		end,
		escort = function(room)
			kill(room.monsters)
		end,
		fall = function(room)
			put(past(room.layout))
		end,
		follower = function(room, t, k)
			if t.m or k > 160 then
				kill(room.monsters)
			end
		end,
		siege = function(room)
			kill(room.monsters)
		end,
		stalker = function(room, t)
			if t.m and D.hpOf(t.m) > 0 then
				t.m.hum.Health = t.m.hum.MaxHealth * 0.45
			end
			kill(room.monsters, t.m)
		end,
	}
	local WRONG: any = {
		thief = function(room, t)
			kill(room.monsters, t.m)
		end,
		stones = function(room, t)
			local k = t.order[t.at + 1] or 1
			local bad = k % #t.stones + 1
			put((if t.flip then room.layout.near else t.stones[bad].at) + Vector3.new(0, 3, 0))
			t.flip = not t.flip
			kill(room.monsters)
		end,
		captives = function(room)
			kill(room.monsters)
		end,
		sleepers = function(room, t, k)
			if t.awake and k > 8 then
				kill(room.monsters)
			elseif not t.awake then
				for _, m in room.monsters do
					if m.nap then
						put(m.model.PrimaryPart.Position + Vector3.new(3, 0, 0))
						break
					end
				end
			end
		end,
		feud = function(room, t)
			if t.foe then
				kill(room.monsters)
			end
		end,
		escort = function(room, _t, _k, inst)
			local s = inst.goal.scout
			if s and not s.r.knocked then
				s.r.knocked = clock()
			end
			put(room.layout.near + Vector3.new(0, 3, 0))
			kill(room.monsters)
		end,
		fall = function(room)
			put(room.layout.near + Vector3.new(0, 3, -6))
		end,
		siege = function(room, t)
			if t.over then
				kill(room.monsters)
			else
				t.hp = math.max(0, t.hp - 4)
			end
		end,
		stalker = function(room, t)
			kill(room.monsters, t.m)
		end,
	}

	local function walk(id: string, rank: number, how: any, right: boolean)
		local inst = open(rank, id)
		if not inst then
			return
		end
		local g = inst.goal
		local tag = string.format("%s (%s, %s)", id, LETTER[rank], if right then "done right" else "done wrong")
		if not (g and g.id == id and g.of >= 1) then
			check(false, tag .. ": the Gate has it", g and g.id)
			D.abandon(inst)
			session.profile.Data.life.battle = nil
			return
		end
		local mute, solid, worst, stuck, chests = nil, nil, 0, nil, 0
		local last = 0
		for i, room in inst.rooms do
			if room.task then
				last = i
			end
		end
		local seconds = {}
		for i = 1, last do
			local room = inst.rooms[i]
			local t0 = clock()
			local k = 0
			while room.state ~= "cleared" and not inst.done and clock() - t0 < 210 do
				k += 1
				heal()
				if room.state == "wait" then
					put(open2(room.layout))
				elseif room.task then
					if D.goals.line(inst, room, clock()) == nil then
						mute = "room " .. i .. (if room.task.broken then " BROKE" else "")
					end
					for _, part in room.task.things or {} do
						if part.CanCollide then
							solid = part.Name
						end
					end
					how(room, room.task, k, inst)
				else
					put(open2(room.layout))
					kill(room.monsters)
				end
				wait(0.25)
			end
			if room.state ~= "cleared" then
				stuck = string.format("hall %d (%s)", i, tostring(D.goals.line(inst, room, clock())))
				break
			end
			if room.task then
				table.insert(seconds, math.floor(clock() - t0))
				worst = math.max(worst, clock() - t0)
			end
			heal()
		end
		chests = #(inst.chests or {})
		check(stuck == nil and not inst.done, string.format("%s: %d of %d halls, %s seconds each", tag, g.of, #inst.rooms - 1, table.concat(seconds, "/")), stuck or inst.state)
		check(mute == nil and solid == nil, "  ...it says what it wants, and nothing of it is solid", tostring(mute) .. " " .. tostring(solid))
		if right then
			check(g.won == true and g.lost == 0 and chests >= 1, "  ...and it pays", string.format("won %s, lost %d, chests %d", tostring(g.won), g.lost, chests))
		elseif g.of > 0 then
			check(g.lost > 0 or g.scoutLost or id == "feud", "  ...and it costs only its own reward", string.format("lost %d", g.lost))
		end
		-- 4. the boss, hurt already
		if id == "stalker" and right then
			for i = last + 1, #inst.rooms do
				local room = inst.rooms[i]
				local t0 = clock()
				while room.state ~= "cleared" and not inst.boss and clock() - t0 < 60 do
					heal()
					put(open2(room.layout))
					if room.kind ~= "boss" then
						kill(room.monsters)
					end
					wait(0.25)
				end
				if inst.boss and not inst.boss.mid then
					break
				elseif inst.boss then
					while room.state ~= "cleared" and clock() - t0 < 60 do
						kill(room.monsters)
						wait(0.25)
					end
				end
			end
			local b = inst.boss
			local share = b and b.m.hum.Health / b.m.hum.MaxHealth or 1
			check(b and not b.mid and share < 0.95 and share > 0.75, string.format("  ...the boss comes to the end with %d%% of its Health", share * 100))
		end
		D.abandon(inst)
		session.profile.Data.life.battle = nil
		wait(0.5)
	end

	print("2. each goal, done right")
	for _, id in Goals.order do
		if id ~= "clear" and (only == nil or only == id) then
			local d = Goals.DEFS[id]
			walk(id, math.min(6, d.ranks[1] + (if d.ranks[1] < d.ranks[2] then 1 else 0)), RIGHT[id], true)
		end
	end
	-- 4. (before the wrong ones: they take longest)
	if only == nil or only == "party" then
		print("4. two Hunters")
		local call2, p2 = h.addPlayer("Jun", 502)
		wait(0.2)
		call2("hello", { openingFinished = true })
		local s2 = S.sessions[p2]
		local crewed = false
		local function put2(at: any)
			local root = p2.Character and p2.Character:FindFirstChild("HumanoidRootPart")
			if root then
				root.CFrame = CFrame.new(at)
			end
			local hum = p2.Character and p2.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				hum.Health = hum.MaxHealth
			end
		end
		local function both(goal: string): (any, any)
			local inst = open(4, goal)
			local l2 = sim:newLife({ seed = 5100 + serial, difficulty = "normal" })
			l2.first, l2.age, l2.year, l2.form = "Jun", 26, 8, "hunter_b"
			l2.flags.awakened, l2.flags.licensed, l2.flags.class_healer = true, true, true
			l2.pending, l2.queue, l2.scheduled = nil, {}, {}
			l2.stats.vitality = sim:maxHealthOf(l2)
			HW.state(l2).mode = "normal"
			s2.profile.Data.life = l2
			if not crewed then
				crewed = true
				call("crewInvite", { userId = p2.UserId })
				call2("crewRespond", { userId = p.UserId, accept = true })
			end
			local r = call2("battleJoin", { host = p.UserId })
			wait(0.3)
			if not (r and r.ok and D.of(p2) == inst) then
				check(false, goal .. ": Jun goes in too", r and r.error)
				return nil, nil
			end
			-- to the first hall that asks for it
			for _, room in inst.rooms do
				if room.task then
					return inst, room
				end
				for _ = 1, 200 do
					if room.state == "cleared" then
						break
					end
					heal()
					put(open2(room.layout))
					put2(open2(room.layout) + Vector3.new(4, 0, 0))
					kill(room.monsters)
					wait(0.25)
				end
			end
			return nil, nil
		end
		local function wake(room: any)
			for _ = 1, 40 do
				if room.state ~= "wait" then
					break
				end
				heal()
				put(open2(room.layout))
				put2(open2(room.layout) + Vector3.new(4, 0, 0))
				wait(0.25)
			end
		end
		local function shut(inst: any)
			D.abandon(inst)
			session.profile.Data.life.battle = nil
			s2.profile.Data.life.battleWith = nil
			wait(0.5)
		end
		local inst, room = both("carry")
		if room then
			put(room.layout.near + Vector3.new(0, 3, 0))
			put2(room.layout.near + Vector3.new(3, 3, 0))
			for _ = 1, 40 do
				if room.state ~= "wait" then
					break
				end
				put(room.layout.near + Vector3.new(0, 3, -12))
				wait(0.25)
			end
			local t = room.task
			put(t.at + Vector3.new(0, 3, 0))
			wait(0.5)
			local first = t.by
			-- (Hana is knocked down with it, half way)
			local mid = (t.at + t.to) / 2
			put(mid + Vector3.new(0, 3, 0))
			wait(0.5)
			inst.players[p] = "down"
			wait(0.5)
			local lies = t.by == nil and (Vector3.new(t.at.X, 0, t.at.Z) - Vector3.new(mid.X, 0, mid.Z)).Magnitude < 8
			put2(t.at + Vector3.new(0, 3, 0))
			wait(0.5)
			local second = t.by
			put2(t.to + Vector3.new(0, 3, 0))
			wait(0.5)
			inst.players[p] = "in"
			check(first == p and lies and second == p2 and t.won == true, "the heartstone: Hana falls with it, it lies there, Jun takes it to the door", string.format("%s %s %s %s", tostring(first), tostring(lies), tostring(second), tostring(t.won)))
			shut(inst)
		end
		inst, room = both("seal")
		if room then
			wake(room)
			local t = room.task
			local function hold(two: boolean): number
				local from = t.p
				for _ = 1, 12 do
					heal()
					put(t.at + Vector3.new(0, 3, 0))
					put2(if two then t.at + Vector3.new(4, 3, 0) else room.layout.near + Vector3.new(0, 3, 0))
					kill(room.monsters)
					wait(0.25)
				end
				return t.p - from
			end
			local one, two = hold(false), hold(true)
			check(one > 0 and two > one * 1.1, string.format("the seal: %d%% in three seconds alone, %d%% with two in the ring", one * 100, two * 100))
			shut(inst)
		end
		inst, room = both("fall")
		if room then
			wake(room)
			put(past(room.layout))
			put2(open2(room.layout))
			wait(0.75)
			local waited = not room.task.over
			put2(past(room.layout) + Vector3.new(3, 0, 0))
			wait(0.75)
			check(waited and room.task.won == true, "the falling floor: the hall is done when both of them are through")
			shut(inst)
		end
	end
	if only == nil or only == "secret" then
		print("2c. the loose stone: something to find, and one of two to take")
		for turn = 1, 4 do
			local inst = open(3, "clear")
			local sec = inst and inst.secret
			if not sec then
				check(false, "a Gate has its loose stone", inst and #inst.rooms)
				break
			end
			check(not sec.slab.CanCollide and sec.room > 1 and sec.words == nil, string.format("hall %d of %d has a loose stone, and nothing says so", sec.room, #inst.rooms))
			for i = 1, sec.room do
				local room, t0 = inst.rooms[i], clock()
				while room.state ~= "cleared" and clock() - t0 < 120 do
					heal()
					put(open2(room.layout))
					kill(room.monsters)
					wait(0.25)
				end
			end
			put(sec.at + Vector3.new(0, 3, 0))
			wait(3)
			check(sec.state == "open" and #sec.lights == 2, "stood on: it opens on two lights", sec.state)
			if sec.state ~= "open" then
				break
			end
			local nx = inst.rooms[sec.room + 1]
			local k = if turn % 2 == 0 then 1 else 2
			p.Character:FindFirstChildOfClass("Humanoid").Health *= 0.3
			local was = p.Character:FindFirstChildOfClass("Humanoid").Health
			put(sec.lights[k].at)
			wait(2.5)
			local got = if sec.took == "gold" then true
				elseif sec.took == "blood" then p.Character:FindFirstChildOfClass("Humanoid").Health > was * 1.5
				elseif sec.took == "name" then inst.secretCut == 0.05
				else nx.kind ~= "halls" or nx.fewer ~= nil or nx.state ~= "wait"
			check(sec.state == "gone" and sec.took == (if k == 1 then "gold" else sec.b) and got, string.format("the one you stood by is yours (%s), and the other is out", tostring(sec.took)))
			D.abandon(inst)
			session.profile.Data.life.battle = nil
			wait(1)
		end
	end
	if only == nil or only == "first" then
		print("2d. the first Gate of a life, at twelve")
		local n0 = #h.pushes
		local inst = open(1, nil, true)
		if inst then
			local First = Dungeon.First
			check(inst.maiden == true and #inst.rooms == 3 and inst.goal.id == "pup" and inst.rooms[2].task ~= nil and inst.rooms[1].event == nil, "two halls and a boss, the pup in the second", string.format("%s %d %s", tostring(inst.maiden), #inst.rooms, inst.goal.id))
			check(#inst.twists == 1 and inst.twists[1] == First.TWIST and inst.layoutKind == "linear", "nothing odd about it: one line of rooms, no twist of the day", inst.layoutKind)
			local hp, foes, boss = 0, 0, nil
			for i, room in inst.rooms do
				local t0, seen = clock(), {}
				while room.state ~= "cleared" and not inst.done and clock() - t0 < 150 do
					heal()
					for _, m in room.monsters or {} do
						if not seen[m] then
							seen[m] = true
							foes += 1
							if inst.boss and inst.boss.m == m then
								boss = m.hum.MaxHealth
							else
								hp += m.hum.MaxHealth
							end
						end
					end
					if room.state == "wait" then
						put(open2(room.layout))
					elseif room.task and room.task.pup and not room.task.led then
						-- (you stand at the way in a moment: it waits a few steps before you, on the side of what it smells)
						local L, pup = room.layout, room.task.pup.model.PrimaryPart
						local from = L.near or L.center
						put(Vector3.new(from.X, L.floorY + 3, from.Z))
						for _ = 1, 10 do
							wait(0.5)
							-- (bodies here don't walk by themselves: it is put where it was told to go)
							local go = Harness.sentTo[room.task.pup.hum]
							if go then
								pup.CFrame = pup.CFrame - pup.CFrame.Position + Vector3.new(go.X, pup.Position.Y, go.Z)
							end
						end
						local to = room.task.digs[1]
						local mine, its = (Vector3.new(from.X - to.X, 0, from.Z - to.Z)).Magnitude, (Vector3.new(pup.Position.X - to.X, 0, pup.Position.Z - to.Z)).Magnitude
						local off = Vector3.new(pup.Position.X - from.X, 0, pup.Position.Z - from.Z).Magnitude
						room.task.led = true
						check(mine < 30 or (its < mine and off < 26), "the pup goes before you and waits: you can see it, and follow it", string.format("%.0f from you; %.0f to go, you %.0f", off, its, mine))
					elseif room.task then
						RIGHT.pup(room, room.task)
					else
						put(open2(room.layout))
						if clock() - t0 > 6 then
							kill(room.monsters)
						end
					end
					wait(0.25)
				end
			end
			wait(1)
			local said = {}
			for k = n0 + 1, #h.pushes do
				local d = h.pushes[k].payload
				if process.args[2] == "look" and type(d) == "table" and (d.line or d.opened) then
					print("        > " .. tostring(d.fx) .. ": " .. tostring(d.line))
				end
				if type(d) == "table" and d.fx == "story" and table.find(First.LINES, d.line) then
					said[d.line] = true
				end
			end
			print(string.format("        %d monsters of %.0f Health in all, a boss of %.0f with %d phases", foes, hp, boss or 0, inst.boss and inst.boss.phases or 0))
			check(inst.outcome == "won" or inst.state == "won" or inst.done == "won", "walked from its door to its way out", tostring(inst.state))
			check(foes >= 8 and foes <= 16, "a handful of monsters", foes)
			local all = true
			for _, line in First.LINES do
				all = all and said[line] == true
			end
			check(all, "each room says what it wants")
			local life = session.profile.Data.life
			check((HW.state(life).counts.raids or 0) >= 1 and not First.is(HW, life, 1, "raid"), "and once cleared, it is not the first any more", HW.state(life).counts.raids)
			D.abandon(inst)
			life.battle = nil
			wait(1)
		end
	end
	if only == nil or only == "fall" then
		print("2e. falling never ends anything")
		local inst = open(3, "clear")
		if inst then
			local Fall = Dungeon.Fall
			local L = inst.rooms[1].layout
			local root = p.Character.HumanoidRootPart
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			local firm = open2(L)
			local function fall(): number
				put(firm)
				wait(0.4)
				local was = hum.Health
				put(firm + Vector3.new(L.size.X, -40, 0)) -- (through a wall, and under the floor)
				wait(0.5)
				return was - hum.Health
			end
			local function back(): boolean
				local at = root.Position
				return at.Y > L.floorY and (Vector3.new(at.X, 0, at.Z) - Vector3.new(firm.X, 0, firm.Z)).Magnitude < 8
			end
			inst.startedAt = clock()
			hum.Health = hum.MaxHealth
			local lost = fall()
			check(back() and lost <= 0, "a floor that wasn't there yet as the Gate opened: back on it, and it costs nothing", lost)
			inst.startedAt = clock() - 100
			wait(7)
			for _, room in inst.rooms do
				room.state = "cleared" -- (only the ground hurts here)
				kill(room.monsters)
			end
			hum.Health = hum.MaxHealth
			lost = fall()
			check(back() and lost > 0 and lost <= hum.MaxHealth * 0.1, "later: back where you last stood, a tenth of your Health at most", lost / hum.MaxHealth)
			wait(7)
			hum.Health = 2
			fall()
			check(back() and hum.Health >= 1 and not inst.done, "never the last of it", hum.Health)
			D.abandon(inst)
			session.profile.Data.life.battle = nil
			wait(1)
			-- monsters
			inst = open(3, "clear")
			local room = inst.rooms[1]
			local k = 0
			while room.state ~= "active" and k < 80 do
				k += 1
				put(open2(room.layout))
				wait(0.25)
			end
			wait(4)
			heal()
			local m = nil
			for _, x in room.monsters do
				if D.hpOf(x) > 0 then
					m = x
				end
			end
			local mr = m and m.model.PrimaryPart
			if mr then
				mr.CFrame = CFrame.new(L.center + Vector3.new(4, -30, 4))
				wait(0.5)
				check(mr.Position.Y > room.layout.floorY - 1 and D.hpOf(m) > 0, "a monster that fell is back on its feet", mr.Position.Y - room.layout.floorY)
				mr:Destroy()
				wait(0.5)
				check(D.hpOf(m) <= 0, "one whose body the void took doesn't hold the hall")
			else
				check(false, "a monster to push")
			end
			D.abandon(inst)
			session.profile.Data.life.battle = nil
			wait(1)
			check(Fall.COST <= 0.1, "and that is the rule everywhere")
		end
	end
	print("3. done wrong, or not at all")
	for _, id in Goals.order do
		if WRONG[id] and (only == nil or only == id) then
			walk(id, Goals.DEFS[id].ranks[2], WRONG[id], false)
		end
	end
end

Harness.run(driver, h, nil, 20000)
for _, e in h.errors do
	-- (this rig has no EditableMesh: the monsters' kit says so once, and Studio has it)
	if not string.find(tostring(e), "stay plain blocks", 1, true) then
		check(false, "(harness) " .. tostring(e))
	end
end
if failures > 0 then
	print(string.format("\ngate_goals_check: %d FAILED", failures))
	process.exit(1)
end
print("\ngate_goals_check: all ok")
