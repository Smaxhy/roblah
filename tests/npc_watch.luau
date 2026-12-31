--[[
	WHAT THEY DO, IN NUMBERS (tests/npc_rig walks them; this looks). Four times a second every one who
	came in with you and every monster is written down: where, going where, held up by what, facing
	whom. At the end that is a page of plain numbers, the same page before and after a change:

		Watch.gate(R, { rank, class, team, kind, seconds, boss, trace }) -> numbers
		Watch.city(R, { seconds }) -> numbers
		Watch.show(title, numbers)
	Every number says something dumb (or its opposite); tests/npc_sense_check holds them to a limit.
]]
local process = require("@lune/process")
local Watch = {}

local function pct(a: number, b: number): number
	return if b > 0 then 100 * a / b else 0
end
Watch.pct = pct

function Watch.show(title: string, n: any)
	print("\n== " .. title)
	local keys = {}
	for k in n do
		table.insert(keys, k)
	end
	table.sort(keys)
	for _, k in keys do
		local v = n[k]
		if type(v) == "number" then
			print(string.format("  %-34s %s", k, if v == math.floor(v) then tostring(v) else string.format("%.2f", v)))
		elseif type(v) == "string" then
			print(string.format("  %-34s %s", k, v))
		elseif k == "words" then
			for _, w in v do
				print("    said  " .. w)
			end
		end
	end
end

local KEEP_AWAY = { ranged = true, caster = true, healer = true, summoner = true }
local FAR_CLASS = { ranger = true, mage = true, healer = true }

-- (what has been said over somebody's head since it was last asked: server/HunterLive/NpcTalk)
local function ear(R: any): () -> { any }
	local Talk = R.Allies.Talk
	local at = Talk and Talk.count or 0
	return function()
		local out = {}
		if Talk then
			local new = Talk.count - at
			at = Talk.count
			for i = math.max(1, #Talk.log - new + 1), #Talk.log do
				table.insert(out, Talk.log[i])
			end
		end
		return out
	end
end

function Watch.gate(R: any, o: any): any
	local env, D, Npcs, flat = R.env, R.D, R.Npcs, R.flat
	local MonsterAI = Npcs.MonsterAI
	local inst = R.enter(o)
	local dt = 0.125
	local n: any = {}
	local A = { t = 0, still = 0, between = 0, behind = 0, behindN = 0, far = 0, farMost = 0, wall = 0, stack = 0, way = 0, fight = 0, turned = 0, nearFoe = 0, nearFoeT = 0, frozen = 0, shootT = 0, oneFoe = 0, foesT = 0, inMark = 0, marks = 0, marksLeft = 0, tankT = 0, tankBig = 0, tankHas = 0, dealt = 0, dealtAll = 0, bossT = 0, bossNear = 0, casts = 0, hits = 0, ults = 0, ultClash = 0, idleActs = 0, rolls = 0, noRoom = 0 }
	local M = { t = 0, wakeN = 0, wakeAware = 0, stare = 0, stuck = 0, stack = 0, close = 0, ranged = 0, rangedNear = 0, ring = 0, ringT = 0, idle = 0, idleT = 0, unaware = 0, blows = 0, burst = 0, burstMost = 0, behindN = 0, flee = 0, leaders = 0, ranAfter = 0, acts = {} }
	local seenM: { [any]: any } = {}
	local allyS: { [any]: any } = {}
	local kindsCast: { [string]: boolean } = {}
	local acts: { [string]: number } = {}
	local logAt = #env.serverLog.all
	local oneAt = #env.serverLog.one
	local heard = ear(R)
	local words: { string } = {}
	local t0 = env.now()
	local said: { [string]: number } = {}
	local lines, linesTwice, lineAt, tooSoon = 0, 0, {}, 0
	local ultTimes: { number } = {}
	local hitsAt = #R.hits
	local lowSince, healT, healN = nil, 0, 0
	local healWas = nil
	local zoneSeen: { [any]: any } = {}
	local hurtMarks, hurtAll = 0, 0
	local realHurt = R.Allies.hurt
	R.Allies.hurt = function(r: any, amount: number)
		local took = realHurt(r, amount)
		if took > 0 and r.ally then
			hurtAll += 1
			if env.now() - (r._inZone or -9) < 0.6 then
				hurtMarks += 1
			end
		end
		return took
	end
	R.resetCost()
	local lastTrace = 0
	local downAt: { [any]: number } = {}
	local downN, upT, upN = 0, 0, 0
	local mostMonsters = 0
	local roomSeconds = {}
	local wakes: { [number]: any } = {}
	-- (o.stops: the Hunter stands this long after every hall, as people do: loot, a look round, a breath)
	local stood: any = { till = 0 }
	local spent = R.walk(inst, {
		seconds = o.seconds or 300, dt = dt, boss = o.boss, keep = o.keep, keepTo = o.keepTo,
		hold = o.hold or (o.stops and function(_inst: any, room: any, now: number)
			if room.state == "active" then
				stood.fought = true
			elseif stood.fought then
				stood.fought, stood.till = false, now + o.stops
			end
			return if now < stood.till then "still" else nil
		end),
		onStep = function(now: number, _dt: number, room: any)
			local me = R.me
			local ch = R.player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if not root then
				return nil
			end
			local host = root.CFrame.Position
			local hlook = root.CFrame.LookVector
			local foes = {}
			for _, m in Npcs.monsters do
				if m.dungeon == inst.id and m.hum.Health > 0 and m.model.PrimaryPart then
					table.insert(foes, m)
				end
			end
			-- (a film of a hall: PACK=<file>. tools/front/pack draws it)
			if o.film and not o.film.done then
				local F = o.film
				if not F.at and inst.at >= (F.hall or 1) and room.state == "active" and #foes >= (F.least or 4) then
					F.at, F.frames, F.ids, F.folk = now, {}, { n = 0, of = {}, what = {} }, { n = 0, of = {}, what = {} }
				end
				if F.at then
					local spot = F.mid or host
					local f = Watch.moment(R, spot, 90, now - F.at, F.folk, inst.allies or {})
					f.me = { host.X, host.Y, host.Z, math.atan2(-hlook.X, -hlook.Z) }
					f.pack = Watch.pack(R, spot, 90, F.ids, foes)
					table.insert(F.frames, f)
					if now - F.at > (F.seconds or 14) then
						F.done = true
						local fs, serde = require("@lune/fs"), require("@lune/serde")
						fs.writeFile(F.path, serde.encode("json", { at = { host.X, host.Y, host.Z }, what = F.folk.what, kinds = F.ids.what, frames = F.frames, parts = Watch.street(R, host, 60, inst.layout and inst.layout.model) }))
						print("film: " .. F.path)
					end
				end
			end
			mostMonsters = math.max(mostMonsters, #foes)
			roomSeconds[inst.at] = (roomSeconds[inst.at] or 0) + dt

			-- ── what the server said ──
			for i = logAt + 1, #env.serverLog.all do
				local e = env.serverLog.all[i]
				if e.fx == "ability" and e.npc then
					A.casts += 1
					local id = e.ability or e.id or (e.ab and e.ab.id)
					if id then
						kindsCast[tostring(id)] = true
					end
				end
			end
			logAt = #env.serverLog.all
			for _, e in heard() do
				lines += 1
				if said[e.line] then
					linesTwice += 1
				end
				said[e.line] = now
				for _, t in lineAt do
					if now - t < 11.9 then
						tooSoon += 1
						break
					end
				end
				table.insert(lineAt, now)
				table.insert(words, string.format("%.0f s %s (%s): %s", now - t0, tostring(e.who and e.who.class), tostring(e.when), e.line))
			end

			-- ── marked ground ──
			for _, z in MonsterAI.zones do
				if not zoneSeen[z] then
					zoneSeen[z] = { at = now, who = {} }
				end
			end

			-- (who takes the monsters down: all of it, and what those beside you do of it)
			for _, m in Npcs.monsters do
				if m.dungeon == inst.id then
					local h = math.max(0, D.hpOf(m))
					if m._hp and h < m._hp then
						A.dealtAll += m._hp - h
					end
					m._hp = h
				end
			end
			-- ── those who came with you ──
			local allies = {}
			for _, r in inst.allies or {} do
				if r.model and r.model.Parent and r.hum.Health > 0 then
					table.insert(allies, r)
				end
			end
			for i, r in allies do
				local s = allyS[r]
				if not s then
					s = { still = 0, wall = 0, froze = 0, ults = r.ults or 0 }
					allyS[r] = s
				end
				if r.knocked then
					if not downAt[r] then
						downAt[r] = now
						downN += 1
					end
					continue
				elseif downAt[r] then
					upT += now - downAt[r]
					upN += 1
					downAt[r] = nil
				end
				local p = R.at(r)
				local look = r.model.PrimaryPart.CFrame.LookVector
				A.t += dt
				local gap = flat(p - host).Magnitude
				local nearest, nd = nil, math.huge
				local n40 = 0
				for _, m in foes do
					local d = flat(R.at(m) - p).Magnitude
					if d < 40 then
						n40 += 1
					end
					if d < nd then
						nearest, nd = m, d
					end
				end
				local inFight = nearest ~= nil and nd < 60 and room.state == "active"
				-- (going somewhere and getting nowhere)
				if (r._want or 0) > 0.05 and (r._moved or 0) < r._want * 0.25 then
					s.wall += dt
					if s.wall >= 1 then
						A.wall += dt
					end
				else
					s.wall = 0
				end
				-- (on top of each other, or of you)
				if gap < 2.2 then
					A.stack += dt
				else
					for k = i + 1, #allies do
						if not allies[k].knocked and flat(R.at(allies[k]) - p).Magnitude < 2.2 then
							A.stack += dt
							break
						end
					end
				end
				-- (in the way of where you walk)
				if me.goal and me.moved > 0 and gap < 4.5 and gap > 0.1 then
					local way = flat(me.goal - host)
					if way.Magnitude > 1 and way.Unit:Dot(flat(p - host).Unit) > 0.75 then
						A.way += dt
					end
				end
				A.farMost = math.max(A.farMost, gap)
				if room.kind == "boss" and room.state == "active" then
					A.bossT += dt
					if gap <= 45 then
						A.bossNear += dt
					end
				end
				-- (left behind: far off, and it hasn't got away from one spot)
				if gap > 55 and s.leftAt and flat(p - s.leftAt).Magnitude < 9 then
					s.left += dt
					A.leftMost = math.max(A.leftMost or 0, s.left)
				else
					s.left, s.leftAt = 0, p
				end
				if gap > 45 then
					A.far += dt
				end
				if r.model:GetAttribute("ActionPose") == "roll" and r.model:GetAttribute("ActionAt") ~= s.rollAt then
					s.rollAt = r.model:GetAttribute("ActionAt")
					A.rolls += 1
				end
				if (r.ults or 0) > s.ults then
					s.ults = r.ults
					A.ults += 1
					for _, t in ultTimes do
						if now - t < 3 then
							A.ultClash += 1
							break
						end
					end
					table.insert(ultTimes, now)
				end
				local hurtZone = false
				for z, q in zoneSeen do
					if z.untilT >= now and MonsterAI.dangerAt then
						local flatOff = flat(p - z.at)
						local inside = false
						if z.shape == "circle" then
							inside = flatOff.Magnitude <= z.r
						elseif z.shape == "line" and z.dir then
							local along = flatOff:Dot(z.dir)
							inside = along >= 0 and along <= z.len and (flatOff - z.dir * along).Magnitude <= z.r
						elseif z.shape == "cone" and z.dir then
							inside = flatOff.Magnitude <= z.len and (flatOff.Magnitude < 2 or flatOff.Unit:Dot(z.dir) >= math.cos(math.rad(z.angle or 60)))
						end
						if inside then
							hurtZone = true
							if not q.who[r] then
								q.who[r] = "in"
								A.marks += 1
							end
						elseif q.who[r] == "in" then
							q.who[r] = "out"
							A.marksLeft += 1
						end
					end
				end
				if hurtZone then
					A.inMark += dt
					r._inZone = now
				end
				if not inFight then
					-- between fights: does anybody do anything?
					A.between += dt
					if me.moved == 0 then
						if (r._moved or 0) < 0.02 then
							local act = r.model:GetAttribute("Doing")
							if act then
								A.idleActs += dt
								acts[act] = (acts[act] or 0) + dt
							else
								A.still += dt
							end
						end
					else
						A.behindN += dt
						A.behind += gap * dt
					end
				else
					A.fight += dt
					local t = r.focus
					if t and t.model and t.model.Parent and t.model.PrimaryPart then
						local to = flat(R.at(t) - p)
						if to.Magnitude > 1 and to.Magnitude < 40 and look:Dot(to.Unit) < 0 and (r._moved or 0) < 0.02 then
							A.turned += dt
						end
					end
					if FAR_CLASS[r.class or ""] then
						A.nearFoeT += dt
						if nd < 9 then
							A.nearFoe += dt
						end
					end
					A.shootT += dt
					if (r._moved or 0) < 0.02 then
						s.froze += dt
						if s.froze > 3 then
							A.frozen += dt
						end
					else
						s.froze = 0
					end
					if r.class == "tanker" then
						A.tankT += dt
						local big, bh = nil, 0
						for _, m in foes do
							-- (one that sleeps is after nobody, and is left to sleep: it isn't anybody's to hold)
							if m.unaware ~= true and m.hum.MaxHealth > bh and flat(R.at(m) - host).Magnitude < 45 then
								big, bh = m, m.hum.MaxHealth
							end
						end
						if big then
							A.tankBig += dt
							-- (of several as big as the biggest any one will do: which of them stood first in the list
							-- was chance, and counted against a Tanker who had its twin)
							for _, m in foes do
								if m.unaware ~= true and m.hum.MaxHealth >= bh * 0.98 and flat(R.at(m) - host).Magnitude < 45 and ((m.target or m._after) == r or (m.mind and m.mind.target == r)) then
									A.tankHas += dt
									break
								end
							end
						end
					end
				end
			end
			local up3 = 0
			for _, m in foes do
				if (m.target or m._after) and flat(R.at(m) - host).Magnitude < 60 then
					up3 += 1
				end
			end
			if #allies >= 2 and up3 >= 3 then
				local f, same, any = nil, true, 0
				for _, r in allies do
					if r.focus and not r.knocked and r.focus.hum.Health > 0 then
						any += 1
						if f == nil then
							f = r.focus
						elseif f ~= r.focus then
							same = false
						end
					end
				end
				if any >= 2 then
					A.foesT += dt
					if same then
						A.oneFoe += dt
					end
				end
			end
			-- (how long you stay low with a healer beside you)
			local healer = nil
			for _, r in allies do
				healer = if r.class == "healer" and not r.knocked then r else healer
			end
			if healer and hum then
				local f = hum.Health / hum.MaxHealth
				if f < 0.5 and not lowSince then
					lowSince = now
					healWas = f
				elseif lowSince and f > (healWas or 0) + 0.05 then
					healT += now - lowSince
					healN += 1
					lowSince = nil
				elseif lowSince then
					healWas = math.min(healWas or 1, f)
				end
			end

			-- ── the monsters ──
			local perTarget: { [any]: { any } } = {}
			for _, m in foes do
				local s = seenM[m]
				local p = R.at(m)
				local d = flat(p - host).Magnitude
				if not s then
					s = { born = now, stare = 0, stuck = 0, from = p, room = inst.at }
					seenM[m] = s
					if not m.boss and not m.mid and not m.summoned then
						M.wakeN += 1
					end
				end
				if m.boss or m.mid then
					continue
				end
				M.t += dt
				if not s.aware and (m.target or (m._moved or 0) > 0.02) and not m.unaware then
					s.aware = now
					if m.summoned then
						continue
					end
					M.awareSum = (M.awareSum or 0) + now - s.born
					M.awareN = (M.awareN or 0) + 1
					if now - s.born <= 1.01 then
						M.wakeAware += 1
					end
				end
				if m.unaware then
					M.unaware += dt
				end
				if m.act then
					M.acts[tostring(m.act)] = (M.acts[tostring(m.act)] or 0) + dt
				end
				local moved = m._moved or 0
				local busy = now < (m.busyUntil or 0) or m.model:GetAttribute("Charging") or m.model:GetAttribute("Casting") or (m.stunUntil or 0) > now
				if m.target then
					local tr = nil
					if type(m.target) == "table" and rawget(m.target, "model") then
						tr = R.at(m.target)
					else
						tr = host
					end
					local td = tr and flat(tr - p).Magnitude or d
					if moved < 0.02 and not busy and td > (m.def.reach or 6) + 3 then
						s.stare += dt
						if s.stare >= 1.5 then
							M.stare += dt
						end
					else
						s.stare = 0
					end
					if (m._want or 0) > 0.05 and moved < m._want * 0.25 and not busy then
						s.stuck += dt
						if s.stuck >= 1.5 then
							M.stuck += dt
						end
					else
						s.stuck = 0
					end
					if KEEP_AWAY[m.def.beh] then
						M.ranged += dt
						if td < 8 then
							M.rangedNear += dt
						end
					end
					-- (did it back off?)
					if td > (s.closest or td) + 9 and (s.closest or 99) < 20 then
						M.flee += 1
						s.closest = td
					end
					s.closest = math.min(s.closest or td, td)
					local list = perTarget[m.target]
					if not list then
						list = {}
						perTarget[m.target] = list
					end
					table.insert(list, { m = m, p = p, d = td, to = tr })
				else
					M.idleT += dt
					if moved < 0.02 and not m.act then
						M.idle += dt
						if process.env.WHO then
							M.who = M.who or {}
							local k = string.format("%s wave %s boss %s inert %s aware %s born %.0f", tostring(m.kind), tostring(m.wave), tostring(m.boss), tostring((m.inertUntil or 0) > os.clock()), tostring(m.unaware), m.formation and (m.formation.born or 0) or -1)
							M.who[k] = (M.who[k] or 0) + dt
						end
					end
				end
				for _, q in foes do
					if q ~= m and not q.boss and flat(R.at(q) - p).Magnitude < 1.5 + 0.6 * ((m.def.size or 1) + (q.def.size or 1)) then
						M.stack += dt
						break
					end
				end
			end
			for _, list in perTarget do
				local near = {}
				for _, q in list do
					if q.d < 16 and q.d > 0.5 and q.to then
						local off = flat(q.p - q.to)
						table.insert(near, math.atan2(off.X, off.Z))
					end
				end
				if #near >= 3 then
					table.sort(near)
					local gapMost = near[1] + 2 * math.pi - near[#near]
					for k = 2, #near do
						gapMost = math.max(gapMost, near[k] - near[k - 1])
					end
					M.ringT += dt
					if gapMost > math.rad(240) then
						M.ring += dt -- (all of them on one side)
					end
				end
			end
			-- ── their blows ──
			for i = hitsAt + 1, #R.hits do
				local h = R.hits[i]
				if h.kind == "player" then
					M.blows += 1
					M.weight = (M.weight or 0) + (h.dmg or 0)
					local k = 0
					for j = i, math.max(1, i - 30), -1 do
						local q = R.hits[j]
						if h.t - q.t > 1 then
							break
						end
						if q.kind == "player" then
							k += 1
						end
					end
					M.burstMost = math.max(M.burstMost, k)
					if k > 3 then
						M.burst += 1
					end
					local mp = R.at(h.m)
					if mp and flat(mp - host).Magnitude > 0.5 and hlook:Dot(flat(mp - host).Unit) < -0.3 then
						M.behindN += 1
					end
				end
			end
			hitsAt = #R.hits
			-- (a leader down: does anybody care?)
			for m, s in seenM do
				if m.def.beh == "leader" and not m.boss and not s.fell and (m.hum.Health <= 0 or not m.model.Parent) then
					s.fell = now
					M.leaders += 1
				end
				if s.fell and now - s.fell < 4 then
					for _, q in foes do
						if not q.boss and (q.shakenUntil or q.scatterUntil) and not (s.ran and s.ran[q]) then
							s.ran = s.ran or {}
							s.ran[q] = true
							M.ranAfter += 1
						end
					end
				end
			end

			if o.trace and now - lastTrace >= (if type(o.trace) == "number" then o.trace else 1) then
				lastTrace = now
				local bits = {}
				for _, r in allies do
					local p = R.at(r)
					local t = r.focus
					table.insert(bits, string.format("%s %s d%.0f %s%s%s hp%d", string.sub(r.model.Name, 1, 4), string.sub(r.class or "?", 1, 2), flat(p - host).Magnitude,
						if r.knocked then "DOWN " elseif (r._moved or 0) > 0.02 then "mv " else "-- ", if t and t.hum.Health > 0 then string.format("->%s%.0f", string.sub(t.kind, 1, 6), flat(R.at(t) - p).Magnitude) else "", if r._wall then " WALL" else "", 100 * r.hum.Health / r.hum.MaxHealth))
				end
				local mb = {}
				for k, m in foes do
					if k <= 7 then
						table.insert(mb, string.format("%s%s%.0f%s%s%s", string.sub(m.kind, 1, 7), if m.target then (if type(m.target) == "table" and rawget(m.target, "model") then "@a" else "@") else "?", flat(R.at(m) - host).Magnitude, if (m._moved or 0) > 0.02 then "~" else "-",
							if m.model:GetAttribute("Charging") or m.model:GetAttribute("Casting") then "!" else "", if m.act then "[" .. tostring(m.act) .. "]" else ""))
					end
				end
				print(string.format("%5.1f r%d %s %s| %s | %s", now % 10000, inst.at, string.sub(room.state, 1, 3), if me.fighting then "F" elseif me.moved > 0 then "w" else ".", table.concat(bits, "; "), table.concat(mb, " ")))
			end
			return nil
		end,
	})
	R.Allies.hurt = realHurt
	local cost = R.cost()
	n.seconds = spent
	n.host_in_walls_s = R.me.inWall or 0
	n.host_no_way = R.me.noWay or 0
	n.done = if inst.done then "yes, " .. tostring(inst.outcome) else "no, hall " .. inst.at .. " of " .. #inst.rooms
	n.most_monsters = mostMonsters
	n.cost_ms_monsters = 1000 * (cost.monsters or 0)
	n.cost_ms_allies = 1000 * (cost.allies or 0)
	if A.t > 0 then
		n.a_01_still_between_pct = pct(A.still, A.still + A.idleActs)
		n.a_02_seconds_between = A.between
		n.a_31_acts = (function()
			local list = {}
			for id, t in acts do
				table.insert(list, string.format("%s %.0f s", id, t))
			end
			table.sort(list)
			return table.concat(list, ", ")
		end)()
		n.a_03_gap_walking = if A.behindN > 0 then A.behind / A.behindN else 0
		n.a_04_gap_most = A.farMost
		n.a_05_far_pct = pct(A.far, A.t)
		n.a_05b_left_s = A.leftMost or 0
		n.a_06_wall_pct = pct(A.wall, A.t)
		n.a_07_on_each_other_pct = pct(A.stack, A.t)
		n.a_08_in_your_way_s_per_min = 60 * A.way / math.max(1, spent)
		n.a_09_rooted_in_fight_pct = pct(A.frozen, A.shootT)
		n.a_10_shooters_in_melee_pct = pct(A.nearFoe, A.nearFoeT)
		n.a_11_all_on_one_pct = pct(A.oneFoe, A.foesT)
		n.a_12_tank_has_big_one_pct = pct(A.tankHas, A.tankBig)
		n.a_13_marks_met = A.marks
		n.a_14_marks_left_pct = pct(A.marksLeft, A.marks)
		n.a_15_hurt_in_marks = hurtMarks
		n.a_16_hurt_all = hurtAll
		n.a_17_rolls = A.rolls
		n.a_29_share_of_damage_pct = (function()
			local k = 0
			for _, r in inst.allies or {} do
				k += r.dealt or 0
			end
			return pct(math.min(k, A.dealtAll), A.dealtAll)
		end)()
		n.a_30_there_for_boss_pct = if A.bossT > 0 then pct(A.bossNear, A.bossT) else "no boss met"
		n.a_18_lines = lines
		n.a_19_lines_twice = linesTwice
		n.a_20_lines_too_soon = tooSoon
		n.words = words
		n.a_21_moves_seen = (function()
			local k = 0
			for _ in kindsCast do
				k += 1
			end
			return k
		end)()
		n.a_22_casts = A.casts
		n.a_23_ultimates = A.ults
		n.a_24_ults_within_3s = A.ultClash
		n.a_25_downs = downN
		n.a_26_up_after_s = if upN > 0 then upT / upN else 0
		n.a_27_low_till_healed_s = if healN > 0 then healT / healN else 0
		n.a_28_turned_away_pct = pct(A.turned, A.fight)
	end
	n.m_01_aware_in_1s_pct = pct(M.wakeAware, M.wakeN)
	n.m_02_monsters = M.wakeN
	n.m_03_aware_after_s = if (M.awareN or 0) > 0 then M.awareSum / M.awareN else 0
	n.m_04_unaware_s_each = M.unaware / math.max(1, M.wakeN)
	n.m_05_blows_on_you_per_min = 60 * M.blows / math.max(1, spent)
	n.m_05b_their_damage_on_you_per_min = 60 * (M.weight or 0) / math.max(1, spent)
	n.m_05c_kills = M.wakeN - (function()
		local left = 0
		for m in seenM do
			left += if m.hum.Health > 0 and m.model.Parent then 1 else 0
		end
		return left
	end)()
	n.m_06_most_in_1s = M.burstMost
	n.m_07_more_than_3_pct = pct(M.burst, M.blows)
	n.m_08_from_behind_pct = pct(M.behindN, M.blows)
	n.m_09_stare_pct = pct(M.stare, M.t)
	n.m_10_stuck_pct = pct(M.stuck, M.t)
	n.m_11_on_each_other_pct = pct(M.stack, M.t)
	n.m_12_one_side_pct = pct(M.ring, M.ringT)
	n.m_13_shooters_in_melee_pct = pct(M.rangedNear, M.ranged)
	n.m_14_backs_off = M.flee
	n.m_15_idle_nothing_pct = pct(M.idle, M.idleT)
	for who, t in M.who or {} do
		print(string.format("  IDLE %.0f s  %s", t, who))
	end
	n.m_16_leaders_fell = M.leaders
	n.m_17_ran_after = M.ranAfter
	local Pack = MonsterAI.Pack
	if Pack then
		local c = {}
		for k, v in Pack.count do
			table.insert(c, k .. " " .. v)
		end
		table.sort(c)
		n.m_19_pack = table.concat(c, ", ")
	end
	local acts = {}
	for k, v in M.acts do
		table.insert(acts, string.format("%s %.0fs", k, v))
	end
	table.sort(acts)
	n.m_18_acts = if #acts > 0 then table.concat(acts, ", ") else "none"
	pcall(function()
		D.leave(R.player)
	end)
	return n
end

-- ══ WHAT IT COSTS ══
-- 60 of the street's people and 40 monsters round one Hunter, four Hunters on their side: real
-- milliseconds of this machine for each second of the game (only good for before against after)
function Watch.load(R: any, o: any): any
	local env, Npcs, V3, CF = R.env, R.Npcs, R.V3, R.CF
	local Map = env.Loader.require(env.server.HunterLive.Map)
	R.rig.dress({ class = "fighter", rank = 3 })
	local root = R.rig.player.Character:FindFirstChild("HumanoidRootPart")
	local at = V3.new(8, 3.7, 40)
	root.CFrame = CF.new(at)
	local hum = R.rig.player.Character:FindFirstChildOfClass("Humanoid")
	local near = {}
	for i, p in Map.waypoints do
		if (p - at).Magnitude < 420 then
			table.insert(near, i)
		end
	end
	for k, c in Npcs.civilians do
		local i = near[(k * 7) % #near + 1]
		c.wp, c.target = i, nil
		c.model.PrimaryPart.CFrame = CF.new(Map.waypoints[i] + V3.new(0, 3, 0))
	end
	local Monsters = Npcs.Monsters
	local kinds = {}
	for r = 2, 3 do
		for _, k in Monsters.KINDS[r] do
			table.insert(kinds, k)
		end
	end
	for k = 1, 40 do
		local a = k * 2.4
		local m = Npcs.spawnMonster(3, at + V3.new(math.cos(a) * (12 + k), 0, math.sin(a) * (12 + k)), 9000 + k // 8, kinds[(k * 5) % #kinds + 1], true)
		m.hum.MaxHealth, m.hum.Health = 1e9, 1e9
		m.def = table.clone(m.def)
		m.def.dmg = 0
	end
	for k, class in { "tanker", "healer", "ranger", "assassin" } do
		local r = Npcs.responder("hunter", at + V3.new(k * 3, 0, 4), at)
		r.fighter, r.rank = true, 3
		Npcs.dressAlly(r, 3, class)
		r.hum.MaxHealth, r.hum.Health = 1e9, 1e9
	end
	R.resetCost()
	local spent = 0
	while spent < (o.seconds or 30) do
		hum.Health = hum.MaxHealth
		R.tick(0.25, true)
		spent += 0.25
	end
	local cost = R.cost()
	local n: any = { people = #Npcs.civilians, monsters = #Npcs.monsters, hunters = #Npcs.responders }
	n.ms_people = 1000 * (cost.civilians or 0)
	n.ms_monsters = 1000 * (cost.monsters or 0)
	n.ms_hunters = 1000 * (cost.allies or 0)
	n.ms_all = n.ms_people + n.ms_monsters + n.ms_hunters
	return n
end

-- ══ WRITTEN DOWN, TO BE FILMED ══ (tools/front/npcs play <file>)
-- a moment of the people round a spot: where each stands, which way it looks, what it is doing
local function moment(R: any, at: any, far: number, t: number, ids: any, list: { any }): any
	local who = {}
	for _, c in list do
		local root = c.model.PrimaryPart
		local p = root and R.at(c)
		if p and R.flat(p - at).Magnitude < far then
			local id = ids.of[c]
			if not id then
				ids.n += 1
				id = ids.n
				ids.of[c] = id
				ids.what[id] = { hunter = c.class or (c.kind == "hunter" and "fighter") or nil, name = c.model.Name, rank = c.rank }
			end
			local look = root.CFrame.LookVector
			local g = function(k: string)
				return c.model:GetAttribute(k)
			end
			local eye = g("LookAt")
			who[tostring(id)] = {
				at = { p.X, p.Y, p.Z },
				yaw = math.atan2(-look.X, -look.Z),
				doing = g("Doing"),
				k = g("DoingK"),
				seat = g("SeatY"),
				since = g("DoingAt") and (R.env.now() - g("DoingAt")),
				pose = g("ActionPose"),
				ago = g("ActionAt") and (R.env.now() - g("ActionAt")),
				hands = g("Hands"),
				eye = if typeof(eye) == "Vector3" then { eye.X, eye.Y, eye.Z } else nil,
				state = c.state,
				says = g("Say"),
			}
		end
	end
	return { t = t, who = who }
end
-- (the street itself: every part near it, as it stands)
local function street(R: any, at: any, far: number, whole: any?): { any }
	local out = {}
	local function take(d: any)
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			local p, s = d.CFrame.Position, d.Size
			local off = R.flat(p - at)
			local half = math.max(s.X, s.Z) / 2
			if off.Magnitude - half < far then
				local cf = { d.CFrame:GetComponents() }
				local shape = "Block"
				pcall(function()
					shape = d.Shape.Name
				end)
				table.insert(out, { s = { s.X, s.Y, s.Z }, cf = cf, c = { d.Color.R, d.Color.G, d.Color.B }, m = d.Material.Name, shape = shape, tr = d.Transparency })
			end
		end
	end
	if whole then
		for _, d in whole:GetDescendants() do
			take(d)
		end
		return out
	end
	for _, top in R.env.workspace:GetChildren() do
		if top.Name == "BitLevelingLive" then
			for _, f in top:GetChildren() do
				if f.Name ~= "LiveNPCs" and f.Name ~= "Traffic" then
					take(f)
					for _, d in f:GetDescendants() do
						take(d)
					end
				end
			end
		end
	end
	return out
end
Watch.moment, Watch.street = moment, street
-- (the monsters of a hall at that moment: where, turned how, at what)
local function pack(R: any, at: any, far: number, ids: any, list: { any }): any
	local out = {}
	for _, m in list do
		local root = m.model and m.model.PrimaryPart
		if root and R.flat(root.CFrame.Position - at).Magnitude < far then
			local id = ids.of[m]
			if not id then
				ids.n += 1
				id = ids.n
				ids.of[m] = id
				ids.what[id] = { kind = m.kind, size = m.model:GetAttribute("Size"), elite = m.elite == true, name = m.def.name }
			end
			local g = function(k: string)
				return m.model:GetAttribute(k)
			end
			local p, look = root.CFrame.Position, root.CFrame.LookVector
			out[tostring(id)] = {
				at = { p.X, p.Y, p.Z }, yaw = math.atan2(-look.X, -look.Z), low = p.Y - (m.hum.HipHeight or 2) - root.Size.Y / 2,
				act = g("PackAct"), since = g("PackAt") and (R.env.now() - g("PackAt")), feint = g("Feint"), eyes = g("Eyes") ~= nil,
				charging = g("Charging"), time = g("BlowTime"), out = g("BlowOut"), casting = g("Casting"), special = g("Special"), hurt = m.hum.Health / math.max(1, m.hum.MaxHealth),
			}
		end
	end
	return out
end
Watch.pack = pack

-- ══ THE CITY ══
-- A day of it (24 minutes), somebody standing in it and walking now and then: morning, noon, an hour of
-- rain, a Gate opening down the street, evening, night. o: { seconds, trace }
function Watch.city(R: any, o: any): any
	local env, Npcs, flat, V3, CF, S = R.env, R.Npcs, R.flat, R.V3, R.CF, R.S
	local Map = env.Loader.require(env.server.HunterLive.Map)
	local City = env.Loader.require(env.server.HunterLive.CityLife)
	R.rig.dress({ class = "fighter", rank = 3 })
	local player = R.rig.player
	-- (out in the city as a player is: walking it, and not in their rooms)
	local out = S.handlers.hwWalk(player, R.rig.session, { on = true })
	assert(out and out.ok, "never got out into the city: " .. tostring(out and out.error))
	if S.leaveResidence then
		pcall(S.leaveResidence, player)
	end
	player.Character:SetAttribute("AtHome", nil)
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	R.clearSolids()
	for _, d in env.workspace:FindFirstChild("BitLevelingLive"):GetChildren() do
		if d.Name ~= "LiveNPCs" and d.Name ~= "Traffic" then
			R.solid(d)
		end
	end
	R.groundAt = nil
	-- (where the player goes: a busy plaza, a street, a shopping street, home, the park)
	local stops = { V3.new(8, 3.7, 40), Map.waypoints[60] or V3.new(0, 3.7, 0), V3.new(20, 3.7, 90) }
	for _, id in { "market", "downtown", "hillside", "park", "southbank" } do
		local list = Map.waypointsIn(id)
		if #list > 0 then
			table.insert(stops, list[math.ceil(#list / 2)])
		end
	end
	-- (for a film: somebody who stands about where the next Gate opens, in the busiest place there is)
	local filmSite = nil
	if o.film then
		local most = -1
		for _, q in Map.sites do
			local n = 0
			for _, w in Map.waypoints do
				local d = flat(q.pos - w).Magnitude
				if d < 75 and Map.lineOpen(w, q.pos, 1) then
					n += if d > 18 and d < 50 then 3 else 1
				end
			end
			if n > most then
				filmSite, most = q, n
			end
		end
		local best, bw = filmSite.pos, math.huge
		for _, w in Map.waypoints do
			local d = math.abs(flat(w - filmSite.pos).Magnitude - 38)
			if d < bw and Map.lineOpen(w, filmSite.pos, 1) then
				best, bw = w, d
			end
		end
		print(string.format("film at %.0f, %.0f: %d points of the streets about it", filmSite.pos.X, filmSite.pos.Z, most))
		stops = { best }
	end
	local people = {}
	local T = { t = 0, near = 0, walking = 0, doing = 0, stood = 0, wall = 0, stack = 0, frozen = 0, passes = 0, looked = 0, back = 0, legs = 0, rain = 0, rainOut = 0, night = 0, nightN = 0, day = 0, dayN = 0, states = {}, lines = 0, twice = 0, said = {} }
	local dt = 0.5
	local spent = 0
	R.resetCost()
	local gate: any = nil
	local oneAt = #env.serverLog.one
	local heard = ear(R)
	local words: { string } = {}
	local at, at2 = stops[1], nil
	root.CFrame = CF.new(at + V3.new(0, 3, 0))
	local seconds = o.seconds or 600
	local real0 = os.clock()
	while spent < seconds do
		local now = env.now()
		local share = spent / seconds
		-- (a whole day in that time, whatever it is)
		local hour = if filmSite then 12.5 else (8 + share * 24) % 24
		if spent % 5 < dt then
			City.setClock(hour)
		end
		local wet = share > 0.3 and share < 0.42 and not filmSite
		local want = if wet then "rain" else "clear"
		if City.weather ~= want then
			City.setWeather(want)
		end
		local stop = stops[math.floor(share * 11) % #stops + 1]
		if stop ~= at then
			at, at2 = stop, nil
			root.CFrame = CF.new(at + V3.new(0, 3, 0))
		end
		-- (they walk from corner to corner for twenty seconds, then stand for fifteen)
		if spent % 35 < 20 and not filmSite then
			local here = root.CFrame.Position
			if not at2 or flat(at2 - here).Magnitude < 2 then
				local near = {}
				for _, w in Map.waypoints do
					local d = flat(w - here).Magnitude
					if d > 6 and d < 60 and flat(w - at).Magnitude < 90 then
						table.insert(near, w)
					end
				end
				at2 = near[math.floor(spent * 7.3) % math.max(1, #near) + 1] or at
			end
			local off = flat(at2 - here)
			if off.Magnitude > 0.5 then
				local step = off.Unit * math.min(off.Magnitude, 16 * dt)
				local to = here + V3.new(step.X, 0, step.Z)
				root.CFrame = CF.lookAt(to, to + V3.new(off.X, 0, off.Z))
			end
		end
		-- a Gate in the street, at a fifth and at three quarters of it
		if (not gate and share > (if filmSite then 0.7 else 0.2)) or (gate and gate.n == 1 and share > 0.72 and not filmSite) then
			local site, bd = nil, math.huge
			for _, q in Map.sites do
				local d = flat(q.pos - root.CFrame.Position).Magnitude
				if d > 24 and d < bd then
					site, bd = q, d
				end
			end
			if filmSite then
				site, bd = filmSite, flat(filmSite.pos - root.CFrame.Position).Magnitude
				root.CFrame = CF.lookAt(root.CFrame.Position, V3.new(filmSite.pos.X, root.CFrame.Position.Y, filmSite.pos.Z))
			end
			if site then
				gate = { n = (gate and gate.n or 0) + 1, runT = gate and gate.runT or 0, runWall = gate and gate.runWall or 0, at = now, pos = site.pos, who = {}, took = gate and gate.took or {}, all = gate and gate.all or 0, reacted = gate and gate.reacted or 0, far = bd, close = gate and gate.close or 0, ran = gate and gate.ran or {} }
				for _, c in Npcs.civilians do
					local p = R.at(c)
					if p and flat(p - site.pos).Magnitude < 110 then
						gate.who[c] = { p = p, state = c.state, act = c.act, close = flat(p - site.pos).Magnitude < 44, far = flat(p - site.pos).Magnitude }
						gate.all += 1
						if gate.who[c].close then
							gate.close += 1
						end
					end
				end
				gate.inc = S.HunterLive.spawn({ site = site, rank = 2, kind = "gate" })
			end
		end
		R.tick(dt, true)
		if spent % 1 < dt and S.HunterLive.gates and S.HunterLive.gates.step then
			S.HunterLive.gates.step() -- (GateAccess's own clock, once a second: the guilds' people at their doors)
		end
		spent += dt
		now = env.now()
		local here = root.CFrame.Position
		-- (a film of what the street does when a Gate opens in it)
		if o.film and not o.film.done then
			local F = o.film
			F.ids = F.ids or { n = 0, of = {}, what = {} }
			F.frames = F.frames or {}
			local mid = if gate then gate.pos else here
			local m = moment(R, mid, if gate then 58 else 1e4, now, F.ids, Npcs.civilians)
			local look = root.CFrame.LookVector
			m.me = { here.X, here.Y, here.Z, math.atan2(-look.X, -look.Z) }
			table.insert(F.frames, m)
			if not gate then
				while #F.frames > 4 do
					table.remove(F.frames, 1)
				end
			elseif now - gate.at > (F.seconds or 13) then
				F.done = true
				local fs, serde = require("@lune/fs"), require("@lune/serde")
				for _, f in F.frames do
					f.t -= gate.at
				end
				fs.writeFile(F.path, serde.encode("json", { at = { gate.pos.X, gate.pos.Y, gate.pos.Z }, what = F.ids.what, frames = F.frames, parts = street(R, gate.pos, 74) }))
				print("film: " .. F.path)
				break
			end
		end
		if gate and now - gate.at < 6 then
			for c, q in gate.who do
				if not q.done and (c.state ~= q.state or c.act and c.act ~= q.act) and now >= (c.startT or 0) then
					q.done = true
					gate.reacted += 1
					table.insert(gate.took, now - gate.at)
				end
			end
		end
		-- (whoever runs from it: how long they push against a wall, of the time they run)
		if gate and now - gate.at < 14 then
			for c in gate.who do
				if (c.state == "flee" or c.state == "help" or c.state == "shelter" or c.state == "calm" or c.state == "guide") and not c.startT and c.target and R.at(c) and flat(c.target - R.at(c)).Magnitude > 5 then
					gate.runT = (gate.runT or 0) + dt
					if c._wall then
						gate.runWall = (gate.runWall or 0) + dt
					end
				end
			end
		end
		-- (those who stood right by it: how far off they are eight seconds on)
		if gate and not gate.told and now - gate.at >= 8.5 then
			gate.told = true
			for c, q in gate.who do
				local p = q.close and R.at(c)
				if p then
					table.insert(gate.ran, flat(p - gate.pos).Magnitude - q.far)
				end
			end
		end
		for _, e in heard() do
			T.lines += 1
			if T.said[e.line] and now - T.said[e.line] < 600 then
				T.twice += 1
			end
			T.said[e.line] = now
			table.insert(words, string.format("%.0f s (%s): %s", now, tostring(e.when), e.line))
		end
		local nearN = 0
		for i, c in Npcs.civilians do
			local p = R.at(c)
			if not p then
				continue
			end
			local s = people[c]
			if not s then
				s = { still = 0, wall = 0, hist = {}, near = false }
				people[c] = s
			end
			local d = flat(p - here).Magnitude
			T.t += dt
			if d > Npcs.AWAKE then
				T.frozen += dt
				continue
			end
			local moved = c._moved or 0
			T.states[c.state] = (T.states[c.state] or 0) + dt
			if d < 130 then
				nearN += 1
				T.near += dt
				if (c.act and c.act ~= "gaze") or c.model:GetAttribute("Doing") then
					T.doing += dt
				elseif moved > 0.02 then
					T.walking += dt
				elseif false then
					T.doing += dt
				else
					T.stood += dt
				end
			end
			if c.act then
				T.acts = T.acts or {}
				T.acts[c.act] = (T.acts[c.act] or 0) + dt
			end
			if (c._want or 0) > 0.05 and moved < c._want * 0.25 then
				s.wall += dt
				if s.wall >= 2 then
					T.wall += dt
				end
			else
				s.wall = 0
			end
			-- (back where it just came from)
			if c.wp ~= s.wp then
				if s.wp then
					T.legs += 1
					if c.wp ~= nil and s.hist[#s.hist] == c.wp then
						T.back += 1
					end
					table.insert(s.hist, s.wp)
				end
				s.wp = c.wp
			end
			if moved > 0.02 then
				for k = i + 1, #Npcs.civilians do
					local q = R.at(Npcs.civilians[k])
					if q and math.abs(q.X - p.X) < 1.6 and math.abs(q.Z - p.Z) < 1.6 then
						T.stack += dt
						break
					end
				end
			end
			-- (past you, close enough to touch: did they so much as look?)
			if d < 9 then
				if not s.near then
					s.near = true
					s.looked = false
					T.passes += 1
				end
				if not s.looked and (c.lookAt or c.model:GetAttribute("LookAt")) then
					s.looked = true
					T.looked += 1
				end
			elseif d > 14 then
				s.near = false
			end
			if wet and d < 200 then
				T.rain += dt
				if not (c.act == "roof" or c.hands == "umbrella" or (c.act == "sit" and c.plan and c.plan.place.bus) or c.state == "shelter") then
					T.rainOut += dt
				end
			end
		end
		if hour >= 22 or hour < 5 then
			T.night += nearN * dt
			T.nightN += dt
		elseif hour >= 9 and hour < 18 then
			T.day += nearN * dt
			T.dayN += dt
		end
		if o.trace and spent % (tonumber(o.trace) or 30) < dt then
			local by = {}
			for _, c in Npcs.civilians do
				local k = c.act or c.state
				by[k] = (by[k] or 0) + 1
			end
			local list = {}
			for k, v in by do
				table.insert(list, k .. " " .. v)
			end
			table.sort(list)
			print(string.format("%5.0f %05.2fh %s near %d | %s", spent, hour, tostring(City.weather), nearN, table.concat(list, ", ")))
		end
	end
	local cost = R.cost()
	local n: any = {}
	n.seconds = spent
	n.real_seconds = os.clock() - real0
	n.people = #Npcs.civilians
	n.solids = R.solids
	n.cost_ms_civilians = 1000 * (cost.civilians or 0)
	n.cost_ms_monsters = 1000 * (cost.monsters or 0)
	n.c_01_walking_pct = pct(T.walking, T.near)
	n.c_02_doing_something_pct = pct(T.doing, T.near)
	n.c_03_standing_for_nothing_pct = pct(T.stood, T.near)
	n.c_04_far_and_frozen_pct = pct(T.frozen, T.t)
	n.c_05_wall_pct = pct(T.wall, T.t - T.frozen)
	n.c_06_through_each_other_pct = pct(T.stack, T.t - T.frozen)
	n.c_07_turned_straight_back_pct = pct(T.back, T.legs)
	n.c_08_passed_you = T.passes
	n.c_09_looked_at_you_pct = pct(T.looked, T.passes)
	n.c_10_rain_in_the_open_pct = pct(T.rainOut, T.rain)
	n.c_11_near_you_by_day = T.day / math.max(1, T.dayN)
	n.c_12_near_you_by_night = T.night / math.max(1, T.nightN)
	n.c_13_lines = T.lines
	n.words = words
	n.c_14_lines_twice_in_10min = T.twice
	if gate then
		local sum = 0
		for _, v in gate.took do
			sum += v
		end
		n.c_15_gate_people_near = gate.all
		n.c_16_gate_reacted_pct = pct(gate.reacted, gate.all)
		n.c_17_gate_react_after_s = if #gate.took > 0 then sum / #gate.took else 0
		local far = 0
		for _, v in gate.ran do
			far += v
		end
		n.c_17b_right_by_it = gate.close
		n.c_17d_ran_against_a_wall_pct = pct(gate.runWall or 0, gate.runT or 0)
		n.c_17e_ran_for_s = gate.runT or 0
		n.c_17c_further_off_after_8s_studs = if #gate.ran > 0 then far / #gate.ran else 0
	end
	local st = {}
	for k, v in T.states do
		table.insert(st, string.format("%s %.0f%%", k, 100 * v / math.max(1, T.t - T.frozen)))
	end
	table.sort(st)
	n.c_18_states = table.concat(st, ", ")
	local ac = {}
	for k, v in T.acts or {} do
		table.insert(ac, string.format("%s %.1f%%", k, 100 * v / math.max(1, T.t - T.frozen)))
	end
	table.sort(ac)
	n.c_19_acts = if #ac > 0 then table.concat(ac, ", ") else "none"
	local _ = oneAt
	return n
end

return Watch
