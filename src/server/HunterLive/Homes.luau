--!strict
--[[
	HOMES IN THE WALKED CITY (BitLeveling): the life's own home (Games/BitLeveling/Homes.luau,
	life.home, bought in the shop's HOMES tab) is a place you walk into.

	THE DOOR: one front door on a quiet South Bank street (a walk-up's street door, Map.shops). Hold
	J at it: with a home you go in; without one it says where homes are sold.

	THE INSIDE: built for each player on their own, well away from the city (Homes.ORIGIN, a slot
	each), and BIGGER AT EVERY TIER: a rooftop room is one room; an officetel adds a bathroom; an
	apartment three rooms; a townhouse four and a loft; a penthouse a pillared hall and a terrace;
	an estate a great hall and a training hall. Every home has:
		a forge bench   (J: the Forge, as at the weaponsmith's: HunterForge.openFor)
		a gear rack     (J: the life's Gear page: equip, sell, the stash, the shop)
		a bed           (J: rest, and your health comes back)
		whoever lives with you (J: they say something: server/HunterLive/HomeFolk)
		the front door  (J: out onto the street in front of the house, facing the road)

		Homes.TIERS, Homes.plan(tier)     the inside, as numbers (tests read it)
		Homes.build(parent, tier, at)     the inside, as parts
		Homes.install(L)                  the door, entering and leaving: { enter, leave, inside,
		                                  door, street, forget }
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

local V = Vector3.new

-- standing at `pos`, looking along the flat direction `dir` (a turn about the up axis only)
local function facing(pos: Vector3, dir: Vector3): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0)
end
Homes.facing = facing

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
function Homes.build(parent: Instance, tier: number, at: Vector3): (Model, any)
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
	-- the forge bench: an anvil on a bench, a small fire beside it
	local bench = part(m, { Name = "ForgeBench", Size = V(3, 3, 6), Position = at + p.bench + V(0, 1.5, 0), Color = Color3.fromRGB(90, 70, 52), Material = Enum.Material.Wood })
	part(m, { Name = "Anvil", Size = V(1.4, 1.2, 2.6), Position = at + p.bench + V(0, 3.6, -0.8), Color = Color3.fromRGB(58, 60, 66), Material = Enum.Material.Metal })
	local fire = part(m, { Name = "BenchFire", Shape = Enum.PartType.Ball, Size = V(1.2, 1.2, 1.2), Position = at + p.bench + V(0, 3.6, 1.8), Color = Color3.fromRGB(255, 130, 40), Material = Enum.Material.Neon, CanCollide = false })
	local fl = Instance.new("PointLight")
	fl.Color, fl.Range, fl.Brightness = Color3.fromRGB(255, 150, 70), 12, 1.6
	fl.Parent = fire
	prompt(bench, "ForgePrompt", "Forge", "Forge bench")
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

-- ── the door in the city, entering and leaving ───────────────────────────────
-- the street door a home is behind: a walk-up's door on the South Bank (Map.shops), the one
-- nearest the district's middle; any street door if the map has none there
function Homes.pickDoor(Map: any): any?
	local best, bestD = nil, math.huge
	local d = Map.district and Map.district("southbank")
	local centre: Vector3? = nil
	if d and d.i0 and Map.blockCenter then
		centre = (Map.blockCenter(d.i0, d.j0) + Map.blockCenter(d.i1, d.j1)) / 2
	end
	for _, shop in Map.shops or {} do
		local inSouth = Map.districtAt and Map.districtAt(shop.door)
		local score = (if centre then (V(shop.door.X - centre.X, 0, shop.door.Z - centre.Z)).Magnitude else 0) + (if inSouth and inSouth.id == "southbank" then 0 else 100000)
		if score < bestD then
			best, bestD = shop, score
		end
	end
	return best
end

-- where you stand when you come out: on the street in front of the door, facing the road
function Homes.streetFor(door: any): CFrame
	local out = door.door + door.dir * Homes.STREET + V(0, 3, 0)
	return facing(out, door.dir)
end

function Homes.install(L: any): any
	local S, Map, walking = L.S, L.Map, L.walking
	local lifeOf = L.lifeOf
	local world: Instance = L.world
	local inBusy: (Player) -> boolean = L.busy or function()
		return false
	end
	local pack = (L.sim or S.sim).pack
	local folder = Instance.new("Folder")
	folder.Name = "Homes"
	folder.Parent = world
	local api: any = { inside = {} :: { [Player]: any } }
	local slots: { [number]: Player } = {}
	local function slotFor(player: Player): number
		for k, p in slots do
			if p == player then
				return k
			end
		end
		local k = 1
		while slots[k] do
			k += 1
		end
		slots[k] = player
		return k
	end
	local function toast(player: Player, text: string)
		pcall(S.pushTo, player, { toast = text })
	end
	local function homeOf(player: Player): (any, any)
		local session = S.sessions[player]
		local life = session and lifeOf(session)
		local h = life and life.home
		local def = h and pack.homes and pack.homes[h.id]
		return life, def
	end

	local door = Homes.pickDoor(Map)
	api.door = door
	api.street = if door then Homes.streetFor(door) else nil

	function api.forget(player: Player)
		local inside = api.inside[player]
		api.inside[player] = nil
		if inside and inside.model then
			inside.model:Destroy()
		end
		for k, p in slots do
			if p == player then
				slots[k] = nil
			end
		end
	end

	-- in: the inside is built for this player (for the home they have now), and they stand in it
	function api.enter(player: Player): (boolean, string?)
		if not walking[player] then
			return false, "Walk the city first."
		end
		if inBusy(player) then
			return false, "Not now: finish the fight first."
		end
		local life, def = homeOf(player)
		if not life then
			return false, "You need a life to go home."
		end
		if not def then
			-- (nowhere of your own yet: somebody at home still hears you on the step)
			local loops = pack.lifeLoops
			local ok, line = pcall(function()
				return loops and loops.doorLine((L.sim or S.sim), life)
			end)
			if ok and type(line) == "string" then
				return false, line
			end
			return false, "This could be your door. Buy a home in the shop (GEAR, then the shop's HOMES tab)."
		end
		local tier = Homes.tierOf(def.tier)
		local have = api.inside[player]
		if have and (have.tier ~= tier or not have.model.Parent) then
			have.model:Destroy()
			have = nil
		end
		if not have then
			local at = Homes.slotAt(slotFor(player))
			local model, plan = Homes.build(folder, tier, at)
			model.Name = "Home_" .. tostring(player.UserId)
			have = { model = model, plan = plan, tier = tier, at = at }
			api.inside[player] = have
			require(script.Parent.LifeDoor)(model:FindFirstChild("FrontDoor") or model, player)
			for _, pp in model:GetDescendants() do
				if pp:IsA("ProximityPrompt") then
					(pp :: ProximityPrompt).Triggered:Connect(function(who: Player)
						if who ~= player then
							return
						end
						if pp.Name == "ForgePrompt" then
							if S.HunterForge and S.HunterForge.openFor then
								S.HunterForge.openFor(player)
							end
						elseif pp.Name == "GearPrompt" then
							pcall(S.pushTo, player, { openGear = true })
						elseif pp.Name == "RestPrompt" then
							local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
							if hum and hum.Health > 0 then
								hum.Health = hum.MaxHealth
							end
							local slept = nil
							pcall(function()
								slept = pack.lifeLoops and pack.lifeLoops.homeRest((homeOf(player)))
							end)
							toast(player, slept or "You rest for a while. You feel fully healed.")
						elseif pp.Name == "LeavePrompt" then
							api.leave(player)
						end
					end)
				end
			end
		end
		-- who's in, each time you come through the door (server/HunterLive/HomeFolk)
		if pack.lifeLoops then
			local folk = have.model:FindFirstChild("Folk")
			if folk then
				folk:Destroy()
			end
			local okP, errP = pcall(function()
				require(script.Parent:WaitForChild("HomeFolk") :: ModuleScript).fill({
					model = have.model, at = have.at, plan = have.plan, life = life, sim = L.sim or S.sim, loops = pack.lifeLoops, prompt = prompt, player = player,
					said = function(text: string?)
						local session = S.sessions[player]
						-- (the life changed: its screens hear of it with the words)
						if session and lifeOf(session) == life and S.lifeResponse then
							local okR, res = pcall(S.lifeResponse, session, nil)
							if okR and type(res) == "table" then
								res.toast = text
								pcall(S.pushTo, player, res)
								return
							end
						end
						if text then
							toast(player, text)
						end
					end,
				})
			end)
			if not okP then
				warn("[Homes] family: " .. tostring(errP))
			end
		end
		local ch = player.Character
		if not ch then
			return false, "Your Hunter isn't in the city."
		end
		-- (streaming: the inside is there before you are, so you never drop through its floor)
		pcall(function()
			player:RequestStreamAroundAsync(have.at, 3)
		end)
		ch:PivotTo(CFrame.new(have.at) * have.plan.spawn)
		ch:SetAttribute("AtHome", true)
		toast(player, "Home: " .. tostring(def.name) .. ". The forge bench, the gear rack and the bed are yours.")
		return true, nil
	end

	-- out: onto the street in front of the house, facing the road
	function api.leave(player: Player): boolean
		local have = api.inside[player]
		local ch = player.Character
		if ch then
			ch:SetAttribute("AtHome", nil)
		end
		if ch and api.street then
			pcall(function()
				player:RequestStreamAroundAsync(api.street.Position, 3)
			end)
			ch:PivotTo(api.street)
		end
		if have then
			api.forget(player)
		end
		return have ~= nil
	end

	-- standing at their own forge bench (server/HunterForge asks: it is a forge like the city's)
	function api.atBench(player: Player): boolean
		local have = api.inside[player]
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return have ~= nil and root ~= nil and ((root :: BasePart).Position - (have.at + have.plan.bench)).Magnitude <= 14
	end

	function api.isHome(player: Player): boolean
		return api.inside[player] ~= nil
	end

	-- the door on the street: a sign over it and the prompt
	if door then
		local host = Instance.new("Part")
		host.Name = "HomeDoor"
		host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch = true, false, false, false
		host.Transparency = 1
		host.Size = V(4, 7, 1)
		host.CFrame = facing(door.door + V(0, 3.8, 0) + door.dir * 0.6, door.dir)
		host.Parent = folder
		local sign = Instance.new("Part")
		sign.Name = "HomeSign"
		sign.Anchored, sign.CanCollide, sign.CanQuery, sign.CanTouch = true, false, false, false
		sign.Size = V(6, 1.4, 0.3)
		sign.Color = Color3.fromRGB(40, 46, 60)
		sign.CFrame = facing(door.door + V(0, 9.4, 0) + door.dir * 0.5, door.dir)
		sign.Parent = folder
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.CanvasSize = Vector2.new(400, 90)
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.fromScale(1, 1)
		tl.BackgroundTransparency = 1
		tl.Text = "HOME"
		tl.TextScaled = true
		tl.Font = Enum.Font.GothamBold
		tl.TextColor3 = Color3.fromRGB(236, 226, 200)
		tl.Parent = g
		g.Parent = sign
		local pp = prompt(host, "HomePrompt", "Go home", "Your front door")
		pp.MaxActivationDistance = 12
		pp.Triggered:Connect(function(player: Player)
			local ok, why = api.enter(player)
			if not ok and why then
				toast(player, why)
			end
		end)
		api.prompt = pp
		require(script.Parent.LifeDoor)(host)
	end

	return api
end

return Homes
