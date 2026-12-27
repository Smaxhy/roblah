--[[
	DOES IT DRAG? A Gate walked and fought at a player's own speed, on the real server: a typical
	Hunter runs (never jumps through a wall of time), swings at the weapon's own tempo, casts what is
	ready, and every second is put down as fighting, walking or waiting.
		lune run tests/play_pace_check             E, C and A, one Gate each (about a minute)
		lune run tests/play_pace_check gate 1 3    those ranks only
		lune run tests/play_pace_check boss 1 3    the halls cleared at once, then the boss: how long, what
		                                           mended it, and all it did, ten seconds at a time
		                                           (a gate run prints that too)
		lune run tests/play_pace_check mash 3      the same, by somebody who only presses the one button
		lune run tests/play_pace_check tour 2 1 6  a D-rank Hunter's first to sixth Gate as the city opens them: every hall,
		                                           what it was, and its longest time without a blow, and why
		lune run tests/play_pace_check layouts 1 13  one Gate of every layout: never stuck, every chest pays and shows it, and
		                                           the light in the last hall lets you out
		lune run tests/play_pace_check layouts 1 13 0 6   the same at S rank
		lune run tests/play_pace_check layouts 1,2,3,6,10,12 1 0 1   the six met most, at E: what each is remembered by
		lune run tests/play_pace_check double 4    Double Dungeons: the door pushed, the lamps lit, the bell kept
		lune run tests/play_pace_check story [part 1 2] [id,id]   every Gate of a story, a practice or the Crown
		lune run tests/play_pace_check trials [class]             each class's own three trials
		                                           (these three: what the walker reaches on foot falls fast. They ask
		                                           whether one can be walked, not how hard it is)
		lune run tests/play_pace_check dream       the Gate a child dreams at six (BitLeveling/Dream), each class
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
local Fall = env.Loader.require(env.server.HunterLive.DungeonFall)
local DS = env.Loader.require(env.server.HunterLive.DungeonShow)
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

local dreamXp = 0
local TOUR: any = nil -- (a tour's own dice)
local PLACE: string? = nil
local OPEN: any = nil -- (a story's Gate, a trial, a Double Dungeon: how that one is gone into)
local asks: any = nil -- (and what its room wants done: a goal to walk to, whether to stand still, who may be struck)
local function dreamIn(class: string): any
	local life = rig.dress({ class = class, rank = 1, kind = "typical" })
	life.flags["class_" .. class], life.flags.licensed, life.flags.classKitIssued = nil, nil, nil
	life.form, life.traits, life.gear = nil, {}, {}
	life.age, life.year = 5, 5
	for k in life.stats do
		life.stats[k] = math.min(life.stats[k], 12)
	end
	life.stats[sim.vital] = 60
	life.pending, life.queue, life.scheduled = nil, {}, {}
	env.Loader.ageUp(sim, life)
	local Dream = env.pack.dream
	check(life.pending == Dream.CARD or table.find(life.queue, Dream.CARD), "at six the dream comes: " .. tostring(life.pending) .. " " .. table.concat(life.queue, " "))
	life.pending = Dream.CARD
	dreamXp = S.HunterLive.progress.xpOf(session)
	for i, c in sim.eventsById[Dream.CARD].choices do
		if c.dream == class then
			sim:choose(life, i, nil)
			break
		end
	end
	assert(life.battle and life.battle.dream == class, "no dream")
	S.handlers.hwWalk(player, session, { on = false }) -- (from the life's own screen)
	assert(D.enter(player, session), "never got in")
	return D.of(player)
end
local function goIn(rank: number, class: string): any
	if what == "dream" then
		return dreamIn(class)
	end
	if OPEN then
		return OPEN(rank, class)
	end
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
	if TOUR then
		-- (a place as the city gives them out: the next one of a row that is the same every time)
		inc.dungeon = PLACE or env.Loader.require(env.shared.Games.BitLeveling.DungeonTypes).pick(inc, TOUR)
	end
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

-- (which of their blows a hit came from, read off the line of server/HunterLive/init.luau it was struck on)
local castFrom, actFrom = 0, 0
do
	local n = 0
	for line in string.gmatch(require("@lune/fs").readFile("src/server/HunterLive/init.luau") .. "\n", "(.-)\n") do
		n += 1
		if string.find(line, "local function castAbility", 1, true) then
			castFrom = n
		elseif string.find(line, "function Str.act(", 1, true) then
			actFrom = n
		end
	end
end
local function struckBy(): string
	for at in string.gmatch(debug.traceback(), 'HunterLive/init.luau"%]:(%d+)') do
		local n = tonumber(at) or 0
		if n > actFrom then
			return "plain"
		elseif n > castFrom and n < castFrom + 950 then
			return "moves"
		end
	end
	return "other"
end
local BOSS_ONLY = what == "boss" or what == "mash"
local MASH = what == "mash" -- (the same, by somebody who only ever presses the one button)
local function run(rank: number, class: string): any
	local inst = goIn(rank, class)
	local xp0 = S.HunterLive.progress.xpOf(session)
	local t0 = env.now()
	local out: any = { rank = rank, class = class, rooms = #inst.rooms, fight = 0, walk = 0, wait = 0, blows = 0, kills = 0, between = {}, halls = {}, crystals = 0 }
	local send = env.serverLog.onServer
	local swingAt, castAt, pick, firstBlow = 0, 0, 1, nil
	local readAt: number? = nil
	local tour: any, dry, lastRoom = { rooms = {} }, {}, nil
	local lostFor = 0
	out.tour = tour
	local clearedAt, inRoom, wokeAt = nil, nil, nil
	local beat = 0
	send(player, "sprint", { on = true })
	local SLOTS = { "Q", "E", "R", "G" }
	local dt = 0.1
	local spent = 0
	local boss: any = { hits = 0, most = 0, mended = 0, menders = 0, did = {}, quiet = 0, by = {}, casts = {}, swings = 0 }
	local used = S.HunterLive.progress.used
	S.HunterLive.progress.used = function(who: any, ses: any, ab: any)
		if boss.from then
			boss.casts[ab.slot] = (boss.casts[ab.slot] or 0) + 1
		end
		return used(who, ses, ab)
	end
	out.boss = boss
	local dealt = D.dealt
	D.dealt = function(who: any, amount: number, killed: boolean, m: any)
		if m and m.boss then
			boss.from, boss.name = boss.from or env.now(), inst.boss and inst.boss.name
			boss.till, boss.hits, boss.most, boss.hp = env.now(), boss.hits + 1, math.max(boss.most, amount), m.hum.MaxHealth
			local by = struckBy()
			boss.by[by] = boss.by[by] or { n = 0, sum = 0 }
			boss.by[by].n += 1
			boss.by[by].sum += amount
		end
		return dealt(who, amount, killed, m)
	end
	local seen, lastAt, hpWas, phaseWas = #env.serverLog.one, nil, nil, 1
	local function noted(word: string)
		local t = math.floor((env.now() - boss.from) / 10)
		boss.did[t] = boss.did[t] or {}
		boss.did[t][word] = (boss.did[t][word] or 0) + 1
	end
	-- (a thing that happens: a new phase, a moment to play, more of them, its guard broken. Marks on the
	-- floor and blows are the fight itself and don't count)
	local BIG = { bossPhase = true, bossGame = true, bossOpen = true, bossSummon = true, breakGuard = true, stagger = true }
	while not inst.done and spent < (if asks then 1000 else 2400) and not (boss.from and env.now() - boss.from > 700) do
		if boss.from and inst.boss then
			local m = inst.boss.m
			local hp = D.hpOf(m)
			if hpWas and hp > hpWas + 0.01 then
				boss.mended += hp - hpWas
			end
			hpWas = hp
			local big = inst.boss.phase ~= phaseWas
			if big then
				phaseWas = inst.boss.phase
				noted("PHASE " .. tostring(phaseWas))
			end
			if inst.boss.beat ~= boss.beat then
				boss.beat = inst.boss.beat
				noted("move " .. tostring(inst.boss.lastMove))
			end
			for i = seen + 1, #env.serverLog.one do
				local d = env.serverLog.one[i].data
				local word = type(d) == "table" and (d.fx or (d.cine and "cine") or (type(d.dungeon) == "table" and nil))
				if word and word ~= "dmg" and word ~= "swing" and word ~= "kill" then
					noted(tostring(word) .. (if d.what then ":" .. tostring(d.what) else ""))
					big = big or BIG[word]
				end
			end
			lastAt = lastAt or env.now()
			if big then
				lastAt = env.now()
			end
			boss.quiet = math.max(boss.quiet, env.now() - lastAt)
		end
		seen = #env.serverLog.one
		if BOSS_ONLY and inst.rooms[inst.at].kind ~= "boss" and inst.rooms[inst.at].state == "active" then
			for _, m in table.clone(inst.rooms[inst.at].monsters) do
				if D.hpOf(m) > 0 then
					m.hum.Health = 0
				end
			end
		end
		local ch = player.Character
		local hum = ch:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth -- (this one never falls: how long it takes is the question)
		local root = ch:FindFirstChild("HumanoidRootPart")
		local at = root.CFrame.Position
		local room = inst.rooms[inst.at]
		local now = env.now()
		local speed = math.max(hum.WalkSpeed, 1)
		-- (a power it is offered: a moment to read, then one of the three)
		local powers = S.HunterLive.power.powers
		local offer = powers and powers.view(player)
		if offer and offer.open then
			readAt = readAt or now
			if now - readAt >= 2.5 then
				readAt, out.powers = nil, (out.powers or 0) + 1
				powers.pick(player, (out.powers * 7 + rank) % #offer.open + 1)
			end
		else
			readAt = nil
		end
		local want, only, still = nil, nil, false
		if asks then
			want, only, still = asks(inst, room, at, now)
		end
		-- who is nearest
		local foe, gap = nil, math.huge
		if room.state == "active" and not room.holdUntil then
			for _, m in room.monsters do
				if D.hpOf(m) > 0 and m.model.PrimaryPart and not m.watcher and (only == nil or only(m)) then
					local d = flat(m.model.PrimaryPart.CFrame.Position - at).Magnitude
					-- (who mends the others is seen to first, as any player learns to)
					local mends = table.find(m.def.sp or {}, "heal") and not m.boss
					if mends then
						d -= 1000
					end
					if d < gap then
						foe, gap = m, d
					end
				end
			end
		end
		if gap < 0 then
			gap += 1000
			boss.menders += if room.kind == "boss" then dt else 0
		end
		local goal = nil
		if still or want then
			goal = if still then nil else want
			out.walk += dt
			lostFor = 0
		elseif foe then
			lostFor = 0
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
				if asks and now >= (inst.handAt or 0) then
					-- (reached on foot: it falls fast)
					inst.handAt = now + 0.4
					foe.hum.Health = math.max(0, D.hpOf(foe) - foe.hum.MaxHealth * (if foe.boss then 0.04 else 0.4))
				end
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
					-- (light, light, light, heavy: scaling_check's skilled hands, more or less)
					local family, haste = ch:GetAttribute("WeaponFamily"), ch:GetAttribute("AttackHaste") or 1
					beat = beat % 4 + 1
					local heavy = beat == 4 and not MASH
					send(player, if heavy then "heavy" else "attack", { aim = aim })
					out.blows += 1
					boss.swings += if boss.from and room.kind == "boss" then 1 else 0
					swingAt = now + (if heavy then Feel.heavy(family, ch:GetAttribute("WeaponBase"), haste) else Feel.blow(family, ch:GetAttribute("Combo") or 1, haste)).wait + 0.06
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
			if not inside and flat(near - at).Magnitude < 8 and math.abs(at.Y - 3 - (L.floorY or at.Y - 3)) < 3.5 then
				goal = L.center
			elseif not inside and inst.at > 1 then
				-- (straight through the doorway, not slantwise past the stairs behind it: to the way out of the hall it
				-- is in first, on the line of the next one's way in)
				local off, last = near - L.center, inst.rooms[inst.at - 1].layout
				local n = if math.abs(off.X) > math.abs(off.Z) then V3.new(math.sign(off.X), 0, 0) else V3.new(0, 0, math.sign(off.Z))
				local far = (last.center - near):Dot(n) - (if n.X ~= 0 then last.size.X else last.size.Y) / 2 + 7
				local along = (at - near):Dot(n)
				local side = flat(at - near) - n * along
				if D.insideRoom(last, at) and far > 0 and flat(last.center - L.center).Magnitude > 40 and (along > far + 1.5 or side.Magnitude > 3) then
					goal = near + n * far
				end
			end
			lostFor = if inside then 0 else lostFor + dt
			if lostFor > 45 then
				-- (this walker lost its way: said, and the rest of the Gate is still looked at)
				lostFor = 0
				root.CFrame = CF.new(near.X, L.floorY + 3, near.Z)
				at = root.CFrame.Position
			end
			if inside and flat(L.center - at).Magnitude < 6 then
				goal = nil
				out.wait += dt
			else
				out.walk += dt
			end
		end
		-- (a door hung on two weights: it is solid. Onto the nearer weight, and when the door is up, run)
		local W = inst.show
		if W and W.id == "weights" and not W.done and not W.lock and (W.room.state == "cleared" or W.room.state == "skipped") and not still then
			local q = W.frame:PointToObjectSpace(at)
			if q.Z > -2 and D.insideRoom(W.room.layout, at) or math.abs(q.X) < 11 and math.abs(q.Z) < 9 then
				lostFor = 0
				W.tries = W.tries or 0
				if not W.runs then
					local near = if flat(W.spots[1] - at).Magnitude < flat(W.spots[2] - at).Magnitude then W.spots[1] else W.spots[2]
					goal = near
					if flat(near - at).Magnitude < 1 then
						goal = nil
						W.runs = W.h >= DS.TUNE.weights.one - 0.1
					end
				else
					goal = (W.frame * CF.new(0, 0, if math.abs(q.X) > 6 and q.Z > 9 then 8 else -9)).Position
					local after = at + flat(goal - at).Unit * math.min(flat(goal - at).Magnitude, speed * dt)
					local z = W.frame:PointToObjectSpace(after).Z
					if z < 4.5 and q.Z >= 4.5 and W.h < 5.4 then
						W.tries += 1
						W.runs, goal = false, nil
						if W.tries >= 4 then
							table.insert(out.bad or {}, "the weighted door shut before a runner reached it, " .. W.tries .. " times")
						end
					end
				end
			end
		end
		if goal then
			local d = flat(goal - at)
			local up = d.Magnitude < 3 and math.abs(at.Y - 3 - (room.layout.floorY or at.Y - 3)) > 3.5
			if d.Magnitude > 0.5 or up then
				local step = math.min(d.Magnitude, speed * dt)
				local x, z = at.X + (if step > 0.01 then d.Unit.X * step else 0), at.Z + (if step > 0.01 then d.Unit.Z * step else 0)
				-- (over the floors that are there, down the stairs: the next hall's own height while still in this one is
				-- under the ground, and it was put back up for ever. Where it stands at its goal and the hall is a storey
				-- away, it takes the ramp in one step: whether that can be walked, dungeon_floor_check says)
				local y = Fall.under(Fall.ground(inst), V3.new(x, at.Y + 4, z))
				local floor = room.layout.floorY or at.Y - 3
				if not y or (d.Magnitude < 3 and math.abs(y - floor) > 3.5) then
					y = floor
				end
				root.CFrame = CF.new(x, y + 3, z) * CF.Angles(0, math.atan2(-d.X, -d.Z), 0)
			end
		end
		local was = inst.at
		local wasState = room.state
		-- (the tour: what this second was spent on)
		do
			local r = tour.rooms[inst.at] or { n = 0, spent = {}, dry = 0 }
			tour.rooms[inst.at] = r
			if lastRoom ~= inst.at then
				lastRoom = inst.at
			end
			local st = if foe and gap <= (if class == "ranger" or class == "mage" then 20 else 5.5) + foe.def.size then "fight" elseif foe then "to them" elseif room.state == "active" and room.holdUntil then "scene" elseif room.state == "active" then "nobody" elseif goal == nil then "stands" else "walks on"
			r.spent[st] = (r.spent[st] or 0) + dt
			if st == "fight" then
				dry = {}
			else
				dry[st] = (dry[st] or 0) + dt
				if st == "walks on" and dry[st] > 40 and not r.lost then
					r.lost = string.format("the hall is %s, Gate %s, it stands at %.0f, %.0f of it, going to %s", tostring(room.state), tostring(inst.state), root.CFrame.X - room.layout.center.X, root.CFrame.Z - room.layout.center.Z,
						if goal then string.format("%.0f, %.0f", goal.X - room.layout.center.X, goal.Z - room.layout.center.Z) else "nowhere")
				end
				if st == "nobody" and dry[st] > 12 and not r.told then
					-- (what the hall is waiting for)
					local who = {}
					for _, m in room.monsters or {} do
						if D.hpOf(m) > 0 then
							table.insert(who, string.format("%s%s", tostring(m.def and m.def.name), if m.model.PrimaryPart then "" else " (no body)"))
						end
					end
					r.told = string.format("%d of %d here [%s], task %s, waves %s, game %s", #who, room.total or 0, table.concat(who, ", "), tostring(room.turn and room.turn.id or room.task ~= nil), tostring(room.waves and #room.waves), tostring(inst.game ~= nil))
				end
				local sum = 0
				for _, v in dry do
					sum += v
				end
				if sum > r.dry then
					r.dry, r.why = sum, table.clone(dry)
				end
			end
		end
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
	do
		local W = inst.show
		if W then
			out.show = string.format("%s%s%s", W.id, if W.done then " done" else " NOT DONE",
				(if W.tries then string.format(", %d tries, %d s at it", W.tries + 1, (W.openAt or 0)) else "") .. (if W.crushed then ", " .. W.crushed .. " crushed" else "") .. (if W.jolts then ", " .. W.jolts .. " jolts" else "")
					.. (if W.group and not W.lands then ", never came" else ""))
		end
	end
	-- (what it gave: every level, chest and crystal is a good moment of its own)
	local Prog, P = S.HunterLive.progress, rig.P
	out.levels = P.levelOf(Prog.xpOf(session)) - P.levelOf(xp0)
	out.chests = #(inst.chests or {})
	D.dealt = dealt
	S.HunterLive.progress.used = used
	out.stuck = if inst.done then nil else inst.at
	tour.kind, tour.theme, tour.mood = inst.layout.kind, inst.theme, inst.mood and inst.mood.id
	for i, r in tour.rooms do
		local room = inst.rooms[i]
		r.what = string.format("%s%s%s%s", tostring(inst.layout.rooms[i].shape or room.kind), if room.event then ", " .. tostring(room.event) else "", if room.turn then ", turn " .. tostring(room.turn.id) else "", if room.own then ", own" else "")
		r.size = string.format("%dx%d", room.layout.size.X, room.layout.size.Y)
		r.what ..= if inst.layout.rooms[i].ground then ", " .. inst.layout.rooms[i].ground else ""
		r.n = #(room.monsters or {})
	end
	if what == "dream" then
		return out
	end
	if what == "layouts" or asks then
		out.bad = {}
		if inst.done then
			-- every chest it left: opened, paid, and shown
			local life = env.S.HunterLive.lifeOf and env.S.HunterLive.lifeOf(session) or session.profile.Data.life
			for i, chest in inst.chests or {} do
				local gold, shown, push = life.money, false, S.pushTo
				S.pushTo = function(who: any, data: any, ...: any)
					shown = shown or (type(data) == "table" and type(data.opened) == "table" and (#(data.opened.list or {}) > 0 or (tonumber(data.opened.money) or 0) > 0))
					return push(who, data, ...)
				end
				local ok = D.openChest(chest, player)
				S.pushTo = push
				if not ok or life.money <= gold then
					table.insert(out.bad, string.format("chest %d of %d gave nothing (%s)", i, #inst.chests, tostring(ok)))
				elseif not shown then
					table.insert(out.bad, string.format("chest %d of %d didn't show what it gave", i, #inst.chests))
				end
			end
			-- out through the light in the last hall, on foot
			local gate = inst.exitGate
			local root = player.Character:FindFirstChild("HumanoidRootPart")
			if not gate then
				table.insert(out.bad, "no way out stands in the last hall")
			else
				-- (a step aside first, away from the light into the next Gate, which can stand 18 studs from this one)
				local aside, room_ = V3.new(0, 0, 14), -1
				for _, d in { V3.new(0, 0, 14), V3.new(0, 0, -14), V3.new(14, 0, 0), V3.new(-14, 0, 0) } do
					local least = 99
					for _, l in inst.lights or {} do
						if flat(l.at - gate.CFrame.Position).Magnitude > 3 then
							least = math.min(least, flat(l.at - gate.CFrame.Position - d).Magnitude)
						end
					end
					if least > room_ then
						aside, room_ = d, least
					end
				end
				for _, off in { 1, 0 } do
					root.CFrame = CF.new(gate.CFrame.Position + V3.new(0, -3, 0) + aside * off)
					for _ = 1, 8 do
						env.tick(0.1)
					end
				end
				if D.of(player) ~= nil then
					table.insert(out.bad, "the light in the last hall doesn't let you out")
				end
			end
		end
	end
	D.leave(player)
	return out
end

-- where it went wrong, hall by hall
local function lostOf(o: any): string
	local lost = ""
	for i = 1, o.rooms do
		local r = o.tour.rooms[i]
		if r and (r.lost or r.told) then
			lost ..= string.format("; hall %d (%s): %s", i, tostring(r.what), r.lost or r.told)
		end
	end
	return lost
end
if what == "story" or what == "trials" or what == "double" then
	local BIG = 1e9
	-- WHAT A ROOM ASKS, done on foot: lamps stood by, a ring stood in, a door pushed, a bell kept still for
	asks = function(inst: any, room: any, at: any, now: number): (any, any, boolean)
		if room.state ~= "active" then
			return nil, nil, false
		end
		local T = room.trial
		if T and T.goal == "lamps" then
			S.HunterLive.power.playHelpers.walking[player].dodgeUntil = math.huge -- (never seen: that it can be walked is the question)
			local best, far = nil, BIG
			for _, l in T.lamps do
				local d = flat(l.at - at).Magnitude
				if l.on and d < far then
					best, far = l.at, d
				end
			end
			return best, nil, best ~= nil and far < 3
		elseif T and T.goal == "seals" and T.spot then
			local by = flat(T.spot - at).Magnitude
			return if by > 4 then T.spot else nil, function(m: any): boolean
				return flat(m.model.PrimaryPart.CFrame.Position - T.spot).Magnitude <= T.radius
			end, false
		elseif T and T.goal == "marks" then
			return nil, function(m: any): boolean
				return m == T.mark
			end, false
		elseif T and T.goal == "hold" then
			local c = room.layout.center
			return if flat(c - at).Magnitude > 5 then c else nil, function(m: any): boolean
				return flat(m.model.PrimaryPart.CFrame.Position - at).Magnitude < 7 + m.def.size
			end, false
		elseif T and T.goal == "tend" then
			for _, b in T.beds do
				b.hum.Health = math.max(b.hum.Health, 60) -- (a healer's own work)
			end
		elseif T and T.goal == "guard" then
			T.hp = math.max(T.hp, 40)
		end
		-- (a keeper's other hand goes first)
		if room.hand and D.hpOf(room.hand) > 0 then
			return nil, function(m: any): boolean
				return m == room.hand
			end, false
		end
		if room.waitPush and not room.pushed and (not room.layout.grove or room.huntDone) and room.door then
			local door = room.door.CFrame.Position
			if flat(door - at).Magnitude < 13 then
				check(D.double.push(inst, room, player), "the black door gives way to whoever stands before it")
				return nil, nil, false
			end
			return door, nil, false
		end
		local st = room.rules
		if st and st.phase == "posted" and not room.solved then
			for _, m in room.monsters do
				if D.hpOf(m) > 0 and not m.watcher then
					return nil, nil, false -- (the wardens first)
				end
			end
			if st.bell then
				return nil, nil, true
			end
			local order = room.layout.rules.order or D.double.DOUBLE.lamps
			for _, l in st.lamps do
				if l.id == order[st.lit + 1] and l.flame then
					local p = l.flame.CFrame.Position
					if flat(p - at).Magnitude < 9 then
						D.double.light(inst, room, l.id, player)
						return nil, nil, true
					end
					return p, nil, false
				end
			end
		end
		return nil, nil, false
	end
	local function cleared(life: any)
		life.battle, life.battleWith, life.battleDone, life.pending, life.run = nil, nil, nil, nil, nil
		life.queue, life.scheduled = {}, {}
	end
	-- into the Gate a card's choice opens
	local function byCard(life: any, id: string, index: number): any
		cleared(life)
		local rep, why = sim:forceEvent(life, id)
		assert(rep, id .. ": " .. tostring(why))
		local ok, err = sim:choose(life, index, nil)
		if not life.battle then
			-- (asked for more than this life has: gone into all the same)
			local c = sim.eventsById[id].choices[index]
			local B = env.Loader.require(env.shared.Engine.Battle)
			local list = {}
			for _, h in if type(c.halls) == "table" then c.halls elseif c.halls then { c.halls } else {} do
				local d = B.def(sim, h)
				table.insert(list, { boss = h, kind = (d and d.kind) or "boss" })
			end
			local boss = if type(c.battle) == "table" then c.battle[1] else c.battle
			assert(boss, string.format("%s, choice %d: no Gate (%s)", id, index, tostring(err)))
			table.insert(list, { boss = boss, kind = "boss" })
			B.begin(sim, life, boss, { eventId = id, choice = index, title = sim.eventsById[id].title, stages = list, story = c.story })
			life.pending = nil
		end
		assert(D.enter(player, session), id .. ": never got in")
		return D.of(player)
	end
	local function report(name: string, ok: boolean, o: any)
		if not ok then
			check(false, name .. ": " .. tostring(o))
			return
		end
		check(not o.stuck and o.won and #o.bad == 0, string.format("%s: %s, %s, %d halls in %d s, %d chests%s%s%s", name, tostring(o.tour.theme), tostring(o.tour.kind), o.rooms, o.total, o.chests,
			(if o.stuck then ", STUCK in hall " .. o.stuck elseif not o.won then ", not won" else "") .. lostOf(o), if #o.bad > 0 then ": " else "", table.concat(o.bad, "; ")))
	end
	if what == "story" then
		-- (each Gate a chapter, a story, a practice or the Crown opens, by the first card that does)
		local cards: any = {}
		for id, ev in sim.eventsById do
			for i, c in ev.choices or {} do
				local st = c.story
				if type(st) == "string" and D.storyDefs[st] and (cards[st] == nil or id < cards[st].id) then
					cards[st] = { id = id, i = i }
				end
			end
		end
		local names, some = {}, nil
		for id, def in D.storyDefs do
			if not (def.trial and string.sub(id, 1, 6) == "trial_") and id ~= "practice_dream" then
				table.insert(names, id)
			end
		end
		table.sort(names)
		local part, of = 1, 1
		if process.args[2] == "part" then
			part, of = tonumber(process.args[3]) or 1, tonumber(process.args[4]) or 1
		elseif process.args[2] then
			some = "," .. process.args[2] .. ","
		end
		for k, id in names do
			if some and not string.find(some, "," .. id .. ",", 1, true) or not some and k % of ~= part % of then
				continue
			end
			if not cards[id] then
				check(false, id .. ": no card opens it")
				continue
			end
			OPEN = function(rank: number, class: string): any
				local life = rig.dress({ class = class, rank = rank, kind = "best" })
				life.year, life.age, life.flags.awakened = 8, math.max(life.age, 24), true
				return byCard(life, cards[id].id, cards[id].i)
			end
			D.salt = 900 + k
			report(id, pcall(run, 6, CLASS[(k - 1) % 6 + 1]))
		end
	elseif what == "trials" then
		for _, class in Rig.CLASSES do
			if process.args[2] and process.args[2] ~= class then
				continue
			end
			for tier = 1, 3 do
				OPEN = function(rank: number): any
					local life = rig.dress({ class = class, rank = rank, kind = "best" })
					life.year, life.age, life.flags.awakened = 8, math.max(life.age, 24), true
					life.flags["up_ready_" .. tier] = true
					return byCard(life, "bl_trial_" .. tier, 1)
				end
				D.salt = 950 + tier
				report(class .. " " .. tier, pcall(run, 3 + tier, class))
			end
		end
	else
		for k = 1, tonumber(process.args[2]) or 4 do
			local rank = ({ 2, 3, 5, 1, 4, 6 })[(k - 1) % 6 + 1]
			OPEN = function(_: number, class: string): any
				local life = rig.dress({ class = class, rank = 6, kind = "best" })
				life.year, life.age, life.flags.awakened = 8, math.max(life.age, 24), true
				local _, mode = HW.modeOf(sim, life)
				local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
				inc.n = (HW.state(life).serial or 0) + 1
				inc.rank, inc.readRank, inc.kind = rank, rank, "double"
				cleared(life)
				local id = "hw_double_" .. LETTER[rank]
				id = if sim.eventsById[id] then id else string.lower(id)
				assert(sim.eventsById[id], "no card " .. id)
				HW.queueCard(sim, life, id, inc, "raider")
				sim:advance(life, sim.newReport(), true)
				for i, c in sim.eventsById[id].choices do
					if c.go or c.battle then
						sim:choose(life, i, nil)
						break
					end
				end
				assert(life.battle, "no raid from " .. id)
				assert(D.enter(player, session), "never got in")
				return D.of(player)
			end
			D.salt = 500 + k * 41
			local ok, o = pcall(run, 6, CLASS[(k - 1) % 6 + 1])
			report("double, a " .. LETTER[rank] .. "-rank Gate", ok, o)
		end
	end
	print(if fails == 0 then "\nplay_pace_check " .. what .. ": all ok" else string.format("\nplay_pace_check %s: %d FAILED", what, fails))
	process.exit(if fails == 0 then 0 else 1)
end

if what == "layouts" then
	-- one Gate of every layout, from the way in to the way out
	local Types = env.Loader.require(env.shared.Games.BitLeveling.DungeonTypes)
	local kinds = { "linear", "branch", "descent", "climb", "arena", "maze", "gauntlet", "islands", "rush", "hub", "loop", "field", "shaft" }
	local from, to = tonumber(process.args[2]) or 1, tonumber(process.args[3]) or #kinds
	local SOME = process.args[2] and string.find(process.args[2], ",", 1, true) and "," .. process.args[2] .. "," -- ("1,2,6": these)
	if SOME then
		from, to = 1, #kinds
	end
	for k = from, math.min(to, #kinds) do
		if SOME and not string.find(SOME, "," .. k .. ",", 1, true) then
			continue
		end
		local pick = nil
		for n = 0, #Types.list - 1 do
			local t = Types.list[(n + k * 11 + (tonumber(process.args[4]) or 0) * 7) % #Types.list + 1]
			if not t.breakOnly and table.find(t.layouts or {}, kinds[k]) and (kinds[k] == "rush" or t.ranks[1] <= 4) then
				pick = t
				break
			end
		end
		local S6 = tonumber(process.args[5])
		if S6 then
			for n = 0, #Types.list - 1 do
				local t = Types.list[(n + k * 11 + (tonumber(process.args[4]) or 0) * 7) % #Types.list + 1]
				if not t.breakOnly and table.find(t.layouts or {}, kinds[k]) and t.ranks[#t.ranks] >= S6 and t.ranks[1] <= S6 then
					pick = t
					break
				end
			end
		end
		local rank = if S6 then S6 elseif kinds[k] == "rush" then math.max(5, pick.ranks[1]) else math.max(if kinds[k] == "loop" or kinds[k] == "islands" then 2 else 1, pick.ranks[1])
		TOUR = function(): number
			return 0.5
		end
		PLACE = pick.id
		D.forceLayout, D.salt = kinds[k], 700 + k * 31 + (tonumber(process.args[4]) or 0) * 13
		local ok, o = pcall(run, rank, CLASS[rank])
		if not ok then
			check(false, string.format("%s, %s %s: %s", kinds[k], LETTER[rank], pick.id, tostring(o)))
			continue
		end
		local T, lost = o.tour, ""
		for i = 1, o.rooms do
			local r = T.rooms[i]
			lost ..= if r and r.lost then string.format("; hall %d (%s): %s", i, tostring(r.what), r.lost) elseif r and r.told then string.format("; hall %d (%s): %s", i, tostring(r.what), r.told) else ""
		end
		check(not o.stuck and o.won and T.kind == kinds[k] and #o.bad == 0 and not string.find(o.show or "", "NOT DONE", 1, true), string.format("%s, %s %s: %d halls in %d s, %d chests, %s%s%s%s", tostring(T.kind), LETTER[rank], pick.id, o.rooms, o.total, o.chests, "[" .. (o.show or "nothing of its own") .. "]",
			(if o.stuck then ", STUCK in hall " .. o.stuck elseif not o.won then ", not won" else "") .. lost, if #o.bad > 0 then ": " else "", table.concat(o.bad or {}, "; ")))
	end
	print(if fails == 0 then "\nplay_pace_check layouts: all ok" else string.format("\nplay_pace_check layouts: %d FAILED", fails))
	process.exit(if fails == 0 then 0 else 1)
end
if what == "tour" then
	local rank, from, to = tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 1, tonumber(process.args[4]) or 6
	-- (a walk through the halls: what a Gate asks besides, tests/gate_goals_check does)
	local x = 90 + rank * 7
	for _ = 1, 40 + from * 3 do
		x = (x * 48271) % 2147483647
	end
	TOUR = function(): number
		x = (x * 48271) % 2147483647
		return x / 2147483647
	end
	for k = from, to do
		D.salt = 400 + k * 37
		local ok, o = pcall(run, rank, CLASS[rank])
		if not ok then
			check(false, "the walk ran: " .. tostring(o))
			continue
		end
		local T = o.tour
		print(string.format("%s %d  %s, %s, boss %s%s: %ds (%d fighting, %d walking, %d waiting), %d chests%s", LETTER[rank], k, tostring(T.theme), tostring(T.kind), tostring(o.boss.name), if T.mood then " (" .. T.mood .. ")" else "", o.total, o.fight, o.walk, o.wait, o.chests, if o.stuck then "  STUCK in " .. o.stuck else ""))
		for i = 1, o.rooms do
			local r = T.rooms[i]
			if r then
				local list, why = {}, {}
				for st, v in r.spent do
					table.insert(list, string.format("%s %d", st, v))
				end
				for st, v in r.why or {} do
					table.insert(why, string.format("%s %.1f", st, v))
				end
				table.sort(list)
				table.sort(why)
				print(string.format("      %d %-34s %-9s %2d of them | %-52s | %4.1fs without a blow: %s", i, r.what, r.size, r.n, table.concat(list, ", "), r.dry, table.concat(why, ", ")))
				if r.lost then
					print("          lost its way: " .. r.lost)
				end
				if r.told then
					print("          nobody came: " .. r.told)
				end
			end
		end
	end
	process.exit(0)
end
if what == "gate" or BOSS_ONLY then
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
			print(string.format("      the boss (%s): %d Health, %d hits in %ds, the biggest %d; mended %d%% of itself, %ds spent on its menders; %ds the longest with nothing new", tostring(o.boss.name), o.boss.hp, o.boss.hits, o.boss.till - o.boss.from, o.boss.most, 100 * o.boss.mended / o.boss.hp, o.boss.menders, o.boss.quiet))
			do
				local list, sum = {}, 0
				for _, b in o.boss.by do
					sum += b.sum
				end
				for k, b in o.boss.by do
					table.insert(list, string.format("%s %d%% (%d hits of %d)", k, b.sum / sum * 100, b.n, b.sum / b.n))
				end
				table.sort(list)
				local cast = {}
				for _, slot in { "Q", "E", "R", "T", "G" } do
					table.insert(cast, slot .. " " .. tostring(o.boss.casts[slot] or 0))
				end
				print(string.format("        %d swings; %s; cast %s", o.boss.swings, table.concat(list, ", "), table.concat(cast, ", ")))
			end
			for t = 0, 70 do
				local list = {}
				for w, n in o.boss.did[t] or {} do
					table.insert(list, w .. (if n > 1 then " x" .. n else ""))
				end
				table.sort(list)
				if #list > 0 then
					print(string.format("        %3ds  %s", t * 10, table.concat(list, ", ")))
				end
			end
		end
		-- (docs/BALANCE.md says minutes; this bot casts badly, never dodges and never falls. A boss that
		-- falls in seconds was never made a boss)
		if o.boss.from then
			check(o.boss.quiet <= 30, string.format("%s: something new from the boss at least every 30 seconds (%d at most)", LETTER[rank], o.boss.quiet))
			check(o.boss.till - o.boss.from <= 360, LETTER[rank] .. ": and not a siege, even for this bot")
			-- (45 seconds; the same bot in the same Gate is off by three either way, by what crits and what walks off)
			check(o.boss.till - o.boss.from >= (if rank == 1 then 35 else 42), LETTER[rank] .. ": the boss is a fight, not a speed bump")
		end
		check(o.won, LETTER[rank] .. ": cleared" .. (if o.stuck then " (stuck in room " .. o.stuck .. ")" else ""))
		if BOSS_ONLY then
			continue
		end
		check((o.first or 99) <= MOST.first, string.format("%s: from GO IN to the first blow in %.1f s (%d at most)", LETTER[rank], o.first or -1, MOST.first))
		check(mean <= MOST.between, string.format("%s: from a cleared hall to the next blow in %.1f s (%d at most)", LETTER[rank], mean, MOST.between))
	end
end
if what == "dream" then
	-- (played as turns, by whoever isn't walking: it can't hurt a child of six either)
	for i = 1, 6 do
		local life = sim:newLife({ seed = 900 + i })
		life.age, life.pending = 6, env.pack.dream.CARD
		local was = life.stats[sim.vital]
		sim:choose(life, 1 + i % 3, nil)
		env.Loader.finishBattle(sim, life)
		if not (life.alive and life.battle == nil and life.stats[sim.vital] >= was) then
			check(false, string.format("a dream played as turns: alive %s, Health %s of %s, still dreaming %s", tostring(life.alive), tostring(life.stats[sim.vital]), tostring(was), tostring(life.battle ~= nil)))
		end
	end
	for _, class in { "fighter", "mage", "assassin" } do
		local bar = ""
		local fire = S.HunterLive.progress.used
		local casts = 0
		S.HunterLive.progress.used = function(...)
			casts += 1
			return fire(...)
		end
		local ok, o = pcall(run, 1, class)
		S.HunterLive.progress.used = fire
		if not ok then
			check(false, class .. ": the dream ran: " .. tostring(o))
			continue
		end
		local life = session.profile.Data.life
		for _, slot in { "Q", "E", "R", "T", "G" } do
			bar ..= tostring(player.Character and player.Character:GetAttribute("AbilityId" .. slot)) .. " "
		end
		print(string.format("%s: %ds in all, the first blow at %.1f s, %d monsters, %d blows, %d moves cast; its boss %ds", class, o.total, o.first or -1, o.kills, o.blows, casts, (o.boss.till or 0) - (o.boss.from or 0)))
		check(o.won and o.total >= 25 and o.total <= 90, class .. ": won, in half a minute to a minute and a half")
		check(casts >= 5 and casts / math.max(1, o.total) >= 0.15, string.format("%s: the moves come thick and fast (one in %.1f s)", class, o.total / math.max(1, casts)))
		check(o.kills / math.max(1, o.blows + casts) >= 0.25, string.format("%s: they break like glass, the boss and all (%.1f presses each)", class, (o.blows + casts) / math.max(1, o.kills)))
		for _ = 1, 80 do
			env.tick(0.1)
		end
		check(not D.of(player) and not life.battle and (player.Character == nil or player.Character.Parent == nil), class .. ": and awake by itself, at home")
		check(o.crystals == 0 and S.HunterLive.progress.xpOf(session) == dreamXp and not (life.gear and life.gear.weapon), "nothing in it is kept: " .. o.crystals .. " crystals, " .. (S.HunterLive.progress.xpOf(session) - dreamXp) .. " XP")
		check(HW.playerRank(sim, life) == 0 and life.alive and life.stats[sim.vital] >= 55, "a child again, unhurt")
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
