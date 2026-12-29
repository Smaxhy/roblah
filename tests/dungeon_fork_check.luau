--[[
	WHAT IS OVER THE DOOR IS WHAT IS BEHIND IT (server/HunterLive/DungeonForks): the Gates laid out with a fork.
		lune run tests/dungeon_fork_check          both of these
		lune run tests/dungeon_fork_check built    every place that forks, at its lowest rank and its highest: a hoard on one
		                                           side and an easy way on the other, a board over each door in its colour, the
		                                           board's words, nothing of it in the way
		lune run tests/dungeon_fork_check live     a C-rank Hunter alone, one Gate for each kind of side: the line at the top,
		                                           and what is really in there
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local WHAT = process.args[1]

if WHAT == "live" then
	local Rig = require("./work_rig")
	local GateRig = require("./gate_rig")
	Rig.run("dungeon_fork_check live", { maxSeconds = 9000, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" } } }, function(t)
		local D = t.S.HunterLive.dungeons
		local V3 = t.Vector3
		local R = GateRig(t)
		local mina = t.who[1]
		D.forceLayout = "branch"
		local Forks = t.h.require(t.h.serverRoot.HunterLive.DungeonForks)
		-- (out of it, done or not, and the city has forgotten it)
		local function away(inst: any)
			if D.of(mina.p) then
				D.leave(mina.p)
			end
			for _ = 1, 60 do
				if D.instances[inst.id] == nil then
					return
				end
				t.wait(0.5)
			end
		end
		local seen = {}
		for try = 1, 14 do
			if seen.vault and seen.rest and seen.calm and seen.rescue then
				break
			end
			D.salt = 40 + try * 7
			local inst = R.start(mina, {})
			if not inst then
				break
			end
			local f = nil
			for i, r in inst.rooms do
				f = if r.alt then i else f
			end
			-- (which side: one we haven't been in yet)
			local want, room = nil, f and inst.rooms[f]
			for _, L in if room then { room.layout, room.alt } else {} do
				local key = Forks.KEY(L.fork or {})
				if key and not seen[key] and not want then
					want = L
				end
			end
			if not want or not R.toHall(inst, f, { mina }) then
				away(inst)
				continue
			end
			local key = Forks.KEY(want.fork)
			seen[key] = true
			local line = nil
			for _, d in t.pushesTo(mina.p) do
				local v = type(d) == "table" and d.dungeon
				line = if type(v) == "table" and type(v.objective) == "string" and string.find(v.objective, "Pick a door", 1, true) then v.objective else line
			end
			local left = room.layout.center.X < room.alt.center.X
			local L, Rr = if left then room.layout else room.alt, if left then room.alt else room.layout
			t.check(line == Forks.line(L.fork, Rr.fork) and line ~= nil, key .. ": the line at the top says both: " .. tostring(line))
			local hum = mina.p.Character:FindFirstChildOfClass("Humanoid")
			hum.Health = hum.MaxHealth * 0.5
			local chests = #(inst.chests or {})
			t.put(mina.p, want.near + V3.new(0, 3, -14))
			local total, elites = 0, 0
			for _ = 1, 30 do
				if room.state ~= "wait" then
					break
				end
				t.wait(0.25)
			end
			t.check(room.layout == want, key .. ": the door walked through is the way taken")
			total = 0
			for _, n in room.waves or {} do
				total += n
			end
			for _, m in room.monsters or {} do
				elites += if m.elite then 1 else 0
			end
			local here = #(room.monsters or {})
			local healed = hum.Health / hum.MaxHealth
			local cage = room.captive ~= nil
			t.check(R.clear(inst, f, { mina }), key .. ": and it ends")
			t.wait(0.5)
			local got = #(inst.chests or {}) - chests
			local ordinary = inst.rooms[1].total or 0
			if key == "vault" then
				t.check(elites == here and here >= 2 and got == Forks.chests(3), string.format("the hoard: %d guards, every one of them strong, and %d chests as it says", here, got), elites .. " elite, " .. got .. " chests")
			elseif key == "rest" then
				t.check(here == 0 and healed >= 0.85, string.format("the quiet room: nobody in it, and Health from 50%% to %d%%", 100 * healed), here)
			elseif key == "calm" then
				t.check(total <= ordinary * 0.62 and total >= 2, string.format("the easy way: %d of them, where hall 1 had %d", total, ordinary))
			elseif key == "rescue" then
				t.check(cage and (inst.rescued or 0) == 1, "somebody caged, and freed")
			end
			if try <= 2 then
				t.check(R.toEnd(inst, { mina }) and inst.state == "won", "and on to the end of the Gate", inst.state)
			end
			away(inst)
		end
		t.check(seen.vault and seen.rest and seen.calm and seen.rescue, "all four kinds of side were walked into")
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
local Forks = Loader.require(server.HunterLive.DungeonForks)
print("built: every place that forks")
local n, bad, kinds, none, most = 0, {}, {}, 0, 0
for _, t in DB.Types.list do
	if t.breakOnly or not table.find(t.layouts or {}, "branch") then
		continue
	end
	for i, rank in { t.ranks[1], t.ranks[#t.ranks] } do
		if i == 2 and rank == t.ranks[1] then
			continue
		end
		local seed = 300 + rank * 17 + #t.id * 23
		local stages = DB.plan({ theme = t.id, kind = "raid", rank = rank, seed = seed, layout = "branch", stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
		local built = DB.build({ theme = t.id, rank = rank, seed = seed, stages = stages, origin = V3.new(0, 0, 0) })
		local f = nil
		for k, e in built.rooms do
			f = if e.alt then k else f
		end
		if not f then
			none += 1
			continue
		end
		n += 1
		local tag = string.format("%s %d", t.id, rank)
		local function wrong(why: string)
			table.insert(bad, tag .. ": " .. why)
		end
		local A, B = built.rooms[f], built.rooms[f].alt
		local a, c = Forks.KEY(A.fork or {}), Forks.KEY(B.fork or {})
		if not (a and c) or (a == "vault") == (c == "vault") then
			wrong("not one hoard and one easy way: " .. tostring(a) .. " and " .. tostring(c))
			continue
		end
		kinds[a], kinds[c] = (kinds[a] or 0) + 1, (kinds[c] or 0) + 1
		local hall = built.rooms[f - 1]
		local boards = {}
		local parts = 0
		for _, p in hall.holder:GetDescendants() do
			if p:IsA("BasePart") then
				parts += 1
				if p.Name == "ForkBoard" then
					table.insert(boards, p)
				end
				-- (from the middle of the hall to each door: nothing of the signs to walk into)
				if string.sub(p.Name, 1, 4) == "Fork" and p.CanCollide then
					local q = p.CFrame.Position
					for _, side in { A, B } do
						if math.abs(q.X - side.center.X) - p.Size.X / 2 < 10 and q.Y - p.Size.Y / 2 < hall.floorY + 14 then
							wrong(p.Name .. " stands in a doorway")
						end
					end
				end
			end
		end
		most = math.max(most, parts)
		if parts > DB.ROOM_BUDGET.halls[rank] + (DB.LAYOUT_EXTRA.branch or 0) then
			wrong(parts .. " parts in the hall it forks from")
		end
		if #boards ~= 2 then
			wrong(#boards .. " boards")
			continue
		end
		for _, side in { A, B } do
			local key = Forks.KEY(side.fork)
			local K = Forks.SIDE[key]
			local board = nil
			for _, p in boards do
				board = if math.abs(p.CFrame.Position.X - side.center.X) < 3 then p else board
			end
			local gui = board and board:FindFirstChild("Fork")
			if not gui then
				wrong("no board over the door to " .. key)
				continue
			end
			local name, says = gui:FindFirstChild("Name"), gui:FindFirstChild("Says")
			if not name or name.Text ~= K.name or not says or says.Text ~= string.format(K.says, Forks.chests(rank)) then
				wrong("its board says something else")
			end
			local d = side.entryDoor
			if not d or math.abs(d.Color.R - K.color.R) > 0.02 and d.Material == roblox.Enum.Material.Neon then
				wrong("its door isn't in its colour")
			end
			if (side.event == "vault") ~= (key == "vault") or key == "rest" and side.event ~= "rest" or key == "rescue" and not side.cageSpot or key == "vault" and #(side.chestSpots or {}) < Forks.chests(rank) then
				wrong("what is in there isn't what it says: " .. tostring(side.event))
			end
		end
	end
end
local list = {}
for k, v in kinds do
	table.insert(list, k .. " " .. v)
end
table.sort(list)
check(#bad == 0, string.format("%d Gates fork, and each says what is where (the most parts: %d)  [%s]", n, most, table.concat(list, ", ")), table.concat(bad, "\n          ", 1, math.min(12, #bad)))
check(#list == 4, "all four kinds of side are met")
check(none <= 2, "none said to fork that doesn't", none)
local longest = 0
for _, a in Forks.SIDE do
	longest = math.max(longest, #string.format(a.says, 3))
end
check(longest <= 28, "nothing on a board is longer than 28 letters", longest)
if WHAT == nil then
	local out = process.exec("lune", { "run", "tests/dungeon_fork_check", "live" })
	print(out.stdout)
	if not out.ok then
		print(string.sub(out.stderr, 1, 600))
	end
	failures += if out.ok then 0 else 1
end
print(if failures == 0 then "\ndungeon_fork_check: all ok" else string.format("\ndungeon_fork_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
