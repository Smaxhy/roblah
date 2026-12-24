--!strict
--[[
	THE INSIDE OF A HOME (BitLeveling, server): Games/BitLeveling/Homes says what each home costs;
	this builds its rooms. Who goes in, by which door and what stands on its set spots is
	server/HunterLive/PlaceRooms.

	BIGGER AT EVERY TIER: a rooftop room is one room; an officetel adds a bathroom; an apartment three
	rooms; a townhouse four and a loft; a penthouse a pillared hall and a terrace; an estate a great
	hall and a training hall. Every home has:
		a forge bench   (J: the Forge, as at the weaponsmith's: HunterForge.openFor)
		a gear rack     (J: the life's Gear page: equip, sell, the stash, the shop)
		a bed           (J: rest, and your health comes back)
		the front door  (J: out onto the street in front of the house, facing the road)

		Homes.TIERS, Homes.plan(tier)            the inside, as numbers (tests read it)
		Homes.build(parent, tier, at, rooms?)    the inside, as parts
		Homes.slotAt(k)                          where the k-th inside under the city stands
		Homes.streetFor(door), Homes.facing
]]

local Homes = {}

-- the insides, smallest first: floor size (studs), height, rooms, and what each adds
Homes.TIERS = {
	{ w = 34, d = 26, h = 12, rooms = 1, floor = Color3.fromRGB(168, 132, 96), wall = Color3.fromRGB(226, 218, 204) },
	{ w = 46, d = 32, h = 12, rooms = 2, floor = Color3.fromRGB(150, 116, 84), wall = Color3.fromRGB(220, 222, 226) },
	{ w = 62, d = 44, h = 13, rooms = 3, floor = Color3.fromRGB(132, 100, 72), wall = Color3.fromRGB(232, 228, 220) },
	{ w = 82, d = 58, h = 16, rooms = 4, loft = true, floor = Color3.fromRGB(116, 86, 62), wall = Color3.fromRGB(214, 206, 196) },
	{ w = 108, d = 74, h = 20, rooms = 4, pillars = true, terrace = true, floor = Color3.fromRGB(70, 70, 78), wall = Color3.fromRGB(236, 236, 240) },
	{ w = 144, d = 104, h = 24, rooms = 5, pillars = true, hall = true, floor = Color3.fromRGB(120, 96, 70), wall = Color3.fromRGB(230, 222, 206) },
}
-- each home's inside sits in its own slot under the city, far from the streets and the Gates
-- (the Gates are built at Y = -1600: server/HunterLive/Dungeon)
Homes.ORIGIN = Vector3.new(0, -900, 0)
Homes.SLOT = 420
Homes.PER_ROW = 8
-- how far in front of the house the street is (studs out from the door)
Homes.STREET = 5

local ForgePlace: any = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("ForgePlace") :: ModuleScript)

local V = Vector3.new

-- standing at `pos`, looking along the flat direction `dir` (a turn about the up axis only)
local function facing(pos: Vector3, dir: Vector3): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0)
end
Homes.facing = facing

-- how fine the forge at a home is (Hunter/ForgePlace, 1 to 3)
function Homes.forgeTier(tier: number, rooms: number?): number
	return math.clamp(math.ceil(tier / 2) + (if (rooms or 0) >= 2 then 1 else 0), 1, 3)
end

function Homes.tierOf(n: any): number
	return math.clamp(math.floor(tonumber(n) or 1), 1, #Homes.TIERS)
end

-- where slot k's inside is
function Homes.slotAt(k: number): Vector3
	local i = (k - 1) % Homes.PER_ROW
	local j = (k - 1) // Homes.PER_ROW
	return Homes.ORIGIN + V((i - Homes.PER_ROW / 2) * Homes.SLOT, 0, (j - 2) * Homes.SLOT)
end

--[[ the inside as numbers, in the home's own space: the floor's centre at (0, 0, 0), the front
	door in the wall at +Z (you come in facing -Z). The back of the house is cut into rooms; each
	inside wall is { a, b } (two floor points) with a doorway in its middle, and every back room
	has its own doorway onto the front room. ]]
local function segDist(p: Vector3, a: Vector3, b: Vector3): number
	local ab = V(b.X - a.X, 0, b.Z - a.Z)
	local ap = V(p.X - a.X, 0, p.Z - a.Z)
	local t = math.clamp(ap:Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
	return (ap - ab * t).Magnitude
end
Homes.segDist = segDist

function Homes.plan(tier: number): any
	local t = Homes.TIERS[Homes.tierOf(tier)]
	local w, d, h = t.w, t.d, t.h
	local hw, hd = w / 2, d / 2
	local p: any = { tier = Homes.tierOf(tier), w = w, d = d, h = h, walls = {}, pillars = {}, lamps = {}, windows = {}, rooms = t.rooms }
	-- you come in by the front door, and leave by it
	p.door = V(0, 0, hd)
	p.spawn = CFrame.new(V(0, 3, hd - 7)) -- (looking down -Z: into the home)
	-- the rooms: the back of the house is cut into rooms (cuts of them, side by side)
	local back = -hd + d * 0.42 -- (the line between the front room and the back rooms)
	local cuts = math.max(1, t.rooms - 1)
	p.back, p.cuts = back, cuts
	if t.rooms >= 2 then
		for k = 1, cuts do
			table.insert(p.walls, { V(-hw + w * (k - 1) / cuts, 0, back), V(-hw + w * k / cuts, 0, back) })
		end
		for k = 1, cuts - 1 do
			local x = -hw + w * k / cuts
			table.insert(p.walls, { V(x, 0, -hd), V(x, 0, back) })
		end
	end
	-- the things you use: the bench and the rack in the front room by its side walls; the bed in
	-- the first back room (in the corner of a one-room home)
	p.bench = V(-hw + 5, 0, hd * 0.25)
	p.rack = V(hw - 4, 0, hd * 0.25)
	p.bed = if t.rooms >= 2 then V(-hw + 5, 0, -hd + 6) else V(hw - 7, 0, -hd + 6)
	-- a pillared hall (a penthouse, an estate): two rows down the front room
	if t.pillars then
		for _, sx in { -1, 1 } do
			for _, f in { 0.25, 0.5, 0.75 } do
				table.insert(p.pillars, V(sx * w * 0.22, 0, back + (hd - back) * f))
			end
		end
	end
	-- a loft over the front room's right side, up a stair (a townhouse)
	if t.loft then
		p.loft = { at = V(hw - 6, h * 0.5, back + 8.5), size = V(12, 1, 16), stairX = hw - 6, stairFrom = back + 16.5 }
	end
	-- a wall of glass at the back of every back room (a penthouse, an estate)
	if t.terrace or t.hall then
		for k = 1, cuts do
			table.insert(p.windows, V(-hw + w * (k - 0.5) / cuts, h * 0.5, -hd + 0.1))
		end
		p.windowW = w / cuts * 0.6
	end
	-- a training hall in the last back room (an estate)
	if t.hall then
		p.training = V(hw - w / (2 * cuts), 0, -hd + 14)
	end
	-- lamps: a grid over the whole floor, about every 20 studs, never in an inside wall
	local nx, nz = math.max(1, math.floor(w / 20 + 0.5)), math.max(1, math.floor(d / 20 + 0.5))
	for i = 1, nx do
		for j = 1, nz do
			local lp = V(-hw + w * (i - 0.5) / nx, h - 0.6, -hd + d * (j - 0.5) / nz)
			for _, wl in p.walls do
				if segDist(lp, wl[1], wl[2]) < 3 then
					local along = (wl[2] - wl[1]).Unit
					lp += V(-along.Z, 0, along.X) * 4
				end
			end
			table.insert(p.lamps, lp)
		end
	end
	return p
end

-- ── building it ──────────────────────────────────────────────────────────────
local function part(parent: Instance, props: any): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end
local function prompt(host: Instance, name: string, action: string, object: string): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.Name = name
	pp.ActionText = action
	pp.ObjectText = object
	pp.HoldDuration = 0.2
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	-- (clear of the fight's keys: E is a skill, F the guard, V a duel; J as at the forge)
	pp.KeyboardKeyCode = Enum.KeyCode.J
	pp.GamepadKeyCode = Enum.KeyCode.DPadRight
	pp.Parent = host
	return pp
end

-- a wall from a to b (floor points, in the home's space), with a doorway in its middle
local function wallWithDoor(m: Instance, at: Vector3, a: Vector3, b: Vector3, h: number, color: Color3, gap: number)
	local len = (b - a).Magnitude
	local dir = (b - a).Unit
	local half = (len - gap) / 2
	for _, side in { -1, 1 } do
		local mid = (a + b) / 2 + dir * side * (gap / 2 + half / 2)
		local cf = facing(at + mid + V(0, h / 2, 0), dir)
		part(m, { Name = "InnerWall", Size = V(0.8, h, half), CFrame = cf, Color = color })
	end
	-- the lintel over the doorway
	local mid = (a + b) / 2
	local cf = facing(at + mid + V(0, h - (h - 9) / 2, 0), dir)
	part(m, { Name = "Lintel", Size = V(0.8, h - 9, gap), CFrame = cf, Color = color })
end

-- the inside of a home of this tier, its floor centre at `at`. Returns the model and its plan.
-- rooms: how many of the added rooms it has (Games/BitLeveling/Property.ROOMS): the second gives the
-- bench a finer forge, the third lays the enchanter's ring in the front room's floor
function Homes.build(parent: Instance, tier: number, at: Vector3, rooms: number?): (Model, any)
	local t = Homes.TIERS[Homes.tierOf(tier)]
	local p = Homes.plan(tier)
	local m = Instance.new("Model")
	m.Name = "HomeInside"
	m:SetAttribute("Tier", p.tier)
	local w, d, h = p.w, p.d, p.h
	-- floor, ceiling, outer walls (the front one with the door in it)
	part(m, { Name = "Floor", Size = V(w + 2, 1, d + 2), Position = at + V(0, -0.5, 0), Color = t.floor, Material = Enum.Material.WoodPlanks })
	part(m, { Name = "Ceiling", Size = V(w + 2, 1, d + 2), Position = at + V(0, h + 0.5, 0), Color = Color3.fromRGB(240, 238, 232) })
	part(m, { Name = "Wall", Size = V(1, h, d), Position = at + V(-w / 2 - 0.5, h / 2, 0), Color = t.wall })
	part(m, { Name = "Wall", Size = V(1, h, d), Position = at + V(w / 2 + 0.5, h / 2, 0), Color = t.wall })
	part(m, { Name = "Wall", Size = V(w + 2, h, 1), Position = at + V(0, h / 2, -d / 2 - 0.5), Color = t.wall })
	local doorW = 6
	part(m, { Name = "Wall", Size = V((w - doorW) / 2 + 1, h, 1), Position = at + V(-(w + doorW) / 4 - 0.25, h / 2, d / 2 + 0.5), Color = t.wall })
	part(m, { Name = "Wall", Size = V((w - doorW) / 2 + 1, h, 1), Position = at + V((w + doorW) / 4 + 0.25, h / 2, d / 2 + 0.5), Color = t.wall })
	part(m, { Name = "Wall", Size = V(doorW, h - 9, 1), Position = at + V(0, 9 + (h - 9) / 2, d / 2 + 0.5), Color = t.wall })
	-- a skirting line round the walls, so the room reads as a room
	part(m, { Name = "Skirting", Size = V(w, 0.6, 0.3), Position = at + V(0, 0.3, -d / 2 + 0.15), Color = Color3.fromRGB(90, 74, 60) })
	-- the inside walls between the rooms
	for _, wl in p.walls do
		wallWithDoor(m, at, wl[1], wl[2], h, t.wall, 7)
	end
	-- the pillars of a hall
	for _, pp in p.pillars do
		part(m, { Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = V(h, 3, 3), CFrame = CFrame.new(at + pp + V(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(226, 222, 214), Material = Enum.Material.Marble })
	end
	-- a loft over the front room's right side, up a stair
	if p.loft then
		local lf = p.loft
		part(m, { Name = "Loft", Size = lf.size, Position = at + lf.at, Color = t.floor, Material = Enum.Material.WoodPlanks })
		part(m, { Name = "LoftRail", Size = V(0.4, 3, lf.size.Z), Position = at + lf.at + V(-lf.size.X / 2 + 0.2, 2, 0), Color = Color3.fromRGB(70, 56, 44), Material = Enum.Material.Wood })
		for s = 0, 7 do
			local top = (s + 1) * lf.at.Y / 8
			part(m, { Name = "Stair", Size = V(4, top, 2), Position = at + V(lf.stairX, top / 2, lf.stairFrom + 15 - s * 2), Color = t.floor, Material = Enum.Material.WoodPlanks })
		end
	end
	-- a wall of glass at the back of each back room, the city's lights beyond it
	for _, wp in p.windows do
		part(m, { Name = "Window", Size = V(p.windowW, h * 0.6, 0.4), Position = at + wp, Color = Color3.fromRGB(150, 190, 230), Material = Enum.Material.Glass, Transparency = 0.35, CanCollide = false })
	end
	-- a training hall: a mat and three dummies
	if p.training then
		for k = -1, 1 do
			local base = at + p.training + V(k * 10, 0, 0)
			part(m, { Name = "Dummy", Size = V(1.2, 5, 1.2), Position = base + V(0, 2.5, 0), Color = Color3.fromRGB(150, 120, 84), Material = Enum.Material.Wood })
			part(m, { Name = "Dummy", Size = V(4, 1, 1), Position = base + V(0, 4, 0), Color = Color3.fromRGB(150, 120, 84), Material = Enum.Material.Wood })
		end
		part(m, { Name = "Mat", Size = V(30, 0.2, 16), Position = at + p.training + V(0, 0.1, 0), Color = Color3.fromRGB(60, 80, 120), Material = Enum.Material.Fabric })
	end
	-- the furniture, by the home's size (server/HunterLive/HomeFurnish)
	local okF, errF = pcall(function()
		require(script.Parent:WaitForChild("HomeFurnish") :: ModuleScript)(m, at, p, p.tier)
	end)
	if not okF then
		warn("[Homes] furniture: " .. tostring(errF))
	end
	-- the lamps
	for _, lp in p.lamps do
		local lamp = part(m, { Name = "Lamp", Size = V(2.4, 0.4, 2.4), Position = at + lp, Color = Color3.fromRGB(255, 240, 214), Material = Enum.Material.Neon, CanCollide = false })
		local light = Instance.new("PointLight")
		light.Range = 26
		light.Brightness = 1.4
		light.Color = Color3.fromRGB(255, 232, 200)
		light.Parent = lamp
	end
	-- the forge: an anvil on its block by the wall, its hearth and trough beside it (each client that
	-- comes near draws them: client/ForgeSets). A better home has a finer one.
	local spot = CFrame.new(at + p.bench + V(-1.4, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0)
	local bench = part(m, { Name = "ForgeBench", Size = V(3.2, 1.4, 2.4), Position = spot.Position, Color = Color3.fromRGB(78, 78, 84), Material = Enum.Material.Slate })
	ForgePlace.solid(m, spot, bench, { room = true, tier = Homes.forgeTier(p.tier, rooms) })
	if (rooms or 0) >= 3 then
		local mid = at + V(0, 0, (p.back + d / 2) / 2)
		for k, r in { { 5.2, Color3.fromRGB(52, 48, 66), Enum.Material.Slate }, { 4.7, Color3.fromRGB(150, 128, 214), Enum.Material.Neon }, { 4.4, Color3.fromRGB(46, 42, 60), Enum.Material.Slate } } do
			part(m, { Name = "Rug", Shape = Enum.PartType.Cylinder, Size = V(0.1 + k * 0.03, r[1] * 2, r[1] * 2), CFrame = CFrame.new(mid + V(0, 0.05 + k * 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = r[2], Material = r[3], CanCollide = false })
		end
	end
	prompt(bench, "ForgePrompt", "Forge", "Your forge")
	-- the gear rack: a frame with a sword on it
	local rack = part(m, { Name = "GearRack", Size = V(1.2, 6, 6), Position = at + p.rack + V(0, 3, 0), Color = Color3.fromRGB(70, 56, 44), Material = Enum.Material.Wood })
	part(m, { Name = "RackBlade", Size = V(0.3, 4.4, 0.5), Position = at + p.rack + V(-0.8, 3.4, 0), Color = Color3.fromRGB(196, 202, 212), Material = Enum.Material.Metal })
	prompt(rack, "GearPrompt", "Gear", "Gear rack")
	-- the bed
	local bed = part(m, { Name = "Bed", Size = V(6, 1.6, 9), Position = at + p.bed + V(0, 0.8, 0), Color = Color3.fromRGB(230, 230, 236), Material = Enum.Material.Fabric })
	part(m, { Name = "Pillow", Size = V(4, 0.8, 1.6), Position = at + p.bed + V(0, 2, -3.4), Color = Color3.fromRGB(250, 250, 252), Material = Enum.Material.Fabric })
	prompt(bed, "RestPrompt", "Rest", "Bed")
	-- the front door, from the inside
	local door = part(m, { Name = "FrontDoor", Size = V(doorW - 0.4, 8.6, 0.4), Position = at + p.door + V(0, 4.3, 0.3), Color = Color3.fromRGB(96, 70, 50), Material = Enum.Material.Wood })
	prompt(door, "LeavePrompt", "Go outside", "Front door")
	m.Parent = parent
	return m, p
end

-- where you stand when you come out: on the street in front of the door, facing the road
function Homes.streetFor(door: any): CFrame
	local out = door.door + door.dir * Homes.STREET + V(0, 3, 0)
	return facing(out, door.dir)
end

return Homes
