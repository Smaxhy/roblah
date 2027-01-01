--[[
	WHAT YOU SEE BEFORE YOU HAVE IT (server/HunterLive/DungeonLast): the chest that hangs over a hall, and the last hall before a boss.
		lune run tests/dungeon_last_check           both of these
		lune run tests/dungeon_last_check built     every kind of place: the bowls on the way to the boss's door stand on that stair,
		                                            beside the way through, and nobody bumps into one
		lune run tests/dungeon_last_check live      a C-rank Hunter: the chest hangs, shut and out of reach, and comes down when the
		                                            hall is hers; something hits the last door and they look round at it; the fires
		                                            light; a Gate she leaves takes its chest with it
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local WHAT = process.args[1]

if WHAT == "live" then
	local Rig = require("./work_rig")
	local GateRig = require("./gate_rig")
	Rig.run("dungeon_last_check live", { maxSeconds = 6000, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" } } }, function(t)
		local D = t.S.HunterLive.dungeons
		local V3 = t.Vector3
		local R = GateRig(t)
		local mina = t.who[1]
		D.forceLayout, D.forceDrop, D.forceRide, D.forceTurn = "linear", false, false, nil
		local inst = R.start(mina, {})
		if not inst then
			return
		end
		inst.chestOdds = 100
		local function cues(since: number, what: string): number
			local n = 0
			for _, d in t.pushesTo(mina.p, since) do
				n += if type(d) == "table" and d.fx == "own" and d.what == what then 1 else 0
			end
			return n
		end
		local function wake(i: number): any
			local room = inst.rooms[i]
			t.put(mina.p, room.layout.near + V3.new(0, 3, -14))
			for _ = 1, 60 do
				if room.state == "active" and #(room.monsters or {}) > 0 then
					break
				end
				t.wait(0.25)
			end
			return room
		end
		-- a hall with a chest over it
		local at = nil
		for i = inst.at, #inst.rooms - 2 do
			local r = inst.rooms[i]
			if not at and r.kind == "halls" and not r.mid and (r.event == nil or r.event == "surge" or r.event == "ambush" or r.event == "hazard") and i > inst.at then
				at = i
			end
		end
		at = at or #inst.rooms - 1
		R.toHall(inst, at, { mina })
		local had = #(inst.chests or {})
		local m0 = t.mark()
		local room = wake(at)
		local z = room.prize
		t.check(z ~= nil, "hall " .. at .. ": a chest hangs over it from the first moment", tostring(room.event) .. " " .. tostring(room.prized))
		if z then
			local y = z.chest.body.CFrame.Position.Y - room.layout.floorY
			t.check(y > 8 and y < room.layout.height, string.format("%.0f studs up, under the roof (%d)", y, room.layout.height))
			t.check(#(inst.chests or {}) == had and not D.openChest(z.chest, mina.p) and z.ask.Enabled == false, "it isn't hers yet: it can't be opened, and nothing counts it")
			local solid = 0
			for _, p in z.chest.model:GetDescendants() do
				solid += if p:IsA("BasePart") and p.CanCollide then 1 else 0
			end
			t.check(solid == 0, "nobody bumps into it", solid)
			for _ = 1, 200 do
				if room.state == "cleared" then
					break
				end
				for _, m in room.monsters do
					if D.hpOf(m) > 0 then
						m.hum.Health = 0
					end
				end
				t.wait(0.25)
			end
			t.wait(1)
			y = z.chest.body.CFrame.Position.Y - room.layout.floorY
			t.check(y < 3 and z.ask.Enabled and #inst.chests == had + 1 and cues(m0, "prize") == 1, "the hall is hers: down it comes, once, on the floor", string.format("%.1f up, %d chests, %d cues", y, #inst.chests, cues(m0, "prize")))
			local left = 0
			for _, p in z.chest.model:GetDescendants() do
				left += if string.find(p.Name, "Prize", 1, true) then 1 else 0
			end
			t.check(left == 0, "its chain and its light are gone", left)
			local money = mina.life.money
			t.check(D.openChest(z.chest, mina.p) and mina.life.money > money, "and it opens, and pays")
		end
		-- the last hall
		local last = #inst.rooms - 1
		R.toHall(inst, last, { mina })
		m0 = t.mark()
		room = wake(last)
		t.check(room.last ~= nil, "hall " .. last .. " is the one before the boss's", tostring(room.event))
		if room.last then
			local looked, told = false, 0
			local hum = mina.p.Character:FindFirstChildOfClass("Humanoid")
			-- (a hall made for a new move: that move's own line comes first, and nothing at the door)
			local turn = room.turn
			room.turn = { slot = "R", over = false }
			room.last.next, room.last.till, room.last.n = t.h.now(), t.h.now() + 16, 0
			for _ = 1, 12 do
				hum.Health = hum.MaxHealth
				t.wait(0.25)
			end
			t.check(room.last.n == 0, "while a new move is being tried the door keeps still", room.last.n)
			room.turn, m0 = turn, t.mark()
			room.last.till = nil
			for _ = 1, 40 do
				hum.Health = hum.MaxHealth
				local n = room.last.n
				t.wait(0.25)
				if room.last.n > n then
					for _, m in room.monsters do
						looked = looked or (D.hpOf(m) > 0 and (m.busyUntil or 0) > t.h.now() + 0.3)
					end
				end
			end
			for _, d in t.pushesTo(mina.p, m0) do
				told += if type(d) == "table" and d.fx == "story" and type(d.line) == "string" and string.find(d.line, "other side", 1, true) then 1 else 0
			end
			local n = cues(m0, "knock")
			t.check(n >= 2 and n <= 5, "something hits the door, " .. n .. " times in ten seconds")
			t.check(looked, "and everything in there looks round at it for a moment")
			t.check(told == 1, "one line says so, once", told)
			local prized = room.prized
			for _ = 1, 200 do
				if room.state == "cleared" then
					break
				end
				for _, m in room.monsters do
					if D.hpOf(m) > 0 then
						m.hum.Health = 0
					end
				end
				t.wait(0.25)
			end
			t.wait(3)
			local fires, lit = room.layout.fires or {}, 0
			for _, p in inst.layout.model:GetDescendants() do
				lit += if p.Name == "LastFlame" then 1 else 0
			end
			t.check(#fires >= 4 and lit == #fires and cues(m0, "way") == 1, lit .. " fires light, all the way up to the boss's door", #fires)
			t.check(prized == true or room.mid ~= nil or room.event ~= nil, "it always has a chest", tostring(prized) .. " " .. tostring(room.event))
			local after = cues(m0, "knock")
			t.wait(5)
			t.check(cues(m0, "knock") == after, "and the knocking stops")
		end
		t.check(R.toEnd(inst, { mina }) and inst.state == "won", "and on to the end of the Gate", inst.state)
		R.home(inst, { mina })
		print("left while it hangs")
		local other = R.start(mina, {})
		if other then
			other.chestOdds = 100
			inst = other
			local model = nil
			for i = other.at, #other.rooms - 1 do
				R.toHall(other, i, { mina })
				local r = wake(i)
				if r.prize then
					model = r.prize.chest.model
					break
				end
			end
			t.check(model ~= nil and model.Parent ~= nil, "a chest hangs in this one too")
			D.leave(mina.p)
			for _ = 1, 60 do
				if D.instances[other.id] == nil then
					break
				end
				t.wait(1)
			end
			t.check(model ~= nil and model.Parent == nil and D.instances[other.id] == nil, "she walks out mid-fight, the Gate closes, and it goes with it")
		end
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
print("built: the way up to a boss's door")
local bad, with, without, fires = {}, 0, 0, 0
for k, t in DB.Types.list do
	if t.breakOnly or not t.ranks or not t.ranks[1] then
		continue
	end
	for _, lay in t.layouts or { "linear" } do
		if not DB.STEPPED[lay] then
			continue
		end
		local rank = t.ranks[1 + (k + #lay) % #t.ranks]
		local seed = 40 + k * 13 + #lay
		local stages = DB.plan({ theme = t.id, kind = "raid", rank = rank, seed = seed, layout = lay, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
		local built = DB.build({ theme = t.id, rank = rank, seed = seed, stages = stages, origin = V3.new(0, 0, 0) })
		local ground = {}
		for _, d in built.model:GetDescendants() do
			if d:IsA("BasePart") and d.CanCollide and d:GetAttribute("Floor") == true and not d:GetAttribute("Catch") then
				table.insert(ground, { part = d, cf = d.CFrame, half = d.Size / 2, wedge = d.ClassName == "WedgePart" })
			end
			if d:IsA("BasePart") and d.Name == "LastBowl" and d.CanCollide then
				table.insert(bad, t.id .. " " .. lay .. ": somebody would bump into a bowl")
			end
		end
		local found = false
		for i, e in built.rooms do
			local boss = built.rooms[i + 1]
			if e.fires then
				found = true
				if not boss or not boss.bossSpot then
					table.insert(bad, t.id .. " " .. lay .. ": fires that lead to no boss")
				end
				for _, p in e.fires do
					fires += 1
					local y = Fall.under(ground, p)
					if not y or p.Y - y < 4.5 or p.Y - y > 6.5 then
						table.insert(bad, string.format("%s %s: a bowl %s over the stair", t.id, lay, tostring(y and p.Y - y)))
					end
					if boss and math.abs(p.X - boss.near.X) < 6 then
						table.insert(bad, t.id .. " " .. lay .. ": a bowl in the way through")
					end
				end
			end
		end
		with += if found then 1 else 0
		without += if found then 0 else 1
	end
end
check(#bad == 0, string.format("%d Gates, %d bowls: each on the stair and beside the way", with, fires), #bad .. "\n          " .. table.concat(bad, "\n          ", 1, math.min(12, #bad)))
check(without <= with * 0.1, "every layout with a stair to its boss has them", without .. " have none")
if WHAT == nil then
	local out = process.exec("lune", { "run", "tests/dungeon_last_check", "live" })
	print(out.stdout)
	if not out.ok then
		print(string.sub(out.stderr, 1, 600))
	end
	failures += if out.ok then 0 else 1
end
print(if failures == 0 then "\ndungeon_last_check: all ok" else string.format("\ndungeon_last_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
