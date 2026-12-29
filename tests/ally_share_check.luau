--!nocheck
--[[
	A COMPANION'S SHARE (BitLeveling). Someone asked along may be a rank over you and still isn't the main
	damage: about 20 to 35% of what you do yourself, whatever their rank (Scaling.beside). A typical
	Hunter fights a foe that never falls for a minute, then stands by while the companion does for two.
	  lune run tests/ally_share_check
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env = rig.env
local S, check, V3 = env.S, env.check, env.roblox.Vector3
local NH = S.HunterLive.npcs.hunters
local RANKS = { "E", "D", "C", "B", "A", "S" }
-- (long enough for four or five of its ultimates: in half a minute it had one or none, and the same companion
-- read 19% one time and 39% the next)
local SECONDS, WITH = 60, 120
local player = rig.player
local send = env.serverLog.onServer

local function mine(class: string, r: number): number
	rig.dress({ class = class, rank = r, kind = "typical" })
	local d = rig.dummy(r, 6)
	local home = d.model:GetPivot()
	local from = #env.serverLog.all + 1
	for i = 1, SECONDS * 4 do
		-- (some moves throw a foe across the hall; a monster walks back, this one is put back)
		d.model:PivotTo(home)
		send(player, "attack", { aim = { 3000, 4, 2990 } })
		if i % 4 == 0 then
			send(player, "skill", { slot = ({ "Q", "E", "R", "T" })[(i // 4) % 4 + 1], aim = { 3000, 4, 2991 } })
		end
		env.tick(0.25)
	end
	return (rig.sumDmg(from)) / SECONDS
end
local function theirs(class: string, r: number): number
	for _ = 1, 8 do
		env.tick(1) -- (nothing of the player's still burning)
	end
	local m = rig.dummy(math.clamp(r, 1, 6), 6)
	m.leaveBe = nil
	local ally = NH.friendly(r, class, V3.new(3004, 0, 2998), { hostLife = rig.life })
	assert(ally, "no companion")
	local from = #env.serverLog.all + 1
	for _ = 1, WITH * 4 do
		player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
		env.tick(0.25)
	end
	local out = (rig.sumDmg(from)) / WITH
	pcall(S.HunterLive.npcs.removeResponder, ally)
	if ally.model and ally.model.Parent then
		ally.model:Destroy()
	end
	return out
end

local rows, wrong = {}, {}
for _, r in if process.args[1] then { tonumber(process.args[1]) } else { 1, 3, 5, 6 } do
	local you = mine(process.args[2] or "fighter", r)
	for _, a in { { "assassin", math.min(6, r + 1) }, { "fighter", r }, { "mage", math.min(6, r + 1) } } do
		local k = theirs(a[1], a[2]) / you
		table.insert(rows, string.format("%s with a %s %s %d%%", RANKS[r], RANKS[a[2]], a[1], math.floor(k * 100 + 0.5)))
		if k < 0.14 or k > 0.38 then
			table.insert(wrong, rows[#rows])
		end
	end
end
check(#wrong == 0, "a companion does about 20 to 35% of what you do: " .. table.concat(rows, ", ") .. (if #wrong > 0 then "; not: " .. table.concat(wrong, ", ") else ""))
print("Good company, and the fight is still yours.")
