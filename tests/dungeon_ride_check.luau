--[[
	THE HALL THAT GOES SOMEWHERE (server/HunterLive/DungeonRide, its deck in DungeonBuilder, client/DungeonRide).
		lune run tests/dungeon_ride_check           all of it
		lune run tests/dungeon_ride_check built     every kind of place that has one, laid out every way it can be, at its
		                                            lowest rank and its highest: whole, clear, within its parts, no edge to fall off
		lune run tests/dungeon_ride_check rules     what happens on it, one step at a time: alone, three together, nobody moving
		lune run tests/dungeon_ride_check live      three friends on the whole server, C-rank: aboard, both ways, on to the end
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local WHAT = process.args[1]
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	failures += if ok then 0 else 1
end

if WHAT == "live" then
	local Rig = require("./work_rig")
	local GateRig = require("./gate_rig")
	Rig.run("dungeon_ride_check live", { maxSeconds = 6000, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" } } }, function(t)
		local D = t.S.HunterLive.dungeons
		local V3 = t.Vector3
		local R = GateRig(t)
		local three = { t.who[1], t.who[2], t.who[3] }
		D.forceLayout, D.forceRide = "linear", true
		local function hp(w: any): number
			local hum = w.p.Character:FindFirstChildOfClass("Humanoid")
			return hum.Health / hum.MaxHealth
		end
		-- (side: which half they stand on when the signs come up; who: how many of them do)
		-- (meanwhile: something that happens to them once it is under way)
		local function ride(all: { any }, side: number, late: any?, meanwhile: any?): any
			local host, friends = all[1], {}
			for k = 2, #all do
				table.insert(friends, all[k])
			end
			local inst = R.start(host, friends)
			if not inst then
				return nil
			end
			local at = nil
			for i, r in inst.rooms do
				at = if r.event == "ride" then i else at
			end
			t.check(at ~= nil, "one of its halls goes somewhere", inst.theme)
			local party = all
			if not at then
				return nil
			end
			t.check(R.toHall(inst, at, all), "they come to it: hall " .. at .. " of " .. #inst.rooms .. ", " .. tostring(inst.rooms[at].name))
			local room, L = inst.rooms[at], inst.rooms[at].layout
			local m = t.mark()
			for k, w in all do
				-- (one of them is slow: still in the doorway of the hall before)
				t.put(w.p, if w == late then L.near + V3.new(0, 3, 14) else V3.new(L.near.X + (k - 2) * 4, L.floorY + 3, L.near.Z - 16))
			end
			local lines, seals, chests0 = {}, 0, #(inst.chests or {})
			local went = nil
			for step = 1, 600 do
				if room.state == "cleared" or inst.done then
					break
				end
				local s = room.ride
				if s and s.phase == "go" and meanwhile and t.h.now() - s.t0 > 1 then
					all = meanwhile(inst, all)
					meanwhile = nil
				end
				if s and s.phase ~= "board" then
					seals = math.max(seals, if room.seal then 1 else 0)
					for k, w in all do
						local p = t.rootPos(w.p)
						if went == nil and w == late then
							went = math.abs(p.Z - L.center.Z) <= L.size.Y / 2
						end
						t.put(w.p, V3.new(L.center.X + side * (10 + k), L.floorY + 3, L.center.Z + (k - 2) * 6))
					end
					if step % 3 == 0 then
						for _, x in room.monsters or {} do
							if D.hpOf(x) > 0 then
								x.hum.Health = 0
								break
							end
						end
					end
				end
				t.wait(0.25)
			end
			for _, w in { party[1] } do
				for _, d in t.pushesTo(w.p, m) do
					local v = type(d) == "table" and d.dungeon
					if type(v) == "table" and v.objective then
						lines[v.objective] = true
					end
				end
			end
			t.wait(0.5)
			local chests = #(inst.chests or {}) - chests0
			t.wait(1)
			return { inst = inst, room = room, seals = seals, went = went, lines = lines, chests = chests, side = room.ride and room.ride.side, all = all }
		end
		local function has(r: any, words: string): boolean
			for line in r.lines do
				if string.find(line, words, 1, true) then
					return true
				end
			end
			return false
		end
		local function done(r: any)
			t.check(r.room.state == "cleared" and r.room.ride.phase == "done", "it arrives, and the hall is theirs", r.room.state .. " " .. tostring(r.room.ride and r.room.ride.phase))
			t.check(r.seals == 1 and r.room.seal == nil and r.room.door == nil, "the way back was shut while it ran; both ways are open now")
			t.check(has(r, "All aboard") and has(r, "Jump") and has(r, "Stand LEFT"), "the line at the top said what to do, each time")
			t.check(R.toEnd(r.inst, r.all) and r.inst.state == "won", "and the Gate goes on to its end", tostring(r.inst.state) .. " at " .. r.inst.at)
			if r.lost then
				-- (whose line broke has a seat kept, and who was beaten is still lying there: it closes on them by itself)
				D.leave(r.all[1].p)
				for _ = 1, 60 do
					if D.instances[r.inst.id] == nil then
						break
					end
					t.wait(5)
				end
				t.check(D.instances[r.inst.id] == nil, "with nobody left to come back, the Gate closes")
				return
			end
			R.home(r.inst, r.all)
		end
		print("1. three of them, one slow, and all to the left")
		local r = ride(three, -1, three[3])
		if r then
			t.check(r.went == true, "whoever was still in the doorway is on it when it leaves")
			t.check(r.side == -1 and r.chests == 2, "the left was the treasure: two chests, as it said", tostring(r.side) .. ", chests " .. r.chests)
			done(r)
		end
		print("2. alone, and to the right")
		r = ride({ three[1] }, 1)
		if r then
			t.check(r.side == 1 and r.chests == 0, "the right was the short way: no more of them, no chest", tostring(r.side) .. ", chests " .. r.chests)
			done(r)
		end
		print("3. three of them: one's line breaks on the deck, one is beaten on it")
		r = ride(three, 1, nil, function(inst: any, all: { any })
			t.h.removePlayer(all[2].p)
			local hum = all[3].p.Character:FindFirstChildOfClass("Humanoid")
			hum.Health = 0
			D.onDown(all[3].p)
			t.check(inst.players[all[2].p] ~= "in", "one of them is gone from the server")
			return { all[1] }
		end)
		if r then
			t.check(r.side == 1, "who is left chooses the way", r.side)
			r.lost = true
			done(r)
		end
		print("4. alone, and out of it while it runs")
		local closed = nil
		r = ride({ three[1] }, 1, nil, function(inst: any, all: { any })
			D.leave(all[1].p)
			closed = inst
			t.wait(1)
			t.check(D.of(all[1].p) == nil, "she is out of it")
			return {}
		end)
		t.check(closed ~= nil and (closed.done or closed.state ~= "fight"), "and the Gate doesn't run on without anybody", closed and closed.state)
	end)
	return
end

local roblox = require("@lune/roblox")
local Loader = require("./loader")
local I = roblox.Instance
local V3 = roblox.Vector3
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3,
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
local Ride = Loader.require(server.HunterLive.DungeonRide)
local Types = DB.Types

-- A LIFE'S FIFTH GATE HAS ONE, wherever it is and whatever the dice say (DungeonFirst.ride)
if WHAT == nil or WHAT == "fifth" then
	print("fifth: the Gate with a ride in it")
	local First = Loader.require(server.HunterLive.DungeonFirst)
	local HW = { state = function(life)
		return life
	end }
	for raids = 0, 8 do
		check((First.ride(HW, { counts = { raids = raids } }, 2) == true) == (raids == 4), "after " .. raids .. " Gates")
	end
	check(First.ride(HW, { counts = { raids = 4 } }, 5) == nil and First.ride(HW, {}, 1) == nil, "never a high rank's")
	local n, without = 0, {}
	for _, t in Types.list do
		if t.breakOnly or not t.ranks or not t.ranks[1] or t.id == "redforest" then
			continue
		end
		for _, rank in t.ranks do
			for seed = 1, if rank <= 3 then 9 else 0 do
				local has, all = 0, {}
				for _, st in DB.plan({ theme = t.id, kind = "raid", rank = rank, seed = seed * 173 + #t.id * 5, ride = true, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } }) do
					has += if st.event == "ride" then 1 else 0
					table.insert(all, st.event or st.shape or st.kind)
				end
				n += 1
				if has ~= 1 then
					table.insert(without, t.id .. " " .. rank .. " (" .. table.concat(all, " ") .. ")")
				end
			end
		end
	end
	check(n > 100 and #without == 0, "one in every place a young Hunter is sent to", #without .. " of " .. n .. ": " .. table.concat(without, ", ", 1, math.min(8, #without)))
end

if WHAT == nil or WHAT == "built" then
	print("built: every place that has one")
	local n, bad, most, none, share = 0, {}, 0, 0, { 0, 0 }
	local kinds = {}
	for _, t in Types.list do
		if t.breakOnly or not t.ranks or not t.ranks[1] then
			continue
		end
		check(Ride.KIND[t.id] ~= nil or t.id == "redforest", t.id .. " has a ride of its own") -- (whatever it is laid out as)
		for _, layout in t.layouts or {} do
			if not Ride.CHAINS[layout] then
				continue
			end
			for i, rank in { t.ranks[1], t.ranks[#t.ranks] } do
				if i == 2 and rank == t.ranks[1] then
					continue
				end
				for seed = 1, 6 do
					local free = DB.plan({ theme = t.id, kind = "raid", rank = rank, seed = seed * 131 + #t.id, layout = layout, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
					share[1] += 1
					for _, st in free do
						share[2] += if st.event == "ride" then 1 else 0
					end
				end
				local seed = 900 + rank * 31 + #t.id * 7
				local stages = DB.plan({ theme = t.id, kind = "raid", rank = rank, seed = seed, layout = layout, ride = true, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
				local at = nil
				for k, st in stages do
					at = if st.event == "ride" then k else at
				end
				if not at then
					-- (a fork and the two halls it opens between take a short Gate whole)
					none += if layout == "branch" then 0 else 1
					continue
				end
				local built = DB.build({ theme = t.id, rank = rank, seed = seed, stages = stages, origin = V3.new(0, 0, 0) })
				local L = built.rooms[at]
				local tag = string.format("%s %s %d", t.id, layout, rank)
				n += 1
				kinds[L.ride or "?"] = (kinds[L.ride or "?"] or 0) + 1
				local function wrong(why: string)
					table.insert(bad, tag .. ": " .. why)
				end
				local parts, floor, walls, rails = 0, nil, 0, 0
				local half, D = L.size.X / 2, L.size.Y
				-- (its brake: nothing of it a plain block, and nothing of it hanging in the air beside the rest)
				local brake = {}
				for _, p in L.holder:GetDescendants() do
					if p:IsA("BasePart") and string.sub(p.Name, 1, 9) == "RideLever" then
						table.insert(brake, p)
					end
				end
				if #brake < 4 then
					wrong("no brake")
				end
				for _, p in brake do
					local near = false
					for _, q in brake do
						near = near or q ~= p and (q.CFrame.Position - p.CFrame.Position).Magnitude < (math.max(p.Size.X, p.Size.Y) + math.max(q.Size.X, q.Size.Y)) / 2 + 0.1
					end
					if p.Shape == roblox.Enum.PartType.Block or not near then
						wrong(p.Name .. (if near then " is a plain block" else " hangs in the air"))
					end
				end
				for _, p in L.holder:GetDescendants() do
					if not p:IsA("BasePart") then
						continue
					end
					parts += 1
					local q = p.CFrame.Position
					if p:GetAttribute("Floor") and p.Name == "Floor" then
						if floor then
							wrong("two floors")
						end
						floor = p
					end
					walls += if p.Name == "RideWall" and p.CanCollide and p.Transparency == 1 and p.Size.Z >= D and math.abs(math.abs(q.X - L.center.X) - half) < 2 and p.Size.Y > 24 then 1 else 0
					rails += if p.Name == "RideRail" and p.Size.Z >= D - 1 then 1 else 0
					-- (down the middle, door to door: nothing to bump into)
					if p.CanCollide and p ~= floor and p.Name ~= "Door" and q.Y + p.Size.Y / 2 > L.floorY + 0.6 and q.Y - p.Size.Y / 2 < L.floorY + 9 and math.abs(q.X - L.center.X) - p.Size.X / 2 < 9.5 and math.abs(q.Z - L.center.Z) < D / 2 - 1 then
						wrong(p.Name .. " stands in the way through")
					end
				end
				most = math.max(most, parts)
				if not floor or floor.Size.X < L.size.X or floor.Size.Z < D or math.abs(floor.CFrame.Position.Y + floor.Size.Y / 2 - L.floorY) > 0.01 then
					wrong("its deck doesn't reach from door to door")
				end
				if walls ~= 2 or rails ~= 2 then
					wrong("an open side: " .. walls .. " walls, " .. rails .. " rails")
				end
				if parts > DB.ROOM_BUDGET.halls[rank] then
					wrong(parts .. " parts")
				end
				if #L.spawns < 10 then
					wrong("room for only " .. #L.spawns .. " of them")
				end
				for _, q in L.spawns do
					if math.abs(q.X - L.center.X) > half - 3 or math.abs(q.Z - L.center.Z) > D / 2 - 3 then
						wrong("one of them would come aboard beside it")
						break
					end
				end
				-- (the room before it and the one after it close its tunnel: no way round the deck's ends)
				if L.wide - L.size.X < 40 then
					wrong("no tunnel to look at")
				end
			end
		end
	end
	local list = {}
	for k, v in kinds do
		table.insert(list, k .. " " .. v)
	end
	table.sort(list)
	check(#bad == 0, string.format("%d of them stand whole, clear and closed (the most parts: %d)  [%s]", n, most, table.concat(list, ", ")), table.concat(bad, "\n          ", 1, math.min(12, #bad)))
	check(#list == 8, "all eight kinds of ride are met")
	check(none <= (n + none) * 0.06, string.format("asked for one, %d of %d had no hall for it", none, n + none))
	check(share[2] / share[1] > 0.42 and share[2] / share[1] < 0.7, string.format("left to chance, %d Gates in a hundred of those laid out one hall after another have one", 100 * share[2] / share[1]))
	local odd = 0
	for _, info in { { first = 3 }, { kind = "red" }, { kind = "double" }, { kind = "break" } } do
		local card = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } }
		local plan = DB.plan({ theme = "mine", rank = 2, seed = 5, ride = true, first = info.first, kind = info.kind or "raid", stages = card })
		for _, st in plan do
			odd += if st.event == "ride" then 1 else 0
		end
	end
	check(odd == 0, "none in a first Gate, a Red Gate, a Double Dungeon or a break", odd)
end

if WHAT == nil or WHAT == "rules" then
	print("rules: what happens on it")
	local T = Ride.TUNE
	local L = { center = V3.new(0, 0, 0), size = roblox.Vector2.new(56, 130), floorY = 0, near = V3.new(0, 0, 65), far = V3.new(0, 0, -65), ride = "cart", wide = 108, height = 40 }
	-- (how: what each of them does. jumps: off the ground as it passes; side: which half; kills: seconds from one of them to the next)
	local function run(folk: { any }, kills: number?): any
		local out = { chests = 0, crystals = 0, knocks = {}, cues = {}, more = 0, said = 0 }
		local room: any = { index = 2, event = "ride", state = "active", layout = L, monsters = {} }
		local serial = 0
		local function some(n: number)
			for _ = 1, n do
				serial += 1
				local part = I.new("Part")
				part.CFrame = roblox.CFrame.new((serial * 13 % 40) - 20, 3, (serial * 29 % 100) - 50)
				table.insert(room.monsters, { id = serial, hum = { Health = 100, MaxHealth = 100 }, model = { PrimaryPart = part } })
			end
			room.waveSize = n
		end
		local X = {
			standing = function() return folk end, at = function(p: any) return p.at end, hp = function(m: any) return m.hum.Health end, tell = function() end,
			knock = function(_: any, p: any, share: number)
				table.insert(out.knocks, { p, share })
			end,
			hurt = function(m: any, amount: number)
				m.hum.Health = math.max(0, m.hum.Health - amount)
				out.hit = (out.hit or 0) + 1
			end,
			send = function(_: any, fx: string, d: any)
				out.cues[fx .. ":" .. d.what] = (out.cues[fx .. ":" .. d.what] or 0) + 1
			end,
			say = function()
				out.said += 1
			end,
			chest = function()
				out.chests += 1
			end,
			crystals = function(_: any, _at: any, n: number)
				out.crystals += n
			end,
			seal = function()
				out.sealed = (out.sealed or 0) + 1
				return {}
			end,
			aboard = function(_: any, p: any, at: any)
				p.at, p.pulled = at, true
			end,
			friends = function() end,
			more = function(_: any, r: any, n: number)
				out.more = n
				some(n)
				r.wave = #r.waves
			end,
		}
		local H = Ride.install(X)
		room.waves, room.wave = H.waves(10), 1
		some(room.waves[1])
		local now, last = 100, 100
		H.start({ id = 1 }, room, now)
		local inst = { id = 1 }
		while H.holds(room) and now < 400 do
			now += 0.1
			local w = room.ride.log
			for _, p in folk do
				if p.acts then
					p.acts(p, room.ride, now)
				end
				if p.jumps and w then
					local when = w.from + (p.at.Z + 65) / 130 * T.log.cross
					p.at = V3.new(p.at.X, if now > when - 0.3 and now < when + 0.2 then 7.5 else 3, p.at.Z)
				end
			end
			if kills and now - last >= kills and room.ride.phase ~= "board" then
				last = now
				for _, m in room.monsters do
					if m.hum.Health > 0 then
						m.hum.Health = 0
						break
					end
				end
			end
			-- (Dungeon's own: the next lot when half of the last is down)
			local left = 0
			for _, m in room.monsters do
				left += if m.hum.Health > 0 then 1 else 0
			end
			if room.wave < #room.waves and left <= math.floor(room.waveSize / 2) then
				room.wave += 1
				some(room.waves[room.wave])
			end
			H.step(inst, room, now)
			local line = H.line(room, now)
			out.long = math.max(out.long or 0, #(line or ""))
		end
		out.secs, out.s = now - 100, room.ride
		return out
	end
	local function one(x: number, more: any?): any
		local p = { at = V3.new(x, 3, 40) }
		for k, v in more or {} do
			p[k] = v
		end
		return p
	end
	local r = run({ one(-12, { jumps = true }) }, 1)
	check(r.s.phase == "done" and r.s.side == -1 and r.chests == T.gold.chests and r.more >= 2, string.format("alone, on the left, jumping: %.0f seconds, two chests, %d more of them", r.secs, r.more), r.s.phase)
	check(#r.knocks == 0 and (r.s.logs or 0) >= 2 and r.s.jumped == r.s.logs, "every log went under them (" .. tostring(r.s.logs) .. ")", #r.knocks)
	check((r.hit or 0) > 0, "and over some of the others")
	r = run({ one(12) }, 1)
	check(r.s.phase == "done" and r.s.side == 1 and r.chests == 0 and r.more == 0, string.format("alone, on the right: %.0f seconds, no chest and no more of them", r.secs))
	local worst = 0
	for _, k in r.knocks do
		worst = math.max(worst, k[2])
	end
	check(#r.knocks == r.s.logs and worst <= 0.07, string.format("who doesn't jump is hit once by each, for %d%% at most", 100 * worst), #r.knocks)
	check(r.secs < 40 and r.long <= 64, "it is over in less than " .. math.ceil(r.secs) .. " seconds, and says it in " .. r.long .. " letters")
	r = run({ one(-8), one(-15), one(9) }, 0.6)
	check(r.s.side == -1, "three of them, two on the left: left")
	r = run({ one(-8), one(9) }, 0.6)
	check(r.s.side == -1 and r.chests == 2, "one on each side: the treasure")
	r = run({ one(5, { at = V3.new(5, 3, 90) }), one(4) }, 0.6)
	check(r.s.phase == "done", "one still in the doorway when it leaves")
	local slow = one(5, { at = V3.new(5, 3, 90) })
	r = run({ slow, one(4) }, 0.6)
	check(slow.pulled and r.sealed == 1, "is pulled on before the way back shuts")
	r = run({ one(5) }, nil)
	check(r.s.phase == "done" and r.secs <= T.latest + T.aboard + T.brake + 2, string.format("nobody lifts a hand: it still arrives (%.0f seconds)", r.secs), r.s.phase)
	r = run({ one(3, { acts = function(p: any, s: any)
		p.at = V3.new(if s.phase == "fork" then -14 else 14, 3, 20)
	end }) }, 0.8)
	check(r.s.side == -1, "who runs over to the left when the signs come up gets the left")
end

if WHAT == nil then
	-- (the live half has a server of its own)
	local out = process.exec("lune", { "run", "tests/dungeon_ride_check", "live" })
	print(out.stdout)
	if not out.ok then
		print(string.sub(out.stderr, 1, 600))
	end
	failures += if out.ok then 0 else 1
end
print(if failures == 0 then "\ndungeon_ride_check: all ok" else string.format("\ndungeon_ride_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
