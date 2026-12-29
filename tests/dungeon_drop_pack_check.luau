--!nocheck
--[[
	A PACK AND A HOLE IN THE FLOOR (server/HunterLive/DungeonDrops: Drops.guide, over MonsterAI and PackWays):
		lune run tests/dungeon_drop_pack_check
	A volley, a chain, a rank, a hop and a swarm run in straight lines. With a hole between them and you none of them begins
	one over it, and none of them ends up over it; with the hole well to the side they do all of it as they always do.
]]
local Rig = require("./npc_rig")
local R = Rig.new({ civilians = 0 })
local Npcs = R.Npcs
local V3, CF, flat = R.V3, R.CF, R.flat
local AI = Npcs.MonsterAI
local Pack = AI.Pack
local fails = 0
local function check(ok, what, more)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and more ~= nil then " (" .. tostring(more) .. ")" else ""))
	fails += if ok then 0 else 1
end
R.rig.dress({ class = "fighter", rank = 3 })
local player = R.rig.player
player.Character:SetAttribute("HunterLive", true)
player.Character:SetAttribute("AtHome", nil)
local root = player.Character:FindFirstChild("HumanoidRootPart")
local human = player.Character:FindFirstChildOfClass("Humanoid")
local mid = V3.new(6000, 3, 6000)
R.clearSolids()
R.groundAt = nil
check(AI.roundPits == true, "the dungeons lead them round")

local KINDS = {
	{ "volley", "volleys", { "orc_archer", "orc_archer", "orc_archer", "orc_archer" }, 3 },
	{ "chain", "chains", { "spider", "spider", "spider" }, 2 },
	{ "rank", "ranks", { "orc", "orc", "orc", "orc" }, 3 },
	{ "hop", "hops", { "slime", "slime", "slime" }, 1 },
	{ "swarm", "swarms", { "spiderling", "spiderling", "spiderling", "spiderling" }, 2 },
}
-- pits: in the world; or nil. Back: how many times it began, how many beats one of them was over a hole that isn't there for it
local function fight(row: any, pits: any?, marked: boolean, seconds: number, seed: number): (number, number)
	root.CFrame = CF.new(mid)
	local formation, list = setmetatable({}, { __mode = "k" }), {}
	local kinds = row[3]
	for i, kind in kinds do
		local a = (i / #kinds - 0.6) * 0.9
		local m = Npcs.spawnMonster(row[4], mid + V3.new(math.sin(a) * 40, 0, math.cos(a) * 40), 910000 + seed, kind, true)
		m.formation, m.wave, m.leash = formation, 1, { center = mid, size = V3.new(130, 130, 0) }
		m.hum.MaxHealth, m.hum.Health = 1e7, 1e7
		m.home = m.model.PrimaryPart.CFrame.Position
		m.unaware = false
		if marked then
			m.pits, m.obstacles = pits, {}
		end
		table.insert(list, m)
	end
	formation.list = list
	local c0, over, t = Pack.count[row[2]], 0, 0
	while t < seconds do
		R.tick(0.1)
		t += 0.1
		human.Health = human.MaxHealth
		root.CFrame = CF.new(mid)
		formation.clocks = formation.clocks or {}
		for _, k in { "volley", "chain", "rank", "hop", "breath" } do
			if k ~= row[1] then
				formation.clocks[k] = 1e9
			end
		end
		for _, m in list do
			m.throwT, m.nextSpecial = 1e9, 1e9
			m.hum.Health = 1e7
			local p = R.at(m)
			for _, q in pits do
				if p and p.X > q.x0 and p.X < q.x1 and p.Z > q.z0 and p.Z < q.z1 then
					over += 1
				end
			end
		end
	end
	local n = Pack.count[row[2]] - c0
	for _, m in list do
		Npcs.removeMonster(m)
	end
	R.tick(0.1)
	return n, over
end
-- (one right between the pack and her, forty wide; and one far behind her)
local BETWEEN = { { x0 = mid.X - 34, x1 = mid.X + 34, z0 = mid.Z + 7, z1 = mid.Z + 25 } }
local ASIDE = { { x0 = mid.X - 58, x1 = mid.X - 30, z0 = mid.Z - 50, z1 = mid.Z - 20 } }
for k, row in KINDS do
	local n0, over0 = fight(row, BETWEEN, false, 24, k)
	local n1, over1 = fight(row, BETWEEN, true, 24, 20 + k)
	local n2, over2 = fight(row, ASIDE, true, 24, 40 + k)
	print(string.format("        %s: a hole they don't know: %d begun, %d beats over it | one they know: %d, %d | one far off: %d, %d", row[1], n0, over0, n1, over1, n2, over2))
	check(over1 == 0 and over2 == 0, row[1] .. ": nobody is over the hole", over1 .. ", " .. over2)
	check(n2 >= 1, row[1] .. ": well away from one they do it as ever", n2)
end
-- the rule itself: a hole in the way of the run, or beside it
local D = R.env.Loader.require(R.env.server.HunterLive.DungeonDrops)
do
	check(not D.mayRun(BETWEEN, "hop", mid + V3.new(0, 0, 40), mid) and D.mayRun(BETWEEN, "hop", mid + V3.new(0, 0, -30), mid), "no hop over one, and a hop beside it")
	check(not D.mayRun(BETWEEN, "chain", mid + V3.new(0, 0, -30), mid), "no chain that would run into one behind her")
end
check(AI.dulled == nil, "and its mind never failed", AI.dulled)
print(if fails == 0 then "\ndungeon_drop_pack_check: all ok" else string.format("\ndungeon_drop_pack_check: %d FAILED", fails))
require("@lune/process").exit(if fails == 0 then 0 else 1)
