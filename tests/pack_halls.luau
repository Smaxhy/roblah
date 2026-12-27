--!nocheck
--[[
	WHOLE HALLS, WITH THE PACK'S MIND AND WITHOUT (the second half of tests/pack_lab, which says how it is
	run). One process walks a few Gates with it, another the same Gates without: the same halls, the same
	line-ups. The Hunter runs at the nearest of them, swings at the weapon's tempo and casts what is ready
	(tests/npc_rig), so what is measured is a hall as it is played: the seconds from its waking to the last
	of them down, and the Health it cost.
]]
local process = require("@lune/process")
local serde = require("@lune/serde")

local CLASSES = { "fighter", "mage", "assassin", "ranger", "tanker", "healer" }

-- ── one process: some Gates, every hall of theirs written down ──
local function run(rank: number, team: number, gates: number, first: number, mind: boolean)
	local Rig = require("./npc_rig")
	local R = Rig.new({})
	local D, Npcs, env, flat = R.D, R.Npcs, R.env, R.flat
	local AI = Npcs.MonsterAI
	if not mind then
		AI.Pack = nil
	end
	local rows = {}
	for g = first, first + gates - 1 do
		math.randomseed(g * 97 + rank)
		D.salt = g * 131
		local class = CLASSES[(g - 1) % #CLASSES + 1]
		local inst = R.enter({ rank = rank, class = class, team = if team > 0 then team else nil, kind = "gate" })
		local halls = {}
		local dt = 0.125
		local last: number? = nil
		local t0 = env.now()
		R.walk(inst, {
			seconds = 240, dt = dt, keep = 0.3, keepTo = 0.9,
			onStep = function(now: number, _: number, room: any)
				local ch = R.player.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				local root = ch and ch:FindFirstChild("HumanoidRootPart")
				if not (hum and root) then
					return nil
				end
				if room.kind == "boss" then
					return "stop"
				end
				local at_ = room.index or inst.at
				local H = halls[at_]
				if room.state == "active" and not H then
					H = { from = now, lost = 0, n = 0, idle = 0, idleMost = 0, stuck = 0, out = 0, blows = 0, aware = 0, hitsAt = #R.hits, allies = 0, first = 0, chase = 0, tail = 0, least = math.huge }
					halls[at_] = H
					last = nil
				end
				if room.state == "active" then
					if last and hum.Health < last then
						H.lost += (last - hum.Health) / hum.MaxHealth
					end
					last = hum.Health
					for _, r in inst.allies or {} do
						local h = r.hum.Health
						if r._last and h < r._last then
							H.allies += (r._last - h) / r.hum.MaxHealth
						end
						r._last = h
					end
					local n = 0
					local L = room.layout
					for _, m in room.monsters or {} do
						local p = R.at(m)
						if p and m.hum.Health > 0 and not m.watcher then
							n += 1
							-- (it knows you are there, and does nothing at all)
							-- (stunned or held fast by a move of yours isn't idle; and how far it is from whom IT is after)
							-- (nor is a chest that waits for you to open it)
							local busy = m.disguised or (m.busyUntil or 0) > now or (m.shakenUntil or 0) > now or (m.heldUntil or 0) > now or m.hum.WalkSpeed < 0.5
							local whom = m.target
							local wr = if whom == R.player or whom == nil then root else type(whom) == "table" and whom.model and whom.model.PrimaryPart or root
							if m.unaware ~= true and whom and not busy and (m._moved or 0) < 0.02 and flat(p - wr.CFrame.Position).Magnitude > (m.def.reach or 6) + 1 then
								m._idle = (m._idle or 0) + dt
								H.idle += dt
								H.idleMost = math.max(H.idleMost, m._idle)
								if m._idle > 3 and process.env.WHO then
									local far = string.format("%.0f", flat(p - root.CFrame.Position).Magnitude)
									print("IDLE", g, at_, string.format("%.1f", now), m.kind, m.def.beh, "far " .. far, "wave", m.wave, "inert", (m.inertUntil or 0) > now, "stun", (m.stunUntil or 0) > now, "pace", m.hum.WalkSpeed, "waits", m.waitsNow, "occl", m.occluded ~= nil, "task", room.task and room.task.id, room.turn and room.turn.id, "leaveBe", m.leaveBe)
								end
							else
								m._idle = 0
							end
							if (m._want or 0) > 0.05 and (m._moved or 0) < m._want * 0.25 then
								m._stuck = (m._stuck or 0) + dt
								if m._stuck > 1.5 then
									H.stuck += dt
									if process.env.WHO then
										print("STUCK", g, at_, string.format("%.1f", now), m.kind, m.def.beh, "at", string.format("%.0f %.0f of %.0f %.0f", p.X - L.center.X, p.Z - L.center.Z, L.size.X / 2, L.size.Y / 2), "far", string.format("%.0f", flat(p - root.CFrame.Position).Magnitude), "waits", m.waitsNow, "act", m.model:GetAttribute("PackAct"), m.shakenUntil, m.bolts)
									end
								end
							else
								m._stuck = 0
							end
							if math.abs(p.X - L.center.X) > L.size.X / 2 + 2 or math.abs(p.Z - L.center.Z) > L.size.Y / 2 + 2 then
								H.out += dt
								if process.env.WHO then
									print("OUT", m.kind, m.unaware, m.act, m.shakenUntil, m.bolts, m.shiftTo, m.retreatUntil)
								end
							end
							H.aware += if m.unaware == true then 0 else dt
						end
					end
					H.n = math.max(H.n, room.total or n)
					-- (till the first blow of the Hunter's lands; then how long they run after somebody instead of
					-- striking; and what the last three of them take)
					if H.first == 0 then
						for _, m in room.monsters or {} do
							if m.hum.Health < m.hum.MaxHealth - 0.5 then
								H.first = now - H.from
								break
							end
						end
					elseif not R.me.fighting then
						H.chase += dt
					end
					if n <= 3 and (room.wave or 1) >= #(room.waves or {}) then
						H.tail += dt
					end
				end
				for i, h in halls do
					local q = inst.rooms[i]
					if h.done or not q or q.state == "active" then
						continue
					end
					local H = h
					H.done = now - H.from
					for i = H.hitsAt + 1, #R.hits do
						H.blows += if R.hits[i].kind == "player" then 1 else 0
					end
				end
				-- (the way to the next hall isn't what is measured)
				if room.state ~= "active" and room.state ~= "wait" then
					local nxt = inst.rooms[at_ + 1]
					local count = 0
					for _ in halls do
						count += 1
					end
					if not nxt or nxt.kind == "boss" or count >= 4 then
						return "stop"
					end
					if nxt.state == "wait" and now - (inst._skip or 0) > 3 then
						inst._skip = now
						local to = nxt.layout.near or nxt.layout.center
						root.CFrame = R.CF.new(to.X, (nxt.layout.floorY or to.Y) + 3, to.Z)
						for k, r in inst.allies or {} do
							local rr = r.model and r.model.PrimaryPart
							if rr then
								rr.CFrame = R.CF.new(to.X + k * 3 - 6, (nxt.layout.floorY or to.Y) + 3, to.Z + 3)
							end
						end
					end
				end
				return nil
			end,
		})
		for at, H in halls do
			if H.done then
				table.insert(rows, { gate = g, class = class, hall = at, s = H.done, lost = H.lost, n = H.n, idle = H.idle, idleMost = H.idleMost, stuck = H.stuck, out = H.out, blows = H.blows, aware = H.aware, allies = H.allies, first = H.first, chase = H.chase, tail = H.tail })
			else
				table.insert(rows, { gate = g, class = class, hall = at, open = env.now() - H.from, n = H.n })
			end
		end
		D.leave(R.player)
		R.tick(0.2)
		local _ = t0
	end
	print("ROWS " .. serde.encode("json", { rows = rows, count = AI.Pack and AI.Pack.count, dulled = AI.dulled }))
end

return function(args: { string })
	if args[1] == "hallrun" then
		run(tonumber(args[2]) or 1, tonumber(args[3]) or 0, tonumber(args[4]) or 2, tonumber(args[5]) or 1, args[6] ~= "off")
		process.exit(0)
	end
	local ranks = string.split(args[2] or "1,3,6", ",")
	local team, gates, first = tonumber(args[3]) or 0, tonumber(args[4]) or 4, tonumber(args[5]) or 1
	local fails = 0
	local function check(ok, what, more)
		print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil then " (" .. tostring(more) .. ")" else ""))
		fails += if ok then 0 else 1
	end
	print(string.format("%d with you, %d Gates each way", team, gates))
	print("rank  mind  halls  monsters  seconds  s a monster  Health lost  a minute  blows/min  idle most  idle %  stuck s  out s   theirs lost  first blow  running  last three")
	local all = {}
	for _, word in ranks do
		local got = {}
		for _, on in { false, true } do
			local r = process.exec("lune", { "run", "tests/pack_lab", "hallrun", word, tostring(team), tostring(gates), tostring(first), if on then "on" else "off" }, { env = process.env })
			local line = string.match(r.stdout, "ROWS ([^\n]+)")
			assert(line, "a run failed: " .. string.sub(r.stdout, -600) .. string.sub(r.stderr, -900))
			got[on] = serde.decode("json", line)
		end
		-- (only halls both ways got through: the same ones side by side)
		local seen = {}
		for _, on in { false, true } do
			for _, q in got[on].rows do
				if q.s then
					local k = q.gate .. ":" .. q.hall
					seen[k] = (seen[k] or 0) + 1
				elseif q.open and q.open > 60 then
					print(string.format("        %s, Gate %d hall %d: not clear after %.0f s", if on then "with it" else "without", q.gate, q.hall, q.open))
				end
			end
		end
		local row = {}
		for _, on in { false, true } do
			local S = { h = 0, n = 0, s = 0, lost = 0, blows = 0, idle = 0, idleMost = 0, stuck = 0, out = 0, aware = 0, allies = 0, first = 0, chase = 0, tail = 0 }
			for _, q in got[on].rows do
				if q.s and seen[q.gate .. ":" .. q.hall] == 2 then
					S.h += 1
					for k in S do
						if k == "idleMost" then
							S[k] = math.max(S[k], q[k])
						elseif k ~= "h" then
							S[k] += q[k]
						end
					end
				end
			end
			row[on] = S
			table.insert(all, { on = on, S = S })
			local h, min = math.max(1, S.h), math.max(0.01, S.s / 60)
			print(string.format("%4s  %-4s %6d %9.1f %8.1f %12.2f %12.2f %9.2f %10.1f %10.1f %7.1f %8.1f %6.1f %13.2f %11.1f %8.1f %11.1f", word, if on then "yes" else "no", S.h, S.n / h, S.s / h, S.s / math.max(1, S.n), S.lost / h, S.lost / min, S.blows / min, S.idleMost, 100 * S.idle / math.max(1, S.aware), S.stuck, S.out, S.allies / h, S.first / h, S.chase / h, S.tail / h))
		end
		local a, b = row[false], row[true]
		check(b.s <= a.s * 1.05, "rank " .. word .. ": a hall takes no longer", string.format("%.1f and %.1f s, %+.0f%%", b.s / math.max(1, b.h), a.s / math.max(1, a.h), 100 * (b.s / math.max(1, a.s) - 1)))
		check(b.lost <= a.lost * 1.05 + 0.02 * b.h, "rank " .. word .. ": and costs no more Health", string.format("%.2f and %.2f of a full bar", b.lost / math.max(1, b.h), a.lost / math.max(1, a.h)))
		check(b.idleMost <= 3, "rank " .. word .. ": nobody stands idle for more than three seconds", string.format("%.1f s", b.idleMost))
		if got[true].dulled then
			check(false, "its mind never failed", got[true].dulled)
		end
		local c = got[true].count or {}
		print(string.format("        woke %s, feints %s, turns given away %s, lost heart %s, ran %s, from behind %s", tostring(c.roused), tostring(c.feints), tostring(c.swaps), tostring(c.shaken), tostring(c.bolts), tostring(c.behind)))
	end
	local T = { [true] = { s = 0, lost = 0, h = 0 }, [false] = { s = 0, lost = 0, h = 0 } }
	for _, q in all do
		for k in T[true] do
			T[q.on][k] += q.S[k]
		end
	end
	print(string.format("all: %d halls, seconds %.1f and %.1f (%+.0f%%), Health lost %.2f and %.2f (%+.0f%%)", T[true].h, T[true].s / math.max(1, T[true].h), T[false].s / math.max(1, T[false].h), 100 * (T[true].s / math.max(1, T[false].s) - 1), T[true].lost / math.max(1, T[true].h), T[false].lost / math.max(1, T[false].h), 100 * (T[true].lost / math.max(0.01, T[false].lost) - 1)))
	print(if fails == 0 then "pack_lab halls: all ok" else "pack_lab halls: " .. fails .. " failed")
	process.exit(if fails == 0 then 0 else 1)
end
