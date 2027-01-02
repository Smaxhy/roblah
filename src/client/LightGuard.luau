--[[
	LIGHT GUARD (BitLeveling). Keeps the glow in check, whoever sets it.

	Several parts of the game each bring a BloomEffect of their own (the opening, the skyline
	behind the menus, the 3D windows on the screens, the combat punch), and sun rays (the skyline's,
	the fight's). Two or three of them on at once add up, and with a low threshold every bright
	surface blooms: the neon came out far too bright and smeared. This holds them together:

	  - all the blooms that are on share one intensity budget (MAX_INTENSITY between them), and
	    that budget shrinks when a lot of Neon is about (the GLOW_BUDGET below);
	  - the threshold never drops below MIN_THRESHOLD (only neon cores bloom, not lit walls);
	  - the size stays at or under MAX_SIZE;
	  - all the sun rays that are on share MAX_RAYS;
	  - Lighting.ExposureCompensation stays at or under MAX_EXPOSURE (lightning flashes included).
	The limits are written on Lighting as attributes (GuardBloomMax, GuardBloomThreshold,
	GuardBloomSize, GuardRaysMax, GuardExposureMax) so a module that animates them (client/PostFx)
	aims inside them instead of being clamped back every frame.

	Neon, as it appears in the Workspace (queued, a few hundred a frame):
	  - a big Neon surface (Hunter/NeonRule: bigger than a lamp, not a trim, not dark, not faint)
	    is made plain: SmoothPlastic, or Glass when see-through, a shade dimmer; a sky is dimmed;
	  - what's left is toned (its colour scaled to NEON_SCALE when it's brighter than NEON_CAP);
	  - every two seconds the Neon still about is added up (face x opacity x brightness): over
	    GLOW_BUDGET, the bloom budget is cut in proportion (down to GLOW_FLOOR of it).
	Whatever a module writes is clamped as it's written (the property's changed signal), so
	nothing fights over it frame by frame.

		LightGuard.start()
		LightGuard.state() -> { glow, neon, plain, toned, bloomMax, queued }
]]

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LightGuard = {}

-- (a property is stored less exactly than it is written: without this much room a value just put right still counts as too high)
local NEAR = 1e-4
local MAX_INTENSITY = 0.13 -- shared by every bloom that's on
local MIN_THRESHOLD = 1.7
local MAX_SIZE = 22
local MAX_RAYS = 0.12 -- shared by every SunRaysEffect that's on
local MAX_EXPOSURE = 0.5 -- (a dungeon's own is 0.26: Hunter/WorldMoods)
local NEON_CAP = 0.61 -- a neon colour brighter than this (its largest channel) is scaled down...
local NEON_SCALE = 0.61 -- ...so its largest channel is this
local GLOW_BUDGET = 6000 -- square studs of full-bright Neon about before the bloom is cut
local GLOW_FLOOR = 0.35 -- the bloom budget never drops below this share of MAX_INTENSITY
local PER_FRAME = 300 -- parts looked at a frame

LightGuard.MAX_INTENSITY = MAX_INTENSITY
LightGuard.MIN_THRESHOLD = MIN_THRESHOLD
LightGuard.MAX_SIZE = MAX_SIZE
LightGuard.MAX_RAYS = MAX_RAYS
LightGuard.MAX_EXPOSURE = MAX_EXPOSURE
LightGuard.GLOW_BUDGET = GLOW_BUDGET

local NeonRule: any = nil
pcall(function()
	NeonRule = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("NeonRule"))
end)

local started = false
local busy = false
local watched: { [Instance]: boolean } = {}
local glowScale = 1
local neonParts: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local queue: { [number]: Instance } = {}
local head, tail = 1, 0 -- (the next to look at, the last queued)
local function push(d: Instance)
	tail += 1
	queue[tail] = d
end
local counts = { plain = 0, toned = 0, glow = 0, neon = 0 }
local cutLogged = false

local function effects(class: string): { Instance }
	local list = {}
	for _, c in Lighting:GetChildren() do
		if c:IsA(class) then
			table.insert(list, c)
		end
	end
	return list
end

local function bloomCap(on: number): number
	return MAX_INTENSITY * glowScale / math.max(1, on)
end

local function apply()
	if busy then
		return
	end
	busy = true
	pcall(function()
		local list = effects("BloomEffect")
		local on = 0
		for _, b in list do
			if b.Enabled then
				on += 1
			end
		end
		local cap = bloomCap(on)
		for _, b in list do
			if b.Intensity > cap + NEAR then
				b.Intensity = cap
			end
			if b.Threshold < MIN_THRESHOLD - NEAR then
				b.Threshold = MIN_THRESHOLD
			end
			if b.Size > MAX_SIZE + NEAR then
				b.Size = MAX_SIZE
			end
		end
		local rays = effects("SunRaysEffect")
		local raysOn = 0
		for _, r in rays do
			if r.Enabled then
				raysOn += 1
			end
		end
		local rcap = MAX_RAYS / math.max(1, raysOn)
		for _, r in rays do
			if r.Intensity > rcap + NEAR then
				r.Intensity = rcap
			end
		end
		if Lighting.ExposureCompensation > MAX_EXPOSURE + NEAR then
			Lighting.ExposureCompensation = MAX_EXPOSURE
		end
		-- (for whoever animates them: aim inside these)
		Lighting:SetAttribute("GuardBloomMax", math.floor(bloomCap(math.max(1, on)) * 1000) / 1000)
		Lighting:SetAttribute("GuardBloomThreshold", MIN_THRESHOLD)
		Lighting:SetAttribute("GuardBloomSize", MAX_SIZE)
		Lighting:SetAttribute("GuardRaysMax", math.floor(rcap * 1000) / 1000)
		Lighting:SetAttribute("GuardExposureMax", MAX_EXPOSURE)
	end)
	busy = false
end

local function watch(e: Instance)
	if watched[e] then
		return
	end
	local props = if e:IsA("BloomEffect") then { "Intensity", "Threshold", "Size", "Enabled" } elseif e:IsA("SunRaysEffect") then { "Intensity", "Enabled" } else nil
	if not props then
		return
	end
	watched[e] = true
	for _, prop in props do
		e:GetPropertyChangedSignal(prop):Connect(apply)
	end
	e.AncestryChanged:Connect(function()
		if e.Parent ~= Lighting then
			watched[e] = nil
			apply()
		end
	end)
end

local function look(p: Instance)
	if not p:IsA("BasePart") or p.Material ~= Enum.Material.Neon or p:GetAttribute("NeonToned") then
		return
	end
	p:SetAttribute("NeonToned", true)
	if NeonRule and NeonRule.fit(p) and p.Material ~= Enum.Material.Neon then
		counts.plain += 1
		return
	end
	local c = p.Color
	local hi = math.max(c.R, c.G, c.B)
	if hi > NEON_CAP then
		local k = NEON_SCALE / hi
		p.Color = Color3.new(c.R * k, c.G * k, c.B * k)
	end
	counts.toned += 1
	neonParts[p :: BasePart] = true
end

-- the Neon about, added up; over the budget, the bloom budget is cut in proportion
-- (some WEIGH_FRAME of them a frame: a city has thousands, and all at once was a hitch every two seconds)
local WEIGH_FRAME = 120
local pass: { BasePart }? = nil
local passAt, glow, n = 0, 0, 0
local function weigh(): boolean
	if not pass then
		local all = {}
		for p in neonParts do
			table.insert(all, p)
		end
		pass, passAt, glow, n = all, 0, 0, 0
	end
	local list = pass :: { BasePart }
	for i = passAt + 1, math.min(#list, passAt + WEIGH_FRAME) do
		local p = list[i]
		if p.Parent == nil or p.Material ~= Enum.Material.Neon then
			neonParts[p] = nil
		elseif NeonRule then
			glow += NeonRule.area(p)
			n += 1
		end
	end
	passAt += WEIGH_FRAME
	if passAt < #list then
		return false
	end
	pass = nil
	counts.glow, counts.neon = glow, n
	local scale = if glow > GLOW_BUDGET then math.max(GLOW_FLOOR, GLOW_BUDGET / glow) else 1
	if math.abs(scale - glowScale) > 0.02 then
		glowScale = scale
		apply()
		if scale < 1 and not cutLogged then
			cutLogged = true
			print(string.format("[BitLeveling] light: %d Neon parts glowing (%.0f sq studs): the bloom is held to %d%%", n, glow, math.floor(scale * 100)))
		end
	end
	return true
end

function LightGuard.state(): any
	return {
		glow = counts.glow, neon = counts.neon, plain = counts.plain, toned = counts.toned,
		bloomMax = MAX_INTENSITY * glowScale, queued = tail - head + 1,
	}
end

function LightGuard.start()
	if started then
		return
	end
	started = true
	-- (and no body drowns in the light of what is done to it: client/BodyLight)
	local okB, whyB = pcall(function()
		(require(script.Parent:WaitForChild("BodyLight")) :: any).start()
	end)
	if not okB then
		warn("[BitLeveling] light: client/BodyLight didn't start: " .. tostring(whyB))
	end
	-- (sun shadows: a place made with them off looks flat; the place file turns them on, this
	-- covers one that doesn't)
	pcall(function()
		-- (not when the player's graphics level has them off: this turned them on again behind Low's back)
		local G = require(script.Parent:WaitForChild("Graphics")) :: any
		local P = G.PROFILE[G.applied]
		if not Lighting.GlobalShadows and not (G.shadowsBase ~= nil and P and P.shadows == "none") then
			Lighting.GlobalShadows = true
		end
	end)
	for _, e in Lighting:GetChildren() do
		watch(e)
	end
	Lighting.ChildAdded:Connect(function(c)
		watch(c)
		apply()
	end)
	Lighting:GetPropertyChangedSignal("ExposureCompensation"):Connect(apply)
	apply()
	-- the neon already there, then each piece as it arrives (the city streams in as you walk):
	-- queued, and looked at a few hundred a frame (a builder sets the material and colour just
	-- after parenting: by the next frame it's set)
	for _, d in Workspace:GetDescendants() do
		if d:IsA("BasePart") then
			push(d)
		end
	end
	;(require(script.Parent:WaitForChild("Arrivals")) :: any).on({ "BasePart" }, push)
	local lastWeigh = 0
	RunService.Heartbeat:Connect(function()
		local n = 0
		while head <= tail and n < PER_FRAME do
			local p = queue[head]
			queue[head] = nil
			head += 1
			n += 1
			if p and p.Parent then
				pcall(look, p)
			end
		end
		if head > tail then
			head, tail = 1, 0
		end
		local now = os.clock()
		if now - lastWeigh > 2 then
			local ok, done = pcall(weigh)
			if not ok or done then
				pass = nil
				lastWeigh = now
			end
		end
	end)
end

return LightGuard
