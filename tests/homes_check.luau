--[[
	THE LIFE'S HOME IN THE WALKED CITY (server/HunterLive/Homes.luau), on @lune/roblox instances.
		lune run tests/homes_check
	  1. every BitLeveling home (Games/BitLeveling/Homes) has its own plan, its own house on the
	     street and its own lot, dearer homes later; what it adds is said
	  2. every home builds, with none and with all of its rooms added: floors, walls, lamps; a
	     forge, a gear rack, a bed, a wardrobe, a chest, the day book, the UPGRADE board and the front
	     door, each with its prompt (on J, clear of the fight's keys), a sign in every room that isn't
	     added yet; a kitchen and a table to work at; set spots, places for the family and callers;
	     you come in on a floor, clear of the furniture
	  3. each player's inside has a slot of its own: far apart, far below the city, clear of the Gates
	  4. the street side: in its triangles near, far and between, no two alike; bigger every time;
	     what was added shows; out of the door you stand in front of it, facing the road
	The floor plans themselves (overlaps, windows, walking, floating): tests/home_plans_check.
	Exit code 1 on any failure.
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

process.env.LIFESIM_PACK = "BitLeveling"
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Homes = Loader.require(server.HunterLive.Homes)
local HomeDefs = Loader.require(shared.Games.BitLeveling.Homes)

local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then ": " .. detail else ""))
	if not ok then
		failures += 1
	end
end

local Defs = Loader.require(shared.Games.BitLeveling.Homes)
local HomeLook = Loader.require(shared.Hunter.HomeLook)
local Property = Loader.require(shared.Games.BitLeveling.Property)

print("1. a home for each price")
local prev = -1
for i, id in HomeDefs.order do
	local def = HomeDefs[id]
	check(def.tier == i and Homes.PLANS[i] ~= nil and Homes.PLANS[i].id == id, id .. " has a floor plan of its own")
	check(HomeLook.ORDER[i] == id and HomeLook.SIZE[id] ~= nil and Property.LOTS[id] ~= nil, id .. " has a house and a lot of its own")
	check(def.price > prev and type(def.adds) == "string" and #def.adds > 20, id .. ": dearer, and it says what it adds")
	check(Property.spotsIn("home", i) >= 1, id .. ": has set spots")
	prev = def.price
end
check(Homes.TOP == #HomeDefs.order and Homes.PLANS[0] ~= nil, "and a rented room for everybody else")

print("2. every home builds")
for t = 0, Homes.TOP do
	for _, rooms in { 0, 3 } do
		local tag = string.format("home %d, %d rooms added: ", t, rooms)
		local folder, at = I.new("Folder"), Homes.slotAt(t + 1)
		local ok, model, got = pcall(Homes.build, folder, t, at, rooms, { ride = "gw_ride_sports", owner = "Mina" })
		check(ok, tag .. "builds", if ok then nil else tostring(model))
		if not ok then
			continue
		end
		check(model.Parent == folder and model:GetAttribute("Tier") == t, tag .. "under the folder")
		local prompts, counts, solid, loose = {}, {}, {}, 0
		for _, d in model:GetDescendants() do
			counts[d.Name] = (counts[d.Name] or 0) + 1
			if d:IsA("ProximityPrompt") then
				prompts[d.Name] = d
			elseif d:IsA("BasePart") then
				loose += if d.Anchored then 0 else 1
				if d.CanCollide and not string.find(d.Name, "Floor", 1, true) then
					table.insert(solid, d)
				end
			end
		end
		check(loose == 0, tag .. "everything is anchored", tostring(loose))
		check((counts.Wall or 0) >= 4 and (counts.Lamp or 0) >= 1 and (counts.PointLight or 0) >= counts.Lamp, tag .. "walls and lamps")
		local missing = {}
		for _, name in { "ForgePrompt", "GearPrompt", "RestPrompt", "LookPrompt", "StorePrompt", "DeskPrompt", "BoardPrompt", "LeavePrompt" } do
			local pp = prompts[name]
			if name == "StorePrompt" and t == 0 then
				continue -- (one room: what you own is on the gear rack)
			end
			if not pp or pp.KeyboardKeyCode ~= roblox.Enum.KeyCode.J then
				table.insert(missing, name)
			end
		end
		check(#missing == 0, tag .. "everything a home does, on J", table.concat(missing, ", "))
		local signs = 0
		for _ in got.signs do
			signs += 1
		end
		check(signs == (if rooms == 0 and t >= 3 then 2 else 0), tag .. "a sign in every empty room (what is only a corner is on the board)", tostring(signs))
		check(got.steps[1] ~= nil and got.steps[2] ~= nil and got.steps[1] ~= got.steps[2], tag .. "a kitchen and a table")
		check(#got.spots == Property.spotsIn("home", t) and #got.family >= 1 and #got.wait >= 1, tag .. "set spots, family, callers", #got.spots .. " spots")
		check(got.crest ~= nil or t == 0, tag .. "the owner's name on the wall")
		check(got.bench ~= nil and got.rack ~= nil and got.bed ~= nil, tag .. "a bench, a rack and a bed to walk to")
		local spawn = CFrame.new(at) * got.spawn
		local clear, floor = true, false
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.CanCollide and string.find(d.Name, "Floor", 1, true) then
				local l = d.CFrame:PointToObjectSpace(spawn.Position)
				floor = floor or (math.abs(l.X) < d.Size.X / 2 and math.abs(l.Z) < d.Size.Z / 2 and l.Y > 0 and l.Y < 5)
			end
		end
		for _, part in solid do
			local l, half = part.CFrame:PointToObjectSpace(spawn.Position), part.Size / 2
			if math.abs(l.X) < half.X + 1.3 and math.abs(l.Y) < half.Y + 2.5 and math.abs(l.Z) < half.Z + 1.3 then
				clear = false
				print("    (in the way: " .. part.Name .. ")")
			end
		end
		check(clear and floor, tag .. "you come in on a floor, with room to stand")
		if got.board then
			Homes.dressBoard(got, { title = "Next", line = "$1", adds = "More." }, HomeLook.ORDER[math.min(6, t + 1)])
			local next_ = model:FindFirstChild("NextHome")
			local far = 0
			for _, d in if next_ then next_:GetDescendants() else {} do
				if d:IsA("BasePart") then
					far = math.max(far, (d.CFrame.Position - got.board.CFrame.Position).Magnitude)
				end
			end
			check(next_ ~= nil and far > 1 and far < 7, tag .. "the next home stands on its board", tostring(far))
			-- (its longest words: all of them on the page)
			for _, id in HomeLook.ORDER do
				local def = Defs[id]
				local low, wide = 0, 0
				Homes.dressBoard(got, { title = def.name, line = "4,500 million won", adds = def.adds }, id)
				local page = nil
				for _, g in got.board:GetChildren() do
					page = if g:IsA("SurfaceGui") then g else page
				end
				for _, l in page:GetChildren() do
					low = math.max(low, l.Position.Y.Offset + l.Size.Y.Offset)
					wide = math.max(wide, #l.Text * l.TextSize * (if string.find(l.Text, "million") then 0.52 else 0.62))
				end
				check(low <= 490 and wide <= 306, tag .. "the board's words about " .. id .. " stay on it", low .. " " .. wide)
			end
		end
	end
end

print("3. a slot for each player")
local min = math.huge
for a = 1, 32 do
	for b = a + 1, 32 do
		min = math.min(min, (Homes.slotAt(a) - Homes.slotAt(b)).Magnitude)
	end
	local y = Homes.slotAt(a).Y
	check(y < -500 and math.abs(y - -1600) > 400, "slot " .. a .. " is far below the city and clear of the Gates")
end
local widest = 0
for t = 0, Homes.TOP do
	local _, got = Homes.build(I.new("Folder"), t, Vector3.new(0, 0, 0), 3)
	widest = math.max(widest, got.w, got.d)
end
check(min > widest + 40, string.format("the slots are far apart (%d studs, the widest home %d)", math.floor(min), math.floor(widest)))

print("4. the street side")
local seen = {}
for i, id in HomeLook.ORDER do
	local n = {}
	for lv = 1, 4 do
		for _, detail in { "full", "lite", "far" } do
			local o = HomeLook.outside(nil, CFrame.new(), id, lv, { detail = detail, name = "House", owner = "Mina", works = true })
			local fine = HomeLook.outside(nil, CFrame.new(), id, lv, { detail = detail, name = "House", owner = "Mina", works = true, finish = 3 })
			n[detail] = math.max(n[detail] or 0, HomeLook.triangles(fine.model))
			if detail == "full" then
				n[lv] = #o.model:GetDescendants()
				local two = #HomeLook.outside(nil, CFrame.new(), id, lv, { detail = detail, name = "House", owner = "Mina", works = true, finish = 1 }).model:GetDescendants()
				n.shows = (n.shows ~= false) and two > n[lv] and #fine.model:GetDescendants() > two
			end
		end
	end
	check(n.full <= 3000 and n.lite <= 1200 and n.far <= 200, id .. ": in its triangles", string.format("%d full, %d lite, %d far", n.full, n.lite, n.far))
	check(n[2] > n[1] and n[3] > n[2] and n[4] > n[3], id .. ": every room added shows outside")
	check(n.shows == true, id .. ": how it is done up shows at its door")
	check(not seen[n[1]], id .. ": like no other")
	seen[n[1]] = true
	local folder = I.new("Folder")
	local at = CFrame.new(40, 0.6, 20) * CFrame.Angles(0, math.pi / 2, 0)
	local mass, door = HomeLook.solid(folder, at, id)
	local out = HomeLook.street(at, id)
	local to = out.Position - door.CFrame.Position
	check(mass.CanCollide and Vector3.new(to.X, 0, to.Z).Magnitude < 9 and math.abs(to.Y) < 3, id .. ": out of the door you stand right before it", tostring(to))
	check(out.LookVector:Dot(Vector3.new(to.X, 0, to.Z).Unit) > 0.9, id .. ": facing the road")
	-- (the server's block is unseen, and Roblox's camera looks through what is unseen: the drawn wall has to stop it,
	-- or you come out of your door and see the inside of your own wall. It never stands further out than a step)
	for _, detail in { "full", "lite" } do
		local far, seen_, beyond = 0, 0, 0
		for _, p in HomeLook.outside(nil, at, id, 1, { detail = detail, name = "House" }).model:GetDescendants() do
			if p:IsA("BasePart") and p.CanCollide then
				seen_ += if p.Transparency < 0.1 and p.CanQuery then 1 else 0
				far += 1
				local l, w = at:PointToObjectSpace(p.CFrame.Position), p.Size / 2
				if l.Y - w.Y < 9 then
					local best = math.huge
					for _, q in HomeLook.SIZE[id].solid do
						best = math.min(best, math.max(q[1] - q[3] / 2 - (l.X - w.X), l.X + w.X - q[1] - q[3] / 2, q[2] - q[5] / 2 - (l.Z - w.Z), l.Z + w.Z - q[2] - q[5] / 2))
					end
					beyond = math.max(beyond, best)
				end
			end
		end
		-- (from where you stand, straight back at the height of the camera: it stops before the door, not in it)
		local set = HomeLook.outside(nil, at, id, 1, { detail = detail, name = "House" }).model:GetDescendants()
		local function meets(pt: any, solid: boolean): boolean
			for _, p in set do
				if p:IsA("BasePart") and (p.CanCollide or not solid) and p.Transparency < 0.1 then
					local l = p.CFrame:PointToObjectSpace(pt)
					if math.abs(l.X) < p.Size.X / 2 and math.abs(l.Y) < p.Size.Y / 2 and math.abs(l.Z) < p.Size.Z / 2 then
						return true
					end
				end
			end
			return false
		end
		local head = out.Position + Vector3.new(0, 1.5, 0)
		local stop, first = nil, nil
		for k = 1, 160 do
			local pt = head - out.LookVector * (k * 0.1)
			first = first or (meets(pt, false) and k * 0.1 or nil)
			stop = stop or (meets(pt, true) and k * 0.1 or nil)
		end
		-- (the gate of the estate is low: from there the camera looks over it, at the house far back)
		check(id == "home_estate" or (stop ~= nil and first ~= nil and stop - first < 0.75), id .. ", " .. detail .. ": straight back it stops at the first thing you see", string.format("%s, seen from %s", tostring(stop), tostring(first)))
		check(far > 0 and seen_ == far, id .. ", " .. detail .. ": its walls stop your camera", string.format("%d of %d", seen_, far))
		check(beyond <= 3.05, id .. ", " .. detail .. ": and stand where the server's block does", string.format("%.1f", beyond))
	end
	for _, d in folder:GetChildren() do
		if d.Name == "Mass" then
			local l = d.CFrame:PointToObjectSpace(out.Position)
			check(math.abs(l.X) > d.Size.X / 2 + 1 or math.abs(l.Z) > d.Size.Z / 2 + 1, id .. ": in the open")
		end
	end
end

-- the camera, coming out (client/PlaceSets.lookOut): room behind you, whichever way the door looks and the street runs
do
	local game_ = Loader.globals.game
	Loader.globals.game = { GetService = function(_, name)
		return if name == "ReplicatedStorage" then { WaitForChild = function()
			return shared
		end } else {}
	end }
	local PlaceSets = Loader.require(Loader.preload(Loader.node("src/client", "Client", nil)).PlaceSets)
	Loader.globals.game = game_
	for i, id in HomeLook.ORDER do
		local at = CFrame.new(40, 0.6, 20) * CFrame.Angles(0, i * math.pi / 2, 0)
		local folder = I.new("Folder")
		HomeLook.solid(folder, at, id)
		local cf = HomeLook.street(at, id)
		-- (a wall across the street on one side: the camera looks to the other)
		local block = I.new("Part")
		block.Name = "Mass"
		block.Size = Vector3.new(2, 20, 60)
		block.CFrame = cf * CFrame.new(18, 0, 0)
		block.Parent = folder
		local function cast(from: any, go: any): number?
			for k = 1, 240 do
				local pt = from + go * (k / 240)
				for _, d in folder:GetChildren() do
					local l = d.CFrame:PointToObjectSpace(pt)
					if d.CanCollide and math.abs(l.X) < d.Size.X / 2 and math.abs(l.Y) < d.Size.Y / 2 and math.abs(l.Z) < d.Size.Z / 2 then
						return go.Magnitude * k / 240
					end
				end
			end
			return nil
		end
		local way = PlaceSets.lookOut(cf, cast)
		local head = cf.Position + Vector3.new(0, 1.5, 0)
		check((cast(head, way * -14) or 14) > 11, id .. ": out of the door the camera has room behind you", tostring(cast(head, way * -14)))
		check(way:Dot(cf.LookVector) > 0.4 and way:Dot(cf.RightVector) < 0, id .. ": and looks off along the open side of the street")
	end
end
if failures > 0 then
	print(string.format("\n%d FAILED", failures))
	process.exit(1)
end
print("\nall held")
