--[[
	THE MOUNTAIN'S BREATH, TOLD (BitLeveling, client): one more line under the event's own at the top right, only on
	Kettlehorn. How long until the lava rises, "get up high" while it draws in, how long it stands; and along the
	line's foot how high the lava is. The clock is the server's own (Games/BitLeveling/LavaRules.breath).
	While the last drummer plays, four dots count his bar instead: he strikes on the fourth (DrumT0, DrumBeat on the
	island). In the crater it is Old Bellows' breath (Breath, BreathT0, BreathFor).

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

-- the same in the crater, where he does the breathing
function Gauge.his(part: string, left: number, fist: boolean?): (string, string, boolean)
	local s = tostring(math.max(1, math.ceil(left))) .. " s"
	if part == "in" then
		return "His ribs are open", s, false
	elseif part == "hold" then
		return "Onto a blue ring", s, true
	elseif part == "out" then
		return if fist then "Hit his fist" else "Stay on the high stones", s, not fist
	end
	return "Lava sinks", s, false
end
-- which beat of his bar it is (0: the rest between two)
function Gauge.beat(since: number, beat: number): number
	local n = math.floor(since / math.max(0.05, beat)) + 1
	return if since < 0 or n > 4 then 0 else n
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
		line.dots = {}
		for i = 1, 4 do
			local dot = Instance.new("Frame")
			dot.Name, dot.BorderSizePixel, dot.AnchorPoint = "Beat" .. i, 0, Vector2.new(0.5, 0.5)
			dot.Size, dot.Position = UDim2.fromOffset(8, 8), UDim2.new(1, -78 + i * 16, 0.5, 0)
			dot.ZIndex, dot.Visible = 7, false
			dot.Parent = line.frame
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(1, 0)
			round.Parent = dot
			line.dots[i] = dot
		end
	end
	line.frame.Visible = true
	local C = Theme.colors
	local phase, _, left = rules.breath(time)
	local pace = tonumber(root:GetAttribute("LavaPace")) or 1
	left /= pace
	local title, value = Gauge.words(phase, left)
	local bad = phase == "in" or phase == "high"
	local s = rules.swell(time)
	local now = time / pace + (tonumber(root:GetAttribute("LavaT0")) or 0)
	local t0, part = tonumber(root:GetAttribute("DrumT0")), root:GetAttribute("Breath")
	-- (his own breath is for who is up there with him: the mountain's goes on for everybody else)
	if part and r and typeof(o) == "Vector3" then
		local K = rules.HALL
		if (r.CFrame.Position.X - o.X - K[1]) ^ 2 + (r.CFrame.Position.Z - o.Z - K[2]) ^ 2 > K[3] ^ 2 or r.CFrame.Position.Y - o.Y < K[4] then
			part = nil
		end
	end
	if t0 then
		title, value, bad = "He strikes on the 4", "", false
	elseif type(part) == "string" then
		local long = tonumber(root:GetAttribute("BreathFor")) or 1
		local gone = now - (tonumber(root:GetAttribute("BreathT0")) or now)
		title, value, bad = Gauge.his(part, long - gone, root:GetAttribute("Fist") ~= nil)
		local k = math.clamp(gone / math.max(0.1, long), 0, 1)
		s = (if part == "in" then 0 elseif part == "hold" then k elseif part == "out" then 1 else 1 - k) * 2 - 1
	end
	local key = title .. value .. (if bad then "!" else "")
	if key ~= line.key then
		line.key = key
		local tone = if bad then C.bad else C.accent
		line.set(title, value, tone)
		line.fill.BackgroundColor3 = tone
	end
	local at = if t0 then Gauge.beat(now - t0, tonumber(root:GetAttribute("DrumBeat")) or 0.78) else 0
	for i, dot in line.dots do
		dot.Visible = t0 ~= nil
		if t0 then
			local on = at == i
			dot.BackgroundColor3 = if on then (if i == 4 then C.bad else C.accent) else C.stroke or C.accent
			dot.BackgroundTransparency = if on then 0 elseif i < at then 0.35 else 0.65
			local size = if on then (if i == 4 then 14 else 11) else 8
			dot.Size = UDim2.fromOffset(size, size)
		end
	end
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
