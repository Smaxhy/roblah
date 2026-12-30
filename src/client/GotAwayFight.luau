--[[
	WHILE THE ONE THAT GOT AWAY IS IN THE HALL (server/HunterLive/GotAway; BitLeveling, client): it is the only thing in
	there, so it stays in the picture.

		step(dungeon, monsters, target, lock, input)     ten times a second (HunterLive's own look at its target)
		   on a phone or a controller it is locked on to as the fight begins, once: one tap lets it go
		   a piece of the hall that stands between the lens and you, or it, is seen through until it doesn't
]]
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Fight: any = { VEIL = 0.8 }
local seen: { [any]: number } = {}
local locked: any = nil

local function itOf(boss: any, monsters: any): any
	for model in monsters do
		if model.Parent and model:GetAttribute("Kind") == "ga_" .. tostring(boss.away) then
			return model
		end
	end
	return nil
end
local function clear(now: number?)
	for q, t in seen do
		if now == nil or now > t then
			seen[q] = nil
			pcall(function()
				q.LocalTransparencyModifier = 0
			end)
		end
	end
end
-- what stands between the lens and a spot: seen through for a moment. (Never a floor you stand on, a wall as wide as the
-- hall, or somebody)
local function veil(eye: Vector3, at: Vector3, skip: { any }, now: number)
	local list = table.clone(skip)
	for _ = 1, 4 do
		local ok, hit = pcall(function()
			local p = RaycastParams.new()
			p.FilterType = Enum.RaycastFilterType.Exclude
			p.FilterDescendantsInstances = list
			return Workspace:Raycast(eye, at - eye, p)
		end)
		local q = ok and hit and hit.Instance
		if not q then
			return
		end
		table.insert(list, q)
		local size = q.Size
		if math.max(size.X, size.Y, size.Z) < 60 and q.Transparency < 0.6 then
			seen[q] = now + 0.35
			q.LocalTransparencyModifier = Fight.VEIL
		end
	end
end
function Fight.step(dungeon: any, monsters: any, target: any, lock: (any, boolean) -> (), input: string?)
	local boss = type(dungeon) == "table" and dungeon.boss
	local now = os.clock()
	if type(boss) ~= "table" or not boss.away then
		locked = nil
		if next(seen) then
			clear()
		end
		return
	end
	clear(now)
	local it = itOf(boss, monsters)
	if not it then
		return
	end
	if locked ~= it and boss.on then
		locked = it
		if input ~= "keys" and not (target and target.locked and target.model == it) then
			lock(it, true)
		end
	end
	local cam = Workspace.CurrentCamera
	local me = Players.LocalPlayer and Players.LocalPlayer.Character
	local mine, its = me and me:FindFirstChild("HumanoidRootPart"), it.PrimaryPart
	if cam then
		local eye = cam.CFrame.Position
		for _, r in { mine or false, its or false } do
			if r then
				veil(eye, r.Position + Vector3.new(0, 1.5, 0), { me, it }, now)
			end
		end
	end
end
return Fight
