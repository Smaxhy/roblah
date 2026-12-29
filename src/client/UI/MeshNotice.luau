--!strict
--[[
	WHEN ROBLOX ISN'T LETTING THE GAME BUILD ITS MODELS. Every weapon, outfit, monster and most effects
	are built on the player's own device, and a game only may do that with one switch on: Game Settings >
	Security > Allow Mesh / Image APIs. With it off nothing breaks and nothing says so: everything is
	plain shapes. So whoever can change it (an admin, or anybody in Studio) is told, once a visit, with
	where the switch is, and what to do without it: the plugin's one button puts the models in the place
	itself (Roblox gives the switch to accounts of 13 and over with their ID checked). Players never see it.
		MeshNotice.start(parent)      looks for the answer for the first minute, then stops
]]
local MeshNotice = {}

local TITLE = "MODELS AND EFFECTS ARE OFF"
local LINE = "Roblox is blocking them, so you see plain shapes. Turn it on, then start the game again:"
local STEPS = { "Studio, HOME tab: Game Settings", "Security", "Allow Mesh / Image APIs: ON", "Save, then publish" }
local OTHER = "Can't turn it on? (Roblox wants an ID-checked account, 13 or older.) Use the BitLeveling plugin: PUT THE 3D MODELS IN. Then save and publish."

local shown = false
local function off(): boolean
	local ok, yes = pcall(function()
		local Kfd = require(game:GetService("ReplicatedStorage"):FindFirstChild("KitFromData", true) :: any) :: any
		return Kfd.notAllowed == true
	end)
	return ok and yes == true
end
MeshNotice._off = off -- (tests swap it)

function MeshNotice.show(parent: Instance): any
	if shown then
		return nil
	end
	shown = true
	local Kit = require(script.Parent:WaitForChild("Kit")) :: any
	local Theme = require(script.Parent:WaitForChild("Theme")) :: any
	local C, F = Theme.colors, Theme.fonts
	local gui = Kit.new("ScreenGui", { Name = "MeshNotice", ResetOnSpawn = false, DisplayOrder = 120, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parent })
	local width = math.min(440, Kit.sizeOf(gui).X - 24)
	local card = Kit.new("Frame", {
		Name = "Card", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.panel, BorderSizePixel = 0, Parent = gui,
	}, { Kit.corner(10), Kit.stroke(C.bad, 1.4, 0.2), Kit.padding(14, 16, 14, 16), Kit.list(8) })
	local function line(name: string, text: string, face: any, size: number, color: Color3, order: number)
		Kit.new("TextLabel", {
			Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = text, FontFace = face, TextSize = size,
			TextColor3 = color, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, Parent = card,
		})
	end
	line("Title", TITLE, F.title, 18, C.text, 1)
	line("Line", LINE, F.ui, 14, C.sub, 2)
	for i, step in STEPS do
		line("Step_" .. i, i .. ".  " .. step, F.uiBold, 14, C.text, 2 + i)
	end
	line("Other", OTHER, F.ui, 14, C.sub, 8)
	Kit.button({ name = "Got", text = "GOT IT", plain = true, style = "primary", textSize = 14, size = UDim2.new(1, 0, 0, 42), order = 9, parent = card, onClick = function()
		gui:Destroy()
	end })
	return gui
end

function MeshNotice.start(parent: Instance)
	task.spawn(function()
		for _ = 1, 30 do
			if MeshNotice._off() then
				local ok, err = pcall(MeshNotice.show, parent)
				if not ok then
					warn("[BitLeveling] mesh notice: " .. tostring(err))
				end
				return
			end
			task.wait(2)
		end
	end)
end

return MeshNotice
