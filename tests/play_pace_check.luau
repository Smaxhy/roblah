--[[
	DOES IT DRAG? A Gate walked and fought at a player's own speed, on the real server: a typical
	Hunter runs (never jumps through a wall of time), swings at the weapon's own tempo, casts what is
	ready, and every second is put down as fighting, walking or waiting.
		lune run tests/play_pace_check             E, C and A, one Gate each (about a minute)
		lune run tests/play_pace_check gate 1 3    those ranks only
		lune run tests/play_pace_check year        presses a year on the life side (the engine alone, quick)
	It stands beside pacing_check (when and where the city's Gates open), next_gate_check (from one
	Gate to the next) and scaling_check (how many blows an ordinary monster takes, every class).
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local what = process.args[1] or "gate"
local fails = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	fails += if ok then 0 else 1
end
if what == "year" then
	local V = require("./variety_lib")
	local Loader = require("./loader")
	local ctx = V.boot()
	local sim = ctx.sim
	local rows = { { "a child, 0 to 11", 0, 11 }, { "a pupil, 12 to 17", 12, 17 }, { "a Hunter, 18 to 40", 18, 40 } }
	local sum = {}
	for i = 1, 6 do
		local life = V.startLife(ctx, V.newProfile("Yoon"), 900 + i * 13, {})
		local guard, cards = 0, 0
		while life.alive and life.age <= 40 and guard < 2000 do
			guard += 1
			if life.pending then
				local view = sim:view(life)
				local n = nil
				for _, c in (view.pending and view.pending.choices) or {} do
					if c.enabled then
						n = n or c.index
					end
				end
				cards += 1
				if not n or not sim:choose(life, n) then
					life.pending = nil
				end
				if life.battle then
					Loader.finishBattle(sim, life)
				end
				if life.run then
					Loader.finishRun(sim, life)
				end
				life.duel = nil
			else
				for k, row in rows do
					if life.age >= row[2] and life.age <= row[3] then
						local r = sum[k] or { years = 0, cards = 0, most = 0, none = 0 }
						sum[k] = r
						r.years += 1
						r.cards += cards
						r.most = math.max(r.most, cards)
						r.none += if cards == 0 then 1 else 0
					end
				end
				cards = 0
				life.stats.vitality = math.max(life.stats.vitality, 40)
				Loader.ageUp(sim, life)
			end
		end
	end
	print("years of a life: presses a year (the AGE button and every card), the most, years with nothing to decide")
	for k, row in rows do
		local r = sum[k]
		if r then
			print(string.format("  %-20s %.1f presses, %d at most, %d%% with nothing (%d years)", row[1], 1 + r.cards / r.years, 1 + r.most, 100 * r.none / r.years, r.years))
			check(1 + r.cards / r.years <= 5, row[1] .. ": five presses a year at most")
		end
	end
	print(if fails == 0 then "\nplay_pace_check: all ok" else string.format("\nplay_pace_check: %d FAILED", fails))
	process.exit(if fails == 0 then 0 else 1)
end
local LETTER = Rig.LETTER
local CLASS = { "fighter", "ranger", "assassin", "mage", "fighter", "assassin" }
-- (what a run may cost: seconds, by where they go)
local MOST = { first = 4.5, between = 6 } -- (they were 6.6 and 8.3)

local rig = Rig.new()
local env = rig.env
local S, sim, HW = env.S, env.sim, env.Engine.HunterWorld
local V3, CF = env.roblox.Vector3, env.roblox.CFrame
local player, session = rig.player, rig.session
local D = S.HunterLive.dungeons
local Feel = env.Loader.require(env.shared.Hunter.WeaponFeel)
local Npcs = rig.Npcs
D.forceGoal, D.salt = "clear", 11
session.openingFinished = true
-- (monsters walk where they are told, at their own speed)
env.METHODS.MoveTo = function(real: any, to: any)
	if typeof(to) == "Vector3" then
		real:SetAttribute("Goal", to)
	end
end
local function flat(v: any): any
	return V3.new(v.X, 0, v.Z)
end
local function march(dt: number)
	for _, list in { Npcs.monsters, Npcs.responders } do
		for _, m in list or {} do
			pcall(function()
				local goal, root = m.hum:GetAttribute("Goal"), m.model.PrimaryPart
				if goal and root and m.hum.Health > 0 then
					local at = root.CFrame.Position
					local d = flat(goal - at)
					if d.Magnitude > 1 then
						root.CFrame = root.CFrame + d.Unit * math.min(d.Magnitude, m.hum.WalkSpeed * dt)
					end
				end
			end)
		end
	end
end

local function goIn(rank: number, class: string): any
	local life = rig.dress({ class = class, rank = rank, kind = "typical" })
	life.year, life.flags.awakened = 8, true
	HW.state(life).mode = "normal"
	local counts = HW.state(life).counts or {}
	HW.state(life).counts = counts
	counts.raids = 5 -- (not their first)
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank, inc.kind = rank, rank, "gate"
	life.pending, life.queue, life.scheduled = nil, {}, {}
	local id = "hw_raid_" .. string.lower(LETTER[rank])
	if not sim.eventsById[id] then
		id = "hw_raid_" .. LETTER[rank]
	end
	HW.queueCard(sim, life, id, inc, "raider")
	sim:advance(life, sim.newReport(), true)
	local go = nil
	for i, c in sim.eventsById[id].choices do
		go = if c.go then i else go
	end
	local card = life.pending
	local chose = sim:choose(life, go, nil)
	assert(life.battle, string.format("no raid (wanted %s, card %s, choice %s, %s)", id, tostring(card), tostring(go), tostring(chose)))
	assert(D.enter(player, session), string.format("never got in (%s, %s, %s)", tostring(session.openingFinished), tostring(session.profile.Data.life == life), tostring(life.alive)))
	return D.of(player)
end

local function run(rank: number, class: string): any
	local inst = goIn(rank, class)
	local xp0 = S.HunterLive.progress.xpOf(session)
	local t0 = env.now()
	local out: any = { rank = rank, class = class, rooms = #inst.rooms, fight = 0, walk = 0, wait = 0, blows = 0, kills = 0, between = {}, halls = {}, crystals = 0 }
	local send = env.serverLog.onServer
	local swingAt, castAt, pick, firstBlow = 0, 0, 1, nil
	local clearedAt, inRoom, wokeAt = nil, nil, nil
	send(player, "sprint", { on = true })
	local SLOTS = { "Q", "E", "R", "G" }
	local dt = 0.1
	local spent = 0
	local boss: any = { hits = 0, most = 0 }
	out.boss = boss
	local dealt = D.dealt
	D.dealt = function(who: any, amount: number, killed: boolean, m: any)
		if m and m.boss then
			boss.from = boss.from or env.now()
			boss.till, boss.hits, boss.most, boss.hp = env.now(), boss.hits + 1, math.max(boss.most, amount), m.hum.MaxHealth
		end
		return dealt(who, amount, killed, m)
	end
	while not inst.done and spent < 2400 do
		local ch = player.Character
		local hum = ch:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth -- (this one never falls: how long it takes is the question)
		local root = ch:FindFirstChild("HumanoidRootPart")
		local at = root.CFrame.Position
		local room = inst.rooms[inst.at]
		local now = env.now()
		local speed = math.max(hum.WalkSpeed, 1)
		-- who is nearest
		local foe, gap = nil, math.huge
		if room.state == "active" and not room.holdUntil then
			for _, m in room.monsters do
				if D.hpOf(m) > 0 and m.model.PrimaryPart then
					local d = flat(m.model.PrimaryPart.CFrame.Position - at).Magnitude
					if d < gap then
						foe, gap = m, d
					end
				end
			end
		end
		local goal = nil
		if foe then
			local reach = (if class == "ranger" or class == "mage" then 20 else 5.5) + foe.def.size
			local fp = foe.model.PrimaryPart.CFrame.Position
			if gap > reach then
				goal = fp
				out.walk += dt
			else
				out.fight += dt
				local d = flat(fp - at)
				root.CFrame = CF.new(at) * CF.Angles(0, math.atan2(-d.X, -d.Z), 0)
				local aim = { fp.X, fp.Y, fp.Z }
				if now >= swingAt then
					if not firstBlow then
						firstBlow = now
						out.first = now - t0
					end
					if clearedAt then
						table.insert(out.between, now - clearedAt)
						clearedAt = nil
					end
					if inRoom ~= inst.at then
						inRoom, wokeAt = inst.at, now
					end
					if now >= castAt then
						send(player, "skill", { slot = SLOTS[pick], aim = aim })
						pick = pick % #SLOTS + 1
						castAt = now + 1.5
					end
					send(player, "attack", { aim = aim })
					out.blows += 1
					swingAt = now + Feel.blow(ch:GetAttribute("WeaponFamily"), ch:GetAttribute("Combo") or 1, ch:GetAttribute("AttackHaste") or 1).wait + 0.06
				end
			end
		elseif room.state == "active" and room.holdUntil then
			out.wait += dt -- (the boss's name)
		elseif room.state == "active" then
			out.wait += dt
			goal = room.layout.center
			if room.task then
				goal = room.layout.center
			end
		else
			-- on to the next: through the way in, to its middle
			local L = room.layout
			local near = L.near or L.center
			local inside = D.insideRoom(L, at)
			goal = if inside then L.center else near
			if not inside and flat(near - at).Magnitude < 8 then
				goal = L.center
			end
			if inside and flat(L.center - at).Magnitude < 6 then
				goal = nil
				out.wait += dt
			else
				out.walk += dt
			end
		end
		if goal then
			local d = flat(goal - at)
			if d.Magnitude > 0.5 then
				local step = math.min(d.Magnitude, speed * dt)
				root.CFrame = CF.new(at.X + d.Unit.X * step, (room.layout.floorY or at.Y - 3) + 3, at.Z + d.Unit.Z * step) * CF.Angles(0, math.atan2(-d.X, -d.Z), 0)
			end
		end
		local was = inst.at
		local wasState = room.state
		march(dt)
		env.tick(dt)
		for _, c in S.HunterLive.crystals.folder:GetChildren() do
			if c.Name == "ManaCrystal" and c:GetAttribute("Dungeon") == inst.id and not c:GetAttribute("Counted") then
				c:SetAttribute("Counted", true)
				out.crystals += 1
			end
		end
		spent += dt
		if (inst.at ~= was or room.state ~= wasState) and room.state == "cleared" or inst.done then
			clearedAt = env.now()
			local n = 0
			for _, m in room.monsters or {} do
				n += 1
			end
			out.kills += n
			table.insert(out.halls, { kind = room.kind, event = room.event, n = n, took = env.now() - (wokeAt or t0) })
		end
	end
	out.total, out.won = env.now() - t0, inst.state == "won"
	-- (what it gave: every level, chest and crystal is a good moment of its own)
	local Prog, P = S.HunterLive.progress, rig.P
	out.levels = P.levelOf(Prog.xpOf(session)) - P.levelOf(xp0)
	out.chests = #(inst.chests or {})
	D.dealt = dealt
	out.stuck = if inst.done then nil else inst.at
	D.leave(player)
	return out
end

if what == "gate" then
	local ranks = {}
	for i = 2, #process.args do
		table.insert(ranks, tonumber(process.args[i]))
	end
	if #ranks == 0 then
		ranks = { 1, 3, 5 }
	end
	print("rank class     rooms total  fight walk wait | first blow | cleared to the next blow (worst) | kills, presses a kill")
	for _, rank in ranks do
		local ok, o = pcall(run, rank, CLASS[rank])
		if not ok then
			check(false, "the walk ran: " .. tostring(o))
			continue
		end
		local sum, worst = 0, 0
		for _, b in o.between do
			sum += b
			worst = math.max(worst, b)
		end
		local mean = sum / math.max(1, #o.between)
		print(string.format("%s    %-9s %2d    %4ds  %4d %4d %4d | %4.1fs | %4.1fs (%4.1fs) | %d, %.1f", LETTER[rank], o.class, o.rooms, o.total, o.fight, o.walk, o.wait, o.first or -1, mean, worst, o.kills, o.blows / math.max(1, o.kills)))
		for i, r in o.halls do
			print(string.format("      %d %s%s: %d monsters, %ds", i, r.kind, if r.event then " (" .. r.event .. ")" else "", r.n, r.took))
		end
		local good = o.levels + o.chests + o.crystals
		print(string.format("      it gave %d levels, %d chests, %d crystals: %.0f good things in ten minutes of Gates", o.levels, o.chests, o.crystals, good / (o.total + 4) * 600))
		if o.boss.from then
			print(string.format("      the boss: %d Health, %d hits in %ds, the biggest %d", o.boss.hp, o.boss.hits, o.boss.till - o.boss.from, o.boss.most))
		end
		-- (docs/BALANCE.md says minutes; this bot casts badly, never dodges and never falls. A boss that
		-- falls in seconds was never made a boss)
		if o.boss.from then
			check(o.boss.till - o.boss.from >= 45, LETTER[rank] .. ": the boss is a fight, not a speed bump")
		end
		check(o.won, LETTER[rank] .. ": cleared" .. (if o.stuck then " (stuck in room " .. o.stuck .. ")" else ""))
		check((o.first or 99) <= MOST.first, string.format("%s: from GO IN to the first blow in %.1f s (%d at most)", LETTER[rank], o.first or -1, MOST.first))
		check(mean <= MOST.between, string.format("%s: from a cleared hall to the next blow in %.1f s (%d at most)", LETTER[rank], mean, MOST.between))
	end
end
do -- (nothing in the server broke on the way)
	local broke = 0
	for _, w in env.warnings do
		broke += if string.find(w, ":%d+: ") then 1 else 0
	end
	check(broke == 0, string.format("nothing broke in the server on the way (%d)", broke))
end
print(if fails == 0 then "\nplay_pace_check: all ok" else string.format("\nplay_pace_check: %d FAILED", fails))
process.exit(if fails == 0 then 0 else 1)
