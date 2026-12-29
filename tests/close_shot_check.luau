--[[
	A SHOT AT SOMETHING BIG, FROM RIGHT BESIDE IT. The owner: "Some bosses are also bugged hitbox wise".
	A staff's or a bow's shot aimed at a foe's middle: pressed against a boss's side, its middle is far off to
	one side of where you look; standing under it, there is no side at all, and the shot missed every time.
		lune run tests/close_shot_check
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ players = 1 })
local env = rig.env
local check = env.check
local V3, CF = env.roblox.Vector3, env.roblox.CFrame
local player = rig.player

local function shoot(at: any, look: any): number
	local root = player.Character.PrimaryPart
	root.CFrame = CF.new(at) * CF.Angles(0, math.atan2(-look.X, -look.Z), 0)
	local from = #env.serverLog.all + 1
	local to = at + look * 40
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	for _ = 1, 3 do
		hum.Health = hum.MaxHealth * 0.4 -- (hurt: what a Healer heals too much strikes by itself, Hunter/ClassWays)
		env.serverLog.onServer(player, "attack", { aim = { to.X, to.Y, to.Z } })
		env.tick(0.7)
	end
	return (rig.sumDmg(from))
end

for _, class in { "mage", "healer", "ranger" } do
	print(class)
	rig.dress({ class = class, rank = 6 })
	local m = rig.dummy(6)
	local body = m.model.PrimaryPart
	body.Size = V3.new(18, 20, 14) -- (as wide as a boss of an S Gate)
	local floor = 4
	local mid = V3.new(3000, floor + 6, 2990)
	local function hold()
		body.CFrame = CF.new(mid)
		body.Anchored = true
	end
	hold()
	local far = shoot(V3.new(3000, floor, 3020), V3.new(0, 0, -1))
	check(far > 0, "from twenty studs, straight at it")
	hold()
	check(shoot(V3.new(3000, floor, 2998), V3.new(0, 0, -1)) > 0, "right in front of it")
	hold()
	check(shoot(V3.new(3008, floor, 2998), V3.new(0, 0, -1)) > 0, "against one end of its front, looking straight ahead")
	hold()
	check(shoot(V3.new(2990, floor, 2995), V3.new(1, 0, 0)) > 0, "against its flank")
	hold()
	check(shoot(V3.new(3000, floor, 2990), V3.new(1, 0, 0)) > 0, "under it, its middle straight above")
	hold()
	check(shoot(V3.new(3000, floor, 3010), V3.new(0, 0, 1)) == 0, "thirteen studs off with your back to it: no")
end
if env.fails() > 0 then
	print(env.fails() .. " FAILED")
	process.exit(1)
end
print("all ok")
