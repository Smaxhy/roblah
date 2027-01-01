--[[
	THE SCHOOL PAPER'S CAMERA (BitLeveling, client; Games/BitLeveling/AfterSchool, server/HunterLive/AfterSchool): whoever was
	asked for a picture of a boss sees when it is being taken.
		aim     four corners close in on the middle of the screen, as long as you stand still
		click   a white flash, and the picture itself slides in at the side: that boss, in focus or not
		off     you moved, or were hit: the corners are gone
	SchoolCamera.on(d, sound)     d = { k = "aim", lasts } | { k = "click", good, model } | { k = "off" }
]]
local Players = game:GetService("Players")
local UI = script.Parent:WaitForChild("UI")
local Theme = require(UI:WaitForChild("Theme")) :: any
local Kit = require(UI:WaitForChild("Kit")) :: any

local F, new = Theme.fonts, Kit.new
local WHITE = Theme.tint.white
local Camera = { HOLD = 3.4 }
local gui: any, corners: any = nil, nil

local function screen(): any
	if not gui or not gui.Parent then
		gui = new("ScreenGui", { Name = "SchoolCamera", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 38, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	end
	return gui
end

local function off(after: number?)
	local box = corners
	corners = nil
	if box and box.Parent then
		for _, d in box:GetDescendants() do
			if d:IsA("Frame") and d.Name == "Line" then
				Kit.tween(d, 0.15, { BackgroundTransparency = 1 })
			elseif d:IsA("TextLabel") then
				Kit.tween(d, 0.15, { TextTransparency = 1, TextStrokeTransparency = 1 })
			end
		end
		task.delay(after or 0.2, function()
			box:Destroy()
		end)
	end
end

local function aim(lasts: number)
	off()
	local box = new("Frame", { Name = "Finder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.74, 0.6), Parent = screen() })
	for _, x in { 0, 1 } do
		for _, y in { 0, 1 } do
			for _, long in { true, false } do
				new("Frame", { Name = "Line", BorderSizePixel = 0, BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(x, y), Position = UDim2.fromScale(x, y), Size = if long then UDim2.fromOffset(34, 3) else UDim2.fromOffset(3, 34), Parent = box })
			end
		end
	end
	new("TextLabel", { Name = "Words", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(200, 20), Text = "HOLD STILL", FontFace = F.title, TextSize = Theme.type.head, TextColor3 = WHITE, TextStrokeTransparency = 0.4, Parent = box })
	corners = box
	Kit.tween(box, lasts, { Size = UDim2.fromScale(0.4, 0.4) }, Enum.EasingStyle.Quad)
end

-- the picture: the boss itself, from the front, cut out of the hall
local function picture(model: any, good: boolean)
	local back = new("Frame", { Name = "Picture", BackgroundColor3 = Color3.fromRGB(244, 240, 230), -- art: a photo's white edge
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -170, 0.42, 0), Size = UDim2.fromOffset(132, 158), Rotation = -14, Parent = screen() })
	local view = new("ViewportFrame", { Name = "Shot", BackgroundColor3 = Color3.fromRGB(38, 44, 62), -- art: the dark of the hall behind it
		BorderSizePixel = 0, Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(114, 114), Ambient = Color3.fromRGB(150, 156, 176), -- art: a flash's light
		LightColor = WHITE, Parent = back })
	new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 126), Size = UDim2.fromOffset(120, 28), Text = if good then "IN FOCUS!" else "A bit far away", FontFace = F.title, TextSize = Theme.type.body, TextColor3 = Color3.fromRGB(48, 52, 66), Parent = back }) -- art: ink on the photo's edge
	pcall(function()
		local was = model.Archivable
		model.Archivable = true
		local copy = model:Clone()
		model.Archivable = was
		for _, d in copy:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Sound") or d:IsA("Light") then
				d:Destroy()
			end
		end
		local cf, size = copy:GetBoundingBox()
		local root = copy.PrimaryPart
		local look = if root then root.CFrame.LookVector else cf.LookVector
		local face = Vector3.new(look.X, 0, look.Z)
		face = if face.Magnitude > 0.1 then face.Unit else Vector3.zAxis
		local cam = Instance.new("Camera")
		cam.FieldOfView = 34
		local far = math.max(size.X, size.Y, size.Z) * (if good then 1.35 else 3.2)
		local eye = cf.Position + face * far + Vector3.new(-face.Z, 0, face.X) * far * 0.28 + Vector3.yAxis * size.Y * 0.1
		cam.CFrame = CFrame.lookAt(eye, cf.Position + Vector3.yAxis * size.Y * (if good then 0.12 else 0))
		cam.Parent = view
		view.CurrentCamera = cam
		local world = Instance.new("WorldModel")
		world.Parent = view
		copy.Parent = world
	end)
	Kit.tween(back, 0.45, { Position = UDim2.new(0, 18, 0.42, 0), Rotation = -5 }, Enum.EasingStyle.Back)
	task.delay(Camera.HOLD, function()
		Kit.tween(back, 0.35, { Position = UDim2.new(0, -190, 0.42, 0), Rotation = -20 })
		task.wait(0.4)
		back:Destroy()
	end)
end

function Camera.on(d: any, sound: any)
	if d.k == "aim" then
		aim(tonumber(d.lasts) or 1.7)
	elseif d.k == "off" then
		off()
	elseif d.k == "click" then
		off(0.05)
		-- (it keeps to the setting "Screen shake and flashes")
		pcall((require(script.Parent:WaitForChild("CombatFx")) :: any).screenFlash, WHITE, 0.85, 0.45)
		if sound then
			sound("rbxasset://sounds/snap.wav", nil, 0.9)
		end
		if typeof(d.model) == "Instance" or type(d.model) == "table" then
			task.delay(0.25, picture, d.model, d.good == true)
		end
	end
end

return Camera
