--[[
	THE CITY OUTSIDE A HIGH WINDOW (BitLeveling, client). The server leaves a mark in a home, a guild hall or an
	office far above the street (Hunter/HighCity.mark, tag "HighView"); while you stand in there, this builds the
	city round it, as fine as your graphics level, and takes it away when you leave. Nothing in it can be bumped
	into, and nothing is needed for play.

	It follows the game's own clock and weather (ReplicatedStorage.BitLevelingCity), and tells client/WorldLight
	what light a room with such windows has at that hour; the home's lamps burn brighter after dark.

		HighView.start()
		HighView.step(now)       its loop calls it, twenty times a second (tests)
		HighView.city()          what is built now, or nil
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Tags = game:GetService("CollectionService")

local HighView = {}
HighView.EVERY = { low = 1 / 8, medium = 1 / 15, high = 1 / 20 } -- (how often what moves is moved)
HighView.PAINT = 150 -- (how many parts take their new color in one go)
HighView.STEP = 0.05 -- (of an hour: how far the clock goes between two rounds of color)

local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local HighCity: any = require(Hunter:WaitForChild("HighCity"))
local Moods: any = require(Hunter:WaitForChild("WorldMoods"))

local here: any = nil -- { mark, city?, level, next?, clock, weather, lamps }
local movedAt = -1

local function level(): string
	local g = Players.LocalPlayer and Players.LocalPlayer:GetAttribute("Graphics")
	return if g == "low" or g == "high" then g else "medium"
end
local function outside(): (number, string)
	local f = ReplicatedStorage:FindFirstChild("BitLevelingCity")
	return f and tonumber(f:GetAttribute("Clock")) or 16.2, f and tostring(f:GetAttribute("Weather") or "clear") or "clear"
end

-- the mark of the place you stand in
local function markHere(): any
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	for _, p in Tags:GetTagged(HighCity.TAG) do
		if p:IsA("BasePart") and p:IsDescendantOf(Workspace) then
			local at, half = p.CFrame:PointToObjectSpace(root.CFrame.Position), p:GetAttribute("Half")
			if typeof(half) == "Vector3" and math.abs(at.X) < half.X + 12 and math.abs(at.Z) < half.Z + 12 and at.Y > -30 and at.Y < 90 then
				return p
			end
		end
	end
	return nil
end

local function lamps(h: any, times: number)
	for light, base in h.lamps do
		if light.Parent then
			light.Brightness = base * times
		end
	end
end
local function leave()
	local h = here
	here = nil
	if h then
		lamps(h, 1)
		if h.folder then
			h.folder:Destroy()
		end
	end
end
local function enter(mark: any)
	local clock, weather = outside()
	local h: any = { mark = mark, level = level(), clock = clock, weather = weather, lamps = {} }
	here = h
	for _, d in mark.Parent and mark.Parent:GetDescendants() or {} do
		if d:IsA("PointLight") then
			h.lamps[d] = d.Brightness
		end
	end
	h.folder = Instance.new("Folder")
	h.folder.Name = "HighView"
	h.folder.Parent = Workspace
	task.spawn(function()
		local since = os.clock()
		local ok, city = pcall(HighCity.raise, h.folder, HighCity.read(mark), {
			quality = h.level, clock = clock, weather = weather, at = since,
			-- (a few thousandths of a second to a frame: the home itself is just coming in too)
			rest = function()
				if os.clock() - since > 0.005 then
					task.wait()
					since = os.clock()
				end
				if here ~= h then
					error("left", 0)
				end
			end,
		})
		if here ~= h then
			h.folder:Destroy()
		elseif ok then
			h.city = city
			lamps(h, HighCity.lamps(city))
		elseif city ~= "left" then
			warn("[BitLeveling] the city outside the window: " .. tostring(city))
		end
	end)
end

function HighView.city(): any
	return here and here.city
end
-- (client/WorldLight asks: the light in here, or nil for the light every other room has)
function HighView.mood(): any
	return if here then HighCity.mood(Moods, here.clock, here.weather) else nil
end

local function bulk(parts: { any }, frames: { any })
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end
function HighView.step(now: number)
	local mark = markHere()
	if here and (here.mark ~= mark or here.level ~= level()) then
		leave()
	end
	if mark and not here then
		enter(mark)
	end
	local h = here
	local city = h and h.city
	if not city then
		return
	end
	if h.next then
		h.next = HighCity.time(city, h.clock, h.weather, h.next, HighView.PAINT)
	else
		local clock, weather = outside()
		if weather ~= h.weather or math.abs((clock - h.clock + 12) % 24 - 12) >= HighView.STEP then
			h.clock, h.weather = clock, weather
			h.next = HighCity.time(city, clock, weather, 1, HighView.PAINT)
			lamps(h, HighCity.lamps(city))
		end
	end
	if now - movedAt >= HighView.EVERY[h.level] - 0.004 then
		movedAt = now
		HighCity.step(city, now, bulk)
	end
end

local started = false
function HighView.start()
	if started then
		return
	end
	started = true
	pcall(function()
		(require(script.Parent:WaitForChild("WorldLight")) :: any).room = HighView.mood
	end)
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < 0.05 then
			return
		end
		since = 0
		HighView.step(os.clock())
	end)
end

return HighView
