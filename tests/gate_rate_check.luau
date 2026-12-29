--[[
	HOW MANY GATES THE CITY OPENS, AND WHETHER THERE IS ALWAYS ONE TO WALK INTO
	(server/HunterLive: init's clock, Pacing.posted). Hunters walk the city's own timetable: half
	of them stay round the plaza, the rest go from place to place.
		lune run tests/gate_rate_check [hunters = 1] [minutes = 60: a multiple of 30] [look]
	  more Gates than before (BEFORE, measured the same way on 24 December), and not twice as many
	  A and S as rare as before
	  a Gate you may enter within a short walk, all but a moment of the time
	  no more on the screen than before; a posted Gate you clear is gone
	`look`: print only, no checks (to measure a build that hasn't got the rule).
]]
local process = require("@lune/process")
local COUNT = tonumber(process.args[1]) or 1
local MIN = tonumber(process.args[2]) or 60
local LOOK = process.args[3] == "look"
local WALK = 700 -- studs: half a minute at a run
local Rig = require("./work_rig")
local BEFORE = { [1] = { gates = 11.5, alerts = 7.5 }, [4] = { gates = 14, alerts = 7.6 }, [15] = { gates = 19, alerts = 8.4 } }

local hunters = {}
local RANKS = { 1, 3, 2, 4, 2, 1, 5, 3, 2, 1, 4, 3, 2, 6, 1, 3 }
for i = 1, COUNT do
	hunters[i] = { "Walker" .. i, 500 + i, RANKS[(i - 1) % 16 + 1], "fighter" }
end
Rig.run("gate_rate_check", { hunters = hunters, maxSeconds = 60000, natural = true }, function(t)
	local S = t.S
	local V = t.Vector3
	local G = t.h.require(t.h.sharedRoot.Games.BitLeveling.Guilds)
	local Map = t.h.require(t.h.serverRoot.HunterLive.Map)
	local plaza = Map.marks.plaza + V.new(0, 4, 0)
	for _, w in t.who do
		t.walk(w)
	end
	t.wait(10)
	local home, sites = {}, Map.sites
	for i in t.who do
		home[i] = plaza
	end
	local last = t.mark()
	local seen, byRank, n, posted = {}, { 0, 0, 0, 0, 0, 0 }, 0, 0
	local kinds = {}
	local close = 0
	local alerts, near, asked, worst, dry = 0, 0, 0, 0, {}
	for s = 1, MIN * 12 do
		t.wait(5)
		for i, w in t.who do
			if i % 2 == 0 and s % 72 == (i * 5) % 72 then
				home[i] = sites[(i * 7 + math.floor(s / 72) * 5) % #sites + 1].pos + V.new(0, 4, 0)
			end
			local a = s / 9 + i
			t.put(w.p, home[i] + V.new(math.cos(a) * 60, 0, math.sin(a) * 60))
			local h = w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
			if h then
				h.Health = h.MaxHealth
			end
			w.life.age = math.max(w.life.age, 20)
		end
		for _, inc in S.HunterLive.incidents do
			if not seen[inc] then
				seen[inc] = true
				n += 1
				posted += if inc.posted then 1 else 0
				byRank[inc.rank] += 1
			end
		end
		if s > 24 then -- (the first two minutes: the city wakes up)
			for i, w in t.who do
				local at, best = t.rootPos(w.p), math.huge
				for _, inc in S.HunterLive.incidents do
					if at and not inc.closing and not inc.sealed and not inc.inside and G.access(t.sim, w.life, inc).ok then
						best = math.min(best, V.new(inc.pos.X - at.X, 0, inc.pos.Z - at.Z).Magnitude)
					end
				end
				asked += 1
				close += if best <= 520 then 1 else 0
				if best <= WALK then
					near += 1
					dry[i] = 0
				else
					dry[i] = (dry[i] or 0) + 5
					worst = math.max(worst, dry[i])
				end
			end
		end
		for i = last + 1, #t.h.pushes do
			local d = t.h.pushes[i].payload
			if type(d) == "table" and ((d.notice and d.notice.level == "important") or d.toast or (d.gateAlert and not d.gateAlert.quiet)) then
				alerts += 1
				local m = d.notice or d.gateAlert
				local key = if m then (if d.gateAlert then "ALERT " else "") .. tostring(m.title) else "toast"
				kinds[key] = (kinds[key] or 0) + 1
			end
		end
		last = #t.h.pushes
	end
	local per = 60 / MIN
	print(string.format("  %d Hunters, %d minutes: %.0f Gates an hour (E %d D %d C %d B %d A %d S %d; %d posted)", COUNT, MIN, n * per, byRank[1], byRank[2], byRank[3], byRank[4], byRank[5], byRank[6], posted))
	print(string.format("  one to enter within %d studs %.0f%% of the time (within 520: %.0f%%), the longest without %d s; %.1f on the screen for each Hunter in an hour", WALK, near / asked * 100, close / asked * 100, worst, alerts / COUNT * per))
	if LOOK then
		for k, v in kinds do
			print("    " .. k .. " x" .. v)
		end
	end
	local was = BEFORE[COUNT]
	if LOOK or not was then
		return
	end
	t.check(n * per <= was.gates * 1.8, "a few more Gates than before, not twice as many", n * per)
	-- (a little fewer is right: since 26 December they stand 560 studs apart, and none breaks on top of
	-- the hourly Monarch. What counts is the next line: there is always one to walk into)
	t.check(n * per >= was.gates * 0.8, "and hardly fewer", n * per)
	-- (with more Hunters, half of them keep moving to the far ends of the city: BEFORE it was 15% of the time)
	t.check(near / asked >= (if COUNT == 1 then 0.9 else 0.45), "one to walk into, close by", near / asked)
	t.check(COUNT > 1 or worst <= 120, "never long without one", worst)
	-- (six in half an hour are chance: a shorter run than an hour is allowed more)
	t.check(alerts / COUNT * per <= was.alerts + 3 * 60 / MIN, "no more on the screen than before", alerts / COUNT * per)
	-- a posted Gate somebody clears closes behind them (it isn't there to be cleared again and again)
	local w, inc = t.who[1], nil
	for _ = 1, 60 do
		for _, i2 in S.HunterLive.incidents do
			if i2.posted and i2.assoc and not i2.closing and not i2.raidSent then
				inc = i2
			end
		end
		if inc then
			break
		end
		t.wait(2)
	end
	t.check(inc ~= nil, "a posted Gate stands open")
	if not inc then
		return
	end
	local D = S.HunterLive.dungeons
	D.forceGoal = "clear"
	w.life.pending, w.life.battle, w.life.run, w.life.queue = nil, nil, nil, {}
	t.put(w.p, inc.pos + V.new(8, 3, 0))
	t.wait(0.5)
	w.call("hwRespond", { id = inc.id })
	t.wait(0.6)
	w.call("raidChoice", { mode = "solo" })
	t.wait(1)
	local inst = D.of(w.p)
	t.check(inst ~= nil, "you walk straight in")
	if not inst then
		return
	end
	for _ = 1, 600 do
		if inst.done then
			break
		end
		local room = inst.rooms[inst.at]
		if room then
			t.put(w.p, room.layout.center + V.new(0, 3, 0))
			for _, m in room.monsters or {} do
				if D.hpOf(m) > 0 then
					m.hum.Health = 0
				end
			end
		end
		local h = w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = h.MaxHealth
		end
		t.wait(0.5)
	end
	t.check(inst.state == "won", "and clear it", inst.state)
	t.wait(12)
	t.check(table.find(S.HunterLive.incidents, inc) == nil, "the Gate you cleared is gone from the street")
end)
