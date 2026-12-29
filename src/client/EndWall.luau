--[[
	YOUR NAME ON THE PLAZA'S WALL (BitLeveling, client; Games/BitLeveling/MeasureEnd M.wall: which ending, its line and
	whose name). It stands by the fountain for whoever ended the Measure, and for their next life; only that player sees
	it. client/LifeMarks calls it with the spot (server/HunterLive/LifeMarks) and takes it down with the rest.

	A stone between two piers, with a coping on each, and what that ending leaves beside it: a big brass wheel that has
	stopped (broken), a lamp that is always lit (seated), a bell, glass, wheat and shells (opened). Every piece is one of
	the world kit's own meshes, laid by Hunter/WorldKit as everywhere else in the city, and it only goes up once the kit
	is here: nobody sees it as boxes. One light at most, no step, no loop: it costs a phone nothing.

		EndWall.build(folder, cf, { how, text, by })      cf: on the ground, looking the way its front looks
		EndWall.make(folder, cf, m) -> Model              at once, whatever is there to lay
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EndWall = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local STONE, PALE, DARK, BRASS = rgb(206, 200, 188), rgb(226, 220, 206), rgb(58, 56, 62), rgb(206, 164, 84) -- art: a monument's stone, its slate and its brass
local GLASS = rgb(196, 222, 236) -- art: an orb gone dark, in pieces
local INK, NAME = rgb(255, 238, 204), rgb(232, 196, 120) -- art: gold leaf in cut letters

local WorldKit: any = nil
local function kit(): any
	if not WorldKit then
		pcall(function()
			WorldKit = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WorldKit"))
		end)
	end
	return WorldKit
end

-- { name, the kit's role, size, where its foot's middle is, how it is turned, color, material, solid? }
local STANDS = {
	{ "Step", "dais_step", V(14.4, 0.7, 5), V(0, 0, 0.2), nil, STONE, M.Slate, true },
	{ "Stone", "gravestone", V(9, 6.4, 1.1), V(0, 0.7, 0.3), nil, STONE, M.Slate, true },
	{ "PierL", "pier_stone", V(1.7, 5.4, 1.7), V(-5.9, 0.7, 0.3), nil, PALE, M.Slate, true },
	{ "PierR", "pier_stone", V(1.7, 5.4, 1.7), V(5.9, 0.7, 0.3), nil, PALE, M.Slate, true },
}
local LEAVES = {
	-- (stopped for good, leaning where it rolled to, and the glass of an orb)
	te_break = {
		{ "Wheel", "gear", V(0.5, 3.6, 3.6), V(-4.6, 0.6, -1.5), A(0, math.rad(74), 0) * A(0, 0, math.rad(-16)), BRASS, M.Metal },
		{ "Shard", "crystal_shard", V(0.7, 1.1, 0.7), V(-2.5, 0.7, -1.7), A(0, 0.6, math.rad(64)), GLASS, M.Glass },
		{ "Shard", "crystal_shard", V(0.5, 0.8, 0.5), V(-3.1, 0.7, -2.1), A(0.3, 2.1, math.rad(-70)), GLASS, M.Glass },
	},
	-- (somebody is up, and keeps count)
	te_sit = {
		{ "Lamp", "stone_lantern", V(1.1, 1.8, 1.1), V(4.0, 0.7, -1.4), nil, PALE, M.Slate, light = true },
	},
	-- (one from each of the four worlds)
	te_free = {
		{ "Bell", "bell_great", V(1.7, 1.6, 1.6), V(-5.9, 6.1, 0.3), A(0, 0, math.rad(90)), BRASS, M.Metal },
		{ "Glass", "crystal_shard", V(0.8, 2.2, 0.8), V(-4.4, 0.7, -1.6), A(0, 0.4, 0.12), rgb(168, 220, 246), M.Glass }, -- art: Isaura's glass
		{ "Wheat", "grass_tuft", V(1.9, 2.7, 1.9), V(4.3, 0.7, -1.3), A(0, 0.5, 0), rgb(236, 192, 92), M.Fabric }, -- art: Marrowen's wheat
		{ "Shells", "shells", V(2.6, 1.3, 2.6), V(1.6, 0.7, -1.7), A(0, 0.9, 0), rgb(240, 198, 178), M.SmoothPlastic }, -- art: Saverne's sea
	},
}
EndWall.LEAVES = LEAVES

local function piece(f: Instance, cf: CFrame, r: any): BasePart
	local p = Instance.new("Part") :: any
	p.Name, p.Size, p.Color, p.Material = r[1], r[3], r[6], r[7]
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, r[8] == true, false, false, true
	p.CFrame = cf * F(r[4] + V(0, r[3].Y / 2, 0)) * (r[5] or F())
	p:SetAttribute("WorldRole", r[2])
	p.Parent = f
	return p
end

local function words(f: Instance, cf: CFrame, m: any)
	local on = Instance.new("Part")
	on.Name, on.Size, on.Transparency = "Words", V(5.3, 3.5, 0.05), 1
	on.Anchored, on.CanCollide, on.CanTouch, on.CanQuery, on.CastShadow = true, false, false, false, false
	on.CFrame = cf * F(0, 4.2, -0.72)
	on.Parent = f
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.SizingMode, g.PixelsPerStud = "Cut", Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60
	g.LightInfluence, g.MaxDistance = 0.35, 110
	g.Parent = on
	for _, row in { { "Line", m.text, 0.03, 0.66, INK, 54 }, { "Name", m.by, 0.74, 0.2, NAME, 34 } } do
		local l = Instance.new("TextLabel")
		l.Name, l.BackgroundTransparency, l.TextWrapped, l.TextScaled = row[1], 1, true, true
		l.Position, l.Size = UDim2.fromScale(0.03, row[3]), UDim2.fromScale(0.94, row[4])
		l.Font, l.TextColor3, l.Text = Enum.Font.Garamond, row[5], tostring(row[2] or "")
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = row[6] -- art: letters cut in a stone
		cap.Parent = l
		l.Parent = g
	end
end

function EndWall.make(f: Instance, cf: CFrame, m: any): Instance
	local home = Instance.new("Model")
	home.Name = "EndWall"
	for _, r in STANDS do
		piece(home, cf, r)
	end
	for _, r in LEAVES[m.how] or {} do
		local p = piece(home, cf, r)
		if r.light then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = rgb(255, 214, 150), 13, 0.9, false -- art: the lamp of whoever keeps count
			l.Parent = p
		end
	end
	words(home, cf, m)
	home.Parent = f
	local K = kit()
	if K then
		pcall(K.watch, home) -- (and again when more of the kit arrives)
	end
	return home
end
function EndWall.build(f: Instance, cf: CFrame, m: any)
	local K = kit()
	if not K then
		return
	elseif K.ready() then
		EndWall.make(f, cf, m)
		return
	end
	task.spawn(function()
		repeat
			task.wait(1)
		until K.ready() or not f.Parent
		if f.Parent then
			EndWall.make(f, cf, m)
		end
	end)
end

return EndWall
