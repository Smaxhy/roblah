-- every hit of one slot's move, one line each: hits.luau class rank slot [again]
local process = require("@lune/process")
local Rig = require("../../tests/scaling_rig")
local class, rank, slot = process.args[1], tonumber(process.args[2]), process.args[3]
local rig = Rig.new({ quiet = true })
rig.dress({ class = class, rank = rank, kind = "typical", up = 0 })
local env, player = rig.env, rig.player
local ch = player.Character
local cs = env.S.HunterLive.combatOf(rig.life)
print("crit", cs.crit, cs.critMult, "haste", cs.haste, "move", ch:GetAttribute("AbilityId" .. slot))
local hum = ch:FindFirstChildOfClass("Humanoid")
for try = 1, 2 do
	for _ = 1, 100 do env.tick(1) end
	ch:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	local m = rig.dummy(rank, 7)
	m.exposedUntil, m.weakUntil = 0, 0
	local at = #env.serverLog.all + 1
	env.serverLog.onServer(player, "skill", { slot = slot, aim = { 3000, 4, 2991 } })
	local plays, asked = env.S.HunterLive.power.plays, 0
	for k = 1, 120 do
		env.tick(0.1)
		if plays and k >= 6 and k % 5 == 0 and asked < 4 and plays.waiting(player, slot) then
			asked += 1
			env.serverLog.onServer(player, "skill", { slot = slot, aim = { 3000, 4, 2991 } })
		end
	end
	local sum = 0
	for i = at, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "dmg" and e.kind == "monster" then
			sum += e.amount
			local bits = {}
			for k, v in e do
				if k ~= "fx" and k ~= "kind" and k ~= "pos" then table.insert(bits, k .. "=" .. tostring(v)) end
			end
			table.sort(bits)
			print("   ", table.concat(bits, " "))
		end
	end
	print("try", try, "sum", sum, "asked", asked)
end
