--!nocheck
--[[
	WHAT NOBODY IS NEAR RESTS (server/HunterLive/Npcs rest and wake, CityLife's cars and signals; Hunter/Monsters.copy):
		lune run tests/server_rest_check
	The city's people and cars cost the server a good deal every step. Those no player is near are held still, and
	are on their way again as soon as somebody comes. A copy of a monster is the same as one made from nothing.
]]
local Rig = require("./work_rig")
Rig.run("server_rest_check", { maxSeconds = 3000, civilians = 40, traffic = true, hunters = { { "Mina", 501, 3, "fighter" } } }, function(t)
	local check, S, h = t.check, t.S, t.h
	local V3 = t.Vector3.new
	local Npcs = S.HunterLive.npcs
	local City = h.require(h.serverRoot.HunterLive.CityLife)
	local Monsters = h.require(h.sharedRoot.Hunter.Monsters)
	local mina = t.who[1]
	local function folk(): (number, number, number)
		local slept, near, wrong = 0, 0, 0
		local at = t.rootPos(mina.p)
		for _, c in Npcs.civilians do
			local root = c.model.PrimaryPart
			local close = at ~= nil and (root.Position - at).Magnitude < Npcs.AWAKE - 20
			slept += if c.slept then 1 else 0
			near += if close then 1 else 0
			if c.slept and not root.Anchored or close and c.slept or c.slept == nil and not c.held and root.Anchored and c.state == "walk" then
				wrong += 1
			end
		end
		return slept, near, wrong
	end
	local function cars(): (number, number)
		local hid, n = 0, 0
		for _, list in { City.cars, City.highway } do
			for _, car in list do
				n += 1
				hid += if car.hid then 1 else 0
			end
		end
		return hid, n
	end
	t.walk(mina)
	S.HunterLive.homes.leave(mina.p)
	t.put(mina.p, V3(0, -1600, 9000)) -- (as far off as a Gate's halls are)
	t.wait(8)
	local slept = folk()
	check(#Npcs.civilians >= 40 and slept == #Npcs.civilians, "everybody in the street rests while you are in a Gate", slept .. " of " .. #Npcs.civilians)
	local hid, n = cars()
	check(n > 0 and hid == n, "and no car is moved", hid .. " of " .. n)
	local car = City.cars[1]
	local legs, was = car.crossed or 0, car.root.CFrame.Position
	t.wait(60)
	check((car.crossed or 0) > legs and (car.root.CFrame.Position - was).Magnitude > 20, "the cars keep their roads and their clock all the same", car.crossed)

	local c = Npcs.civilians[1]
	t.put(mina.p, c.model.PrimaryPart.CFrame.Position + V3(12, 0, 0))
	t.wait(0.6)
	check(c.slept == nil and c.model.PrimaryPart.Anchored == (c.held == true), "you come: who is near is let go within a moment")
	local from = {}
	for _, o in Npcs.civilians do
		if not o.slept then from[o] = true end
	end
	local told = 0
	for o in from do
		told += if o.target or o.plan then 1 else 0
	end
	local _, near, wrong = folk()
	check(near > 0 and told > 0 and wrong == 0, "and goes somewhere; nobody near you is held, nobody far is loose", string.format("%d near, %d told, %d wrong", near, told, wrong))
	hid, n = cars()
	local bad = 0
	for _, x in City.cars do
		local p = x.root.CFrame.Position
		local at = t.rootPos(mina.p)
		-- (one at a red light stands where it should: only those on their way)
		if x.hid and (City.t < x.untilT - 0.3 or (p - x.target.Position).Magnitude > 1) and V3(p.X - at.X, 0, p.Z - at.Z).Magnitude < 300 then bad += 1 end
	end
	check(hid < n and bad == 0, "the cars near you drive", string.format("%d of %d still, %d of them close", hid, n, bad))
	-- (one asleep far away is struck all the same)
	local far = nil
	for _, o in Npcs.civilians do
		far = if o.slept then o else far
	end
	if far then
		Npcs.knockDown(far)
		t.wait(0.6)
		check(far.state == "down" and far.slept == nil, "somebody who rests can still be knocked down")
		t.wait(Npcs.CIVIL_FOR + 3)
		check(far.state == "walk", "and is back on the street after it", far.state)
	end

	print("a copy is as good as the first")
	local function sum(model: any): string
		local parts, joints, size = 0, 0, 0
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				size += d.Size.X + d.Size.Y + d.Size.Z
			elseif d:IsA("Motor6D") or d:IsA("Weld") or d:IsA("WeldConstraint") then
				joints += if d.Part0 and d.Part1 and d.Part0:IsDescendantOf(model) and d.Part1:IsDescendantOf(model) then 1 else 1000
			end
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		return string.format("%d parts %.1f, %d joints, %d Health, hip %.2f, %s %s", parts, size, joints, hum.Health, hum.HipHeight, tostring(model:GetAttribute("Gait")), model.PrimaryPart.Name)
	end
	local kinds, odd = 0, {}
	for kind in Monsters.DEFS do
		local a = sum((Monsters.build(kind)))
		Monsters.copy(kind)
		local b = sum((Monsters.copy(kind)))
		kinds += 1
		if a ~= b then
			table.insert(odd, kind .. ": " .. a .. " / " .. b)
		end
	end
	check(kinds > 30 and #odd == 0, "every kind's copy has its parts, joints and numbers", kinds .. "; " .. table.concat(odd, "; ", 1, math.min(3, #odd)))
	local m = Monsters.copy("goblin")
	local before = #m:GetDescendants()
	m:SetAttribute("Boss", true)
	local first = Monsters.copy("goblin")
	check(#first:GetDescendants() == before, "what is done to one isn't done to the next")
end)
