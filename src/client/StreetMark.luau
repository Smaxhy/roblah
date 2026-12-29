--[[
	THE "!" OVER SOMEBODY WITH A STORY (BitLeveling, client). Somebody in the walked city has something
	to tell you (server/HunterLive/LifePeople, Games/BitLeveling/StreetTales): a round blue mark floats
	over them, and only the Hunter it's for sees it. It is the same size near and far, shows through a
	wall, and goes when you've walked up to them.

		StreetMark.start()                               everybody with the tag, now and later
		StreetMark.dress(model) -> BillboardGui?         (tests)

	The body carries the tag "StoryMark", and StoryFor: the UserId it's for (nil: it has been told).
]]

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local UI = script.Parent:WaitForChild("UI")
local Theme = require(UI:WaitForChild("Theme")) :: any
local Kit = require(UI:WaitForChild("Kit")) :: any
local Motion = require(UI:WaitForChild("Motion")) :: any

local StreetMark = {}
StreetMark.TAG = "StoryMark"
StreetMark.FAR = 190 -- (studs: from further than this there's nothing to see)
local UP = 7.3 -- over the words over their head

local C, F, new = Theme.colors, Theme.fonts, Kit.new
local up: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- [model] = its mark

local function mine(model: any): boolean
	local me = Players.LocalPlayer
	return me ~= nil and model:GetAttribute("StoryFor") == me.UserId
end

function StreetMark.dress(model: any): any
	if up[model] and up[model].Parent then
		return up[model]
	end
	local head = model:FindFirstChild("Head") or model.PrimaryPart
	if not head or not mine(model) then
		return nil
	end
	local gui: any = new("BillboardGui", {
		Name = "StreetMark",
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = StreetMark.FAR,
		Size = UDim2.fromOffset(56, 62),
		StudsOffset = Vector3.new(0, UP, 0),
		Adornee = head,
	})
	-- a ring that goes out from it, slowly: over here
	local wave = new("Frame", { Name = "Wave", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28, 26), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Parent = gui }, { Kit.round() })
	local edge = Kit.stroke(C.accentHi, 2, 0.35)
	edge.Parent = wave
	-- its foot, pointing at whose it is
	new("Frame", { Name = "Foot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28, 45), Size = UDim2.fromOffset(13, 13), Rotation = 45, BackgroundColor3 = C.accent, BorderSizePixel = 0, ZIndex = 2, Parent = gui })
	local disc = new("Frame", { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28, 26), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = C.accent, BorderSizePixel = 0, ZIndex = 3, Parent = gui }, { Kit.round(), Kit.stroke(Theme.tint.white, 2, 0) })
	new("TextLabel", { Name = "Mark", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "!", FontFace = F.title, TextSize = 28, TextColor3 = Theme.tint.white, ZIndex = 4, Parent = disc })
	gui.Parent = head
	up[model] = gui
	-- (it floats, and the ring goes out; with reduced motion both stand still)
	Motion.loop(gui, 2.2, { StudsOffset = Vector3.new(0, UP + 0.5, 0) }, Enum.EasingStyle.Sine)
	wave.Visible = not Motion.reduced()
	Motion.loop(wave, 1.9, { Size = UDim2.fromOffset(56, 56) }, Enum.EasingStyle.Quad, false)
	Motion.loop(edge, 1.9, { Transparency = 1 }, Enum.EasingStyle.Quad, false)
	return gui
end

local function seen(model: any)
	if not model:IsA("Model") then
		return
	end
	local function look()
		if mine(model) then
			-- (a body can come a moment before its head)
			if model:WaitForChild("Head", 10) and model.Parent then
				StreetMark.dress(model)
			end
		elseif up[model] then
			up[model]:Destroy()
			up[model] = nil
		end
	end
	model:GetAttributeChangedSignal("StoryFor"):Connect(look)
	look()
end

local started = false
function StreetMark.start()
	if started then
		return
	end
	started = true
	CollectionService:GetInstanceAddedSignal(StreetMark.TAG):Connect(function(model)
		task.spawn(seen, model)
	end)
	for _, model in CollectionService:GetTagged(StreetMark.TAG) do
		task.spawn(seen, model)
	end
end

return StreetMark
