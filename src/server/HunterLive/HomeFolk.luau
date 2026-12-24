--[[
	WHO'S IN when you walk through your own front door (BitLeveling): your partner, your children
	and whoever has moved in with you stand in the front room of the home (server/HunterLive/Homes
	builds it for you alone). Hold J at one of them and they say something: what depends on how
	things are at home (Games/BitLeveling/LifeHome.line). The first time in a year of the life it
	counts as time spent together, so the walked city looks after the life too.
	A debt is a tray of letters by the door: hold J to pay the bank what you can.

		HomeFolk.spots(model, at, plan, n)    n free places to stand, clear of the furniture
		HomeFolk.fill(o)                      o = { model, at, plan, life, sim, loops, prompt, said }
]]
local HomeFolk = {}
local V = Vector3.new
HomeFolk.MOST = 5

-- places in the front room where nothing stands, nearest the middle first
function HomeFolk.spots(model: Instance, at: Vector3, plan: any, n: number): { Vector3 }
	local solid = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Floor" then
			pcall(function()
				local cf, s = (d :: BasePart).CFrame, (d :: BasePart).Size
				local p = cf.Position - at
				-- (the room a turned part takes along each side of the house)
				local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
				local half = V(
					(math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2,
					(math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z) / 2,
					(math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
				)
				if p.Y - half.Y < 5.5 and p.Y + half.Y > 0.4 then
					table.insert(solid, { p, half })
				end
			end)
		end
	end
	local hw, hd = plan.w / 2, plan.d / 2
	local list = {}
	local z = plan.back + 4
	if plan.cuts == nil or plan.rooms < 2 then
		z = -hd + 5
	end
	while z <= hd - 11 do
		local x = -hw + 6
		while x <= hw - 6 do
			local ok = math.abs(x) > 3.5 or z < hd - 16 -- (never in the way of the door)
			for _, key in { "bench", "rack", "bed" } do
				local q = plan[key]
				ok = ok and (q == nil or V(q.X - x, 0, q.Z - z).Magnitude > 6)
			end
			for _, s in solid do
				if math.abs(s[1].X - x) < s[2].X + 1.7 and math.abs(s[1].Z - z) < s[2].Z + 1.5 then
					ok = false
					break
				end
			end
			if ok then
				table.insert(list, V(x, 0, z))
			end
			x += 1.5
		end
		z += 1.5
	end
	local mid = V(0, 0, (plan.back + hd) / 2 - 2)
	table.sort(list, function(a, b)
		local da, db = (a - mid).Magnitude, (b - mid).Magnitude
		return if math.abs(da - db) > 0.01 then da < db elseif a.X ~= b.X then a.X < b.X else a.Z < b.Z
	end)
	local out = {}
	for _, p in list do
		local clear = true
		for _, q in out do
			clear = clear and (p - q).Magnitude >= 4
		end
		if clear then
			table.insert(out, p)
			if #out >= n then
				break
			end
		end
	end
	return out
end

local function figure(o: any, person: any, p: Vector3): Model?
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")
	local R6Rig = require(Shared.Hunter.R6Rig) :: any
	local Looks = require(Shared.Hunter.Looks) :: any
	local look = Looks.forPerson(string.format("home:%s:%s", tostring(o.life.id), tostring(person.id)), nil, { civilian = true, mixed = true })
	local rig = R6Rig.build(look, { name = person.name, npc = true, civilian = true })
	local scale = if person.age < 7 then 0.55 elseif person.age < 13 then 0.7 elseif person.age < 16 then 0.85 else 1
	if scale < 1 then
		pcall(function()
			rig:ScaleTo(scale)
		end)
	end
	local cf = CFrame.lookAt(o.at + p + V(0, 3.1 * scale, 0), o.at + V(o.plan.door.X, 3.1 * scale, o.plan.door.Z))
	R6Rig.pose(rig, cf)
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
	end
	return rig
end

function HomeFolk.fill(o: any)
	local folder = Instance.new("Folder")
	folder.Name = "Folk"
	local people = o.loops.homePeople(o.life)
	local spots = HomeFolk.spots(o.model, o.at, o.plan, HomeFolk.MOST)
	for i, person in people do
		local p = spots[i]
		if not p then
			break
		end
		local ok, rig = pcall(figure, o, person, p)
		if ok and rig then
			local root = rig:FindFirstChild("HumanoidRootPart")
			if root then
				local pp = o.prompt(root, "FolkPrompt", "Talk", person.name)
				pp.Triggered:Connect(function(who: Player)
					if who == o.player then
						o.said(o.loops.homeTalk(o.sim, o.life, person.id))
					end
				end)
			end
			rig.Parent = folder
		elseif not ok then
			warn("[HomeFolk] " .. tostring(rig))
		end
	end
	if (o.life.loops and (o.life.loops.debt or 0) or 0) > 0 then
		local tray = Instance.new("Part")
		tray.Name = "BankLetters"
		tray.Anchored, tray.CanCollide = true, false
		tray.Size = V(2, 0.4, 1.4)
		tray.Color = Color3.fromRGB(236, 230, 214)
		tray.Material = Enum.Material.SmoothPlastic
		tray.Position = o.at + V(o.plan.door.X + 5, 2.6, o.plan.door.Z - 1.4)
		local post = Instance.new("Part")
		post.Name = "BankStand"
		post.Anchored, post.CanCollide = true, false
		post.Size = V(2.2, 2.4, 1.6)
		post.Color = Color3.fromRGB(96, 74, 54)
		post.Material = Enum.Material.Wood
		post.Position = o.at + V(o.plan.door.X + 5, 1.2, o.plan.door.Z - 1.4)
		post.Parent = folder
		local pp = o.prompt(tray, "BankPrompt", "Pay the bank", "Letters")
		pp.Triggered:Connect(function(who: Player)
			if who == o.player then
				local text = o.loops.payBank(o.sim, o.life)
				o.said(text)
				if (o.life.loops.debt or 0) <= 0 then
					tray:Destroy()
				end
			end
		end)
		tray.Parent = folder
	end
	folder.Parent = o.model
	return folder
end

return HomeFolk
