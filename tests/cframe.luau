-- Lune's CFrame.lookAt faces the wrong way (its rotation comes out transposed): this one is
-- Roblox's, built from its axes. Everything else is @lune/roblox's own.
local roblox = require("@lune/roblox")
return setmetatable({
	lookAt = function(at: any, target: any, up: any?): any
		up = up or roblox.Vector3.new(0, 1, 0)
		local d = target - at
		if d.Magnitude < 1e-6 then
			return roblox.CFrame.new(at)
		end
		local look = d.Unit
		local right = look:Cross(up)
		if right.Magnitude < 1e-6 then
			right = look:Cross(roblox.Vector3.new(0, 0, 1))
		end
		right = right.Unit
		return roblox.CFrame.fromMatrix(at, right, right:Cross(look), -look)
	end,
}, { __index = roblox.CFrame })
