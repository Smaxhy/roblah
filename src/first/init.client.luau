--[[
	THE FIRST SCREEN (ReplicatedFirst: it arrives before anything else in the game).

	The game is about 50 MB of code and models, and its own loading screen (client/UI/LoadingScreen)
	comes with it. Until it's here a player would look at an empty world. So this small screen is up from
	the first moment: the same dark, the logo and the bar in the same place, how much has arrived.
	The loading screen opens underneath, and this one fades off it.

	It knows how much there is to come from the installer (Install.server: the "Pieces" attribute on
	the shared code and on the client). It never holds the game: whatever screen of the game is
	up, this one goes.

	Its two children are the game's own Theme and Logo (the project file puts them here).
]]
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NEXT = { "BitLevelingLoading", "BitLevelingTitle", "OpeningCutsceneGui", "BitLevelingRescue" }
local SLOW, STUCK = 25, 75 -- seconds until it says so

local me = Players.LocalPlayer
local pg = me:WaitForChild("PlayerGui")

local function isUp(): boolean
	for _, name in NEXT do
		if pg:FindFirstChild(name) then
			return true
		end
	end
	return false
end
if isUp() then
	return
end

local Theme: any = require(script:WaitForChild("Theme"))
pcall(Theme.apply, { style = "hunter" })
local T, F = Theme.colors, Theme.fonts

local function make(className: string, props: any, parent: Instance?): any
	local i = Instance.new(className)
	for k, v in props do
		(i :: any)[k] = v
	end
	if parent then
		i.Parent = parent
	end
	return i
end

local w = 1280
pcall(function()
	local x = workspace.CurrentCamera.ViewportSize.X
	w = if x > 1 then x else w
end)
local narrow = w < 700
local below = if narrow then 0.5 else 0.6 -- (LoadingScreen's own measures: nothing jumps when it opens)

local gui = make("ScreenGui", { Name = "BitLevelingFirst", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 250, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local root = make("CanvasGroup", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.shade, BorderSizePixel = 0, Active = true }, gui)
local backing = make("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, root)
make("UIGradient", { Color = ColorSequence.new(T.panel, T.shade), Rotation = 90 }, backing)
pcall(function()
	local Logo: any = require(script:WaitForChild("Logo", 5) :: any)
	local logo = Logo.build(root, { size = if narrow then 46 else 64, line = false, z = 10 })
	logo.frame.AnchorPoint = Vector2.new(0.5, 0)
	logo.frame.Position = UDim2.fromScale(0.5, below + (if narrow then 0.1 else 0.075))
end)
local bar = make("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, below + (if narrow then 0.2 else 0.19)), Size = if narrow then UDim2.new(1, -64, 0, 6) else UDim2.new(0, 460, 0, 6), BackgroundColor3 = T.panelHi, BorderSizePixel = 0, ZIndex = 10 }, root)
make("UICorner", { CornerRadius = UDim.new(0, 3) }, bar)
local fill = make("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.accent, BorderSizePixel = 0, ZIndex = 11 }, bar)
make("UICorner", { CornerRadius = UDim.new(0, 3) }, fill)
local step = make("TextLabel", { Name = "Step", Position = UDim2.new(0, 0, 1, 10), Size = UDim2.new(1, -60, 0, 18), BackgroundTransparency = 1, Text = "Downloading the game", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.sub, FontFace = F.uiMedium, TextSize = 14, ZIndex = 10 }, bar)
local pct = make("TextLabel", { Name = "Percent", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 1, 10), Size = UDim2.new(0, 56, 0, 18), BackgroundTransparency = 1, Text = "0%", TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.text, FontFace = F.uiMedium, TextSize = 14, ZIndex = 10 }, bar)
gui.Parent = pg
pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

-- how much of what's coming is here: 0 to 1, or nil while nobody has said how much it is
local function here(): number?
	local got, want = 0, 0
	local shared = ReplicatedStorage:FindFirstChild("LifeSim")
	local runtime = pg:FindFirstChild("LifeSimRuntime")
	for _, r: any in { shared or false, (runtime and runtime:FindFirstChild("LifeSimClient")) or false } do
		local n = r and r:GetAttribute("Pieces")
		if type(n) == "number" and n > 0 then
			want += n
			got += math.min(n, #r:GetDescendants())
		end
	end
	return if want > 0 then got / want else nil
end

local began, shown = os.clock(), 0
while not isUp() do
	local ok, share = pcall(here)
	if ok and share then
		shown = math.max(shown, math.floor(share * 100 + 0.5))
	end
	fill.Size = UDim2.fromScale(shown / 100, 1)
	pct.Text = shown .. "%"
	local t = os.clock() - began
	step.Text = if t > STUCK then "Still nothing? Leave and join again." elseif t > SLOW then "Still downloading. Hold on" else "Downloading the game"
	task.wait(0.1)
end

-- (the game's own screen is up under this one)
fill.Size, pct.Text = UDim2.fromScale(1, 1), "100%"
root.Active = false
task.wait(0.55) -- (its own black has lifted by now)
pcall(function()
	TweenService:Create(root, TweenInfo.new(0.35), { GroupTransparency = 1 }):Play()
end)
task.wait(0.4)
gui:Destroy()
