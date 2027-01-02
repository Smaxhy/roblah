--[[
	ON YOUR FEET (BitLeveling). The owner: "movement bugs alot you trip alot". Two things tipped a Hunter over:

	1. Roblox's own FallingDown and Ragdoll states: a knock, a dash or a steep kerb was enough. Off.
	   (Climbing too: nothing here is climbed, and a rail or a shelf run into grabbed hold of you.)
	2. The torso and the head are what an R6 body bumps into things with, and this game poses them: a roll
	   turned them over through the floor, a slide laid them into it, and the ground threw them back out.
	   So the body that is drawn bumps into nothing, and a plain upright box on the root does it instead.
	   (By collision group: a Humanoid switches its torso's and head's CanCollide back on every step.)

		Steady.body(model)   server, once, when a player's body is made
		Steady.states(hum)   whoever moves it: the player's own computer; the server for its own
		Steady.plain(hum)    the server, for those it walks itself: fewer states to look at every step
		Steady.push(root)    where to push a body from so that it isn't turned: its centre of mass
		Steady.groups()      the two collision groups: the posed body's (it bumps into nothing) and SOLID,
		                     the box that stands on the ground (what a Gravecaller raised passes through
		                     that one: server/HunterLive/Risen)
]]
local Steady = {}
Steady.GROUP = "HunterBody"
Steady.SOLID = "HunterSolid"
Steady.PEOPLE = "PeopleSolid" -- (the box of everybody who isn't a player: people go past each other instead of jamming)
Steady.BOX = Vector3.new(1.9, 2, 1)
Steady.OFF = { "FallingDown", "Ragdoll", "Climbing" }

local made: boolean? = nil
local function group(): boolean
	if made == nil then
		made = pcall(function()
			local P = game:GetService("PhysicsService")
			P:RegisterCollisionGroup(Steady.GROUP)
			P:CollisionGroupSetCollidable(Steady.GROUP, "Default", false)
			P:CollisionGroupSetCollidable(Steady.GROUP, Steady.GROUP, false)
			P:RegisterCollisionGroup(Steady.SOLID)
			P:CollisionGroupSetCollidable(Steady.GROUP, Steady.SOLID, false)
			P:RegisterCollisionGroup(Steady.PEOPLE)
			P:CollisionGroupSetCollidable(Steady.GROUP, Steady.PEOPLE, false)
			P:CollisionGroupSetCollidable(Steady.PEOPLE, Steady.PEOPLE, false)
		end)
	end
	return made == true
end
Steady.groups = group

function Steady.body(model: any): BasePart?
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not root or model:FindFirstChild("Solid") or not group() then
		return nil -- (no group: the torso stays solid, as it was)
	end
	local box = Instance.new("Part")
	box.Name = "Solid"
	box.Size = Steady.BOX
	box.Transparency = 1
	box.CastShadow = false
	box.CanTouch, box.CanQuery, box.Massless = false, false, true
	-- (no grip: a jump along a wall slides up it)
	box.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 1)
	box.CFrame = root.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, box
	weld.Parent = box
	box.CanCollide = true
	box.CollisionGroup = Steady.SOLID
	box.Parent = model
	for _, name in { "Torso", "Head" } do
		local p = model:FindFirstChild(name)
		if p then
			p.CollisionGroup = Steady.GROUP
		end
	end
	return box
end

function Steady.states(hum: any)
	for _, name in Steady.OFF do
		pcall(function()
			hum:SetStateEnabled((Enum.HumanoidStateType :: any)[name], false)
		end)
	end
end

-- (and what nobody here ever does, asked of every body every step all the same: for those the server walks)
Steady.NEVER = { "Swimming", "Seated", "Flying" }
function Steady.plain(hum: any)
	for _, name in Steady.NEVER do
		pcall(function()
			hum:SetStateEnabled((Enum.HumanoidStateType :: any)[name], false)
		end)
	end
end

function Steady.push(root: any): Vector3
	local ok, at = pcall(function()
		return root.CFrame:PointToObjectSpace(root.AssemblyCenterOfMass)
	end)
	-- (a body's own: anything far off is a ride or a bad reading)
	return if ok and typeof(at) == "Vector3" and at.Magnitude < 2 then at else Vector3.zero
end

return Steady
