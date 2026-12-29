--[[
	WHAT A LIFE LEFT ON THE CITY, built where only its own player sees it (BitLeveling; the spots
	come from server/HunterLive/LifeMarks). A stone, a painted board or a door, eight parts at most
	each and six marks at most: small enough for any phone.

		LifeMarks.show({ { k = "wall" | "grave" | "door", text, by, at, face } })   {} clears them
]]
local Workspace = game:GetService("Workspace")

local LifeMarks = {}
local folder: Instance? = nil

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): BasePart
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, color, material
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function words(on: BasePart, text: string, by: string?, ink: Color3, font: Enum.Font)
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.SizingMode, g.PixelsPerStud = "Words", Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	g.LightInfluence, g.MaxDistance = 0.6, 70
	g.Parent = on
	for _, row in { { text, 0.08, if by then 0.62 else 0.84 }, { by, 0.76, 0.16 } } do
		if row[1] then
			local l = Instance.new("TextLabel")
			l.Name = if row[2] < 0.5 then "Text" else "By"
			l.BackgroundTransparency, l.TextWrapped, l.TextScaled = 1, true, true
			l.Position, l.Size = UDim2.fromScale(0.07, row[2] :: number), UDim2.fromScale(0.86, row[3] :: number)
			l.Font, l.TextColor3, l.Text = font, ink, tostring(row[1])
			local cap = Instance.new("UITextSizeConstraint")
			cap.MaxTextSize = if (row[2] :: number) < 0.5 then 46 else 24 -- art: a thing standing in the street (stone, wood, paper)
			cap.Parent = l
			l.Parent = g
		end
	end
end

function LifeMarks.show(list: any)
	if folder then
		folder:Destroy()
		folder = nil
	end
	if type(list) ~= "table" or #list == 0 then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "LifeMarks"
	folder = f
	for i = 1, math.min(6, #list) do
		local m = list[i]
		if typeof(m.at) == "Vector3" and typeof(m.face) == "Vector3" and type(m.text) == "string" then
			local ground = Vector3.new(m.at.X, 0.6, m.at.Z)
			local look = Vector3.new(m.face.X, 0.6, m.face.Z)
			local cf = if (look - ground).Magnitude > 0.5 then CFrame.lookAt(ground, look) else CFrame.new(ground)
			local by = if type(m.by) == "string" then m.by else nil
			if m.k == "end" then
				-- (the stone of whoever ended the Measure)
				require(script.Parent:WaitForChild("EndWall")).build(f, cf - Vector3.yAxis * 0.6 + Vector3.yAxis * m.at.Y, m)
				continue
			end
			if m.k == "grave" then
				part(f, "Step", Vector3.new(6, 0.5, 3), cf * CFrame.new(0, 0.25, 0), Color3.fromRGB(132, 130, 126), Enum.Material.Concrete) -- art: a thing standing in the street (stone, wood, paper)
				words(part(f, "Stone", Vector3.new(4.4, 4.6, 0.8), cf * CFrame.new(0, 2.8, 0), Color3.fromRGB(96, 98, 104), Enum.Material.Slate), m.text, by, Color3.fromRGB(238, 232, 216), Enum.Font.Garamond) -- art: a thing standing in the street (stone, wood, paper)
				part(f, "Cap", Vector3.new(4.8, 0.4, 1.1), cf * CFrame.new(0, 5.3, 0), Color3.fromRGB(116, 116, 120), Enum.Material.Slate) -- art: a thing standing in the street (stone, wood, paper)
				part(f, "Vase", Vector3.new(0.5, 0.8, 0.5), cf * CFrame.new(1.8, 0.9, -1), Color3.fromRGB(70, 104, 128), Enum.Material.SmoothPlastic) -- art: a thing standing in the street (stone, wood, paper)
				part(f, "Flower", Vector3.new(0.9, 0.7, 0.9), cf * CFrame.new(1.8, 1.6, -1), Color3.fromRGB(240, 208, 96), Enum.Material.Grass) -- art: a thing standing in the street (stone, wood, paper)
			elseif m.k == "door" then
				part(f, "Frame", Vector3.new(5, 8, 0.8), cf * CFrame.new(0, 4, 0.1), Color3.fromRGB(74, 60, 50), Enum.Material.Wood) -- art: a thing standing in the street (stone, wood, paper)
				part(f, "Door", Vector3.new(4, 7.2, 0.5), cf * CFrame.new(0, 3.7, -0.3), Color3.fromRGB(46, 96, 118), Enum.Material.WoodPlanks) -- art: a thing standing in the street (stone, wood, paper)
				words(part(f, "Plate", Vector3.new(3.4, 2, 0.12), cf * CFrame.new(0, 5.2, -0.6), Color3.fromRGB(236, 228, 208), Enum.Material.SmoothPlastic), m.text, by, Color3.fromRGB(44, 38, 32), Enum.Font.GothamBold) -- art: a thing standing in the street (stone, wood, paper)
				part(f, "Knob", Vector3.new(0.35, 0.35, 0.35), cf * CFrame.new(1.5, 3.4, -0.7), Color3.fromRGB(214, 176, 92), Enum.Material.Metal) -- art: a thing standing in the street (stone, wood, paper)
				local lamp = part(f, "Lamp", Vector3.new(0.7, 0.9, 0.7), cf * CFrame.new(0, 8.5, -0.5), Color3.fromRGB(255, 214, 140), Enum.Material.Neon) -- art: a thing standing in the street (stone, wood, paper)
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(255, 206, 130), 12, 0.8, false -- art: a thing standing in the street (stone, wood, paper)
				light.Parent = lamp
			else
				part(f, "Foot", Vector3.new(9, 0.6, 1.4), cf * CFrame.new(0, 0.3, 0), Color3.fromRGB(110, 106, 100), Enum.Material.Concrete) -- art: a thing standing in the street (stone, wood, paper)
				words(part(f, "Wall", Vector3.new(8.4, 4.8, 0.7), cf * CFrame.new(0, 3, 0), Color3.fromRGB(214, 196, 164), Enum.Material.Brick), m.text, by, Color3.fromRGB(150, 44, 40), Enum.Font.PatrickHand) -- art: a thing standing in the street (stone, wood, paper)
				part(f, "Top", Vector3.new(8.8, 0.35, 1.1), cf * CFrame.new(0, 5.6, 0), Color3.fromRGB(126, 110, 92), Enum.Material.Concrete) -- art: a thing standing in the street (stone, wood, paper)
			end
		end
	end
	f.Parent = Workspace
end

return LifeMarks
