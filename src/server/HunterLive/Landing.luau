--[[
	STANDING ON THE GROUND (server). A character put down in the street is moved by its own player's
	computer, and that computer may not have the street yet (just arrived from another server, a
	slow phone): it would fall through a floor it hasn't got. So for the first seconds somebody
	watches: whoever is far under where they were put is put back, and held until the ground is there.

		Landing.watch(player, model, at, still)    still() -> are they still out in the street?
]]

local Workspace = game:GetService("Workspace")

local Landing = {}
Landing.FOR = 30 -- seconds it watches (a slow phone is still loading long after it arrived)
Landing.UNDER = 14 -- this far under the spot is a fall through the floor, not a kerb or a hill
Landing.HOLD = 5

-- anything under them (a jump off a roof lands: it isn't a fall through the street)
local function ground(model: any, from: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	return Workspace:Raycast(from, Vector3.new(0, -400, 0), params) ~= nil
end

function Landing.watch(player: Player, model: any, at: CFrame, still: () -> boolean)
	task.spawn(function()
		local by = os.clock() + Landing.FOR
		while os.clock() < by do
			task.wait(0.2)
			if player.Character ~= model or not still() then
				return
			end
			local root = model.PrimaryPart
			if not root then
				return
			end
			-- (far off sideways is a taxi, a home or a train: not a fall)
			local d = root.Position - at.Position
			if d.Y < -Landing.UNDER and Vector3.new(d.X, 0, d.Z).Magnitude < 60 and not ground(model, root.Position) then
				root.Anchored = true
				root.AssemblyLinearVelocity = Vector3.zero
				model:PivotTo(at + Vector3.new(0, 1, 0))
				pcall(function()
					player:RequestStreamAroundAsync(at.Position, Landing.HOLD)
				end)
				task.wait(0.5)
				if player.Character == model then
					root.Anchored = false
					pcall(function()
						root:SetNetworkOwner(player)
					end)
				end
				by = math.max(by, os.clock() + 4)
			end
		end
	end)
end

return Landing
