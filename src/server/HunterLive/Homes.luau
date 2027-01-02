--!strict
--[[
	THE INSIDE OF A HOME (BitLeveling, server): Games/BitLeveling/Homes says what each home costs,
	Hunter/HomePlans has its floor plan; this puts it up. Who goes in, by which door, what stands on
	its set spots and who is at home is server/HunterLive/PlaceRooms.

	Tier 0 is the rented room every Hunter gets, 1 to 6 the homes for sale: a room and a roof, a studio
	with a loft, eight rooms by the river, two floors with a garden and a garage, a penthouse with a
	pool, an estate. Every one has (all prompts on J, clear of the fight's keys):
		ForgePrompt  a forge (HunterForge.openFor), finer with the workroom
		GearPrompt   the gear rack            RestPrompt    the bed: sleep, ready for the next Gate
		LookPrompt   the wardrobe             StorePrompt   the chest: the stash
		LeavePrompt  the front door           BoardPrompt   the UPGRADE board: what comes next
		RoomPrompt   the sign in a room that isn't added yet (Games/BitLeveling/Property.ROOMS)

		Homes.build(parent, tier, at, rooms?, opts?) -> model, plan      opts { ride, crest, owner,
		                                         finish (0..3), look, logo } (Hunter/HomeTouches)
		Homes.things(plan, rooms, finish?) -> { { kind, cf, ... } }               what stands where (tests read it)
		Homes.dressBoard(got, { title, line, adds }, home id)            the UPGRADE board
		Homes.slotAt(k)                          where the k-th inside under the city stands
]]

local Homes = {}

local V = Vector3.new
local Hunter: any = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter")
local ForgePlace: any = require(Hunter:WaitForChild("ForgePlace"))
local PlaceInside: any = require(Hunter:WaitForChild("PlaceInside"))
local HomeLook: any = require(Hunter:WaitForChild("HomeLook"))
local RoomShell: any = require(Hunter:WaitForChild("RoomShell"))
local HomeThings: any = require(Hunter:WaitForChild("HomeThings"))
local HomePlans: any = require(Hunter:WaitForChild("HomePlans"))
local HomeTouches: any = require(Hunter:WaitForChild("HomeTouches"))
local GuildLogo: any = require(Hunter:WaitForChild("GuildLogo"))
local Rides: any = require(Hunter:WaitForChild("Rides"))

Homes.PLANS = HomePlans
Homes.TOP = #HomePlans
-- each home's inside sits in its own slot under the city, far from the streets and the Gates
-- (the Gates are built at Y = -1600: server/HunterLive/Dungeon)
Homes.ORIGIN = Vector3.new(0, -900, 0)
Homes.SLOT = 460
Homes.PER_ROW = 8

-- how fine the forge at a home is (Hunter/ForgePlace, 1 to 3)
function Homes.forgeTier(tier: number, rooms: number?): number
	return math.clamp(math.ceil(tier / 2) + (if (rooms or 0) >= 2 then 1 else 0), 1, 3)
end
function Homes.tierOf(n: any): number
	return math.clamp(math.floor(tonumber(n) or 0), 0, Homes.TOP)
end
function Homes.plan(tier: number): any
	return HomePlans[Homes.tierOf(tier)]
end

-- where slot k's inside is
function Homes.slotAt(k: number): Vector3
	local i = (k - 1) % Homes.PER_ROW
	local j = (k - 1) // Homes.PER_ROW
	return Homes.ORIGIN + V((i - Homes.PER_ROW / 2) * Homes.SLOT, 0, (j - 2) * Homes.SLOT)
end

-- what stands where in a home with this many of its rooms added: each thing with its spot (in the
-- home's own space: the middle of its back edge on the floor, looking along -Z)
function Homes.things(plan: any, rooms: number?, finish: number?): { any }
	local n = rooms or 0
	local by = {}
	for _, r in plan.rooms do
		by[r.id] = r
	end
	local out = {}
	for _, t in plan.things do
		if (not t.need or n >= t.need) and (not t.before or n < t.before) then
			local q = table.clone(t)
			local size = HomeThings.SIZE[t.kind]
			q.cf = RoomShell.place(by[t.room], t.side, t.along, t.dz, t.turn)
			if t.side == "C" then
				q.cf *= CFrame.new(0, 0, size.d / 2)
			end
			table.insert(out, q)
		end
	end
	for _, t in HomeTouches.things(plan, out, finish) do
		table.insert(out, t)
	end
	return out
end

local function prompt(host: Instance, name: string, action: string, object: string, reach: number?): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.Name = name
	pp.ActionText = action
	pp.ObjectText = object
	pp.HoldDuration = 0.2
	pp.MaxActivationDistance = reach or 9
	pp.RequiresLineOfSight = false
	-- (clear of the fight's keys: E is a skill, F the guard, V a duel; J as at the forge)
	pp.KeyboardKeyCode = Enum.KeyCode.J
	pp.GamepadKeyCode = Enum.KeyCode.DPadRight
	pp.Parent = host
	return pp
end

local PROMPTS = {
	bed = { "RestPrompt", "Sleep", "Bed" }, wardrobe = { "LookPrompt", "Change clothes", "Wardrobe" }, chest = { "StorePrompt", "Open", "Your things" },
	gearrack = { "GearPrompt", "Gear", "Gear rack" }, daybook = { "DeskPrompt", "Open", "My places" }, board = { "BoardPrompt", "What comes next", "Upgrade board" },
}

function Homes.build(parent: Instance, tier: number, at: Vector3, rooms: number?, opts: any?): (Model, any)
	local o = opts or {}
	local n = rooms or 0
	local k = Homes.tierOf(tier)
	local plan = HomePlans[k]
	local P = HomeTouches.style(HomeThings.STYLE[k], o.look)
	local finish = math.clamp(math.floor(tonumber(o.finish) or 0), 0, 3)
	local m = Instance.new("Model")
	m.Name = "HomeInside"
	m:SetAttribute("Tier", k)
	local base = CFrame.new(at)
	local pen = PlaceInside.pen
	local b = pen(m, base)
	local shell = RoomShell.build(b, plan, { wall = P.wall, trim = P.dark, frame = P.top, floor = P.floor, mat = Enum.Material.WoodPlanks, cloth = P.cloth, metal = P.metal, stair = P.wood, railing = P.wall, door = P.wood:Lerp(P.dark, 0.3) })
	RoomShell.view(pen, m, base, plan)
	local by = {}
	local x0, z0, x1, z1 = RoomShell.bounds(plan)
	for _, r in plan.rooms do
		by[r.id] = r
	end
	-- (lamps: over every room about every 20 studs, hung under its ceiling)
	for _, r in plan.rooms do
		if not r.out then
			local w, d, h = r.x1 - r.x0, r.z1 - r.z0, r.h or 12
			local nx, nz = math.max(1, math.floor(w / 22 + 0.5)), math.max(1, math.floor(d / 22 + 0.5))
			for i = 1, nx do
				for j = 1, nz do
					local x, z = r.x0 + w * (i - 0.5) / nx, r.z0 + d * (j - 0.5) / nz
					local top = (r.y or 0) + h
					local drop = if h > 14 then h - 13 else 0
					-- (a chandelier wants a high hall, or a room big enough to walk round under it)
					if drop > 0 then
						b("LampCord", x, top - drop / 2, z, 0.2, drop, 0.2, P.metal, Enum.Material.Metal)
					end
					local lamp = HomeTouches.lamp(b, x, top - drop, z, P, finish, w * d >= 480)
					local light = Instance.new("PointLight")
					light.Range, light.Brightness, light.Color, light.Shadows = 24, if nx * nz > 2 then 0.45 else 0.7, Color3.fromRGB(255, 243, 228), false
					light.Parent = lamp
				end
			end
		end
	end
	local got: any = {
		tier = k, rooms = n, w = x1 - x0, d = z1 - z0, h = 26, at = at, door = shell.door, signs = {}, steps = {}, spots = {}, family = {}, wait = {}, plan = plan,
	}
	local list = Homes.things(plan, n, finish)
	HomeTouches.trim(b, plan, P, finish, list)
	for _, t in list do
		local cf = base * t.cf
		local q = pen(m, cf)
		if t.kind == "spot" then
			table.insert(got.spots, cf * CFrame.new(0, 0, -1.5))
		elseif t.kind == "forge" then
			-- (each client that comes near draws it: client/ForgeSets)
			local spot = cf * CFrame.new(-0.4, 0, -2.9) * CFrame.Angles(0, math.pi, 0)
			local bench = q("ForgeBench", 0, 0.7, -2.9, 3.2, 1.4, 2.4, Color3.fromRGB(78, 78, 84), Enum.Material.Slate, true)
			ForgePlace.solid(m, spot, bench, { room = true, tier = Homes.forgeTier(k, n) })
			got.bench = spot.Position - at
			prompt(bench, "ForgePrompt", "Forge", "Your forge", 10)
		elseif t.kind == "circle" then
			ForgePlace.circle(m, cf * CFrame.new(0, 0, -7.6), { slots = 5, lights = false })
		elseif t.kind == "ride" then
			if not Rides.park(m, o.ride, cf * CFrame.new(0, 0, -8.5)) then
				HomeThings.ride(q, o.ride)
			end
		else
			local host = HomeThings.put(t.kind, q, P, { k = t.k, h = t.h, low = t.low, crest = o.crest, logo = o.logo, arms = o.arms, grade = 1 + k })
			if t.kind == "tapestry" and o.logo then
				-- (a guild leader's or a member's house: their guild's logo on its banners)
				for _, d: any in m:GetChildren() do
					if d.Name == "BannerMark" and not d:GetAttribute("Done") then
						d:SetAttribute("Done", true)
						d.Transparency = 1
						GuildLogo.on(d, Enum.NormalId.Front, o.logo, 60)
					end
				end
			end
			local pr = PROMPTS[t.kind]
			if pr and host then
				prompt(host, pr[1], pr[2], pr[3])
			end
			if t.kind == "gearrack" then
				got.rack, got.rackPart = cf.Position - at, host
			elseif t.kind == "bed" and not got.bed then
				got.bed = cf.Position - at
			elseif t.kind == "daybook" then
				got.desk = host
			elseif t.kind == "board" then
				got.board, got.boardAt = host, cf
			elseif t.kind == "crest" then
				got.crest = host
			elseif t.kind == "sign" then
				got.signs[t.k] = host
			elseif (t.kind == "kitchen" or t.kind == "kitchenette") and not got.steps[1] then
				got.steps[1] = host
			elseif (t.kind == "dining" or t.kind == "table") and not got.steps[2] then
				got.steps[2] = host
			end
		end
	end
	local function spot(p: any): CFrame
		local r = by[p[1]]
		return base * CFrame.new((r.x0 + r.x1) / 2 + p[2], r.y or 0, (r.z0 + r.z1) / 2 + p[3]) * CFrame.Angles(0, math.rad(p[4] or 0), 0)
	end
	got.spawn = CFrame.new(-at) * spot(plan.spawn) * CFrame.new(0, 3, 0) -- (in the home's own space)
	got.trouble = spot(plan.trouble)
	for _, p in plan.family do
		table.insert(got.family, spot(p))
	end
	for _, p in plan.wait do
		table.insert(got.wait, spot(p))
	end
	if shell.door then
		prompt(shell.door, "LeavePrompt", "Go outside", "Front door")
	end
	m.Parent = parent
	return m, got
end

-- the UPGRADE board: a small model of the house that comes next, its name, price and what it adds
-- a sentence as lines of at most n letters
function Homes.lines(text: string, n: number): { string }
	local out, line = {}, ""
	for word in string.gmatch(text, "%S+") do
		if line ~= "" and #line + 1 + #word > n then
			table.insert(out, line)
			line = word
		else
			line = if line == "" then word else line .. " " .. word
		end
	end
	table.insert(out, line)
	return out
end
function Homes.dressBoard(got: any, say: any, id: string)
	local face, cf = got.board, got.boardAt
	if not face then
		return
	end
	-- (a page: its name, its price, what it has more)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.MaxDistance, gui.LightInfluence = Enum.NormalId.Front, 46, 0.25
	gui.CanvasSize = Vector2.new(350, 500)
	local ink = Color3.fromRGB(40, 46, 56)
	local y = 22
	local function say_(text: string, size: number, color: Color3, gap: number, em: number?)
		-- (broken into lines here, so a long word of it never runs off the page)
		for _, line in Homes.lines(text, math.floor(306 / (size * (em or 0.62)))) do
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Position, label.Size = UDim2.fromOffset(22, y), UDim2.fromOffset(306, size + 6)
			label.Text, label.TextSize = line, size
			label.TextColor3, label.Font = color, Enum.Font.GothamBold
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.Parent = gui
			y += size + 6
		end
		y += gap
	end
	say_("NEXT", 24, Color3.fromRGB(150, 98, 52), 6)
	say_(tostring(say.title), 38, ink, 6)
	say_(tostring(say.line), 34, Color3.fromRGB(60, 122, 84), 14, 0.52) -- (a price: digits and thin letters)
	say_(tostring(say.adds or ""), 26, ink, 0)
	gui.Parent = face
	local z = HomeLook.SIZE[id]
	local model = Instance.new("Model")
	model.Name = "NextHome"
	-- (it stands on the shelf, its front to the room, as big as the shelf lets it be)
	local s = math.min(3.3 / z.w, 4.4 / z.h, 1.9 / z.d)
	local out = HomeLook.outside(nil, CFrame.new(), id, 1, { detail = "far" })
	local to = cf * CFrame.new(-1.95, 3.1, -1.25) * CFrame.Angles(0, math.pi, 0)
	for _, p in out.model:GetDescendants() do
		if p:IsA("BasePart") then
			local at = p.CFrame
			p.Size = p.Size * s
			p.CFrame = to * CFrame.new(at.Position * s) * (at - at.Position)
			p.CastShadow = false
		end
	end
	for _, p in out.model:GetChildren() do
		p.Parent = model
	end
	out.model:Destroy()
	model.Parent = face.Parent
end

return Homes
