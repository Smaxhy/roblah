--[[
	YOU KEEP COUNT NOW (BitLeveling, client; act 5's ending "sit down in its place": Games/BitLeveling/MeasureEnd). Whoever
	sat down in the chair sees the number over every head in the street, thin and white, as if ruled, and nobody else
	does: it is made on their own screen only, for the nearest few. The server says who (KeepsCount on the player:
	server/HunterLive/Upgrades). It is the same small number as in the first act: the baker is a 9.

		CountSight.start()
		CountSight.of(model) -> number      always the same one for the same person
		CountSight.step(eye)                (start's loop; the checks) five times a second
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme")) :: any

local CountSight = { NEAR = 46, MOST = 12, LOW = 6 }
local NAME = "KeptCount"
local up: { [Model]: BillboardGui } = {}
local started = false
local folder: any = nil
local lookAt = -math.huge

function CountSight.of(model: Model): number
	local rank = tonumber(model:GetAttribute("Rank")) or 0
	local n = 0
	for i = 1, #model.Name do
		n = (n * 31 + string.byte(model.Name, i)) % 9973
	end
	-- (somebody the orb gave a rank has a bigger one)
	return if rank > 0 then rank * 13 + n % 11 else 3 + n % 9
end

local function sign(head: BasePart, n: number): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Name = NAME
	g.Size = UDim2.fromOffset(60, 16)
	g.StudsOffset = Vector3.new(0, 1.9, 0)
	g.SizeOffset = Vector2.new(0, 0.5)
	g.MaxDistance = CountSight.NEAR + 6
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = tostring(n)
	t.FontFace = Theme.fonts.title
	t.TextSize = 14
	t.TextColor3 = Theme.colors.text
	t.TextTransparency = 0.15
	t.TextStrokeTransparency = 0.6
	t.Parent = g
	g.Parent = head
	return g
end

local function clear()
	for model, g in up do
		g:Destroy()
		up[model] = nil
	end
end

function CountSight.step(eye: Vector3?)
	local me = Players.LocalPlayer
	local on = me ~= nil and me:GetAttribute("KeepsCount") == true and eye ~= nil
	if on and not (folder and folder.Parent) then
		-- (the city is big, and may not be there yet: looked for every five seconds, not at every step)
		folder = nil
		if os.clock() >= lookAt then
			lookAt = os.clock() + 5
			folder = Workspace:FindFirstChild("LiveNPCs", true)
		end
	end
	if not (on and folder) then
		if next(up) then
			clear()
		end
		return
	end
	local near = {}
	for _, m in folder:GetChildren() do
		local root = m:IsA("Model") and m:GetAttribute("StreetRig") and m.PrimaryPart
		if root then
			local d = (root.CFrame.Position - eye).Magnitude
			if d < CountSight.NEAR then
				table.insert(near, { m = m, d = d })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	local most = if me:GetAttribute("Graphics") == "low" then CountSight.LOW else CountSight.MOST
	local keep = {}
	for i = 1, math.min(#near, most) do
		local m = near[i].m
		local head = m:FindFirstChild("Head")
		-- (a guild's own people have their name there already: client/GuildTags)
		if head and not head:FindFirstChild("GuildTag") then
			keep[m] = true
			if not up[m] or not up[m].Parent then
				up[m] = sign(head, CountSight.of(m))
			end
		end
	end
	for m, g in up do
		if not keep[m] then
			g:Destroy()
			up[m] = nil
		end
	end
end

function CountSight.start()
	if started then
		return
	end
	started = true
	local nextT = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextT then
			return
		end
		nextT = now + 0.2
		local cam = Workspace.CurrentCamera
		local ok, err = pcall(CountSight.step, cam and cam.CFrame.Position)
		if not ok then
			nextT = math.huge
			warn("[CountSight] " .. tostring(err))
		end
	end)
end
return CountSight
