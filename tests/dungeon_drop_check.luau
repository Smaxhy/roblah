--[[
	A FLOOR THAT ENDS IN PLACES, AND FLOORS THAT AREN'T ALL ON THE LEVEL (server/HunterLive/DungeonDrops, DungeonBuilder.stepsOf).
		lune run tests/dungeon_drop_check           both of these
		lune run tests/dungeon_drop_check built     every kind of place that can have one: no floor over it, light along every edge of
		                                            it, nothing lying over it or standing in it, ground from door to door, a walk
		                                            behind it, nobody and nothing put over it; and every stair whole, the boss's going up
		lune run tests/dungeon_drop_check live      a C-rank Hunter: a foe is knocked over the edge (and counts for XP, the day's task
		                                            and the hall like any other), a strong one climbs out again, so does an ordinary
		                                            one two ranks above whoever threw it, one that only walked in is put back; a
		                                            friend of the party's goes round, and is put back if thrown in; the Hunter falls,
		                                            and it isn't the end of them
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local WHAT = process.args[1]

if WHAT == "live" then
	local Rig = require("./work_rig")
	local GateRig = require("./gate_rig")
	Rig.run("dungeon_drop_check live", { maxSeconds = 6000, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" } } }, function(t)
		local D = t.S.HunterLive.dungeons
		local V3 = t.Vector3
		local R = GateRig(t)
		local mina = t.who[1]
		local Thrown = t.h.require(t.h.serverRoot.HunterLive.Thrown)
		local FellScreen = 0
		D.forceLayout, D.forceDrop, D.forceRide = "linear", true, false
		local inst = R.start(mina, {})
		if not inst then
			return
		end
		local at = nil
		for i, r in inst.rooms do
			at = if r.layout.pits and not at then i else at
		end
		t.check(at ~= nil, "one of its halls has a drop in it", inst.theme)
		if not at then
			return
		end
		t.check(R.toHall(inst, at, { mina }), "she comes to it: hall " .. at .. " of " .. #inst.rooms)
		local room, L = inst.rooms[at], inst.rooms[at].layout
		local pit = L.pits[1]
		local n0 = t.mark()
		t.put(mina.p, L.near + V3.new(0, 3, -14))
		for _ = 1, 60 do
			if room.state == "active" and #(room.monsters or {}) > 0 then
				break
			end
			t.wait(0.25)
		end
		local told = false
		for _, d in t.pushesTo(mina.p, n0) do
			told = told or (type(d) == "table" and d.fx == "story" and type(d.line) == "string" and string.find(d.line, "over the edge", 1, true) ~= nil)
		end
		t.check(told, "one line says what it is, the first time")
		local function small(): any
			for _, m in room.monsters do
				if m.hum.Health > 0 and not m.elite and not m.mid and not m.goalFor and m.model.PrimaryPart and Thrown.can(m) then
					return m
				end
			end
			return nil
		end
		-- (its edge: out in the hall, a step from the drop)
		local side = if (pit.x0 + pit.x1) / 2 > L.center.X then 1 else -1
		local edge = V3.new(if side > 0 then pit.x0 - 3 else pit.x1 + 3, L.floorY + 3, (pit.z0 + pit.z1) / 2)
		local env = {
			clear = function(_from: any, _dir: any, studs: number)
				return studs
			end,
			near = function()
				return {}
			end,
			stun = function() end, fx = function() end,
			floor = function(p: any)
				local list = t.h.require(t.h.serverRoot.HunterLive.DungeonFall).ground(inst)
				return t.h.require(t.h.serverRoot.HunterLive.DungeonFall).under(list, p) ~= nil
			end,
			now = t.h.now,
		}
		local m = small()
		t.check(m ~= nil, "there is an ordinary one of them")
		if m then
			t.put(mina.p, edge + V3.new(-side * 4, 0, 0))
			m.model:PivotTo(t.CFrame.new(edge))
			local before = #inst.rooms
			local crystals = inst.dropped or 0
			local Prog = t.S.HunterLive.progress
			local st = Prog.stateOf(mina.session)
			local xp0, kills0, standing0 = st.xp + (st.level or 0) * 1e6, st.stats.kills or 0, 0
			for _, o in room.monsters do
				standing0 += if D.hpOf(o) > 0 then 1 else 0
			end
			t.check(Thrown.go(m, V3.new(side, 0, 0), 26, env) and m.overAt ~= nil, "a blow that knocks takes it over the edge")
			m.model:PivotTo(t.CFrame.new(V3.new((pit.x0 + pit.x1) / 2, L.floorY - 12, (pit.z0 + pit.z1) / 2)))
			t.wait(1)
			-- (a body that has been put away reads as new: what counts is that it was booked as beaten)
			local left = 0
			for _, o in room.monsters do
				left += if o == m and o.hum.Health > 0 and o.model.Parent and not o.credited then 1 else 0
			end
			t.check(left == 0 and (inst.dropped or 0) == crystals + 1 and before > 0, "and it is gone, and counts as beaten", tostring(m.credited) .. " " .. tostring(m.hum.Health))
			local gone = false
			for _, d in t.pushesTo(mina.p, n0) do
				gone = gone or (type(d) == "table" and d.fx == "drop" and d.what == "gone")
			end
			t.check(gone, "seen and heard")
			local standing1 = 0
			for _, o in room.monsters do
				standing1 += if D.hpOf(o) > 0 and (o.wave or 1) == (m.wave or 1) then 1 else 0
			end
			t.check(m.credited == true and st.xp + (st.level or 0) * 1e6 > xp0, "it pays its XP to whoever threw it", string.format("%s, %d XP more", tostring(m.credited), st.xp + (st.level or 0) * 1e6 - xp0))
			t.check((st.stats.kills or 0) == kills0 + 1, "it counts for the day's task", (st.stats.kills or 0) - kills0)
			t.check(m.fallen == true and standing1 == standing0 - 1, "it goes through the same door as every other kill (the crystal it may leave), and the hall has one less to go", tostring(m.fallen) .. " " .. standing0 .. " -> " .. standing1)
		end
		-- an ordinary one, thrown by somebody two ranks under the Gate
		local far = small()
		if far then
			local hole = V3.new((pit.x0 + pit.x1) / 2, L.floorY - 12, (pit.z0 + pit.z1) / 2)
			local form = mina.life.form
			mina.life.form = "hunter_e"
			local rank = t.HW.playerRank(t.sim, mina.life)
			local hp, dropped = far.hum.Health, inst.dropped or 0
			local lost = {}
			for k = 1, 3 do
				far.overAt, far.lastBy = t.h.now(), mina.p
				far.model:PivotTo(t.CFrame.new(hole))
				t.wait(1)
				lost[k] = (hp - far.hum.Health) / far.hum.MaxHealth
			end
			t.check(rank == 1 and D.hpOf(far) > 0 and (inst.dropped or 0) == dropped and lost[1] > 0.05 and lost[1] < 0.3 and far.model.PrimaryPart.CFrame.Position.Y > L.floorY - 2,
				string.format("an E-rank throws a C-rank one in: it climbs out, %d%% the worse", 100 * lost[1]), string.format("rank %s, %.0f%%", tostring(rank), 100 * lost[1]))
			t.check(lost[3] == lost[1], "and throwing it in again at once takes nothing more", string.format("%.2f %.2f %.2f", lost[1], lost[2], lost[3]))
			mina.life.form = form
			far.hum.Health = 0
			t.wait(0.5)
		end
		-- a friend of the party's: round it, and out of it
		do
			local hole = V3.new((pit.x0 + pit.x1) / 2, L.floorY - 12, (pit.z0 + pit.z1) / 2)
			local AI = t.h.require(t.h.serverRoot.HunterLive.MonsterAI)
			local worst, late = nil, nil
			for _, size in { 0.7, 1, 1.6 } do -- (0.7: the party's own, server/HunterLive/AllyMind)
				for _, p in L.pits do
					local cx, cz = (p.x0 + p.x1) / 2, (p.z0 + p.z1) / 2
					for _, way in { { V3.new(cx, 0, p.z1 + 12), V3.new(cx, 0, p.z0 - 12) }, { V3.new(cx, 0, p.z0 - 12), V3.new(cx, 0, p.z1 + 12) }, { V3.new(p.x0 - 9, 0, cz + 5), V3.new(p.x1 + 9, 0, cz - 5) }, { V3.new(p.x0 - 9, 0, p.z1 + 6), V3.new(p.x1 + 9, 0, p.z0 - 6) } } do
						local at, to, steps = way[1], way[2], 0
						while (to - at).Magnitude > 3 and steps < 400 do
							steps += 1
							local next_ = AI.steer({ obstacles = L.obstacles, pits = L.pits, def = { size = size } }, at, to)
							local d = V3.new(next_.X - at.X, 0, next_.Z - at.Z)
							if d.Magnitude < 0.01 then
								break
							end
							at += d.Unit * math.min(1, d.Magnitude)
							if at.X > p.x0 and at.X < p.x1 and at.Z > p.z0 and at.Z < p.z1 then
								worst = worst or string.format("size %.1f, %s to %s: %.0f, %.0f", size, tostring(way[1]), tostring(way[2]), at.X - cx, at.Z - cz)
							end
						end
						if (to - at).Magnitude > 3 then
							late = late or string.format("size %.1f, %s to %s: stuck at %s", size, tostring(way[1]), tostring(way[2]), tostring(at))
						end
					end
				end
			end
			t.check(worst == nil, "whoever walks from one side of it to the other goes round it (a party's friend, a foe, a big one)", worst)
			t.check(late == nil, "and gets there", late)
			local Npcs = t.h.require(t.h.serverRoot.HunterLive.Npcs)
			local r = Npcs.responder("hunter", edge, edge + V3.new(0, 0, 10), {})
			if r then
				r.fighter, r.dungeon, r.rank, r.hostLife = true, inst.id, 3, mina.life
				r.ally = { name = "Test Friend", rank = 3, class = "fighter", hp = 100, maxHp = 100 }
				r.hum.MaxHealth, r.hum.Health = 1000, 1000
				inst.allies = inst.allies or {}
				table.insert(inst.allies, r)
				t.wait(0.6)
				r.model:PivotTo(t.CFrame.new(hole))
				t.wait(1)
				local q = r.model.PrimaryPart.CFrame.Position
				local over = false
				for _, p in L.pits do
					over = over or q.X > p.x0 and q.X < p.x1 and q.Z > p.z0 and q.Z < p.z1
				end
				t.check(q.Y > L.floorY - 2 and not over and r.hum.Health > 0 and not r.ally.down, "a friend thrown in by a boss stands on the floor again, still up", tostring(q))
				table.remove(inst.allies, table.find(inst.allies, r) or 1)
				pcall(Npcs.removeResponder, r)
			end
		end
		-- one that only walked in
		local w = small()
		if w then
			local hp = w.hum.Health
			w.overAt = nil
			w.model:PivotTo(t.CFrame.new(V3.new((pit.x0 + pit.x1) / 2, L.floorY - 12, (pit.z0 + pit.z1) / 2)))
			t.wait(1)
			local p = w.model.PrimaryPart.CFrame.Position
			t.check(w.hum.Health > 0 and w.hum.Health >= hp * 0.99 and p.Y > L.floorY - 2, "one that only walked in is put back", p)
			-- a strong one
			w.elite = w.elite or { id = "test" }
			w.overAt = t.h.now()
			local hp2 = w.hum.Health
			w.model:PivotTo(t.CFrame.new(V3.new((pit.x0 + pit.x1) / 2, L.floorY - 12, (pit.z0 + pit.z1) / 2)))
			t.wait(1)
			p = w.model.PrimaryPart.CFrame.Position
			t.check(w.hum.Health > 0 and w.hum.Health < hp2 and p.Y > L.floorY - 2, string.format("a strong one hauls itself out again, %d%% of its Health the worse", 100 * (hp2 - w.hum.Health) / w.hum.MaxHealth))
			w.elite = nil
		end
		-- she falls in herself
		local hum = mina.p.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		t.put(mina.p, edge + V3.new(-side * 8, 0, 0))
		t.wait(0.6)
		local n1 = t.mark()
		t.put(mina.p, V3.new((pit.x0 + pit.x1) / 2, L.floorY - 12, (pit.z0 + pit.z1) / 2))
		t.wait(0.8)
		local q = mina.p.Character.HumanoidRootPart.CFrame.Position
		local back = false
		for _, d in t.pushesTo(mina.p, n1) do
			if type(d) == "table" and d.fx == "fell" then
				FellScreen += 1
			end
			back = back or (type(d) == "table" and d.fx == "drop" and d.what == "back")
		end
		t.check(q.Y > L.floorY and hum.Health > hum.MaxHealth * 0.5 and back, "she falls, and stands where she last stood", string.format("%.0f, %.0f%%", q.Y - L.floorY, 100 * hum.Health / hum.MaxHealth))
		t.check(FellScreen == 0, "and nobody is shown the end of a life for it", FellScreen)
		t.check(R.toEnd(inst, { mina }) and inst.state == "won", "and on to the end of the Gate, up the last stair", inst.state)
		R.home(inst, { mina })
		-- (every Gate that may have one does, for the moment: her tenth still has none, her eleventh has)
		local DropsHere = t.h.require(t.h.serverRoot.HunterLive.DungeonDrops)
		local was = DropsHere.CHANCE
		-- (halls in a row: a maze or a climb has no hall for one. And three Gates each, not one: some have a floor
		-- that is all taken up)
		local laid = D.forceLayout
		D.forceDrop, D.forceLayout, DropsHere.CHANCE = nil, "linear", 1
		for _, c in { { 9, false, "her tenth Gate has no hole in it" }, { 10, true, "her eleventh may" } } do
			local n, went = 0, 0
			for _ = 1, 3 do
				local gw = t.HW.state(R.begin(mina))
				gw.counts = gw.counts or {}
				gw.counts.raids = c[1]
				t.walk(mina)
				local gate = R.enter(mina, {})
				for _, r in if gate then gate.rooms else {} do
					n += if r.layout.pits then 1 else 0
				end
				if gate then
					went += 1
					D.abandon(gate) -- (left half way, it would keep her seat a while)
					t.wait(0.5)
				end
				if n > 0 then
					break
				end
			end
			t.check(went > 0 and (n > 0) == c[2], c[3], n .. " holes in " .. went .. " Gates")
		end
		D.forceLayout = laid
		DropsHere.CHANCE = was
	end)
	return
end

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	failures += if ok then 0 else 1
end
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local V3 = roblox.Vector3
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Fall = Loader.require(server.HunterLive.DungeonFall)
local Drops = DB.Drops
print("built: every kind of place that can have one")
local bad, asked, with, halls, kinds, most = {}, 0, 0, 0, {}, 0
local stairs, up, level = 0, 0, 0
local OWN = { PitWall = true, PitKerb = true, PitLine = true, PitPost = true, PitLamp = true, Pit = true, PitGlow = true, PitRock = true, Depth = true, Light = true, Shaft = true }
for _, t in DB.Types.list do
	if t.breakOnly then
		continue
	end
	local done = {}
	for _, lay in t.layouts or { "linear" } do
		if not (Drops.LAYOUTS[lay] or DB.STEPPED[lay]) then
			continue
		end
		for i, rank in { t.ranks[1], t.ranks[#t.ranks] } do
			if done[lay .. rank] or (i == 2 and (#t.id + #lay) % 2 == 0) then
				continue
			end
			done[lay .. rank] = true
			local seed = 90 + rank * 31 + #t.id * 7 + #lay
			local stages = DB.plan({ theme = t.id, kind = "raid", rank = rank, seed = seed, layout = lay, drop = true, ride = false, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
			local built = DB.build({ theme = t.id, rank = rank, seed = seed, stages = stages, origin = V3.new(0, 0, 0) })
			local tag = string.format("%s %s %d", t.id, lay, rank)
			local function wrong(why: string)
				table.insert(bad, tag .. ": " .. why)
			end
			local inst = { layout = built, rooms = {} }
			for _, e in built.rooms do
				table.insert(inst.rooms, { layout = e })
			end
			local ground = {}
			for _, d in built.model:GetDescendants() do
				if d:IsA("BasePart") and d.CanCollide and d:GetAttribute("Floor") == true and not d:GetAttribute("Catch") then
					table.insert(ground, { part = d, cf = d.CFrame, half = d.Size / 2, wedge = d.ClassName == "WedgePart" })
				end
			end
			if Drops.LAYOUTS[lay] then
				asked += 1
			end
			local has = false
			for k, e in built.rooms do
				if e.pits then
					has = true
					halls += 1
					kinds[#e.pits .. (if stages[k].drop then " " .. stages[k].drop else "")] = (kinds[#e.pits .. (if stages[k].drop then " " .. stages[k].drop else "")] or 0) + 1
					local X, Z = e.center.X, e.center.Z
					local parts = e.holder:GetDescendants()
					local lines = 0
					for _, p in e.pits do
						for a = 0.1, 0.9, 0.2 do
							for c = 0.1, 0.9, 0.2 do
								local q = V3.new(p.x0 + (p.x1 - p.x0) * a, e.floorY + 2, p.z0 + (p.z1 - p.z0) * c)
								if Fall.under(ground, q) then
									wrong("there is a floor over it")
								end
							end
						end
						if math.min(math.abs(p.x0 - X), math.abs(p.x1 - X)) < 14 then
							wrong("it reaches into the way through")
						end
						local outer = math.max(math.abs(p.x0 - X), math.abs(p.x1 - X))
						if e.size.X / 2 - outer < 20 then
							wrong("no walk behind it")
						end
						for _, s in { e.spawns, e.chestSpots or {}, e.highSpawns or {}, { e.cageSpot }, { e.restSpot } } do
							for _, q in s do
								if q.X > p.x0 - 3 and q.X < p.x1 + 3 and q.Z > p.z0 - 3 and q.Z < p.z1 + 3 then
									wrong("somebody or something is put over it")
								end
							end
						end
					end
					local count = 0
					for _, d in parts do
						if not d:IsA("BasePart") then
							continue
						end
						count += 1
						if d.Name == "PitLine" then
							lines += 1
							if d.Material ~= roblox.Enum.Material.Neon then
								wrong("an edge that doesn't burn")
							end
						end
						local q, s = d.CFrame.Position, d.Size
						local r = d.CFrame
						local hx = (math.abs(r.RightVector.X) * s.X + math.abs(r.UpVector.X) * s.Y + math.abs(r.LookVector.X) * s.Z) / 2
						local hz = (math.abs(r.RightVector.Z) * s.X + math.abs(r.UpVector.Z) * s.Y + math.abs(r.LookVector.Z) * s.Z) / 2
						local hy = (math.abs(r.RightVector.Y) * s.X + math.abs(r.UpVector.Y) * s.Y + math.abs(r.LookVector.Y) * s.Z) / 2
						if not OWN[d.Name] and d.Transparency < 0.6 and q.Y - hy < e.floorY + 6 and q.Y + hy > e.floorY - 3.5 then
							for _, p in e.pits do
								if q.X + hx > p.x0 + 2 and q.X - hx < p.x1 - 2 and q.Z + hz > p.z0 + 2 and q.Z - hz < p.z1 - 2 then
									wrong(string.format("%s hangs over it (%.0f up)", d.Name, q.Y - e.floorY))
								end
							end
						end
					end
					if lines ~= 4 * #e.pits then
						wrong(lines .. " lines of light round " .. #e.pits)
					end
					most = math.max(most, count)
					local _ = Z
				end
				-- (ground all the way: down the middle of it from its near door to its far one, and on to the next)
				if not e.islands and not e.wide and lay ~= "loop" and lay ~= "hub" and lay ~= "field" and lay ~= "maze" and (k == 1 or not e.alt) and not e.isAlt then
					local x = e.near.X
					if math.abs(e.near.X - e.center.X) < 1 then
						local z, was = e.near.Z - 2, e.floorY
						while z > e.center.Z - e.size.Y / 2 + 2 do
							local y = Fall.under(ground, V3.new(x, was + 2.5, z))
							if not y or math.abs(y - was) > 1.6 then
								wrong(string.format("room %d: no way on at %.0f", k, z - e.near.Z))
								break
							end
							was = y
							z -= 2
						end
					end
				end
			end
			with += if has then 1 else 0
			-- the stairs: from each room's way on to the next one's way in
			for k = 1, #built.rooms - 1 do
				local a, c = built.rooms[k], built.rooms[k + 1]
				if a.alt or c.alt or (lay ~= "linear" and lay ~= "gauntlet" and not c.bossSpot) or lay == "hub" or lay == "field" or lay == "descent" then
					continue
				end
				if math.abs(a.exitCF.Position.X - c.near.X) > 1 then
					continue
				end
				if a.floorY == c.floorY then
					level += 1
				else
					stairs += 1
					up += if c.bossSpot and c.floorY > a.floorY then 1 else 0
				end
				if c.bossSpot and DB.STEPPED[lay] and not (k > 1 and built.rooms[k].alt) and c.floorY < a.floorY + 6 and not stages[k].branch then
					wrong("the boss's door isn't at the top of a stair")
				end
				local z, was = a.exitCF.Position.Z + 3, a.floorY
				while z > c.near.Z - 3 do
					local y = Fall.under(ground, V3.new(c.near.X, was + 2.5, z))
					if not y or math.abs(y - was) > 1.6 then
						wrong(string.format("the stair from room %d breaks off (%.0f, %s)", k, z - a.exitCF.Position.Z, tostring(y and y - was)))
						break
					end
					was = y
					z -= 1.5
				end
				if math.abs(was - c.floorY) > 1.6 then
					wrong("the stair doesn't come out on the next floor")
				end
			end
		end
	end
end
local list = {}
for k, v in kinds do
	table.insert(list, k .. ": " .. v)
end
table.sort(list)
local short, seen = {}, {}
for _, w in bad do
	seen[w] = (seen[w] or 0) + 1
	if seen[w] == 1 then
		table.insert(short, w)
	end
end
check(#bad == 0, string.format("%d halls with a drop, as they should be (the most parts: %d)  [%s]", halls, most, table.concat(list, ", ")), #short .. "\n          " .. table.concat(short, "\n          ", 1, math.min(24, #short)))
check(with >= asked * 0.8, string.format("asked for one, %d of %d Gates have it", with, asked))
check(stairs > 40 and up > 20, string.format("%d stairs between two halls (%d on the level), %d of them up to the boss's door", stairs, level, up))
-- (left to chance)
-- (one raid Gate in four from D-rank up, laid out as they fall; none at E-rank, and none in a life's first ten)
local some, none, of, low = 0, 0, 0, 0
for k, place in DB.Types.list do
	for seed = 1, if place.breakOnly then 0 else 40 do
		local rank = (place.ranks or { 1 })[1 + seed % #(place.ranks or { 1 })]
		local stages = DB.plan({ theme = place.id, kind = "raid", rank = rank, seed = seed * 7 + k * 211, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
		local n = 0
		for _, st in stages do
			n += if st.drop then 1 else 0
			if st.drop and (st.mid or st.event == "ride") then
				n += 100
			end
		end
		if rank == 1 then
			low += n
			continue
		end
		of += 1
		some += if n > 0 then 1 else 0
		none += if n > 2 then 1 else 0
	end
end
check(some > of * 0.2 and some < of * 0.3 and none == 0, string.format("left to chance, %.0f of %d Gates in a hundred have one", some / of * 100, of))
check(low == 0, "and none at E-rank", low)
check(Drops.may({ raids = 9 }) == false and Drops.may(nil) == false and Drops.may({ raids = 10 }) == nil and Drops.may({ raids = 2 }, true) == true and Drops.may({ raids = 40 }, false) == false, "none in the first ten Gates of a life")
for _, c in { { first = 2 }, { kind = "red" }, { kind = "double" }, { kind = "break" } } do
	local info = { theme = "cavern", kind = c.kind or "raid", first = c.first, rank = 1, seed = 5, layout = "linear", drop = true, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } }
	local ok, stages = pcall(DB.plan, info)
	local n = 0
	for _, st in if ok then stages else {} do
		n += if st.drop or st.rolls then 1 else 0
	end
	check(n == 0, "none in " .. (if c.first then "a first Gate" else "a " .. c.kind))
end
if WHAT == nil then
	local out = process.exec("lune", { "run", "tests/dungeon_drop_check", "live" })
	print(out.stdout)
	if not out.ok then
		print(string.sub(out.stderr, 1, 600))
	end
	failures += if out.ok then 0 else 1
end
print(if failures == 0 then "\ndungeon_drop_check: all ok" else string.format("\ndungeon_drop_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
