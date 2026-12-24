--[[
	THE LIFE'S HOME IN THE WALKED CITY (server/HunterLive/Homes.luau), on @lune/roblox instances.
		lune run tests/homes_check
	  1. a bigger home is a bigger place: every tier's floor is bigger than the one before, with as
	     many rooms or more, and every BitLeveling home (Games/BitLeveling/Homes) has its own tier,
	     dearer homes bigger
	  2. every tier builds: a floor, walls, a roof, lamps; a forge bench, a gear rack, a bed and the
	     front door, each with its prompt (on J, clear of the fight's keys); you come in inside the
	     walls, facing in, clear of the furniture
	  3. each player's inside has a slot of its own: far apart, far below the city, clear of the
	     Gates (Y = -1600)
	  4. out: on the street in front of the door (a few studs out, the same height), facing the
	     road; the door is a South Bank street door, the one nearest the district's middle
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
local HomeFolk = Loader.require(server.HunterLive.HomeFolk)
local HomeDefs = Loader.require(shared.Games.BitLeveling.Homes)

local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then ": " .. detail else ""))
	if not ok then
		failures += 1
	end
end

print("1. a bigger home is a bigger place")
local last = nil
for t = 1, #Homes.TIERS do
	local p = Homes.plan(t)
	local area = p.w * p.d
	if last then
		check(area > last.area * 1.3, string.format("tier %d (%dx%d) is well bigger than tier %d", t, p.w, p.d, t - 1), string.format("%d vs %d", area, last.area))
		check(p.rooms >= last.rooms and p.h >= last.h, string.format("tier %d has as many rooms and as high a roof or more", t))
	end
	last = { area = area, rooms = p.rooms, h = p.h }
end
check(#Homes.TIERS >= 6, "six tiers or more")
check(Homes.plan(1).rooms == 1 and Homes.plan(#Homes.TIERS).rooms >= 4, "a rooftop room is one room; the top home has four or more")
check(#Homes.plan(#Homes.TIERS).pillars > 0, "the top homes have a pillared hall")
local seen, prevPrice, prevTier = {}, -1, 0
for _, id in HomeDefs.order do
	local def = HomeDefs[id]
	local t = def and def.tier
	check(type(t) == "number" and Homes.TIERS[t] ~= nil, id .. " has a tier the city builds")
	check(not seen[t], id .. " is a tier of its own")
	seen[t or 0] = true
	check(def.price > prevPrice and t > prevTier, id .. ": dearer, and bigger")
	prevPrice, prevTier = def.price, t or 0
end

print("2. every tier builds, with the bench, the rack, the bed and the door")
for t = 1, #Homes.TIERS do
	local folder = I.new("Folder")
	local at = Homes.slotAt(t)
	local ok, model, plan = pcall(Homes.build, folder, t, at)
	check(ok, "tier " .. t .. " builds", if ok then nil else tostring(model))
	if ok then
		check(model.Parent == folder and model:GetAttribute("Tier") == t, "tier " .. t .. ": the model, under the folder")
		local counts: { [string]: number } = {}
		local prompts: { [string]: any } = {}
		local solid = {}
		for _, d in model:GetDescendants() do
			counts[d.Name] = (counts[d.Name] or 0) + 1
			if d:IsA("ProximityPrompt") then
				prompts[d.Name] = d
			end
			if d:IsA("BasePart") then
				check(d.Anchored, d.Name .. " is anchored")
				if d.CanCollide and d.Name ~= "Floor" and d.Name ~= "Rug" and d.Name ~= "Mat" then
					table.insert(solid, d)
				end
			end
		end
		check((counts.Floor or 0) == 1 and (counts.Ceiling or 0) == 1 and (counts.Wall or 0) >= 4, "tier " .. t .. ": floor, roof, walls")
		check((counts.Lamp or 0) >= 1 and (counts.PointLight or 0) >= (counts.Lamp or 0), "tier " .. t .. ": lit by its lamps")
		check((counts.InnerWall or 0) == 2 * #plan.walls, "tier " .. t .. ": its rooms' walls, each with a doorway")
		for name, host in { ForgePrompt = "ForgeBench", GearPrompt = "GearRack", RestPrompt = "Bed", LeavePrompt = "FrontDoor" } do
			local pp = prompts[name]
			check(pp ~= nil and pp.Parent and pp.Parent.Name == host, string.format("tier %d: %s on the %s", t, name, host))
			if pp then
				check(pp.KeyboardKeyCode == roblox.Enum.KeyCode.J, string.format("tier %d: %s is on J (E, F and V are the fight's)", t, name))
			end
		end
		-- you come in inside the walls, facing in, with room to stand
		local spawn = CFrame.new(at) * plan.spawn
		local local_ = spawn.Position - at
		check(math.abs(local_.X) < plan.w / 2 - 2 and math.abs(local_.Z) < plan.d / 2 - 2 and local_.Y > 0 and local_.Y < plan.h, "tier " .. t .. ": you come in inside the walls")
		check(spawn.LookVector.Z < -0.9, "tier " .. t .. ": facing into the home")
		local clear = true
		for _, part in solid do
			local l = part.CFrame:PointToObjectSpace(spawn.Position)
			local half = part.Size / 2
			if math.abs(l.X) < half.X + 1.5 and math.abs(l.Y) < half.Y + 2.5 and math.abs(l.Z) < half.Z + 1.5 then
				clear = false
				print("    (in the way: " .. part.Name .. ")")
			end
		end
		check(clear, "tier " .. t .. ": nothing solid where you come in")
		-- whoever lives there has somewhere to stand (server/HunterLive/HomeFolk)
		local spots = HomeFolk.spots(model, at, plan, HomeFolk.MOST)
		local inside = true
		for _, p in spots do
			inside = inside and math.abs(p.X) < plan.w / 2 - 3 and math.abs(p.Z) < plan.d / 2 - 3
		end
		check(#spots >= math.min(HomeFolk.MOST, 2 + t) and inside, "tier " .. t .. ": room for the family to stand (" .. #spots .. ")")
		-- nothing stands in an inside wall (the rooms' walls go round the furniture), and no lamp
		-- hangs in one
		local function box(part: any): (Vector3, Vector3)
			local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
			local half = part.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local c = part.CFrame:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
						lo, hi = lo:Min(c), hi:Max(c)
					end
				end
			end
			return lo, hi
		end
		local walls, things = {}, {}
		for _, dd in model:GetDescendants() do
			if dd:IsA("BasePart") then
				if dd.Name == "InnerWall" or dd.Name == "Lintel" then
					table.insert(walls, dd)
				elseif dd.Name ~= "Wall" and dd.Name ~= "Floor" and dd.Name ~= "Ceiling" and dd.Name ~= "Skirting" and dd.Name ~= "Window" then
					table.insert(things, dd)
				end
			end
		end
		local through = {}
		for _, a in things do
			local alo, ahi = box(a)
			for _, b in walls do
				local blo, bhi = box(b)
				local eps = 0.05
				if alo.X < bhi.X - eps and ahi.X > blo.X + eps and alo.Y < bhi.Y - eps and ahi.Y > blo.Y + eps and alo.Z < bhi.Z - eps and ahi.Z > blo.Z + eps then
					table.insert(through, a.Name)
					break
				end
			end
		end
		check(#through == 0, "tier " .. t .. ": nothing stands in an inside wall", table.concat(through, ", "))
		-- the bench, the rack and the bed are inside, in reach of the floor
		for _, key in { "bench", "rack", "bed" } do
			local v = plan[key]
			check(math.abs(v.X) < plan.w / 2 and math.abs(v.Z) < plan.d / 2, string.format("tier %d: the %s is inside", t, key))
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
local biggest = Homes.TIERS[#Homes.TIERS]
check(min > math.max(biggest.w, biggest.d) + 40, "the slots are far apart (" .. math.floor(min) .. " studs)")

print("4. out onto the street in front of the door")
local door = { door = Vector3.new(100, 0.6, 50), dir = Vector3.new(0, 0, 1) }
local out = Homes.streetFor(door)
local d = out.Position - door.door
check(d.Z > 2 and d.Z < 10 and math.abs(d.X) < 0.01, "you stand a few studs out in front of the door", tostring(d))
check(d.Y > 0 and d.Y < 5, "at the street's height")
check(out.LookVector:Dot(door.dir) > 0.99, "facing the road, the door behind you")
local fakeMap = {
	shops = {
		{ door = Vector3.new(0, 0.6, 0), dir = Vector3.new(1, 0, 0) },
		{ door = Vector3.new(500, 0.6, 500), dir = Vector3.new(0, 0, 1) },
		{ door = Vector3.new(520, 0.6, 520), dir = Vector3.new(0, 0, -1) },
	},
	district = function(id)
		return if id == "southbank" then { i0 = 4, j0 = 4, i1 = 6, j1 = 6 } else nil
	end,
	blockCenter = function(i, j)
		return Vector3.new(i * 100, 0, j * 100)
	end,
	districtAt = function(pos)
		return if pos.X > 300 then { id = "southbank" } else { id = "downtown" }
	end,
}
local picked = Homes.pickDoor(fakeMap)
check(picked == fakeMap.shops[2], "the South Bank door nearest the district's middle")

if failures > 0 then
	print(string.format("\n%d FAILED", failures))
	process.exit(1)
end
print("\nall held")
