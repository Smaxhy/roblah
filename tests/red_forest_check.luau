--[[
	THE RED GATE'S FOREST IN LIVE PLAY (server/HunterLive/RedForest, RedForestLand).
		lune run tests/red_forest_check
	  1. it is a normal Gate for a moment, then the light turns, the way back is gone and the wall falls
	  2. the ground: big, inside its budget, every place reachable on it, trees, stones and fires there
	  3. one line on the screen; no way out by the exit or the menu
	  4. the forest is felt: walking anywhere, never more than half a minute without seeing or hearing
	     something, and never more bodies than the budget
	  5. the cold: drains, a fire fills it, a fire can be lit in the middle of a hunt, it never kills
	  6. no hiding: a deck, a rock, a cliff, the air, a cave, one fire: each gets found
	  7. the lost Hunters: reached they fight beside you, left they are gone, and the life knows
	  8. the war-leader and the old bear: their moves, the second half, the other one comes
	  9. both down: the Red Hoard. Lived through: less. The exit opens and everyone goes home
	 10. a dropped connection: back in time, back in the forest; too late, a fall; a dead server, nothing
	 11. knocked out alone; 12. two of them: helped up, dropped, both ways out, both knocked out
	 13. broken ground lets you go with nothing lost
]]
local Rig = require("./work_rig")

Rig.run("red_forest_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Ari", 502, 4, "healer" }, { "Jun", 503, 4, "mage" }, { "Tae", 504, 4, "tanker" }, { "Mina", 505, 4, "ranger" } } }, function(t)
	local check, S, L = t.check, t.S, nil
	local hana, ari, jun, tae, mina = table.unpack(t.who)
	local H = S.HunterLive.hunts
	local D = S.HunterLive.dungeons
	local Vector3 = t.Vector3
	local Red = D.red
	check(Red ~= nil, "the red forest is installed")
	if not Red then
		return
	end
	local clock = require("./loader").globals.os.clock
	local function root(w)
		return w.p.Character and w.p.Character:FindFirstChild("HumanoidRootPart")
	end
	local function heal(w)
		local h = w.p.Character:FindFirstChildOfClass("Humanoid")
		h.Health = h.MaxHealth
	end
	-- (blows land and count, and take nothing: the mod menu's own door, server/AdminTools/Fight)
	local safe = false
	S.testing = setmetatable({
		struck = function(_, amount: number): number
			return if safe then 0 else amount
		end,
		cd = function(_, cd: number): number
			return cd
		end,
	}, { __index = function()
		return function() end
	end })
	local function open(w, rank: number?): any
		w.life.battle, w.life.pending, w.life.run, w.life.redSeat = nil, nil, nil, nil
		for _, inc in table.clone(S.HunterLive.incidents) do
			inc.closing, inc.closeAt = true, 0
		end
		t.wait(3)
		t.walk(w)
		local inc = S.HunterLive.spawn({ kind = "gate", rank = rank or 3 })
		H.rare.forceBought = true
		H.rare.bought(inc, w.p, w.life)
		t.wait(1.5)
		-- (the city puts three C-rank Gates in a hundred up for auction as they open, and then nobody goes in before
		-- the hammer falls. This one is theirs already, as after a won auction: GateAccess closeLive)
		inc.auction = nil
		t.put(w.p, inc.pos + Vector3.new(6, 3, 6))
		local mark = #t.h.pushes
		w.call("hwRespond", { id = inc.id })
		t.wait(0.6)
		local r = w.call("raidChoice", { mode = "solo" })
		if not (r and r.ok) then
			print("    (no way in: " .. tostring(r and r.error) .. ")")
			for i = mark + 1, #t.h.pushes do
				local e = t.h.pushes[i]
				if e.player == w.p and type(e.payload) == "table" and (e.payload.toast or e.payload.error) then
					print("      told: " .. tostring(e.payload.toast or e.payload.error))
				end
			end
			print("      Health", w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid").Health, "pending", w.life.pending, "queue", table.concat(w.life.queue or {}, " "), "in", D.of(w.p) ~= nil)
		end
		return D.of(w.p)
	end
	local function knock(w)
		w.p.Character:FindFirstChildOfClass("Humanoid").Health = 0
		D.onDown(w.p) -- (what the city does when a Hunter's Humanoid dies)
	end
	local function ready(inst): boolean
		for _ = 1, 200 do
			if inst.forest and inst.forest.stage ~= "turn" then
				return true
			end
			t.wait(0.25)
		end
		return false
	end
	-- stand somewhere for so many seconds, unhurt, and tell me what happened
	local function stay(inst, w, secs: number, pos: any, each: any?): any
		safe = true
		local F = inst.forest
		local out = { near = math.huge, bodies = 0, quiet = 0, shots = F.shots or 0 }
		local lastFelt = clock()
		local n0 = #F.log
		for _ = 1, math.ceil(secs / 0.5) do
			if inst.done then
				break
			end
			local p = if type(pos) == "function" then pos() else pos
			if p then
				t.put(w.p, p)
			end
			heal(w)
			t.wait(0.5)
			local rp = root(w).Position
			local felt = #F.log > n0
			n0 = #F.log
			local bodies = 0
			for _, m in inst.rooms[1].monsters do
				local r = m.model.PrimaryPart
				if D.hpOf(m) > 0 and r then
					bodies += 1
					local d = (r.Position - rp).Magnitude
					out.near = math.min(out.near, d)
					if d < 95 then
						felt = true
					end
				end
			end
			out.bodies = math.max(out.bodies, bodies)
			if felt then
				lastFelt = clock()
			end
			out.quiet = math.max(out.quiet, clock() - lastFelt)
			if each then
				each()
			end
		end
		safe = false
		out.shots = (F.shots or 0) - out.shots
		return out
	end
	local function clear(inst)
		for _, m in inst.rooms[1].monsters do
			if not m.boss and D.hpOf(m) > 0 then
				m.hum.Health = 0
			end
		end
	end

	print("1. it looks like any other Gate")
	local m0 = t.mark()
	local inst = open(hana)
	check(inst ~= nil and inst.kind == "red" and inst.forest ~= nil, "Hana is inside a Red Gate, and it is the forest", inst and inst.kind)
	if not inst or not inst.forest then
		return
	end
	local F = inst.forest
	do
		local v = t.fxTo(hana.p, "dungeon", m0)
		local first = v[1] and v[1].dungeon
		check(first and first.kind == "raid" and not first.exitLocked and first.light == nil, "for a moment nothing says so", first and first.kind)
		local born = F.born
		check(ready(inst), "the forest stands")
		check(clock() - born < 12, string.format("the wall is down %.1f seconds after she came in", clock() - born))
		check(inst.portal == nil, "the way back is gone")
		check(inst.layout.model:FindFirstChild("HallFront") == nil, "and the wall in front of her has fallen")
		check(t.said(hana.p, m0, "The door is shut. Two ways out"), "she is told: the door is shut, and what the two ways out are")
		local last = nil
		for _, d in t.fxTo(hana.p, "dungeon", m0) do
			last = d.dungeon
		end
		check(last and last.kind == "red" and last.theme == "redforest" and last.light == "wood" and last.exitLocked, "now the screen says what it is", last and last.light)
		check(last and string.find(last.objective, "stay alive 1", 1, true) and string.find(last.objective, "both bosses 0/2", 1, true), "one line: the time left, and the bosses 0/2", last and last.objective)
		if last then
			print("        " .. last.objective)
		end
	end

	print("2. the ground")
	local Ground = t.h.require(t.h.serverRoot.HunterLive.RedForestLand)
	local land = F.land
	do
		local parts, seen = 0, {}
		for _, p in inst.layout.model:GetDescendants() do
			if p:IsA("BasePart") then
				parts += 1
				seen[p.Name] = (seen[p.Name] or 0) + 1
			end
		end
		check(parts < 7600, "parts: " .. parts)
		check(F.lights <= 40, "real lights: " .. tostring(F.lights))
		check((seen.Ground or 0) > 100 and (seen.Rock or 0) > 100, "there is ground under it", tostring(seen.Ground))
		check(land.area > 1.5e6, string.format("%.2f million square studs to walk", land.area / 1e6))
		local snaps, stones = 0, #F.stones
		for _ in F.trees do
			snaps += 1
		end
		check(snaps >= 25 and stones >= 8, string.format("%d trees that break, %d ward stones", snaps, stones))
		-- every place is on open, standable ground
		local bad = {}
		for name, s in Ground.spots do
			local list = if type(s[1]) == "number" then { s } else s
			for i, q in list do
				local y = land.floor(q[1], q[2])
				if y < 0 or y > 66 then
					table.insert(bad, name .. i .. "@" .. math.floor(y))
				end
			end
		end
		for i, r in Ground.rounds do
			for k, q in ipairs(r) do
				local y = land.floor(q[1], q[2])
				if not land.isLand(q[1], q[2]) or y > 66 then
					table.insert(bad, "round" .. i .. "." .. k .. "@" .. math.floor(y))
				end
			end
		end
		check(#bad == 0, "every place and every round lies on ground you can walk", table.concat(bad, ", "))
		-- no gap anywhere to fall through: solid ground under every step of it
		do
			local cell2, bins = 32, {}
			for _, p in inst.layout.model:GetDescendants() do
				if p:IsA("BasePart") and p.CanCollide and p.Size.X * p.Size.Z > 40 then
					local r = math.sqrt(p.Size.X ^ 2 + p.Size.Z ^ 2) / 2
					local q = p.Position - F.o
					for i = math.floor((q.X - r) / cell2), math.floor((q.X + r) / cell2) do
						for j = math.floor((q.Z - r) / cell2), math.floor((q.Z + r) / cell2) do
							local k = i * 1000 + j
							bins[k] = bins[k] or {}
							table.insert(bins[k], p)
						end
					end
				end
			end
			local holes, steps, first = 0, 0, ""
			for x = -760, 760, 9 do
				for z = -760, 760, 9 do
					if land.isLand(x, z) then
						steps += 1
						local top = -math.huge
						for _, p in bins[math.floor(x / cell2) * 1000 + math.floor(z / cell2)] or {} do
							local l = p.CFrame:PointToObjectSpace(F.o + Vector3.new(x, p.Position.Y - F.o.Y, z))
							if math.abs(l.X) <= p.Size.X / 2 + 0.05 and math.abs(l.Z) <= p.Size.Z / 2 + 0.05 then
								top = math.max(top, p.Position.Y - F.o.Y + p.Size.Y / 2)
							end
						end
						if top < land.floor(x, z) - 9 then
							holes += 1
							first = if first == "" then string.format("%d,%d: %.0f under %.0f", x, z, top, land.floor(x, z)) else first
						end
					end
				end
			end
			check(holes == 0, "solid ground under every one of " .. steps .. " steps", holes .. " holes, the first at " .. first)
			-- THE FALL NET (server/HunterLive/DungeonFall) in open country: whoever stands on what is really there
			-- is never taken for fallen, on a slope, a bank, the bridge, the ice or a cave's floor
			local Fall = t.h.require(t.h.serverRoot.HunterLive.DungeonFall)
			local ground = Fall.ground(inst)
			local V = Vector3.new
			local function fallen(p): boolean
				if Fall.under(ground, p) then
					return false
				end
				local here = inst.groundAt(p)
				return here == nil or p.Y <= here - Fall.DEEP
			end
			local wrong, sunk, caves, rock, firstW, firstS = 0, 0, 0, 0, "", ""
			for x = -760, 760, 9 do
				for z = -760, 760, 9 do
					if land.isLand(x, z) then
						-- (what a body really rests on here: the highest solid thing no higher than a step up)
						local y0, rest = land.floor(x, z), -math.huge
						for _, p in bins[math.floor(x / cell2) * 1000 + math.floor(z / cell2)] or {} do
							local l = p.CFrame:PointToObjectSpace(F.o + V(x, p.Position.Y - F.o.Y, z))
							local top = p.Position.Y - F.o.Y + p.Size.Y / 2
							if top <= y0 + 4 and math.abs(l.X) <= p.Size.X / 2 and math.abs(l.Z) <= p.Size.Z / 2 then
								rest = math.max(rest, top)
							end
						end
						if rest > -math.huge and fallen(F.o + V(x, rest + 3, z)) then
							wrong += 1
							firstW = if firstW == "" then string.format("%d,%d: stands at %.0f, the ground is said to be %.0f", x, z, rest, y0) else firstW
						end
						-- (14 under what you walk on: fallen, unless nobody can be there. A path climbs over a ledge of
						-- solid rock, so 14 under the path may be only 8 inside the rock; or it is a real cave, its
						-- solid floor below)
						local at = F.o + V(x, y0 - 14, z)
						if not fallen(at) then
							local floorAt, buried = inst.groundAt(at), false
							local real = false
							for _, p in bins[math.floor(x / cell2) * 1000 + math.floor(z / cell2)] or {} do
								local l = p.CFrame:PointToObjectSpace(at)
								if math.abs(l.X) <= p.Size.X / 2 and math.abs(l.Z) <= p.Size.Z / 2 then
									buried = buried or math.abs(l.Y) < p.Size.Y / 2 - 0.5
									real = real or math.abs(p.Position.Y + p.Size.Y / 2 - floorAt) < 1.5
								end
							end
							if buried then
								rock += 1
							elseif real then
								caves += 1
							else
								sunk += 1
								firstS = firstS .. string.format(" %d,%d (ground %.0f, said %.0f)", x, z, y0, floorAt - F.o.Y)
							end
						end
					end
				end
			end
			check(wrong == 0, "nobody standing anywhere is taken for fallen", wrong .. " places, the first at " .. firstW)
			check(sunk == 0, "and under the ground anywhere, everybody is (" .. caves .. " steps are a cave you can stand in, " .. rock .. " solid rock)", sunk .. " places:" .. firstS)
			local onTree = 0
			for k = 0, 40 do
				local q = V(-262, 34, 282):Lerp(V(-333, 34, 104), k / 40)
				onTree += if fallen(F.o + q + V(0, 3.4, 0)) then 1 else 0
			end
			check(onTree == 0, "nor on the fallen pine over the ravine", onTree)
			-- pushed under it from three hundred places: back where they stood, on the ground, in no wall
			local solid = {}
			for _, p in inst.layout.model:GetDescendants() do
				if p:IsA("BasePart") and p.CanCollide then
					local r = p.Size.Magnitude / 2
					local q = p.Position - F.o
					for i = math.floor((q.X - r) / cell2), math.floor((q.X + r) / cell2) do
						for j = math.floor((q.Z - r) / cell2), math.floor((q.Z + r) / cell2) do
							solid[i * 1000 + j] = solid[i * 1000 + j] or {}
							table.insert(solid[i * 1000 + j], p)
						end
					end
				end
			end
			local function within(q): any
				local l0 = q - F.o
				for _, p in solid[math.floor(l0.X / cell2) * 1000 + math.floor(l0.Z / cell2)] or {} do
					local l = p.CFrame:PointToObjectSpace(q)
					if math.abs(l.X) < p.Size.X / 2 - 0.1 and math.abs(l.Y) < p.Size.Y / 2 - 0.1 and math.abs(l.Z) < p.Size.Z / 2 - 0.1 then
						return p.Name
					end
				end
				return nil
			end
			local rng, tried, bad, out, firstB = math.random, 0, 0, 0, ""
			math.randomseed(7)
			local rt = root(hana)
			while tried < 300 do
				local x, z = rng(-735, 735), rng(-735, 735)
				local y = land.isLand(x, z) and land.floor(x, z)
				if y and y < 62 then
					local stand = F.o + V(x, y + 3, z)
					if not within(stand) and not within(stand + V(0, 1.5, 0)) then
						tried += 1
						rt.CFrame = t.CFrame.new(stand)
						D.fall.step(inst, clock())
						local kept = inst.safe[hana.p]
						rt.CFrame = t.CFrame.new(F.o + V(x + rng(-6, 6), -44, z + rng(-6, 6)))
						D.fall.step(inst, clock())
						local now = rt.Position
						local ny = inst.groundAt(now)
						local inWall = within(now)
						if not ny or now.Y < ny + 1 or now.Y > ny + 9 or inWall or (kept and (now - kept).Magnitude > 5) then
							bad += 1
							firstB = if firstB == "" then string.format("%d,%d: put at %.0f,%.0f,%.0f, ground %s, in %s", x, z, now.X - F.o.X, now.Y - F.o.Y, now.Z - F.o.Z, tostring(ny and ny - F.o.Y), tostring(inWall)) else firstB
						end
						if math.abs(now.X - F.o.X) > 745 or math.abs(now.Z - F.o.Z) > 745 or now.Y - F.o.Y > 75 then
							out += 1
						end
						heal(hana)
					end
				end
			end
			check(bad == 0, "three hundred falls: back on the ground they last stood on, inside nothing", bad .. ", the first at " .. firstB)
			check(out == 0, "and never on the cliffs or past them", out)
			rt.CFrame = t.CFrame.new(F.o + V(0, land.floor(0, 600) + 3, 600))
			D.fall.step(inst, clock())
			heal(hana)
		end
		-- and one can be walked to from the hall: steps no higher than a jump, or a path
		local cell, seenC, queue = 24, {}, { { 0, 24 } }
		local function key(i, j)
			return i * 1000 + j
		end
		seenC[key(0, 24)] = true
		local head = 1
		while head <= #queue do
			local c = queue[head]
			head += 1
			local x, z = c[1] * cell, c[2] * cell
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local i, j = c[1] + d[1], c[2] + d[2]
				if not seenC[key(i, j)] and math.abs(i) < 33 and math.abs(j) < 33 then
					local ok = true
					local y0 = land.floor(x, z)
					for s = 1, 4 do
						local y1 = land.floor(x + d[1] * s * 6, z + d[2] * s * 6)
						if math.abs(y1 - y0) > 8.5 then
							ok = false
						end
						y0 = y1
					end
					if ok then
						seenC[key(i, j)] = true
						table.insert(queue, { i, j })
					end
				end
			end
		end
		local shut = {}
		for name, s in Ground.spots do
			if name ~= "entry" then
				local list = if type(s[1]) == "number" then { s } else s
				for i, q in list do
					if not seenC[key(math.round(q[1] / cell), math.round(q[2] / cell))] then
						table.insert(shut, name .. i)
					end
				end
			end
		end
		check(#shut == 0, "and every place can be walked to from the glade (" .. #queue .. " cells)", table.concat(shut, ", "))
	end

	check(F.bosses.elf.state == "asleep" and F.bosses.bear.state == "asleep", "both bosses sleep, each in its own place")

	print("3. no way out")
	do
		local m1 = t.mark()
		D.leave(hana.p)
		t.wait(0.2)
		check(D.of(hana.p) == inst and t.said(hana.p, m1, "no way back"), "the exit button only says so")
	end

	print("4. the forest is felt")
	do
		-- (she walks the west path, the ravine and the lake, unhurt, killing what comes: three minutes)
		local way = { { 0, 540 }, { 14, 460 }, { -150, 420 }, { -262, 280 }, { -330, 118 }, { -410, 10 }, { -180, 40 }, { -20, 100 }, { 120, 150 }, { 300, 180 }, { 420, 300 }, { 530, 270 }, { 556, 80 } }
		local k, u = 1, 0
		local function walkOn()
			u += 10
			local a, b = way[k], way[k % #way + 1]
			local len = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
			if u >= len then
				k, u = k % #way + 1, 0
				a, b = way[k], way[k % #way + 1]
				len = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
			end
			local x, z = a[1] + (b[1] - a[1]) * u / len, a[2] + (b[2] - a[2]) * u / len
			return F.o + Vector3.new(x, land.floor(x, z) + 3, z)
		end
		local n = 0
		local r = stay(inst, hana, 180, walkOn, function()
			n += 1
			if n % 16 == 0 then
				clear(inst)
			end
		end)
		check(r.quiet <= 30, string.format("walking: the longest time with nothing seen or heard was %.0f seconds", r.quiet))
		check(r.near < 60, string.format("they came close (%.0f studs)", r.near))
		check(r.bodies >= 6 and r.bodies <= F.cap(), string.format("at most %d with a body at once (the budget is %d)", r.bodies, F.cap()))
		local total = F.kills
		for _, g in F.groups do
			total += g.n
		end
		check(total >= 50, string.format("%d of them met or still out there", total))
		check(F.wave >= 2, "and hunts came: " .. F.wave)
	end

	print("5. the cold")
	do
		clear(inst)
		local spot = F.o + Vector3.new(60, land.floor(60, 270) + 3, 270)
		F.warm[hana.p] = 100
		local h = hana.p.Character:FindFirstChildOfClass("Humanoid")
		stay(inst, hana, 20, spot)
		local after = F.warm[hana.p]
		check(after < 95 and after > 55, string.format("twenty seconds out in it: %.0f of 100", after))
		F.warm[hana.p] = 0
		for _ = 1, 160 do
			F.warm[hana.p] = 0
			t.put(hana.p, spot)
			clear(inst)
			h.Health = math.min(h.Health, h.MaxHealth)
			t.wait(1)
			if inst.done then
				break
			end
		end
		check(not inst.done and h.Health >= h.MaxHealth * 0.15, string.format("frozen through for minutes: it leaves you %.0f%% of your Health, and never less by itself", h.Health / h.MaxHealth * 100))
		heal(hana)
		-- a fire, with a pack on her
		local fire = F.fires[4]
		F.hunt(clock())
		stay(inst, hana, 9, fire.at + Vector3.new(3, 0, 0))
		fire.use(hana.p)
		check(fire.lit, "a fire lit with a hunt on her heels")
		F.warm[hana.p] = 10
		stay(inst, hana, 7, fire.at + Vector3.new(3, 0, 0))
		check(F.warm[hana.p] > 60, string.format("it warms: %.0f", F.warm[hana.p]))
		F.blizzard(clock(), 20)
		stay(inst, hana, 10, fire.at + Vector3.new(3, 0, 0))
		check(not fire.lit, "a blizzard puts an open fire out")
		F.beacon.use(hana.p)
		check(not F.beacon.lit, "(the beacon can't be lit from afar)")
	end

	print("6. nowhere to hide")
	do
		local stand
		for _, m in inst.layout.model:GetChildren() do
			local d = m:FindFirstChild("StandDeck")
			if d then
				stand = d.Position + Vector3.new(0, 4, 0)
				break
			end
		end
		local function g(x, z, up)
			return F.o + Vector3.new(x, land.floor(x, z) + up, z)
		end
		local places = {
			{ "an archers' deck", stand }, { "the air", g(100, 300, 55) }, { "a cliff", g(-60, 720, 3) }, { "a tall rock", g(-430, 330, 13) },
			{ "a cave", g(-620, 494, 3) }, { "the other cave", g(630, 446, 3) }, { "the old den", g(-660, -392, 3) }, { "one campfire", F.fires[1].at + Vector3.new(3, 0, 0) }, { "the glade's hall", F.o + Vector3.new(0, 21, 690) },
		}
		for _, q in places do
			clear(inst)
			F.endsAt = clock() + 740
			F.stormUntil = 0
			local s0 = F.shots or 0
			local r = stay(inst, hana, 100, q[2])
			check(r.shots >= 5 or r.near < 14, string.format("%s: %d shots at her, the nearest of them %.0f studs away", q[1], r.shots, r.near))
			if inst.done then
				break
			end
		end
	end

	print("7. the lost")
	do
		F.endsAt = clock() + F.minutes * 60 * 0.7
		local first, second = F.lost[1], F.lost[2]
		check(#F.lost == 5 and first.state == "waiting", "five Hunters are in here somewhere")
		t.put(hana.p, first.at + Vector3.new(4, 0, 0))
		first.use(hana.p)
		check(first.state == "saved" and #(inst.allies or {}) >= 1, "reached: they fight beside her")
		F.endsAt = clock() + F.minutes * 60 * 0.4
		stay(inst, hana, 2, first.at)
		check(second.state == "gone" and F.gone >= 1, "left: they are gone")
	end

	print("8. the two")
	do
		clear(inst)
		F.endsAt = clock() + 600
		local elf, bear = F.bosses.elf, F.bosses.bear
		check(elf.state == "asleep" and bear.state == "awake", "the war-leader sleeps in her camp; the bear woke when she hid in its den", elf.state .. ", " .. bear.state)
		print("        " .. Red.skip(inst, "elf"))
		t.wait(0.5)
		check(elf.state == "awake" and inst.boss and inst.boss.name == elf.name, "the war-leader stands up when you are in her camp")
		local m1 = t.mark()
		stay(inst, hana, 34, nil)
		local tele = 0
		for _, d in t.pushesTo(hana.p, m1) do
			tele += if type(d) == "table" and d.fx == "telegraph" then 1 else 0
		end
		check(tele >= 8, "her moves are marked on the ground first: " .. tele .. " marks")
		elf.m.hum.Health = elf.m.hum.MaxHealth * 0.45
		t.wait(0.8)
		check(elf.phase == 2, "half of her: the second half")
		stay(inst, hana, 24, nil)
		elf.m.hum.Health = 0
		t.wait(0.6)
		check(elf.state == "down" and bear.state == "awake" and bear.angry, "she falls, and the old bear wakes and comes")
		local a = t.fxTo(hana.p, "dungeon", m1)
		check(a[#a] and string.find(a[#a].dungeon.objective, "both bosses 1/2"), "the line says 1/2", a[#a] and a[#a].dungeon.objective)
		t.put(hana.p, F.o + Vector3.new(300, land.floor(300, 400) + 3, 400))
		stay(inst, hana, 45, F.o + Vector3.new(300, land.floor(300, 400) + 3, 400))
		local br = bear.m.model.PrimaryPart
		check(br and (br.Position - root(hana).Position).Magnitude < 170, "it finds her on the other side of the forest", br and math.floor((br.Position - root(hana).Position).Magnitude))
	end

	print("9. both down")
	do
		F.bosses.bear.m.hum.Health = 0
		t.wait(1)
		check(inst.done and inst.state == "won" and F.both, "it is over: won", inst.state)
		local hoard = nil
		for _, c in inst.chests or {} do
			if c.rare == "red" then
				hoard = c
			end
		end
		check(hoard ~= nil, "the Red Hoard stands there")
		check(hana.life.flags.redforest_both == true and (hana.life.flags.redforest_saved or 0) >= 1 and (hana.life.flags.redforest_lost or 0) >= 1, "her life knows who was saved and who was left")
		check(hana.life.redSeat == nil and hana.life.battle == nil, "and nothing holds her any more")
		local c = inst.clears and inst.clears[hana.p]
		check(c and c.haul and c.haul.crystals > 0 and c.haul.money > 0 and c.first and c.streak == 1, "her results plate: graded, and what it paid", c and c.grade)
		check(inst.goal == nil and inst.secret == nil, "and it had no task and no loose stone of its own")
		D.leave(hana.p)
		check(D.of(hana.p) == nil, "she walks out")
	end
	do
		local i2 = open(hana)
		check(i2 and i2.forest and ready(i2), "a second one opens")
		local F2 = i2.forest
		local money0 = hana.life.money
		print("        " .. Red.skip(i2, "last"))
		t.wait(1)
		check(F2.stage == "last", "the last stand")
		local r = stay(i2, hana, 100, nil)
		check(i2.done and i2.state == "won" and not F2.both, "lived through it: won, the smaller way", i2.state)
		check(F2.share and F2.share < 1, "for less of the pay")
		local c = i2.clears and i2.clears[hana.p]
		check(c and c.haul and c.haul.crystals > 0 and c.haul.money > 0 and c.streak == 2 and not c.first, "and the plate shows it too", c and string.format("%s, %s money, %s crystals", c.grade, tostring(c.haul and c.haul.money), tostring(c.haul and c.haul.crystals)))
		local rare = false
		for _, c in i2.chests or {} do
			rare = rare or c.rare == "red"
		end
		check(not rare, "and no Red Hoard")
		check(hana.life.flags.redforest_survived == true, "the life knows that too")
		D.leave(hana.p)
	end

	print("10. a dropped connection")
	do
		local i3 = open(hana)
		check(i3 and i3.forest and ready(i3), "a third")
		local F3 = i3.forest
		local pos = F3.o + Vector3.new(14, land.floor(14, 460) + 3, 460)
		t.put(hana.p, pos)
		t.wait(1.2)
		t.put(hana.p, pos)
		D.left(hana.p)
		check(D.of(hana.p) == nil and not i3.done and F3.seats[hana.p.UserId] ~= nil, "gone: the forest keeps her place")
		check(hana.life.redSeat ~= nil and hana.life.alive, "and her life is not over")
		t.wait(4)
		check(D.of(hana.p) == i3, "back in the same forest")
		check((root(hana).Position - pos).Magnitude < 60, "where she stood")
		-- too late
		D.left(hana.p)
		local seat = hana.life.redSeat
		F3.seats[hana.p.UserId].till = clock() - 1
		hana.session.openingFinished = false
		t.wait(1.5)
		check(i3.done, "nobody left in it: it closes")
		hana.session.openingFinished = true
		-- (a server that died says nothing: she wakes in the street)
		local save = Red.verdicts
		Red.verdicts = {}
		hana.life.redSeat = { job = "somewhere else", inst = 1, key = "dead", untilT = 0 }
		t.wait(3)
		check(hana.life.alive and hana.life.redSeat == nil and hana.life.battle == nil, "a server that closed: back in the street, alive, nothing lost")
		Red.verdicts = save
		hana.life.redSeat = seat
		t.wait(3)
		check(not hana.life.alive, "three minutes gone by: that was a fall")
	end

	print("11. knocked out")
	do
		local i5 = open(ari)
		check(i5 and i5.forest and ready(i5), "Ari goes in alone")
		knock(ari)
		for _ = 1, 120 do
			if D.of(ari.p) == nil and not ari.life.alive then
				break
			end
			t.wait(0.5)
		end
		check(not ari.life.alive and D.of(ari.p) == nil and ari.life.redSeat == nil, "alone and knocked out: this life ends, and nothing keeps her in there")
	end

	print("12. two of them")
	local function pair(): any
		local n0 = t.mark()
		local i = open(jun)
		if not i or not i.forest then
			return nil
		end
		t.walk(tae)
		tae.life.battle, tae.life.pending = nil, nil
		t.put(tae.p, root(jun).Position)
		jun.call("crewInvite", { userId = tae.p.UserId })
		tae.call("crewRespond", { userId = jun.p.UserId, accept = true })
		-- (a raid is joined by its host's own invitation: server/GatePrep)
		S.raidOffers = S.raidOffers or {}
		S.raidOffers[tae.p] = { host = jun.p.UserId, untilTime = clock() + 60, battle = jun.life.battle }
		local rj = tae.call("battleJoin", { host = jun.p.UserId, carried = true })
		check(rj and rj.ok and D.of(tae.p) == i, "Tae goes in after Jun", rj and rj.error)
		ready(i)
		t.wait(1)
		return i, n0
	end
	do
		local i6 = pair()
		if i6 then
			local F6 = i6.forest
			check(F6.party == 2 and F6.cap() > 24, "the forest knows there are two")
			local m6 = t.mark()
			knock(tae)
			t.wait(1)
			check(i6.players[tae.p] == "down" and not i6.done, "Tae is down, and it goes on", i6.players[tae.p])
			local mk = i6.marks and i6.marks[tae.p]
			check(mk and math.abs(mk.Position.Y - F6.onGround(mk.Position).Y) < 1, "the place to help them up is on the snow")
			if mk then
				t.put(jun.p, mk.Position + Vector3.new(2, 3, 0))
				check(D.revive(jun.p, tae.p), "Jun helps them up")
				t.wait(1)
				check(i6.players[tae.p] == "in", "and they stand")
			end
			-- one drops out: the other isn't thrown out
			D.left(tae.p)
			t.wait(0.3)
			check(not i6.done and D.of(jun.p) == i6, "Tae's connection drops: Jun is still in it")
			t.wait(4)
			check(D.of(tae.p) == i6, "and Tae is back")
			-- first way out: the clock
			F6.endsAt = require("./loader").globals.os.clock() + 1
			t.wait(2.5)
			check(i6.done and i6.state == "won" and not F6.both, "the clock runs out: both have lived through it", i6.state)
			D.leave(jun.p)
			D.leave(tae.p)
			check(D.of(jun.p) == nil and D.of(tae.p) == nil and jun.life.alive and tae.life.alive and not jun.life.battle and not tae.life.redSeat, "and both walk out")
		end
		local i7 = pair()
		if i7 then
			local F7 = i7.forest
			safe = true
			Red.skip(i7, "elf")
			t.wait(0.5)
			F7.bosses.elf.m.hum.Health = 0
			t.wait(1)
			-- (the host is lost with one boss down: whoever is left can still finish it)
			F7.bosses.bear.m.hum.Health = 0
			t.wait(1)
			safe = false
			check(i7.done and F7.both and jun.life.flags.redforest_both and tae.life.flags.redforest_both, "second way out: both bosses, for both of them")
			D.leave(jun.p)
			D.leave(tae.p)
			check(D.of(jun.p) == nil and D.of(tae.p) == nil, "and out")
		end
		local i8 = pair()
		if i8 then
			knock(tae)
			t.wait(0.6)
			knock(jun)
			for _ = 1, 160 do
				if i8.done and D.of(jun.p) == nil and D.of(tae.p) == nil then
					break
				end
				t.wait(0.5)
			end
			check(i8.done and D.of(jun.p) == nil and D.of(tae.p) == nil and not jun.life.redSeat and not tae.life.redSeat, "both knocked out: it is over, and nobody is left in there", string.format("%s; jun in %s alive %s seat %s; tae in %s alive %s seat %s %s", tostring(i8.state), tostring(D.of(jun.p) ~= nil), tostring(jun.life.alive), tostring(jun.life.redSeat), tostring(D.of(tae.p) ~= nil), tostring(tae.life.alive), tostring(tae.life.redSeat), tostring(i8.players[tae.p])))
		end
	end

	print("13. broken ground")
	do
		local i4 = open(mina)
		check(i4 and i4.forest ~= nil, "Mina's own Red Gate")
		if i4 then
			local money = mina.life.money
			i4.forest.broken = true
			t.wait(1.5)
			check(D.of(mina.p) == nil and mina.life.alive and mina.life.battle == nil and mina.life.redSeat == nil and mina.life.money == money, "it breaks: she is outside, alive, with everything she had")
		end
	end
end)
