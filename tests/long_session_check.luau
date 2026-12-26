--[[
	A LONG EVENING ON ONE SERVER: one Hunter goes through Gate after Gate, won and walked out of in
	turn, on the live server. After each, everything the Gate put into the world is gone again: its
	halls, its monsters, its loot, its effects. Nothing may pile up, or the game gets slower the
	longer a server runs.
		lune run tests/long_session_check [gates]        (8 of them)
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env = rig.env
local S, sim, HW = env.S, env.sim, env.Engine.HunterWorld
local CF = env.roblox.CFrame
local player, session = rig.player, rig.session
local D = S.HunterLive.dungeons
session.openingFinished = true
D.forceGoal, D.salt = "clear", 11
local GATES = tonumber(process.args[1]) or 8

local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end

local world = env.unwrap(env.workspace)
-- what stands in the world, by where it hangs: { path = how many }
local function census(): ({ [string]: number }, number)
	local out, all = {}, 0
	for _, top in world:GetChildren() do
		if top.Name == player.Name then
			continue
		end
		for _, kid in top:GetChildren() do
			-- (the people walking the city and the crystals lying in it come and go with the hour: each has
			-- its own ceiling, looked at below)
			if kid.Name == "LiveNPCs" or kid.Name == "Crystals" or kid.Name == "Places" then
				continue
			end
			local n = #kid:GetDescendants() + 1
			local key = top.Name .. "/" .. kid.Name
			out[key] = (out[key] or 0) + n
			all += n
		end
		out[top.Name] = (out[top.Name] or 0) + 1
		all += 1
	end
	return out, all
end
local function more(a: { [string]: number }, b: { [string]: number }): string
	local list = {}
	for k, n in b do
		local d = n - (a[k] or 0)
		if d > 0 then
			table.insert(list, { k = k, d = d })
		end
	end
	table.sort(list, function(x, y)
		return x.d > y.d
	end)
	local out = {}
	for i = 1, math.min(6, #list) do
		table.insert(out, string.format("%s +%d", list[i].k, list[i].d))
	end
	return table.concat(out, ", ")
end

local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
local function goIn(i: number): any
	local rank = (i - 1) % 4 + 1
	local life = rig.dress({ class = CLASSES[(i - 1) % #CLASSES + 1], rank = rank, kind = "typical", level = 20 + rank * 10 })
	life.age, life.year, life.flags.awakened = 24, 8 + i, true
	HW.state(life).mode = "normal"
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, rank = rank, kind = "gate" })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank, inc.kind = rank, rank, "gate"
	life.pending, life.queue, life.scheduled = nil, {}, {}
	local letter = ({ "e", "d", "c", "b", "a", "s" })[rank]
	local id = if sim.eventsById["hw_raid_" .. letter] then "hw_raid_" .. letter else "hw_raid_" .. string.upper(letter)
	HW.queueCard(sim, life, id, inc, "raider")
	sim:advance(life, sim.newReport(), true)
	local go = nil
	for k, c in sim.eventsById[id].choices do
		go = if c.go then k else go
	end
	sim:choose(life, go, nil)
	assert(life.battle and D.enter(player, session), "never got in")
	return D.of(player), rank
end
local function beat(n: number)
	for _ = 1, n do
		env.tick(0.1)
	end
end

beat(20)
local base, n0 = census()
print(string.format("%d things in the world before the first Gate", n0))
local after: { number } = {}
local first: any = nil
for i = 1, GATES do
	local inst, rank = goIn(i)
	local flee = i % 3 == 0
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	local _, inside = census()
	local rooms = #inst.rooms
	for t = 1, 1500 do
		if inst.done then
			break
		end
		if flee and t > 60 then
			D.leave(player)
			break
		end
		hum.Health = hum.MaxHealth
		local room = inst.rooms[inst.at]
		if not room then
			break
		end
		if room.state == "active" then
			if inst.boss and inst.boss.room == room.index and room.holdUntil and room.holdUntil > env.now() + 0.2 then
				room.holdUntil = env.now()
			end
			for _, m in table.clone(room.monsters or {}) do
				if t % 4 == 0 and D.hpOf(m) > 0 then
					m.hum.Health = 0
				end
			end
			if room.task then
				room.task.over = true
			end
			if room.restUntil then
				room.restUntil = env.now()
			end
		end
		local L2 = room.layout
		local at = if room.state == "active" and room.layout.exitCF and (room.event == "collapse" or room.event == "gauntlet") then (room.layout.exitCF * CF.new(0, 0, -8)).Position else L2.center
		root.CFrame = CF.new(at.X, (L2.floorY or root.CFrame.Position.Y - 3) + 3, at.Z)
		env.tick(0.1)
	end
	local how = if flee then "walked out" elseif inst.state == "won" then "won" else "stuck"
	beat(30)
	D.leave(player)
	beat(450) -- (45 seconds in the city: what a Gate leaves lying is swept by then)
	local now, n = census()
	table.insert(after, n)
	print(string.format("  Gate %d (%s, %s, %d halls): %d things while inside, %d after", i, ({ "E", "D", "C", "B" })[rank], how, rooms, inside, n))
	do
		local live = world:FindFirstChild("BitLevelingLive")
		local parts = {}
		for _, name in { "LiveNPCs", "Crystals", "Places" } do
			local f = live and live:FindFirstChild(name)
			local n2 = if f then #f:GetChildren() else 0
			table.insert(parts, name .. " " .. n2)
			check(n2 <= ({ LiveNPCs = 40, Crystals = 30, Places = 6 })[name], name .. " keep under their ceiling", n2)
		end
		print("        " .. table.concat(parts, ", "))
	end
	check(how ~= "stuck", "Gate " .. i .. " can be gone through", string.format("hall %s of %d, %s", tostring(inst.at), rooms, tostring(inst.rooms[inst.at] and inst.rooms[inst.at].state)))
	check(D.of(player) == nil, "and is over for the player")
	if i == 1 then
		first = now
	else
		check(n <= after[1] + 40, "nothing of it is left in the world", more(first, now))
	end
end
check(after[#after] - after[1] <= 40, string.format("after %d Gates the world holds what it held after the first (%d, %d)", GATES, after[1], after[#after]), more(first, (census())))
local _ = base
for _, w in env.warnings or {} do
	if string.find(tostring(w), "failed", 1, true) then
		check(false, "no errors on the server", string.sub(tostring(w), 1, 240))
	end
end
print(if failures == 0 then "long session: all held" else string.format("long session: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
