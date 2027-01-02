--[[
	WHAT FLOATS ON A WEAPON, IDLING (BitLeveling, client only): a staff's broken ring, an orb's hoops,
	a book's halo and motes, a sword's tassel (Hunter/WeaponKit's pivots: a Motor6D "<Name>Float" with
	Spin, Sway, Bob and Period). Each turns, sways or rises a little on this client by its joint's C1;
	nothing is sent anywhere.

	KEPT CHEAP: only weapons within RANGE of the camera, at most MAX joints, 30 times a second (Low
	graphics: 12, and half the range); a joint with the attribute Held (an effect has it: a spell
	throwing the ring open) is left alone until it is cleared. What hangs (a lantern, a flail's ball,
	a whip's coil: Level, the way of it that is down) hangs straight however the arm is held. A bow's
	arrow (Rest) lies along the bow and comes onto the string when the bow is held upright to shoot.

		WeaponIdle.start()             -- watch the Workspace
		WeaponIdle.step(joint, t)      -- one joint at time t (tests, a menu's own rig)
		WeaponIdle.pose(attributes, t) -> CFrame
]]

local WeaponIdle = {}

WeaponIdle.RANGE = 90
WeaponIdle.MAX = 60
WeaponIdle.RATE = 30
WeaponIdle.LOW_RATE = 12

local rad, sin = math.rad, math.sin

function WeaponIdle.pose(spin: any, sway: any, bob: any, period: any, t: number): CFrame
	local w = 2 * math.pi / math.max(0.5, tonumber(period) or 4)
	local cf = CFrame.new(0, if type(bob) == "number" then sin(t * w) * bob else 0, 0)
	if typeof(spin) == "Vector3" then
		cf *= CFrame.Angles(rad(spin.X * t % 360), rad(spin.Y * t % 360), rad(spin.Z * t % 360))
	end
	if typeof(sway) == "Vector3" then
		cf *= CFrame.Angles(rad(sway.X * sin(t * w)), rad(sway.Y * sin(t * w * 0.73 + 1)), rad(sway.Z * sin(t * w * 0.81 + 2)))
	end
	return cf
end

-- an arrow: on the string while the bow is held up to shoot, along the bow otherwise
function WeaponIdle.nock(j: Motor6D, rest: Vector3)
	local host = j.Part0 :: BasePart
	local model = host:FindFirstAncestorOfClass("Model")
	local up = (host.CFrame * j.C0).UpVector.Y > 0.93 and not (model and model:GetAttribute("Sheathed") == true)
	local want = if up then CFrame.identity else CFrame.Angles(rad(rest.X), rad(rest.Y), rad(rest.Z)):Inverse()
	local off = (j.C1.LookVector - want.LookVector).Magnitude + (j.C1.UpVector - want.UpVector).Magnitude
	if off > 0.02 then
		j.C1 = j.C1:Lerp(want, 0.4)
	elseif off > 0 then
		j.C1 = want
	end
end

function WeaponIdle.step(j: Motor6D, t: number)
	if j:GetAttribute("Held") then
		return
	end
	local rest = j:GetAttribute("Rest")
	if typeof(rest) == "Vector3" and j.Part0 then
		WeaponIdle.nock(j, rest)
		return
	end
	-- (stones that circle the hand rest at the belt while they're put away)
	local model = j.Part0 and j.Part0:FindFirstAncestorOfClass("Model")
	if model and model:GetAttribute("Sheathed") == true and model:GetAttribute("WeaponFamily") == "runestones" then
		if j.C1 ~= CFrame.identity then
			j.C1 = CFrame.identity
		end
		return
	end
	local cf = WeaponIdle.pose(j:GetAttribute("Spin"), j:GetAttribute("Sway"), j:GetAttribute("Bob"), j:GetAttribute("Period"), t)
	local down = j:GetAttribute("Level")
	if typeof(down) == "Vector3" and j.Part0 then
		-- (it hangs: turned the least way that points it at the floor, however the arm is held)
		local want = (j.Part0.CFrame * j.C0):VectorToObjectSpace(Vector3.new(0, -1, 0))
		local axis = down:Cross(want)
		local m = axis.Magnitude
		if m > 1e-3 then
			cf = CFrame.fromAxisAngle(axis / m, math.min(math.atan2(m, down:Dot(want)), 1.9)) * cf
		end
	end
	j.C1 = cf:Inverse()
end

function WeaponIdle.moves(j: Instance): boolean
	return j:IsA("Motor6D") and string.sub(j.Name, -5) == "Float" and (j:GetAttribute("Spin") ~= nil or j:GetAttribute("Sway") ~= nil or j:GetAttribute("Bob") ~= nil or j:GetAttribute("Rest") ~= nil)
end

local started = false
function WeaponIdle.start()
	if started then
		return
	end
	started = true
	local Workspace = game:GetService("Workspace")
	local RunService = game:GetService("RunService")
	local joints: { [Motor6D]: boolean } = {}
	local function add(d: Instance)
		if d:IsA("Motor6D") and string.sub(d.Name, -5) == "Float" then
			-- (its attributes come with it, or a moment after)
			task.defer(function()
				if d.Parent and WeaponIdle.moves(d) then
					joints[d] = true
				end
			end)
		end
	end
	for _, d in Workspace:GetDescendants() do
		add(d)
	end
	;(require(script.Parent:WaitForChild("Arrivals")) :: any).on({ "Motor6D" }, add)
	local Graphics: any = nil
	pcall(function()
		Graphics = require((script.Parent :: any):WaitForChild("Graphics", 5))
	end)
	local last, t = 0, 0
	RunService.Heartbeat:Connect(function(dt: number)
		t += dt
		last += dt
		local low = false
		if Graphics then
			low = Graphics.applied == "low"
		end
		if last < 1 / (if low then WeaponIdle.LOW_RATE else WeaponIdle.RATE) then
			return
		end
		last = 0
		local cam = Workspace.CurrentCamera
		local at = cam and cam.CFrame.Position
		local range = if low then WeaponIdle.RANGE / 2 else WeaponIdle.RANGE
		local n = 0
		for j in joints do
			if j.Parent == nil then
				joints[j] = nil
				continue
			end
			local p = j.Part0
			if p and at and (p.Position - at).Magnitude < range then
				WeaponIdle.step(j, t)
				n += 1
				if n >= WeaponIdle.MAX then
					break
				end
			end
		end
	end)
end

return WeaponIdle
