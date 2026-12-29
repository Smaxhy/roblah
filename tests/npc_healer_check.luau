--!nocheck
--[[
	THE HEALER OF YOUR PARTY (server/HunterLive/Allies, AllyMind.tend), on bodies that really walk:
		lune run tests/npc_healer_check
	Between two halls they come to whoever is worst off, hold their hands out and mend them one heal after
	another, and don't just wait beside them. One heal for all never leaves out who needs it most, and
	somebody badly hurt further off is walked to.
]]
local process = require("@lune/process")
local Rig = require("./npc_rig")
local fails = 0
local function check(ok: any, what: string)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	fails += if ok then 0 else 1
end
local R = Rig.new({})
local inst = R.enter({ rank = 3, class = "fighter", team = 3, kind = "gate" })
local env = R.rig and R.rig.env or nil
local by: { [string]: any } = {}
for _, r in R.Npcs.responders do
	if r.ally and r.dungeon == inst.id then
		by[r.class] = r
	end
end
local healer, tank, bow = by.healer, by.tanker, by.ranger
check(healer and tank and bow, "a tank, a healer and a ranger came in with you")
local function you(): (any, any)
	local ch = R.player.Character
	return ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
end
local function at(r: any): any
	return r.model.PrimaryPart.CFrame.Position
end
local function wait_(seconds: number, each: (() -> boolean?)?)
	for _ = 1, math.ceil(seconds / 0.1) do
		R.tick(0.1)
		if each and each() then
			return
		end
	end
end
local function whole()
	for _, r in { healer, tank, bow } do
		r.hum.Health = r.hum.MaxHealth
	end
end
local hum, root = you()
check(inst.rooms[inst.at].state ~= "active", "nothing has begun yet")
wait_(3) -- (they find their places)

-- ── you, hurt, and nothing to fight ──
whole()
hum.Health = hum.MaxHealth * 0.35
local from = hum.Health / hum.MaxHealth
local HEAL = R.Allies.HEAL[3]
local mending, near = false, 999
wait_(10, function()
	near = math.min(near, (at(healer) - root.CFrame.Position).Magnitude)
	mending = mending or healer.model:GetAttribute("Doing") == "mend"
	return nil
end)
local back = hum.Health / hum.MaxHealth - from
check(near < 8, string.format("the healer comes to you (%.1f studs)", near))
check(mending, "and holds their hands out to you")
check(back >= HEAL * 4 - 0.005, string.format("ten quiet seconds give back at least four heals (%.0f%% of your Health, a heal is %.1f%%)", back * 100, HEAL * 100))
hum.Health = hum.MaxHealth
whole()
wait_(3)
check(healer.model:GetAttribute("Doing") ~= "mend", "and stops when everybody is well")

-- ── two a little hurt beside the healer, one badly hurt further off ──
local function far(r: any, studs: number)
	-- (along the way they came in, or whichever way is open)
	local here = at(healer)
	for k = 0, 15 do
		local a = k * math.pi / 8
		local to = here + env.roblox.Vector3.new(math.cos(a) * studs, 0, math.sin(a) * studs)
		if not R.blocked(to.X, to.Z, to.Y - 3, 1.5) and R.ray(here, to - here) == nil then
			r.model:PivotTo(env.roblox.CFrame.new(to))
			return true
		end
	end
	return false
end
local open = far(bow, 36)
check(open, "there is room for somebody to stand 36 studs off")
if open then
	hum.Health = hum.MaxHealth * 0.7
	tank.hum.Health, bow.hum.Health = tank.hum.MaxHealth * 0.7, bow.hum.MaxHealth * 0.3
	root.CFrame = env.roblox.CFrame.new(at(healer) + env.roblox.Vector3.new(3, 0, 0))
	healer.skillAt, healer.skillGap = 0, 0
	local was, first = bow.hum.Health, nil
	wait_(1.2, function()
		if bow.hum.Health > was then
			first = "the one who needs it"
		elseif hum.Health > hum.MaxHealth * 0.701 and not first then
			first = "those who need it less"
		end
		return first ~= nil
	end)
	check(first == "the one who needs it", "the first heal goes to whoever needs it most (it went to " .. tostring(first) .. ")")
end
print(if fails == 0 then "npc_healer_check: all good" else "npc_healer_check: " .. fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
