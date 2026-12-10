--[[
	LIGHT GUARD (BitLeveling). Keeps the glow in check, whoever sets it.

	Several parts of the game each bring a BloomEffect of their own (the opening, the skyline
	behind the menus, the 3D windows on the screens, the combat punch). Two or three of them on at
	once add up, and with a low threshold every bright surface blooms: the neon came out far too
	bright and smeared. This watches every BloomEffect in Lighting and holds them together to one
	soft glow that only the brightest neon reaches:

	  - all the blooms that are on share one intensity budget (MAX_INTENSITY between them);
	  - the threshold never drops below MIN_THRESHOLD (only neon cores bloom, not lit walls);
	  - the size stays at or under MAX_SIZE;
	  - Lighting.ExposureCompensation stays at or under MAX_EXPOSURE (lightning flashes included).

	Neon parts are toned down a little as they appear (their colour scaled to NEON_SCALE when it's
	brighter than NEON_CAP), once each. Whatever a module writes is clamped as it's written (the
	property's changed signal), so nothing fights over it frame by frame.

		LightGuard.start()
]]

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local LightGuard = {}

local MAX_INTENSITY = 0.45 -- shared by every bloom that's on
local MIN_THRESHOLD = 1.25
local MAX_SIZE = 24
local MAX_EXPOSURE = 0.35
local NEON_CAP = 0.82 -- a neon colour brighter than this (its largest channel) is scaled down...
local NEON_SCALE = 0.82 -- ...so its largest channel is this

local started = false
local busy = false
local watched: { [Instance]: boolean } = {}

local function blooms(): { BloomEffect }
	local list = {}
	for _, c in Lighting:GetChildren() do
		if c:IsA("BloomEffect") then
			table.insert(list, c)
		end
	end
	return list
end

local function apply()
	if busy then
		return
	end
	busy = true
	pcall(function()
		local list = blooms()
		local on = 0
		for _, b in list do
			if b.Enabled then
				on += 1
			end
		end
		local cap = MAX_INTENSITY / math.max(1, on)
		for _, b in list do
			if b.Intensity > cap then
				b.Intensity = cap
			end
			if b.Threshold < MIN_THRESHOLD then
				b.Threshold = MIN_THRESHOLD
			end
			if b.Size > MAX_SIZE then
				b.Size = MAX_SIZE
			end
		end
		if Lighting.ExposureCompensation > MAX_EXPOSURE then
			Lighting.ExposureCompensation = MAX_EXPOSURE
		end
	end)
	busy = false
end

local function watch(b: Instance)
	if watched[b] or not b:IsA("BloomEffect") then
		return
	end
	watched[b] = true
	for _, prop in { "Intensity", "Threshold", "Size", "Enabled" } do
		b:GetPropertyChangedSignal(prop):Connect(apply)
	end
	b.AncestryChanged:Connect(function()
		if b.Parent ~= Lighting then
			watched[b] = nil
			apply()
		end
	end)
end

local function toneNeon(p: Instance)
	if not p:IsA("BasePart") or p.Material ~= Enum.Material.Neon or p:GetAttribute("NeonToned") then
		return
	end
	local c = p.Color
	local hi = math.max(c.R, c.G, c.B)
	if hi > NEON_CAP then
		local k = NEON_SCALE / hi
		p.Color = Color3.new(c.R * k, c.G * k, c.B * k)
	end
	p:SetAttribute("NeonToned", true)
end

function LightGuard.start()
	if started then
		return
	end
	started = true
	for _, b in blooms() do
		watch(b)
	end
	Lighting.ChildAdded:Connect(function(c)
		if c:IsA("BloomEffect") then
			watch(c)
			apply()
		end
	end)
	Lighting:GetPropertyChangedSignal("ExposureCompensation"):Connect(apply)
	apply()
	-- the neon already there, then each piece as it arrives (the city streams in as you walk)
	task.spawn(function()
		local n = 0
		for _, d in Workspace:GetDescendants() do
			pcall(toneNeon, d)
			n += 1
			if n % 2000 == 0 then
				task.wait()
			end
		end
	end)
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			-- (a builder sets the material and colour just after parenting: look a moment later)
			task.defer(function()
				pcall(toneNeon, d)
			end)
		end
	end)
end

return LightGuard
