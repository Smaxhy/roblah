local base = require("./steppe_drover2")
local s = table.clone(base)
s.seconds = 1.5
s.step = function(K, t, dt)
	local Z = K.HL.arcs.steppe.drover
	local k = math.floor(t * 5)
	if k ~= K.probed then
		K.probed = k
		local ch = K.me.Character
		local root = ch.HumanoidRootPart
		local V3 = K.h.roblox.Vector3
		local w = game or nil
		local n, solid, up, gone = 0, 0, 0, 0
		if Z.tile then
			for _, b in Z.tile:GetDescendants() do
				if b:IsA("BasePart") and (b.Name == "EdgeRock" or b.Name == "EdgeSlab") then
					n += 1
					if b.CanCollide then solid += 1 end
				end
			end
		end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local from = V3.new(root.Position.X, 243, root.Position.Z)
		local P = { FilterType = Enum.RaycastFilterType.Exclude, FilterDescendantsInstances = {}, RespectCanCollide = true }
		for _, deep in { 6, 12 } do
			local r, q = K.World.cast(from, V3.new(0, -deep, 0), P, true)
			print("   cast", deep, r and tostring(r.real), q, r and tostring(r.real.Parent), r and r.collide, r and r.query)
		end
		print("   hip", hum.HipHeight, "stand", hum.PlatformStand, "sit", hum.Sit, "ride", ch:GetAttribute("Riding"), ch:GetAttribute("Mounted"), root.AssemblyLinearVelocity, root:GetChildren() and #root:GetChildren())
		for _, c in root:GetChildren() do if c:IsA("Constraint") or c:IsA("BodyMover") then print("     ", c.ClassName, c.Name, c.Enabled) end end
		print(string.format("PROBE %.1f %s me %s root %s here %s tile %s parts %d solid %d him %s state %s", t, Z.state, tostring(root.Position), tostring(root.Anchored), tostring(K.HL.arcs.steppe.here[K.me] == root), tostring(Z.tile and Z.tile.Parent), n, solid, tostring(Z.m and Z.m.model.PrimaryPart and Z.m.model.PrimaryPart.Position), tostring(hum:GetState())))
	end
end
return s
