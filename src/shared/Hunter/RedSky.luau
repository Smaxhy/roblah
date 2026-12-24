--[[
	THE SKY OF THE RED GATE'S FOREST: a red moon with a halo, and a curtain of cold light across the
	north. Drawn round the camera by client/RedForestView (it goes along with you, so streaming never
	takes it and it never comes closer), and round the middle of the forest in the offline pictures.
		RedSky.build(parent, center) -> Model, { { part, CFrame relative to center } }
]]
local RedSky = {}
RedSky.FAR = 470 -- studs away: nothing in the forest that is further reaches this high
local GREEN, BLUE, ROSE = Color3.fromRGB(104, 255, 200), Color3.fromRGB(120, 176, 255), Color3.fromRGB(255, 104, 128)

function RedSky.build(parent: Instance, center: Vector3): (Model, { any })
	local model = Instance.new("Model")
	model.Name = "RedSky"
	local list: { any } = {}
	local function put(name: string, size: Vector3, cf: CFrame, color: Color3, clear: number, shape: any?)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.Size = Enum.Material.Neon, color, clear, size
		if shape then
			p.Shape = shape
		end
		p.CFrame = CFrame.new(center) * cf
		p.Parent = model
		table.insert(list, { p, cf })
	end
	-- the moon: low enough to stand between the tops of the pines
	local at = Vector3.new(0.34, 0.42, -0.84).Unit * RedSky.FAR
	local face = CFrame.lookAt(at, Vector3.zero) * CFrame.Angles(0, math.pi / 2, 0)
	put("RedMoon", Vector3.new(2, 62, 62), face, Color3.fromRGB(255, 120, 98), 0, Enum.PartType.Cylinder)
	put("MoonHalo", Vector3.new(1, 82, 82), face * CFrame.new(-3, 0, 0), Color3.fromRGB(255, 70, 64), 0.86, Enum.PartType.Cylinder)
	put("MoonHalo", Vector3.new(1, 116, 116), face * CFrame.new(-5, 0, 0), Color3.fromRGB(255, 60, 60), 0.93, Enum.PartType.Cylinder)
	-- the curtain: one winding line, bright at its foot, gone at its top
	local n = 30
	local function foot(k: number): Vector3
		local a = -2.75 + k / n * 1.75
		local r = RedSky.FAR + 34 * math.sin(k * 0.62)
		return Vector3.new(math.cos(a) * r, 150 + 20 * math.sin(k * 0.34 + 1), math.sin(a) * r)
	end
	for k = 0, n - 1 do
		local a, b = foot(k), foot(k + 1)
		local mid = (a + b) / 2
		local frame = CFrame.lookAt(mid, b) -- (it looks along the line; its width is the curtain's thickness)
		local len = (b - a).Magnitude + 0.4
		local edge = math.min(1, k / 5, (n - 1 - k) / 5) -- (it thins out at both ends)
		local tall = 0.75 + 0.35 * math.sin(k * 0.9)
		local y = 0
		for i, l in { { 9, 0.62, GREEN }, { 24, 0.8, GREEN:Lerp(BLUE, 0.4) }, { 40, 0.9, BLUE }, { 52, 0.95, BLUE:Lerp(ROSE, 0.7) } } do
			local h = l[1] * tall
			put("Aurora" .. i, Vector3.new(0.6, h, len), frame + Vector3.new(0, y + h / 2, 0), l[3], 1 - (1 - l[2]) * (0.25 + 0.75 * edge))
			y += h
		end
	end
	model.Parent = parent
	return model, list
end

return RedSky
