--[[
	WHAT AN R6 CHARACTER IS HERE, as one list of faults (none: it's sound). Anything that stands,
	walks or fights as a person has to pass it, whatever it wears (tests/r6_safe_check,
	tests/live_build_check, tests/cutscene_check):
	  the six limbs and the root by their classic names and sizes, one of each; the six Motor6Ds by
	  their classic names, between the right limbs, at the classic C0 and C1 (so Roblox's R6 animations
	  and the game's own turn it right); a Humanoid that is R6; and everything else on it (clothes,
	  hair, weapons, badges) no weight, no collision, no answer to rays or touches, held to a limb.
	The head is this game's round one, 1.25 studs each way (Roblox's is 2 x 1 x 1 with a round mesh
	1.25 across): its Neck turns at the same place, the top of the body.
]]
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local R = CF.fromMatrix(V3.zero, V3.new(0, 0, -1), V3.new(0, 1, 0), V3.new(1, 0, 0))
local L = CF.fromMatrix(V3.zero, V3.new(0, 0, 1), V3.new(0, 1, 0), V3.new(-1, 0, 0))
local N = CF.fromMatrix(V3.zero, V3.new(-1, 0, 0), V3.new(0, 0, 1), V3.new(0, 1, 0))
local LIMBS = {
	HumanoidRootPart = V3.new(2, 2, 1), Torso = V3.new(2, 2, 1), Head = V3.new(1.25, 1.25, 1.25),
	["Left Arm"] = V3.new(1, 2, 1), ["Right Arm"] = V3.new(1, 2, 1), ["Left Leg"] = V3.new(1, 2, 1), ["Right Leg"] = V3.new(1, 2, 1),
}
local JOINTS = {
	RootJoint = { "HumanoidRootPart", "Torso", N, N },
	Neck = { "Torso", "Head", CF.new(0, 1, 0) * N, CF.new(0, -0.625, 0) * N },
	["Right Shoulder"] = { "Torso", "Right Arm", CF.new(1, 0.5, 0) * R, CF.new(-0.5, 0.5, 0) * R },
	["Left Shoulder"] = { "Torso", "Left Arm", CF.new(-1, 0.5, 0) * L, CF.new(0.5, 0.5, 0) * L },
	["Right Hip"] = { "Torso", "Right Leg", CF.new(1, -1, 0) * R, CF.new(0.5, 1, 0) * R },
	["Left Hip"] = { "Torso", "Left Leg", CF.new(-1, -1, 0) * L, CF.new(-0.5, 1, 0) * L },
}
local function near(a: any, b: any): boolean
	local x, y = { a:GetComponents() }, { b:GetComponents() }
	for i = 1, 12 do
		if math.abs(x[i] - y[i]) > 1e-3 then return false end
	end
	return true
end
-- scale: a rig made bigger as a whole (a film's giant); posed: its joints are mid-move, so only C1
return function(model: any, o: any?): { string }
	o = o or {}
	local k = o.scale or 1
	local bad = {}
	local limbs = {}
	for name, size in LIMBS do
		local n, p = 0, nil
		for _, c in model:GetChildren() do
			if c.Name == name and c:IsA("BasePart") then n += 1 p = c end
		end
		if n ~= 1 then
			table.insert(bad, n .. " parts called " .. name)
		else
			limbs[name] = p
			p:SetAttribute("ContractLimb", name) -- (told apart by this: a handle to a part isn't always the same value)
			if (p.Size - size * k).Magnitude > 1e-3 then table.insert(bad, name .. " is " .. tostring(p.Size)) end
			if name ~= "HumanoidRootPart" and p.Transparency >= 1 and not o.unseen then table.insert(bad, name .. " is unseen on the server") end
			if p.Massless then table.insert(bad, name .. " weighs nothing") end
		end
	end
	local seen = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and JOINTS[d.Name] then
			local j = JOINTS[d.Name]
			if seen[d.Name] then table.insert(bad, "two " .. d.Name) end
			seen[d.Name] = true
			local function is(p: any, name: string): boolean
				return p ~= nil and p:GetAttribute("ContractLimb") == name
			end
			if not is(d.Part0, j[1]) or not is(d.Part1, j[2]) then table.insert(bad, d.Name .. " joins the wrong parts") end
			if not is(d.Parent, j[1]) then table.insert(bad, d.Name .. " isn't in the " .. j[1]) end
			if k == 1 and not o.posed and not near(d.C0, j[3]) then table.insert(bad, d.Name .. "'s C0 is not the classic one") end
			if k == 1 and not near(d.C1, j[4]) then table.insert(bad, d.Name .. "'s C1 is not the classic one") end
		end
	end
	for name in JOINTS do
		if not seen[name] then table.insert(bad, "no " .. name) end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then
		table.insert(bad, "no Humanoid")
	elseif hum.RigType ~= roblox.Enum.HumanoidRigType.R6 then
		table.insert(bad, "its Humanoid isn't R6")
	end
	-- everything it carries (an instance found again is a new handle here: numbered to be told apart)
	local parts, n = {}, 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			n += 1
			parts[n] = p
			p:SetAttribute("ContractId", n)
		end
	end
	local held: { { number } } = {}
	for i = 1, n do held[i] = {} end
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("JointInstance") then
			local a, b = d.Part0 and d.Part0:GetAttribute("ContractId"), d.Part1 and d.Part1:GetAttribute("ContractId")
			if a and b then
				table.insert(held[a], b)
				table.insert(held[b], a)
			end
		end
	end
	local reached, isLimb, queue = {}, {}, {}
	for _, p in limbs do
		local id = p:GetAttribute("ContractId")
		reached[id], isLimb[id] = true, true
		table.insert(queue, id)
	end
	while #queue > 0 do
		for _, q in held[table.remove(queue)] do
			if not reached[q] then
				reached[q] = true
				table.insert(queue, q)
			end
		end
	end
	local said = 0
	for _, p in limbs do p:SetAttribute("ContractLimb", nil) end
	for id, p in parts do
		p:SetAttribute("ContractId", nil)
		if isLimb[id] then continue end
		local f = {}
		-- (the upright box on the root is what a body stands on the ground with, instead of its torso: Hunter/Steady)
		local box = p.Name == "Solid" and p.Transparency >= 1 and (p.CollisionGroup == "HunterSolid" or p.CollisionGroup == "PeopleSolid")
		if p.CanCollide and not box then table.insert(f, "collides") end
		if p.CanQuery then table.insert(f, "answers rays") end
		if p.CanTouch then table.insert(f, "answers touches") end
		if not p.Massless then table.insert(f, "has weight") end
		if p.Anchored and not o.anchored then table.insert(f, "is anchored") end
		if not reached[id] then table.insert(f, "is held to nothing") end
		if #f > 0 and said < 4 then
			said += 1
			table.insert(bad, p.Name .. " " .. table.concat(f, ", "))
		end
	end
	return bad
end
