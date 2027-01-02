--[[
	THE AUCTION HOUSE STAND (BitLeveling): where the walked city's Market Street meets downtown,
	just outside its red gate (between the gate and the avenue, beside the north pillar), a
	notice board on two posts reads AUCTION HOUSE and, under it, EVERY SERVER; a lectern between
	it and the gate holds the prompt that opens the Auction House screen.
	(The weaponsmith's stall with the Forge is the stall nearest the gate: server/HunterForge.)

		Stand.build(onUse)   finds the gate (BitLevelingLive > MarketStreet > GatePillar), builds
		                     the stand, and calls onUse(player) when its prompt is used. Waits a
		                     little for the city to be built; does nothing without one.
	Keys: B on a keyboard (E is a skill, F the guard, V a duel, J the Forge), the d-pad's left.
]]

local Stand = {}

local function piece(parent: Instance, props: any): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function sign(part: BasePart, face: Enum.NormalId, top: string, bottom: string)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.CanvasSize = Vector2.new(456, 276) -- (the board's own shape)
	g.LightInfluence = 0.2
	-- (clear of the two posts, which stand before its ends)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.12, 0), UDim.new(0.07, 0), UDim.new(0.07, 0)
	pad.Parent = g
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 0.56)
	t.BackgroundTransparency = 1
	t.Text = top
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = Color3.fromRGB(255, 214, 120)
	t.Parent = g
	local b = Instance.new("TextLabel")
	b.Position = UDim2.fromScale(0, 0.58)
	b.Size = UDim2.fromScale(1, 0.34)
	b.BackgroundTransparency = 1
	b.Text = bottom
	b.TextScaled = true
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = Color3.fromRGB(150, 200, 255)
	b.Parent = g
	g.Parent = part
end

function Stand.build(onUse: (Player) -> ())
	local Workspace = game:GetService("Workspace")
	local street = nil
	for _ = 1, 30 do
		local world = Workspace:FindFirstChild("BitLevelingLive")
		street = world and world:FindFirstChild("MarketStreet", true)
		if street then
			break
		end
		task.wait(2)
	end
	if not street or street:FindFirstChild("AuctionHouseStand") then
		return
	end
	local pillars = {}
	for _, c in street:GetChildren() do
		if c:IsA("BasePart") and c.Name == "GatePillar" then
			table.insert(pillars, c)
		end
	end
	if #pillars < 2 then
		return
	end
	table.sort(pillars, function(a, b)
		return a.Position.Z < b.Position.Z
	end)
	local a, b = pillars[1].Position, pillars[#pillars].Position
	local gx, ground = a.X, a.Y - pillars[1].Size.Y / 2
	-- outside the gate (the stalls run up to it on the inside), by its north pillar, the board
	-- facing the avenue and, through the gate, the street
	local z = a.Z + 5
	local x = gx + 5.5
	local width = math.abs(b.Z - a.Z)
	if width < 16 then
		return
	end
	local m = Instance.new("Model")
	m.Name = "AuctionHouseStand"
	m:SetAttribute("WorldRole", "auction_house")
	local wood = Color3.fromRGB(70, 46, 30)
	for _, dz in { -3.4, 3.4 } do
		piece(m, { Name = "Post", Size = Vector3.new(0.6, 10, 0.6), Position = Vector3.new(x, ground + 5, z + dz), Color = wood, Material = Enum.Material.Wood })
	end
	local board = piece(m, { Name = "Board", Size = Vector3.new(0.5, 4.6, 7.6), Position = Vector3.new(x, ground + 7.4, z), Color = Color3.fromRGB(26, 30, 48), Material = Enum.Material.SmoothPlastic })
	-- (a plain board: the kit's sign frame is wide the other way, and came out as a grey wall 20 studs long)
	sign(board, Enum.NormalId.Left, "AUCTION HOUSE", "EVERY SERVER")
	sign(board, Enum.NormalId.Right, "AUCTION HOUSE", "EVERY SERVER")
	local trim = piece(m, { Name = "Trim", Size = Vector3.new(0.7, 0.4, 8), Position = Vector3.new(x, ground + 9.9, z), Color = Color3.fromRGB(214, 170, 80), Material = Enum.Material.Metal })
	trim.CanCollide = false
	local lectern = piece(m, { Name = "Lectern", Size = Vector3.new(1.6, 3.4, 2.2), Position = Vector3.new(x - 2.5, ground + 1.7, z), Color = wood, Material = Enum.Material.Wood })
	local top = piece(m, { Name = "LecternTop", Size = Vector3.new(2, 0.3, 2.6), Position = Vector3.new(x - 2.5, ground + 3.5, z), Color = Color3.fromRGB(110, 76, 48), Material = Enum.Material.Wood })
	top.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = Color3.fromRGB(150, 190, 255), 1.6, 14
	light.Parent = board
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "AuctionPrompt"
	prompt.ActionText = "Auction House"
	prompt.ObjectText = "Every server"
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.B
	prompt.GamepadKeyCode = Enum.KeyCode.DPadLeft
	prompt.Triggered:Connect(function(player: Player)
		onUse(player)
	end)
	prompt.Parent = lectern
	m.PrimaryPart = board
	m.Parent = street
end

return Stand
