--[[
	THE MOUNTAIN'S BREATH, TOLD (BitLeveling, client): one more line under the event's own at the top right, only on
	Kettlehorn. How long until the lava rises, "get up high" while it draws in, how long it stands; and along the
	line's foot how high the lava is. The clock is the server's own (Games/BitLeveling/LavaRules.breath).

		Gauge.step(root, rules, time, asleep)      with every frame (client/LavaWorld)
		Gauge.words(phase, left) -> title, value    (pure)
		Gauge.stop()
]]
local Players = game:GetService("Players")

local Gauge = { nextTry = 0 }
local Theme, Kit
local line: any = nil

function Gauge.words(phase: string, left: number): (string, string)
	local s = tostring(math.max(1, math.ceil(left))) .. " s"
	if phase == "in" then
		return "Get up high", s
	elseif phase == "high" then
		return "Lava is high", s
	elseif phase == "out" then
		return "Lava sinks", ""
	end
	return "Lava rises in", s
end

local function panel(): any
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local live = pg and pg:FindFirstChild("LiveEvents")
	return live and live:FindFirstChild("Panel")
end

function Gauge.step(root: any, rules: any, time: number, asleep: boolean)
	local t = os.clock()
	if line and not line.frame.Parent then
		line = nil
	end
	local on = not asleep and root.Parent ~= nil
	-- (not on the boat, and not from the city: only with the island's ground under you)
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	local o = root:GetAttribute("Origin")
	if on and r and typeof(o) == "Vector3" then
		local x, z = r.CFrame.Position.X - o.X, r.CFrame.Position.Z - o.Z
		on = math.abs(x) < 1300 and math.abs(z) < 900
	end
	if not on then
		if line then
			line.frame.Visible = false
		end
		return
	end
	if not line then
		if t < Gauge.nextTry then
			return
		end
		Gauge.nextTry = t + 1
		local at = panel()
		if not at then
			return
		end
		local ui = script.Parent:WaitForChild("UI")
		Theme, Kit = require(ui:WaitForChild("Theme")) :: any, require(ui:WaitForChild("Kit")) :: any
		line = Kit.cityLine({ parent = at, name = "Breath", order = -9 })
		line.frame.Size = UDim2.new(1, 0, 0, Kit.LINE_H)
		line.frame.ClipsDescendants = true
		local fill = Instance.new("Frame")
		fill.Name, fill.BorderSizePixel, fill.AnchorPoint = "Fill", 0, Vector2.new(0, 1)
		fill.Position, fill.Size = UDim2.new(0, 10, 1, -4), UDim2.new(0, 0, 0, 2)
		fill.ZIndex = 7
		fill.Parent = line.frame
		line.fill = fill
	end
	line.frame.Visible = true
	local phase, _, left = rules.breath(time)
	local title, value = Gauge.words(phase, left)
	local C = Theme.colors
	local key = title .. value
	if key ~= line.key then
		line.key = key
		local tone = if phase == "in" or phase == "high" then C.warning or C.accent else C.accent
		line.set(title, value, tone)
		line.fill.BackgroundColor3 = tone
	end
	local s = rules.swell(time)
	line.fill.Size = UDim2.new((s + 1) / 2, -20 * (s + 1) / 2, 0, 2)
end

function Gauge.state(): any -- (tests)
	return line
end
function Gauge.stop()
	if line then
		pcall(function()
			line.frame:Destroy()
		end)
		line = nil
	end
end

return Gauge
