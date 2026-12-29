--[[
	THE POLICE SCENE ROUND A GATE IN THE CITY, as each client builds it (client/HunterLive calls
	these; the spots come from the server's scene, server/HunterLive/Map.gateScene): the tape on
	its posts, the patrol cars with their light bars, the Association's van and its measuring
	device on a tripod. Plain parts, never dressed by a mesh kit, so they look the same with the
	kit and without it.

	Every piece is at least MIN studs thick (a thinner part reads as a stray line from any
	distance: the play-test's "the police around the Gates are just lines"), and the tape is
	plain plastic, not neon (only the light bars glow).

		GateProps.policeCar(parent, pos, yaw)        -> { lightbar parts }
		GateProps.cordon(parent, base, scene, radius) -> { lightbar parts } (posts, tape, cars)
		GateProps.van(parent, at, yaw, aimAt?)        -- the van, its tripod and device
		GateProps.make = fn(className, props, parent) -- (client/HunterLive hands its own maker)
]]

local GateProps = {}

GateProps.MIN = 0.15 -- the thinnest a piece of the scene may be
GateProps.RED = Color3.fromRGB(255, 50, 50)
GateProps.BLUE = Color3.fromRGB(40, 90, 255)
GateProps.TAPE = Color3.fromRGB(250, 220, 40)

GateProps.make = function(className: string, props: any, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function part(props: any, parent: Instance): BasePart
	props.Anchored = true
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = false
	props.TopSurface = Enum.SurfaceType.Smooth
	props.BottomSurface = Enum.SurfaceType.Smooth
	local s = props.Size
	if typeof(s) == "Vector3" then
		props.Size = Vector3.new(math.max(s.X, GateProps.MIN), math.max(s.Y, GateProps.MIN), math.max(s.Z, GateProps.MIN))
	end
	return GateProps.make("Part", props, parent)
end
GateProps.part = part

function GateProps.policeCar(parent: Instance, pos: Vector3, yaw: number): { BasePart }
	local make = GateProps.make
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	part({ Name = "CarBody", Size = Vector3.new(6.4, 2.4, 13), CFrame = base * CFrame.new(0, 2, 0), Color = Color3.fromRGB(236, 236, 236) }, parent)
	part({ Name = "CarStripe", Size = Vector3.new(6.5, 0.8, 7), CFrame = base * CFrame.new(0, 2.2, 0), Color = Color3.fromRGB(20, 40, 110) }, parent)
	part({ Name = "CarCabin", Size = Vector3.new(5.8, 2, 7), CFrame = base * CFrame.new(0, 4.1, 0.6), Color = Color3.fromRGB(30, 40, 50), Material = Enum.Material.Glass, Transparency = 0.2 }, parent)
	-- (four wheels: a car never floats on nothing)
	for _, x in { -2.9, 2.9 } do
		for _, z in { -4, 4 } do
			part({ Name = "CarWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4, 2.4), CFrame = base * CFrame.new(x, 1.2, z), Color = Color3.fromRGB(20, 20, 22) }, parent)
		end
	end
	local a = part({ Name = "LightBar", Size = Vector3.new(1.6, 0.5, 0.9), CFrame = base * CFrame.new(-1, 5.3, 0.6), Color = GateProps.RED, Material = Enum.Material.Neon }, parent)
	local b = part({ Name = "LightBar", Size = Vector3.new(1.6, 0.5, 0.9), CFrame = base * CFrame.new(1, 5.3, 0.6), Color = GateProps.BLUE, Material = Enum.Material.Neon }, parent)
	make("PointLight", { Color = GateProps.RED, Range = 18, Brightness = 3 }, a)
	make("PointLight", { Color = GateProps.BLUE, Range = 18, Brightness = 3 }, b)
	return { a, b }
end

-- the tape round the Gate: a post at each of the scene's points (or a ring of `radius` without
-- one), the tape from each to the next, and the cars at the scene's spots
function GateProps.cordon(parent: Instance, base: Vector3, sc: any?, radius: number): { BasePart }
	local ring = {}
	if sc and type(sc.posts) == "table" and #sc.posts >= 3 then
		for _, p in sc.posts do
			table.insert(ring, Vector3.new(p[1], base.Y, p[2]))
		end
	else
		for k = 0, 13 do
			local a = k / 14 * math.pi * 2
			table.insert(ring, base + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius))
		end
	end
	local n = #ring
	for k = 1, n do
		local p = ring[k] + Vector3.new(0, 1.6, 0)
		local face = Vector3.new(base.X, p.Y, base.Z)
		part({ Name = "TapePost", Size = Vector3.new(0.5, 3.2, 0.5), CFrame = if (face - p).Magnitude > 0.1 then CFrame.lookAt(p, face) else CFrame.new(p), Color = if k % 2 == 0 then Color3.fromRGB(240, 130, 30) else Color3.fromRGB(240, 240, 240) }, parent)
		local q = ring[k % n + 1] + Vector3.new(0, 1.6, 0)
		local len = (q - p).Magnitude
		if len > 0.5 then
			local mid = (p + q) / 2 + Vector3.new(0, 0.8, 0)
			part({ Name = "Tape", Size = Vector3.new(GateProps.MIN, 0.3, len), CFrame = CFrame.lookAt(mid, q + Vector3.new(0, 0.8, 0)), Color = GateProps.TAPE, Material = Enum.Material.SmoothPlastic }, parent)
		end
	end
	local cars = {}
	if sc and type(sc.cars) == "table" then
		for _, c in sc.cars do
			table.insert(cars, { Vector3.new(c[1], base.Y, c[2]), c[3] })
		end
	elseif not sc then
		for k, yaw in { 0.6, 2.4 } do
			table.insert(cars, { base + Vector3.new(math.cos(yaw * k) * (radius + 9), 0, math.sin(yaw * k) * (radius + 9)), yaw })
		end
	end
	local bars = {}
	for _, c in cars do
		if typeof(c[1]) == "Vector3" and type(c[2]) == "number" and c[2] == c[2] then
			for _, l in GateProps.policeCar(parent, c[1], c[2]) do
				table.insert(bars, l)
			end
		end
	end
	return bars
end

-- the Association's van, its sign, and the measuring device on its tripod aimed at the Gate
function GateProps.van(parent: Instance, at: Vector3, yaw: number, aimAt: BasePart?): BasePart
	local make = GateProps.make
	local base = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local body = part({ Name = "VanBody", Size = Vector3.new(7, 7, 16), CFrame = base * CFrame.new(0, 4, 0), Color = Color3.fromRGB(240, 242, 246) }, parent)
	part({ Name = "VanStripe", Size = Vector3.new(7.1, 1.2, 16.1), CFrame = base * CFrame.new(0, 3.2, 0), Color = Color3.fromRGB(28, 70, 160) }, parent)
	part({ Name = "VanGlass", Size = Vector3.new(6.2, 2.4, 0.2), CFrame = base * CFrame.new(0, 5.6, -8.05), Color = Color3.fromRGB(30, 40, 52), Material = Enum.Material.Glass }, parent)
	for _, x in { -3.2, 3.2 } do
		for _, z in { -5, 5 } do
			part({ Name = "VanWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4, 2.4), CFrame = base * CFrame.new(x, 1.2, z), Color = Color3.fromRGB(20, 20, 22) }, parent)
		end
	end
	local gui = make("SurfaceGui", { Face = Enum.NormalId.Right, CanvasSize = Vector2.new(500, 200), LightInfluence = 0.3 }, body)
	make("TextLabel", { Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.1), BackgroundTransparency = 1, Text = "HUNTER ASSOCIATION", TextColor3 = Color3.fromRGB(28, 70, 160), TextScaled = true, Font = Enum.Font.GothamBlack }, gui) -- art: the sign on the van
	make("TextLabel", { Size = UDim2.fromScale(1, 0.25), Position = UDim2.fromScale(0, 0.62), BackgroundTransparency = 1, Text = "GATE MEASUREMENT", TextColor3 = Color3.fromRGB(60, 70, 90), TextScaled = true, Font = Enum.Font.GothamBold }, gui) -- art: the sign on the van
	-- the measuring device on a tripod, aimed at the Gate
	local devAt = (base * CFrame.new(-6, 0, 0)).Position + Vector3.new(0, 4, 0)
	local aim = if aimAt then aimAt.Position else devAt + base.LookVector
	local dev = part({ Name = "Device", Size = Vector3.new(1.4, 1, 1.8), CFrame = CFrame.lookAt(devAt, aim), Color = Color3.fromRGB(40, 44, 52), Material = Enum.Material.Metal }, parent)
	part({ Name = "Tripod", Size = Vector3.new(0.2, 3.4, 0.2), CFrame = dev.CFrame * CFrame.new(0, -2.1, 0), Color = Color3.fromRGB(60, 60, 66) }, parent)
	local lens = part({ Name = "Lens", Size = Vector3.new(0.6, 0.6, GateProps.MIN), CFrame = dev.CFrame * CFrame.new(0, 0, -0.95), Color = Color3.fromRGB(90, 220, 140), Material = Enum.Material.Neon }, parent)
	if aimAt then
		make("Beam", {
			Attachment0 = make("Attachment", {}, lens), Attachment1 = make("Attachment", {}, aimAt),
			Color = ColorSequence.new(Color3.fromRGB(90, 220, 140)), Width0 = 0.15, Width1 = 0.6, Transparency = NumberSequence.new(0.4, 0.9), FaceCamera = true, LightEmission = 1,
		}, lens)
	end
	return body
end

return GateProps
