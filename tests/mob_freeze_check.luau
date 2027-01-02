--!nocheck
--[[
	NOBODY STANDS STILL (the owner: "dungeon mobs also sometimes freeze"). Each way a monster used to stop for good is
	made to happen here, on bodies that really walk (tests/npc_rig), and it has to come on all the same:
		lune run tests/mob_freeze_check
	1. a blow that makes it reel while a frost slows it: a standstill for a tenth of a second, not for the frost
	2. one monster whose turn breaks: the others still take theirs; one Gate that breaks: the other Gates still go on
	3. one that can't see you any more: it looks about, and then comes to where you are
	4. one left without a pace, anchored, or held by something nobody foresaw: server/HunterLive/MonsterWatch
	5. one left in the pose of a move that never ended
	6. and one that is meant to stand is left alone
]]
local process = require("@lune/process")
local R = require("./npc_rig").new({ civilians = 0 })
local env, S, Npcs = R.env, R.S, R.Npcs
local V3, CF, flat = R.V3, R.CF, R.flat
local AI, Watch, Nav = Npcs.MonsterAI, Npcs.watch, Npcs.nav
local fails = 0
local function check(ok, what, more)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil then " (" .. tostring(more) .. ")" else ""))
	fails += if ok then 0 else 1
end

R.rig.dress({ class = "fighter", rank = 3 })
local player = R.rig.player
player.Character:SetAttribute("HunterLive", true)
player.Character:SetAttribute("AtHome", nil)
local root, human = player.Character:FindFirstChild("HumanoidRootPart"), player.Character:FindFirstChildOfClass("Humanoid")
local mid = V3.new(6000, 3, 6000)
R.clearSolids()
R.groundAt = nil

local seed = 0
local function pack(n, far)
	for _, m in table.clone(Npcs.monsters) do
		Npcs.removeMonster(m)
	end
	seed += 1
	root.CFrame = CF.new(mid)
	local formation, list = setmetatable({ hot = true }, { __mode = "k" }), {}
	for i = 1, n do
		local a = (i / n - 0.5) * 1.2
		local m = Npcs.spawnMonster(3, mid + V3.new(math.sin(a) * far, 0, math.cos(a) * far), 910000 + seed, "orc", true)
		m.formation, m.wave, m.leash, m.dungeon = formation, 1, { center = mid, size = V3.new(150, 150, 0) }, -1
		m.hum.MaxHealth, m.hum.Health = 1e7, 1e7
		m.home = R.at(m)
		table.insert(list, m)
	end
	return list
end
local function off(m)
	return flat(R.at(m) - mid).Magnitude
end
local function run(seconds, each)
	local t = 0
	while t < seconds do
		R.tick(0.1)
		t += 0.1
		human.Health = human.MaxHealth
		root.CFrame = CF.new(mid)
		if each and each(t) then
			return t
		end
	end
	return nil
end

print("1. slowed, and struck")
do
	local m = pack(1, 60)[1]
	run(1)
	local own = m.def.speed
	AI.hold(m, 0.6, 3, env.now())
	AI.hold(m, 0, 0.1, env.now())
	check(m.hum.WalkSpeed == 0, "a blow stops it")
	run(0.5)
	check(math.abs(m.hum.WalkSpeed - own * 0.6) < 0.1, "and it comes on through the frost, slower", string.format("%.1f of %.1f", m.hum.WalkSpeed, own))
	for _ = 1, 8 do
		AI.hold(m, 0.6, 1, env.now()) -- (laid again and again)
		AI.hold(m, 0, 0.1, env.now())
		run(0.4)
	end
	check(m.hum.WalkSpeed > own * 0.5, "also where the frost never ends")
	run(1.6)
	check(m.hum.WalkSpeed >= (m.baseSpeed or own) - 0.1 and not m.holds, "and then it has its own pace again", string.format("%.1f", m.hum.WalkSpeed))
end

print("2. one breaks")
do
	local list = pack(4, 60)
	list[1].only = function()
		error("made to fail")
	end
	local from = {}
	for i, m in list do
		from[i] = off(m)
	end
	run(3)
	local come = 0
	for i = 2, 4 do
		come += if off(list[i]) < from[i] - 15 then 1 else 0
	end
	check(come == 3, "the three after it in the list still come", come .. " of 3")
	local D = S.HunterLive.dungeons
	local asked = {}
	local function broken(k)
		return setmetatable({}, { __index = function()
			asked[k] = true
			error("made to fail")
		end })
	end
	D.instances[-71], D.instances[-72] = broken(1), broken(2)
	local ok = pcall(D.step, env.now())
	D.instances[-71], D.instances[-72] = nil, nil
	check(asked[1] and asked[2] and not ok, "a Gate that breaks doesn't stop the next one, and it is said")
end

print("3. out of sight")
do
	local list = pack(3, 62)
	local real = Nav.visible
	Nav.visible = function()
		return false
	end
	local lazy, was = 0, {}
	local t = run(30, function(t)
		if t > 2 and math.abs(t % 1) < 0.05 then
			for _, m in list do
				local p = R.at(m)
				if was[m] and flat(p - was[m]).Magnitude < 0.3 and off(m) > 12 then
					lazy += 1
				end
				was[m] = p
			end
		end
		for _, m in list do
			if off(m) > 14 then
				return false
			end
		end
		return true
	end)
	Nav.visible = real
	check(t ~= nil, "three that never saw you find you", t and string.format("%.0f s", t) or "never")
	check(lazy <= 12, "and don't stand about till then", lazy .. " seconds of three")
end

print("4. held by what nobody foresaw")
local function frees(what, limit, hold, kind)
	local m = pack(1, 60)[1]
	run(1)
	for k in Watch.count do
		Watch.count[k] = 0
	end
	local at = R.at(m)
	hold(m)
	local t = run(limit, function()
		if m.stuckAt and flat(R.at(m) - m.stuckAt).Magnitude < 4 then
			m.model:PivotTo(CF.new(m.stuckAt))
		end
		return off(m) < 12
	end)
	check(t ~= nil and Watch.count[kind] >= 1, what, if t then string.format("there after %.0f s", t) else string.format("still %.0f studs off, from %.0f", off(m), flat(at - mid).Magnitude))
end
frees("left without a pace", 9, function(m)
	m.hum.WalkSpeed = 0
end, "loose")
frees("left anchored", 9, function(m)
	m.model.PrimaryPart.Anchored = true
	m.hum.WalkSpeed = 0
end, "loose")
-- (the rig has no floors for a ray to meet: there is one everywhere)
local see = Nav.visible
Nav.visible = function(a, b)
	return not (a.Y - b.Y > 10) and see(a, b)
end
frees("stuck fast in a corner: put down on a free spot", 18, function(m)
	m.stuckAt = R.at(m)
end, "place")
Nav.visible = see

print("5. the pose of a move that never ended")
do
	local m = pack(1, 8)[1]
	run(1)
	m.model:SetAttribute("Casting", "fireball")
	m.model:SetAttribute("Burrowed", true)
	local ff = env.roblox.Instance.new("ForceField")
	ff.Name = "Underground"
	ff.Parent = env.unwrap(m.model)
	m.def.sp = {}
	m.def.dmg = 0
	local t = run(14, function()
		return m.model:GetAttribute("Casting") == nil and m.model:GetAttribute("Burrowed") == nil and not m.model:FindFirstChild("Underground")
	end)
	check(t ~= nil, "comes off it", t and string.format("%.0f s", t))
end

print("6. whoever is meant to stand")
do
	local m = pack(1, 50)[1]
	run(0.5)
	m.inertUntil, m.busyUntil, m.leaveBe = math.huge, math.huge, true
	m.hum.WalkSpeed = 0
	local at = R.at(m)
	for k in Watch.count do
		Watch.count[k] = 0
	end
	run(13)
	local sum = 0
	for _, n in Watch.count do
		sum += n
	end
	check(sum == 0 and flat(R.at(m) - at).Magnitude < 1, "stands")
end
do
	-- (an ordinary fight never needs it)
	pack(5, 50)
	for k in Watch.count do
		Watch.count[k] = 0
	end
	run(25)
	local said = {}
	local sum = 0
	for k, n in Watch.count do
		sum += n
		table.insert(said, k .. " " .. n)
	end
	check(sum <= 1, "and an ordinary fight goes on without its help", table.concat(said, ", "))
end

print(if fails == 0 then "\nall good" else "\n" .. fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
