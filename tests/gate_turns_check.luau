--[[
	WHAT ELSE HAPPENS IN A GATE (server/HunterLive/DungeonTurns), played on the real server:
	  1. the rules: enough of them at every rank, never twice in a Gate nor one of the last few, each said
	     in one line; two runs of one place differ
	  2. every turn, used: walked into by one Hunter; it does what its line says, nothing it builds is
	     solid, and the hall opens
	  3. every turn, left alone: the hall still opens as soon as the last monster is down
	  4. a boss's room with kegs or a gong in it; and what the last hall leaves behind is gone
	  5. what only this place does (server/HunterLive/DungeonOwn): every kind of place has one, each of its
	     ten ways used and left alone, and every one of them stands up, steps and is gone again
		lune run tests/gate_turns_check [turn|boss|own|own:<way>] [rank 1-6, with a turn or a way]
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
local Turns = h.require(h.serverRoot.HunterLive.DungeonTurns)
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
	local counts, few, words, twice, never = {}, nil, true, 0, ""
	for rank = 1, 6 do
		local list = Turns.fits(rank)
		counts[rank] = LETTER[rank] .. " " .. #list
		-- (a Gate has up to four, and five are remembered)
		if #list < 5 then
			few = LETTER[rank]
		end
		local recent, seen = {}, {}
		for g = 1, 200 do
			local got = Turns.choose({ rank = rank, seed = g * 77 + rank, recent = recent, n = 2 })
			if got[1] == got[2] then
				twice += 1
			end
			for _, id in got do
				if #list >= 7 and table.find(recent, id) then
					twice += 1
				end
				seen[id] = true
			end
			for _, id in got do
				table.insert(recent, id)
			end
			while #recent > 5 do
				table.remove(recent, 1)
			end
		end
		for _, id in list do
			if not seen[id] then
				never ..= " " .. LETTER[rank] .. ":" .. id
			end
		end
	end
	for _, id in Turns.order do
		words = words and #Turns.DEFS[id].line <= 90
	end
	print("        at each rank: " .. table.concat(counts, ", "))
	check(few == nil, "five or more at every rank", few)
	check(words and #Turns.order >= 12, #Turns.order .. " of them, each one line")
	-- (what only this place does)
	local Types = h.require(h.sharedRoot.Games.BitLeveling.DungeonTypes)
	local Own, bare, long, ways, hows = Turns.Own, "", "", {}, {}
	for _, d in Types.list do
		if #d.ranks > 0 then
			local e = Own.OF[d.id]
			if not e or not table.find(Own.HOW, e.how) or not e.name or not e.hint then
				bare ..= " " .. d.id
			else
				hows[e.how] = (hows[e.how] or 0) + 1
				if #e.line > 95 then
					long ..= " " .. d.id .. ":" .. #e.line
				end
				for _, rank in d.ranks do
					ways[rank] = ways[rank] or {}
					ways[rank][e.how] = true
				end
			end
		end
	end
	local least, told = 99, {}
	for rank = 1, 6 do
		local n = 0
		for _ in ways[rank] or {} do
			n += 1
		end
		least = math.min(least, n)
		table.insert(told, LETTER[rank] .. " " .. n)
	end
	check(bare == "" and long == "", "every kind of place has something no other has, said in one line", bare .. long)
	check(least >= 5, "and at every rank there are many ways of it (" .. table.concat(told, ", ") .. ")")
	check(twice == 0 and never == "", "200 Gates at each rank: none twice, none of the last few, all of them come up", twice .. never)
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

	-- one step of using it; `done(turn, room, inst)` says whether it did what it says
	local seen: any = {}
	local blows: { [any]: any } = {}
	local function strike(m: any, share: number)
		if m and D.hpOf(m) > 0 then
			m.hum.Health = math.max(0, m.hum.Health - m.hum.MaxHealth * share)
		end
	end
	-- (nobody walks in this rig: the nearest of them is brought to whoever fights for you)
	local function bring(room: any, ally: any, many: number?)
		local root = ally and ally.model.PrimaryPart
		local n = 0
		for _, m in room.monsters do
			if root and n < (many or 1) and D.hpOf(m) > 0 and m.model.PrimaryPart then
				n += 1
				m.model:PivotTo(CFrame.new(root.Position + Vector3.new(3, 0, n * 2 - 2)))
			end
		end
	end
	local USE: any = {
		kegs = function(room, t)
			for _, keg in t.kegs do
				if not keg.gone and not keg.dir then
					put(keg.at + Vector3.new(3, 3, 0))
					return
				end
			end
			seen.ok = true
		end,
		runaways = function(room, t)
			for _, r in t.list do
				if not r.gone then
					put(r.at + Vector3.new(1, 3, 0))
					break
				end
			end
			seen.ok = t.got >= 3
		end,
		statues = function(_room, t, k)
			for _, s in t.list do
				if not s.done then
					seen.frozen = seen.frozen or s.m.busyUntil > clock()
					strike(s.m, 0.42)
				end
			end
			seen.ok = (t.smashed or 0) >= 1 and seen.frozen
		end,
		gilded = function(_room, t)
			strike(t.m, 0.12)
			seen.ok = t.left == 0
		end,
		momentum = function(room, t)
			local n = 0
			for _, m in room.monsters do
				if D.hpOf(m) > 0 and n < 3 then
					n += 1
					m.hum.Health = 0
				end
			end
			seen.ok = (t.bursts or 0) >= 1
		end,
		gong = function(room, t)
			local before = t.rings
			put(t.at + Vector3.new(2, 3, 0))
			wait(0.3)
			if t.rings < before then
				local stopped = 0
				for _, m in room.monsters do
					if D.hpOf(m) > 0 and (m.busyUntil or 0) > clock() + 2 then
						stopped += 1
					end
				end
				seen.ok = stopped >= 1
			end
		end,
		duel = function(_room, t)
			if not seen.pack then
				seen.pack = #t.pack
				seen.still = true
			end
			for _, o in t.pack do
				seen.still = seen.still and (t.over or o.m.busyUntil > clock())
			end
			strike(t.m, 0.2)
			seen.ok = t.over and t.won and seen.still and seen.pack >= 2
		end,
		bounty = function(_room, t)
			strike(t.m, 0.2)
			seen.ok = t.won
		end,
		mimic = function(_room, t)
			if not t.m then
				put(t.at + Vector3.new(3, 3, 0))
			else
				strike(t.m, 0.25)
			end
			seen.ok = t.won
		end,
		rockfall = function(room, t)
			for _, m in room.monsters do
				if D.hpOf(m) > 0 and m.model.PrimaryPart then
					put(m.model.PrimaryPart.Position + Vector3.new(3, 1, 0))
					break
				end
			end
			seen.ok = (t.hits or 0) >= 1
		end,
		sweep = function(room, t)
			for _, m in room.monsters do
				if D.hpOf(m) > 0 and m.model.PrimaryPart then
					put(m.model.PrimaryPart.Position + Vector3.new(3, 1, 0))
					break
				end
			end
			seen.ok = (t.hits or 0) >= 1
		end,
		twins = function(_room, t, k)
			-- (one first, and too slow; then both)
			if not t.rose then
				strike(t.two[1].m, 0.5)
			else
				strike(t.two[1].m, 0.5)
				strike(t.two[2].m, 0.5)
			end
			seen.ok = t.won and t.rose
		end,
		beast = function(room, t)
			if not t.till then
				put(t.at + Vector3.new(4, 3, 0))
			else
				bring(room, t.m)
			end
			for _, m in room.monsters do
				if m.hum.Health < m.hum.MaxHealth * 0.95 then
					seen.bit = true
				end
			end
			seen.ok = seen.bit
		end,
	}

	-- (what only this place does, by how it works)
	local function first(room: any): any
		for _, m in room.monsters do
			if D.hpOf(m) > 0 and m.model.PrimaryPart then
				return m
			end
		end
		return nil
	end
	local OWN: any = {
		rails = function(_room, t)
			if not t.blow and clock() >= t.ready then
				put(t.posts[1].at + Vector3.new(2, 3, 0))
			end
			seen.ok = t.hits >= 1
		end,
		shake = function(_room, t)
			-- (one of them led under it: nobody walks by themselves here, and a hall may have its posts far
			-- from where they stand. With none left to run into, the hall is fought like any other)
			local spent = true
			for _, s in t.list do
				if not s.at2 then
					local m = first(_room)
					if m then
						m.model:PivotTo(CFrame.new(s.at + Vector3.new(4, 3, 0)))
					end
					put(s.at + Vector3.new(3, 3, 0))
					spent = false
					break
				end
				spent = spent and s.gone
			end
			seen.ok = t.hits >= 1
			if spent and not seen.ok then
				kill(_room.monsters)
			end
		end,
		light = function(_room, t)
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			for _, l in t.list do
				if not l.back then
					hum.Health = hum.MaxHealth * 0.5
					put(l.at + Vector3.new(1, 3, 0))
					wait(0.3)
					seen.mended = seen.mended or (l.back ~= nil and hum.Health > hum.MaxHealth * 0.55 and p.Character:GetAttribute("ManaSurge") ~= nil)
					break
				end
			end
			seen.ok = seen.mended
		end,
		pods = function(_room, t)
			for _, o in t.list do
				if not o.gone then
					put(o.at + Vector3.new(1, 3, 0))
					break
				end
			end
			seen.ok = t.popped >= 4
		end,
		maw = function(room, t)
			-- (they crowd round her, as they do)
			if not t.blow then
				bring(room, { model = p.Character }, 3)
			end
			seen.ok = t.hits >= 1
		end,
		gust = function(room, t)
			if t.heaps >= 1 then
				seen.ok = true
			elseif t.blow then
				-- (they do end up near each other)
				local m = first(room)
				seen.at = m and m.lureAt
			end
		end,
		echo = function(room, t)
			strike(first(room), 0.3)
			seen.ok = t.hits >= 1
		end,
		risen = function(room, t)
			local m = first(room)
			if t.rose == 0 and m then
				m.hum.Health = 0
			elseif t.rose >= 1 then
				bring(room, t.mine[1] and t.mine[1].m)
				for _, o in room.monsters do
					if D.hpOf(o) > 0 and o.hum.Health < o.hum.MaxHealth * 0.95 then
						seen.ok = true
					end
				end
			end
		end,
		called = function(_room, t)
			if t.now then
				strike(t.now.m, 0.5)
			end
			seen.ok = t.won >= 2
		end,
		wheel = function(_room, t)
			put(t.at + Vector3.new(2, 3, -3))
			local n = 0
			for _ in t.got do
				n += 1
			end
			seen.ok = n >= 2
		end,
		still = function(room, t)
			if t.till then
				local n, all = 0, true
				for _, m in room.monsters do
					if D.hpOf(m) > 0 then
						n += 1
						all = all and (m.busyUntil or 0) > clock()
					end
				end
				seen.ok = seen.ok or (n >= 1 and all)
			end
		end,
		beat = function(_room, t)
			put(t.list[(t.k - 1) % #t.list + 1] + Vector3.new(2, 3, 0))
			seen.ok = t.with >= 2
		end,
		hands = function(_room, t)
			seen.ok = t.hits >= 2 -- (they pass over everything in their round: nobody has to do anything)
		end,
		bounce = function(room, t)
			local pad = nil
			for _, q in t.list do
				pad = if not pad and clock() >= q.ready then q else pad
			end
			if pad then
				put(pad.at + Vector3.new(1, 3, 0))
				bring(room, { model = p.Character }, 2)
			end
			seen.ok = t.hops >= 2 and t.hits >= 1
		end,
		tide = function(_room, t)
			put(t.list[1].at + Vector3.new(1, 3, 0))
			seen.ok = t.hits >= 1 and t.dry >= 1
		end,
		swing = function(room, t)
			local n = 0
			for _, m in room.monsters do
				if n < 2 and D.hpOf(m) > 0 and m.model.PrimaryPart then
					n += 1
					m.model:PivotTo(CFrame.new(t.at + Vector3.new(n * 4 - 6, 3, n - 1)))
				end
			end
			seen.ok = t.hits >= 1
		end,
	}

	local function walk(id: string, rank: number, use: any?)
		seen = {}
		D.forceTurn = id
		local inst = open(rank, "clear")
		D.forceTurn = nil
		if not inst then
			return
		end
		local tag = string.format("%s (%s-rank)", id, LETTER[rank])
		local solid, stuck, met, took = nil, nil, false, 0
		for i, room in inst.rooms do
			if room.kind == "boss" then
				break
			end
			local t0, turn = clock(), room.turn
			while room.state ~= "cleared" and not inst.done and clock() - t0 < 120 do
				heal()
				if room.state == "wait" then
					put(open2(room.layout))
				elseif turn and turn.woke and use and not met then
					for _, part in turn.things or {} do
						pcall(function() -- (one that has burst is gone)
							if part.CanCollide then
								solid = part.Name
							end
						end)
					end
					if turn.broken then
						stuck = "it broke"
						break
					end
					-- (what the turn made of one of them hits like any other: once "gilded" and "mimic" blows failed)
					for _, m in room.monsters do
						if m.turned and not blows[m] and D.hpOf(m) > 0 then
							local fine, hurt = pcall(S.HunterLive.buffs.strikePlayer, m, p, 3)
							blows[m] = if fine then hurt else tostring(m.turned) .. ": " .. tostring(hurt)
							heal()
						end
					end
					use(room, turn)
					if seen.ok then
						met = true
						took = clock() - t0
					elseif turn.over then
						met = true
						local low = {}
						for _, m in room.monsters do
							table.insert(low, string.format("%s%.0f%%", if m == turn.m then "*" else "", m.hum.Health / m.hum.MaxHealth * 100))
						end
						stuck = string.format("over after %.1f s, and it hadn't done it (won %s, till %s, hall: %s)", clock() - t0, tostring(turn.won), turn.till and string.format("%.1f", turn.till - clock()) or "-", table.concat(low, " "))
					end
				else
					put(open2(room.layout))
					kill(room.monsters)
				end
				wait(0.25)
			end
			if room.state ~= "cleared" then
				stuck = stuck or ("hall " .. i .. " stayed shut")
			end
			if turn and #(turn.things or {}) > 0 then
				stuck = stuck or "things left behind"
			end
			if turn and turn.m and id == "beast" and select(2, pcall(function()
				return turn.m.model.Parent.Name -- (gone, or taken apart: an error or nil)
			end)) == tostring(turn.m.folderName or "Monsters") then
				stuck = stuck or "the beast is still there"
			end
			if stuck or (use and met) then
				break
			end
		end
		local held = #(inst.turns or {})
		if use then
			check(met and seen.ok and not stuck and not solid, string.format("%s: does what it says, %.0f seconds in", tag, took), tostring(stuck) .. " " .. tostring(solid) .. " met " .. tostring(met))
		else
			check(not stuck and held >= 1, tag .. ": left alone, the way opens (" .. held .. " halls had it)", stuck)
		end
		D.abandon(inst)
		session.profile.Data.life.battle = nil
		wait(0.5)
	end

	print("2. each one, used")
	local at = tonumber(process.args[2]) -- (one rank alone)
	for _, id in Turns.order do
		if only == nil or only == id then
			local d = Turns.DEFS[id]
			walk(id, at or d.ranks[1], USE[id])
			if only and not at then
				walk(id, d.ranks[2], USE[id])
			end
		end
	end
	if only == nil then
		local landed, wrong = 0, ""
		for _, v in blows do
			if type(v) == "string" then
				wrong ..= " " .. v
			else
				landed += if v > 0 then 1 else 0
			end
		end
		check(landed >= 3 and wrong == "", "what a turn makes of a monster hits you like any other (" .. landed .. " blows)", wrong)
	end
	print("3. each one, left alone")
	for _, id in Turns.order do
		if only == nil or only == id and not at then
			walk(id, Turns.DEFS[id].ranks[2], nil)
		end
	end
	if only and string.sub(only, 1, 4) == "own:" then
		walk(only, at or 3, OWN[string.sub(only, 5)])
	end
	if only == nil or only == "own" then
		print("5. what only this place does")
		for k, how in Turns.Own.HOW do
			walk("own:" .. how, k % 4 + 2, OWN[how])
			walk("own:" .. how, 6 - k % 3, nil)
		end
		local inst = open(4, "clear")
		if inst then
			local room = nil
			for _ = 1, 80 do
				room = inst.rooms[1]
				if #(room.monsters or {}) >= 3 then
					break
				end
				put(open2(room.layout))
				heal()
				wait(0.25)
			end
			local broke, left, n, most = "", "", 0, 0
			-- (another hall of this Gate may have one of its own standing already: only what this hall's adds is looked at)
			local stood = {}
			for _, x in inst.layout.model:GetDescendants() do
				if x:GetAttribute("Turn") == "own" then
					stood[x] = true
				end
			end
			for place, e in Turns.Own.OF do
				n += 1
				room.turn = { id = "own", own = e }
				D.turns.wake(inst, room, clock())
				local parts = 0
				for _ = 1, 24 do
					heal()
					for _, m in room.monsters do
						m.hum.Health = math.max(m.hum.Health, m.hum.MaxHealth * 0.5)
					end
					if room.turn.posts and not room.turn.blow then
						put(room.turn.posts[1].at + Vector3.new(2, 3, 0))
					elseif room.turn.list and room.turn.list[1] and typeof(room.turn.list[1]) == "table" then
						put(room.turn.list[1].at + Vector3.new(2, 3, 0))
					end
					wait(0.25)
					parts = math.max(parts, #(room.turn.things or {}))
				end
				most = math.max(most, parts)
				if room.turn.broken or not room.turn.woke then
					broke ..= " " .. place
				end
				D.turns.cleared(inst, room)
				for _, x in inst.layout.model:GetDescendants() do
					if x:GetAttribute("Turn") == "own" and not stood[x] then
						left ..= " " .. place
						break
					end
				end
			end
			check(broke == "", n .. " places: each one's own stands up and runs", broke)
			check(left == "" and most <= 90, "and is gone again (" .. most .. " parts at most)", left)
			room.turn = nil
			D.abandon(inst)
			session.profile.Data.life.battle = nil
			wait(0.5)
		end
	end
	if only == nil or only == "boss" then
		print("4. what a run is made of")
		local runs, chosen, dull, thin = {}, 0, 0, 0
		for k = 1, 10 do -- (ten Gates: of five, one in ten had one thing each by plain luck)
			local inst = open(3, "lamps")
			if inst then
				local free = 0
				for _, room in inst.rooms do
					if room.kind == "halls" and not room.turn and not room.task and room.event == nil and not room.mid and not room.alt then
						free += 1
					end
				end
				dull += free
				runs[k] = table.concat(inst.turns or {}, "+")
				chosen += #(inst.turns or {})
				local rides = 0
				for _, room in inst.rooms do -- (a hall that is a ride has the whole of itself going on)
					rides += if room.event == "ride" then 1 else 0
				end
				chosen += rides
				-- (a short Gate whose halls are the goal's, a ride and a guardian's has none left to give one to)
				thin += if #(inst.turns or {}) == 0 and rides == 0 then 1 else 0
				D.abandon(inst)
				session.profile.Data.life.battle = nil
				wait(0.3)
			end
		end
		print("        ten C-rank Gates: " .. table.concat(runs, " | "))
		check(chosen >= 12 and thin == 0 and dull == 0, "every plain hall has something going on in it", dull .. " without, " .. thin .. " Gates with none")
		-- how the boss is found
		local moods, same = {}, 0
		local last = nil
		for k = 1, 200 do
			local m = Turns.mood(4, k * 31, last)
			local id = if m then m.id else "plain"
			if m and m.id == last then
				same += 1
			end
			last = if m then m.id else last
			moods[id] = (moods[id] or 0) + 1
		end
		check(same == 0 and (moods.hurt or 0) > 15 and (moods.asleep or 0) > 15 and (moods.guards or 0) > 15 and (moods.plain or 0) > 40, string.format("the boss: %d plain, %d hurt, %d asleep, %d guarded of 200, none twice running", moods.plain or 0, moods.hurt or 0, moods.asleep or 0, moods.guards or 0))
		-- a boss with a gong to ring and kegs to roll
		for _, id in Turns.BOSS do
			local inst = open(4, "clear")
			if inst then
				local last = inst.rooms[#inst.rooms]
				last.turn = { id = id, boss = true }
				for _, room in inst.rooms do
					local t0 = clock()
					while room.state ~= "cleared" and room ~= last and clock() - t0 < 90 do
						heal()
						put(open2(room.layout))
						kill(room.monsters)
						wait(0.25)
					end
				end
				local came = nil -- (its Health as it came in: a keg may roll at it while its entrance still plays)
				for _ = 1, 160 do
					heal()
					put(open2(last.layout))
					if inst.boss and not inst.boss.mid then
						came = math.max(came or 0, inst.boss.m.hum.Health)
					end
					-- (its entrance is filmed, and nothing hurts it until that is over)
					if inst.boss and not inst.boss.mid and not last.holdUntil and (inst.boss.m.inertUntil or 0) <= clock() then
						break
					end
					wait(0.25)
				end
				local b = inst.boss
				if b then
					check(not inst.mood or b.m.hum.Health <= b.m.hum.MaxHealth * inst.mood.hp + 1, "it stands there as this run has it: " .. (if inst.mood then inst.mood.id else "plain"))
				end
				local hp0 = b and b.m.hum.Health or 0
				if b and id == "gong" then
					local r0 = last.turn.rings
					for _ = 1, 8 do
						heal()
						put(last.turn.at + Vector3.new(2, 3, 0))
						wait(0.25)
					end
					check(r0 and last.turn.rings < r0, "the boss's gong rings", r0)
				elseif b then
					-- (rolled at it; what heals it is looked at elsewhere)
					local low = b.m.hum.Health
					hp0 = math.max(hp0, came or 0)
					kill(last.monsters, b.m) -- (its guards stand in the way of a keg, as they should)
					local went = ""
					for _, keg in last.turn.kegs or {} do
						local at = b.m.model.PrimaryPart.Position
						local from = (Vector3.new(at.X - keg.at.X, 0, at.Z - keg.at.Z)).Magnitude
						local way = (Vector3.new(at.X - keg.at.X, 0, at.Z - keg.at.Z)).Unit
						for _ = 1, 8 do
							heal()
							put(keg.at - way * 3 + Vector3.new(0, 3, 0))
							wait(0.15)
							low = math.min(low, b.m.hum.Health)
							if keg.dir or keg.gone then
								break
							end
						end
						for _ = 1, 8 do
							wait(0.1)
							low = math.min(low, b.m.hum.Health)
						end
						at = b.m.model.PrimaryPart.Position
						went ..= string.format("; %.0f from it, rolled %.0f, %.0f short", from, keg.went or 0, (Vector3.new(at.X - keg.at.X, 0, at.Z - keg.at.Z)).Magnitude)
					end
					local lost = (hp0 - low) / b.m.hum.MaxHealth
					local hit = 0
					for _, keg in last.turn.kegs or {} do
						hit += if keg.gone then 1 else 0
					end
					check(lost >= 0.03 and lost <= 0.16, string.format("kegs rolled at a boss (%d burst): %.1f%% of it", hit, lost * 100), string.format("kegs %d, shield %s, inert %.1f, boss at %.0f%%", #(last.turn.kegs or {}), tostring(b.m.gameShield or b.m.shieldHp), (b.m.inertUntil or 0) - clock(), b.m.hum.Health / b.m.hum.MaxHealth * 100) .. went)
					-- one keg, square on: a clear bite and seen to be; and never the last of it
					kill(last.monsters, b.m)
					last.turn = { id = "kegs", boss = true }
					D.turns.wake(inst, last, clock())
					local function one(k: number, from: number): (number, number)
						b.m.hum.Health = b.m.hum.MaxHealth * from
						b.m.turnBit, b.m.gameShield, b.m.inertUntil = nil, nil, 0
						inst.game, inst.gameAt = nil, nil
						local keg = last.turn.kegs[k]
						b.m.model:PivotTo(CFrame.new(keg.at + Vector3.new(24, 3, 0)))
						local was, worst = b.m.hum.Health, b.m.hum.Health
						put(keg.at - Vector3.new(3, -3, 0))
						for _ = 1, 20 do
							heal()
							wait(0.1)
							worst = math.min(worst, b.m.hum.Health)
							if keg.gone then
								break
							end
						end
						return (was - worst) / b.m.hum.MaxHealth, worst
					end
					local bit = one(1, 0.8)
					check(bit >= 0.03 and bit <= 0.04, string.format("one, square on, takes %.1f%% of it", bit * 100), (b.m.busyUntil or 0) - clock())
					check((b.m.busyUntil or 0) > clock(), "and it reels")
					local _, left = one(#last.turn.kegs, 0.02)
					check(left >= b.m.hum.MaxHealth * 0.0099 and not inst.done, string.format("the last of it is yours to take (%.1f%% left)", left / b.m.hum.MaxHealth * 100))
				end
				D.abandon(inst)
				session.profile.Data.life.battle = nil
				wait(0.5)
			end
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
	print(string.format("\ngate_turns_check: %d FAILED", failures))
	process.exit(1)
end
print("\ngate_turns_check: all ok")
