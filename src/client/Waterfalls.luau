--[[
	WATER THAT FALLS (BitLeveling, client). The server lays a fall as a few slabs named "Cascade" (server/HunterLive/
	Jeju, the Falls). On this device they are unseen, and in their place runs water: strands side by side in two
	layers (beams, as every glow in the game is), each running down at its own speed, drops torn off at the lip, and
	mist and the roar where it meets the sea.

		Waterfalls.step(root, folder, t, low)     every frame while the island is near (client/JejuWorld)
		Waterfalls.clear()
	Only pictures the game ships. Nothing of it can be touched.
]]
local Workspace = game:GetService("Workspace")

local Waterfalls = {}
local V, F = Vector3.new, CFrame.new
local SMOKE, SPARK = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local WATER, WHITE, MIST = Color3.fromRGB(150, 214, 226), Color3.fromRGB(244, 252, 255), Color3.fromRGB(226, 242, 248) -- art: falling water
Waterfalls.NEAR = 700
local g: any = nil

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function part(name: string, size: Vector3, cf: CFrame, clear: number): BasePart
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material, p.Transparency = name, size, cf, WATER, Enum.Material.SmoothPlastic, clear
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = g.model
	return p
end
-- one strand of it, from a to b: it always turns to the eye, so it is water from every side
local function strand(host: BasePart, a: Vector3, b: Vector3, wide: number, long: number, speed: number, shown: number, tint: Color3)
	local p, q, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	p.Position, q.Position = host.CFrame:PointToObjectSpace(a), host.CFrame:PointToObjectSpace(b)
	p.Parent, q.Parent = host, host
	beam.Name = "Strand"
	beam.Attachment0, beam.Attachment1 = p, q
	beam.FaceCamera, beam.Segments = true, 1
	beam.Width0, beam.Width1 = wide * 0.86, wide * 1.2
	beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = SMOKE, Enum.TextureMode.Wrap, long, speed / long
	beam.Color = ColorSequence.new(tint, tint:Lerp(WHITE, 0.6))
	beam.LightInfluence, beam.LightEmission = 1, 0.15
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.08, shown), NumberSequenceKeypoint.new(1, shown * 0.7) })
	beam.Parent = host
	g.strands += 1
end
local function emitter(host: BasePart, name: string, o: any)
	local e = Instance.new("ParticleEmitter")
	e.Name, e.Texture = name, o.texture or SMOKE
	e.Rate, e.Lifetime, e.Speed = o.rate, NumberRange.new(o.life[1], o.life[2]), NumberRange.new(o.speed[1], o.speed[2])
	e.EmissionDirection, e.SpreadAngle = o.way, Vector2.new(o.spread, o.spread)
	e.Size, e.Transparency = o.size, o.clear
	e.Color, e.LightInfluence, e.LightEmission = ColorSequence.new(o.color), 1, 0.1
	e.Acceleration, e.Rotation = V(0, o.pull or 0, 0), NumberRange.new(0, 360)
	if o.squash then
		pcall(function()
			e.Squash = NumberSequence.new(o.squash)
			e.Rotation = NumberRange.new(0)
		end)
	end
	e.Parent = host
end
local function build(root: any, folder: any, slabs: { any }, low: boolean)
	local lo, hi = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
	for _, p in slabs do
		local a, b = p.CFrame.Position - p.Size / 2, p.CFrame.Position + p.Size / 2
		lo, hi = V(math.min(lo.X, a.X), math.min(lo.Y, a.Y), math.min(lo.Z, a.Z)), V(math.max(hi.X, b.X), math.max(hi.Y, b.Y), math.max(hi.Z, b.Z))
	end
	local mid, wide, tall = (lo + hi) / 2, hi.X - lo.X, hi.Y - lo.Y
	local model = Instance.new("Model")
	model.Name = "Waterfall"
	g = { root = root, slabs = slabs, model = model, strands = 0, at = mid }
	model.Parent = folder
	-- (a thin body of water behind, so that no rock shows between the strands. The sea is to the north, -Z)
	local back = part("FallBody", V(wide * 0.9, tall, 0.6), F(mid.X, mid.Y, hi.Z - 1), 0.3)
	local n = if low then 5 else 8
	for layer = 1, if low then 1 else 2 do
		for k = 1, n do
			local u = (k - 0.5) / n - 0.5
			local odd = (k * 7 + layer * 5) % 4 / 4
			local x = mid.X + u * wide * (if layer == 1 then 0.98 else 0.84)
			local z = lo.Z + 0.6 - layer * 0.7
			strand(back, V(x, hi.Y - odd * 0.8, z + 0.6), V(x + u * 2.4, lo.Y + 0.5, z - 0.8), wide / n * (if layer == 1 then 2.1 else 1.3), tall * (0.34 + odd * 0.3), 24 + odd * 14 + layer * 6, if layer == 1 then 0.18 else 0.4, if layer == 1 then WATER:Lerp(WHITE, 0.35 + odd * 0.3) else WHITE)
		end
	end
	local lip = part("FallLip", V(wide * 0.9, 1, 2), F(mid.X, hi.Y - 1, lo.Z), 1)
	emitter(lip, "Drops", {
		rate = if low then 14 else 44, life = { 1, 1.35 }, speed = { 3, 8 }, way = Enum.NormalId.Bottom, spread = 8, pull = -46, squash = 1.6, color = WHITE,
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.4, 1.9), NumberSequenceKeypoint.new(1, 2.6) }),
		clear = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.7, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	})
	local foot = part("FallFoot", V(wide * 1.1, 1, 8), F(mid.X, lo.Y + 3, lo.Z - 4), 1)
	emitter(foot, "Mist", {
		rate = if low then 7 else 20, life = { 1.8, 3 }, speed = { 4, 9 }, way = Enum.NormalId.Top, spread = 34, pull = -2, color = MIST,
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 17) }),
		clear = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(0.35, 0.6), NumberSequenceKeypoint.new(1, 1) }),
	})
	if not low then
		emitter(foot, "Spray", {
			texture = SPARK, rate = 26, life = { 0.5, 0.9 }, speed = { 14, 26 }, way = Enum.NormalId.Top, spread = 42, pull = -60, color = WHITE,
			size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.1) }), clear = NumberSequence.new(0.25),
		})
	end
	for _, p in slabs do
		p.LocalTransparencyModifier = 1
	end
	pcall(function()
		g.roar = client("WorldSfx").loop("water.flow", foot, { volume = 1.3, pitch = 0.8, fadeIn = 1.5, range = 260 })
	end)
end

function Waterfalls.clear()
	local was = g
	g = nil
	if was then
		if was.roar then
			pcall(function()
				was.roar:stop(0.8)
			end)
		end
		was.model:Destroy()
		for _, p in was.slabs do
			p.LocalTransparencyModifier = 0
		end
	end
end
local looked = -9
function Waterfalls.step(root: any, folder: any, t: number, low: boolean)
	local cam = Workspace.CurrentCamera
	local eye = cam and cam.CFrame.Position
	if g and (g.root ~= root or not g.slabs[1].Parent or not g.model.Parent or eye and (g.at - eye).Magnitude > Waterfalls.NEAR * 1.2) then
		Waterfalls.clear()
	end
	if not g and math.abs(t - looked) > 1 and eye then
		looked = t
		local group = root:FindFirstChild("Falls")
		local slabs = {}
		for _, p in if group then group:GetChildren() else {} do
			if p.Name == "Cascade" then
				table.insert(slabs, p)
			end
		end
		-- (all of them have to be here: they come together, a moment apart)
		if #slabs >= 7 and (slabs[1].CFrame.Position - eye).Magnitude < Waterfalls.NEAR then
			build(root, folder, slabs, low)
		end
	end
end
function Waterfalls.state(): any
	return if g then { strands = g.strands, model = g.model } else nil
end

return Waterfalls
