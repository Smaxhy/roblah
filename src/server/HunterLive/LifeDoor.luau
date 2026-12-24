--[[
	YOUR FRONT DOOR LEADS TO YOUR LIFE, TOO (BitLeveling, server).

	At a home's door, beside "Go home" or "Go outside", a second prompt says "My life" on the key
	that does the same anywhere in the city (N; client/HunterLive.goLife, which asks the server to
	leave the city as the corner's button does). It decides nothing.

		LifeDoor(host, player?)     the prompt on `host`; for `player` alone if given
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(host: Instance, only: Player?): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "LifePrompt"
	pp.ActionText = "My life"
	pp.ObjectText = "Front door"
	pp.HoldDuration = 0.2
	pp.MaxActivationDistance = 9
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.N
	pp.GamepadKeyCode = Enum.KeyCode.ButtonY
	pp.UIOffset = Vector2.new(0, 76) -- (under the door's own)
	pp.Parent = host
	pp.Triggered:Connect(function(who: Player)
		if only and who ~= only then
			return
		end
		local remotes = ReplicatedStorage:FindFirstChild("LifeSim") and ReplicatedStorage.LifeSim:FindFirstChild("Remotes")
		local event = remotes and remotes:FindFirstChild("HunterLive")
		if event then
			event:FireClient(who, { goLife = true })
		end
	end)
	return pp
end
