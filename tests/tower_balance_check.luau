-- Use real server blows from scaling_rig, then estimate time with one
-- landed blow per second, no skills, no misses, and no incoming damage.
local rig = require("./scaling_rig").new({ cframe = true })
local env = rig.env
local Tower = env.Loader.require(env.server.HunterLive.Tower)
local Monsters = env.Loader.require(env.shared.Hunter.Monsters)
local Scaling = env.Loader.require(env.shared.Hunter.Scaling)
local Types = env.Loader.require(env.shared.Games.BitLeveling.DungeonTypes)
local function seconds(n, damage)
	local plan = Tower.plan(Types, n, false)
	local inst = { tower = plan }
	local rank = plan.rank
	local mob = { def = { dmg = Monsters.RANK_DMG[rank] }, hum = { MaxHealth = Monsters.RANK_HP[rank], WalkSpeed = 12 } }
	Tower.tune(inst, mob, 1)
	local time = 0
	if plan.bossFloor then
		local hp = mob.hum.MaxHealth * Scaling.BOSS.hp[rank] * Scaling.BOSS.story * Scaling.BOSS.kind[2] * Scaling.EASE.normal.hp[rank]
		time += hp / damage
	end
	for i, count in Tower.waves(inst, 1) do
		time = math.max(time, (i - 1) * 15) + count * mob.hum.MaxHealth / damage
	end
	return time
end

local function climb(build)
	rig.dress(build)
	local damage = rig.measure().blow
	assert(damage > 0)
	local best = 0
	for n = 1, 30 do
		local time = seconds(n, damage)
		if time > 120 then break end
		assert(time >= 60)
		best = n
	end
	print(string.format("%s, %.1f damage per blow, modeled through floor %d", build.kind, damage, best))
	return best
end
local weak = climb({ rank = 1, class = "fighter", kind = "weak", low = true, green = true, level = 1 })
local monarch = climb({ rank = 6, class = "fighter", kind = "best", up = 3, level = 700 })
assert(weak > 0 and weak < 10, "a weak Hunter needs an attainable start and an early wall")
assert(monarch == 30, "a fully trained Monarch should have time for the last boss")
print("tower_balance_check: ok")
