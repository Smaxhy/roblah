--[[
	A CHILD'S BODY (BitLeveling): the game's own R6 body, smaller as a whole, with a head that isn't as much
	smaller. One rule for the child you walk (server/HunterLive/Childhood) and the ones beside it
	(client/ChildhoodPlays), so that nobody of eight is as tall as the Hunter at the door.
		sizeOf(age)      how tall, beside a grown body: two thirds at eight
		headOf(age)      how much bigger the head is than the rest of it
		head(model, k)   gives a built body that head, with all that sits on it
]]
local ChildBody = {}

function ChildBody.sizeOf(age: number?): number
	return math.clamp(0.42 + (age or 30) * 0.03, 0.55, 1)
end
function ChildBody.headOf(age: number?): number
	return math.clamp(1.32 - (age or 30) * 0.02, 1, 1.24)
end

function ChildBody.head(model: any, k: number): boolean
	local head = model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") or k <= 1.001 then
		return false
	end
	-- (what is welded to the head, and to that: the hair, a cap, glasses)
	local on: { [any]: boolean } = { [head] = true }
	local welds, neck = {}, nil
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and d.Name == "Neck" then
			neck = d
		elseif d:IsA("WeldConstraint") or d:IsA("JointInstance") then
			table.insert(welds, d)
		end
	end
	local more = true
	while more do
		more = false
		for _, w in welds do
			if w.Part0 and w.Part1 and on[w.Part0] and not on[w.Part1] then
				on[w.Part1], more = true, true
			end
		end
	end
	local box = Instance.new("Model")
	local home: { [any]: any } = {}
	for p in on do
		home[p] = p.Parent
	end
	for p, parent in home do
		if not on[parent] then
			p.Parent = box
		end
	end
	box.PrimaryPart = head
	local tall = head.Size.Y
	local ok = pcall(function()
		box:ScaleTo(k);
		(box :: any):PivotTo(head.CFrame * CFrame.new(0, (head.Size.Y - tall) / 2, 0))
	end)
	box.PrimaryPart = nil
	for p, parent in home do
		if not on[parent] then
			p.Parent = parent
		end
	end
	box:Destroy()
	if ok and neck then
		local c = neck.C1
		neck.C1 = CFrame.new(c.Position * k) * c.Rotation
	end
	return ok
end

return ChildBody
