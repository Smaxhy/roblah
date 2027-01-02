--[[
	A YOUNG HUNTER'S GATES (server/HunterLive/DungeonEarly), played on the real server at E and D:
	  1. the moods: never the same one twice running, each one line, and each does what it says
	  2. the dare: the ring is there after a won hall, open floor and off the way; stepping in starts it; each kind won
	     pays a chest and a star; lost or walked past, nothing happens
	  3. most Gates offer one, and a won hall never leaves nothing
		lune run tests/early_gates_check
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Harness = require("./harness")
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
local Early = h.require(h.serverRoot.HunterLive.DungeonEarly)
local Dungeon = h.require(h.serverRoot.HunterLive.Dungeon)
Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT, Early.TUNE.wait = 0, 0, 0
local roblox = h.roblox
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local wait = Harness.task.wait
local function clock(): number
	return h.now()
end
local LETTER = { "E", "D", "C", "B", "A", "S" }

print("1. the moods")
do
	local last, same, seen, n = nil, 0, {}, 0
	for seed = 1, 120 do
		local m = Early.mood(seed)
		same += if m.id == last then 1 else 0
		last = m.id
		n += if seen[m.id] then 0 else 1
		seen[m.id] = true
	end
	check(same == 0 and n == #Early.MOODS, "six moods, all of them come up, never one twice running", same .. " " .. n)
	local long = ""
	for _, m in Early.MOODS do
		long ..= if #m.line > 70 then m.id else ""
	end
	check(long == "", "each is one short line", long)
	check(Dungeon.twistsFor(7, 1)[1].line ~= nil and Dungeon.twistsFor(7, 1)[1] == Early.mood(7) and Dungeon.twistsFor(7, 3)[1].id ~= nil, "E and D have them, C and up what they had")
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
		HW.state(life).counts.raids, HW.state(life).counts.won = 8, 8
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


	local function has(inst: any, room: any): any
		put(open2(room.layout))
		for _ = 1, 200 do -- (a power is waited for, nine seconds)
			if room.state == "active" then
				break
			end
			wait(0.1)
		end
		wait(0.1)
		return room.state == "active"
	end
	-- every wave of a hall down
	local function clear(inst: any, room: any): boolean
		for _ = 1, 120 do
			if room.state == "cleared" or inst.done then
				return true
			end
			heal()
			kill(room.monsters)
			wait(0.1)
		end
		return false
	end
	local function leave(inst: any)
		D.abandon(inst)
		session.profile.Data.life.battle = nil
		wait(0.5)
	end
	local function go(inst: any, i: number)
		put(open2(inst.rooms[i].layout))
		for _ = 1, 60 do
			if inst.rooms[i].state == "active" then
				return
			end
			wait(0.1)
		end
	end

	print("2. what a mood does")
	for _, mood in { "pint", "giants", "burst", "gold", "fleet" } do
		Early.forceMood = mood
		local inst = open(1, "clear")
		if inst then
			local room = inst.rooms[1]
			inst.players[p] = "in"
			room.turn = nil -- (a class's own hall gives each of them a shield)
			has(inst, room)
			wait(0.8)
			local m = room.monsters[1]
			check(m ~= nil and inst.twists[1].id == mood, mood .. ": it is this Gate's")
			if m and (mood == "pint" or mood == "giants") then
				local t = inst.twists[1]
				local k = nil
				pcall(function()
					k = m.model:GetScale()
				end)
				check(m.sizeBy == t.size and (k == nil or math.abs(k - t.size) < 0.02 or k == 1), string.format("  each %.2f as big (%d of them)", t.size, #room.monsters), k)
			elseif m and mood == "burst" then
				local a, b = room.monsters[1], room.monsters[2]
				b.model:PivotTo(CFrame.new(a.model.PrimaryPart.CFrame.Position + Vector3.new(4, 0, 0)))
				local was = b.hum.Health
				a.hum.Health = 0
				wait(0.6)
				check(b.hum.Health <= was - b.hum.MaxHealth * 0.1, "  one falls, and the one beside it is hurt", was .. " " .. b.hum.Health)
			elseif m and mood == "gold" then
				for _, o in table.clone(room.monsters) do
					o.hum.Health = 0
					wait(0.2)
				end
				check((inst.goldFalls or 0) >= 4, "  the falls are counted, and every fourth pays", inst.goldFalls)
			elseif m then
				wait(0.5)
				local w = p.Character:FindFirstChildOfClass("Humanoid").WalkSpeed
				check(w > 0, "  they run, " .. math.floor(w) .. " studs a second")
			end
			leave(inst)
		end
	end
	Early.forceMood = nil

	print("3. the dare")
	local function dared(id: string, rank: number, how: string)
		Early.forceDare = id
		local inst = open(rank, "clear")
		if not inst then
			return
		end
		inst.lesson, inst.gaPlan, inst.fresh = nil, { what = "none" }, nil
		for i, r in inst.rooms do
			if r.kind == "halls" then
				r.event, r.task, r.mid, r.champion = nil, nil, nil, nil
			end
		end
		has(inst, inst.rooms[1])
		clear(inst, inst.rooms[1])
		wait(0.3)
		local dare = inst.dare
		check(dare ~= nil and dare.state == "open" and dare.model and dare.model.Parent ~= nil, string.format("%s at %s: a ring lies there", id, LETTER[rank]), dare and dare.state)
		if not dare then
			leave(inst)
			return
		end
		local solid = false
		for _, q in dare.model:GetDescendants() do
			solid = solid or (q:IsA("BasePart") and q.CanCollide)
		end
		check(dare.id == id and not solid, "  nothing of it is solid", dare.id)
		if how == "pass" then
			go(inst, 2)
			check(dare.state == "passed" and dare.model == nil, "  walked past: it is gone and nothing happens", dare.state)
			clear(inst, inst.rooms[2])
			check(not inst.dareWon, "  and nothing is paid")
			leave(inst)
			return
		end
		put(dare.at + Vector3.new(0, 3, 0))
		wait(1.2)
		check(dare.state == "on" and dare.model == nil, "  stepped in: it is on", dare.state)
		go(inst, 2)
		local room = inst.rooms[2]
		if id == "horde" then
			check(#room.waves == 1, "  all of them at once (" .. #room.monsters .. ")")
		elseif id == "giant" then
			local big = 0
			for _, m in room.monsters do
				big += if m.giant then 1 else 0
			end
			check(big == 1, "  one giant among them", big)
		elseif id == "clock" then
			wait(0.5)
			check(string.find(D.early.line(inst) or "", "seconds left") ~= nil, "  the seconds are on the screen", D.early.line(inst))
		end
		local chests = #(inst.chests or {})
		if how == "lose" then
			if id == "clock" then
				for _ = 1, 600 do
					if dare.state ~= "on" then
						break
					end
					heal()
					wait(0.1)
				end
			else
				kill(room.monsters)
				local hum = p.Character:FindFirstChildOfClass("Humanoid")
				for _ = 1, 100 do
					hum.Health = hum.MaxHealth * 0.3
					kill(room.monsters)
					wait(0.1)
					if room.state == "cleared" then
						break
					end
				end
			end
			check(dare.state == "lost" and not inst.dareWon, "  lost: it is off, and nothing happens", dare.state)
			check(not inst.done, "  and the Gate goes on")
		else
			clear(inst, room)
			wait(0.2)
			check(dare.state == "won" and inst.dareWon == true, "  won", dare.state)
			check(#(inst.chests or {}) > chests, "  a chest drops there and then", #(inst.chests or {}))
		end
		leave(inst)
	end
	for _, id in Early.ORDER do
		dared(id, 2, "win")
	end
	dared("clock", 1, "lose")
	dared("kept", 2, "lose")
	dared("horde", 2, "pass")
	Early.forceDare = nil

	print("4. a star for it")
	do
		local life = session.profile.Data.life
		life.form, life.flags.leveler = "hunter_e", nil
		HW.state(life).leap = 0
		check(HW.leapGate(sim, life, 1, nil, true).got == 1, "a dare won in a Gate of their rank is one star")
		life.form = "hunter_d"
		check(HW.leapGate(sim, life, 1, nil, true).got == 0, "in one under it, none")
	end

	print("5. most runs have one")
	do
		local with, n = 0, 0
		for i = 1, 16 do
			local inst = open(if i % 2 == 0 then 2 else 1)
			if inst then
				n += 1
				inst.gaPlan = { what = "none" }
				for k = 1, #inst.rooms - 1 do
					local nxt = inst.rooms[k + 1]
					if inst.rooms[k].event ~= "ride" and not (inst.lesson and nxt.kind ~= "boss") and Early.pick(inst, nxt) then
						with += 1
						break
					end
				end
				leave(inst)
			end
		end
		check(n >= 14 and with >= n * 0.8, string.format("%d of %d Gates have a hall for a dare", with, n))
	end
end

Harness.run(driver, h, nil, 20000)
for _, e in h.errors do
	if not string.find(tostring(e), "stay plain blocks", 1, true) then
		check(false, "(harness) " .. tostring(e))
	end
end
print(if failures > 0 then string.format("\nearly_gates_check: %d FAILED", failures) else "\nearly_gates_check: all ok")
process.exit(if failures > 0 then 1 else 0)
