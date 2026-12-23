--[[
	GRAPHICS (BitLeveling, client): one setting that really cuts cost, for laptops and phones.
	The owner: "make the game easier to handle for laptops too and just overall".

	Settings > Display > Graphics: Auto, Low, Medium, High. This module owns no look of its own:
	it turns the simple knobs the other modules already have, and thins what the client draws.

	  what             High     Medium   Low
	  effects          full     0.7      0.45, no flashing lights   (UI/Fx3D.scale, .lights)
	  moves and beams  2        1        0                          (SkillFx.QUALITY: pieces a move, beam layers)
	  cloth            8 + 8    4 + 4    0 + 2                      (ClothPhysics.MAX_RIGID, MAX_CHAINS)
	  camera shake     as set   as set   off                        (Kit.gfxShake x the player's own choice)
	  sprint zoom      7        7        0                          (PlayerCamera.SPRINT_FOV)
	  kit meshes       as built 0.6      0.3                        (KitDresser.CAP, UNITS, RADIUS)
	  people in full   60       40       22 studs, 9 / 6 / 3 at most (Hunter/GarbClient: then simpler shapes)
	  shadows          all      big      none                       (Lighting.GlobalShadows; small parts' CastShadow)
	  particles        all      0.7      0.4 of each emitter's Rate (the world's, as it streams in)
	  lights           all      all      no shadows, 0.7 range; small ones off
	  crowd and cars   all      3 in 4   1 in 2, past 80 studs      (hidden for this client only)

	Streaming radius is the place's own (Workspace.StreamingTargetRadius can't be set by a client);
	what Low does instead is draw less of what has streamed in.

	AUTO measures the frame time for a few seconds once the city is up and picks a level (under
	about 30 frames a second: Low; under about 48: Medium; else High). If the frame rate stays
	poor for a long while afterwards it steps down once more; it never steps up by itself.

		Graphics.LEVELS, Graphics.PROFILE
		Graphics.pick(avgDt) -> "low" | "medium" | "high"        (pure: Auto's choice)
		Graphics.set(level)        "auto" | "low" | "medium" | "high"
		Graphics.level, Graphics.applied   the setting, and the level in force
		Graphics.start()           begins Auto's measuring and the world passes (once)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Graphics = {}

Graphics.LEVELS = { "auto", "low", "medium", "high" }
Graphics.NAMES = { auto = "Auto", low = "Low", medium = "Medium", high = "High" }
Graphics.PROFILE = {
	high = { moves = 2, fx = 1, fxLights = true, rigid = 8, chains = 8, shake = 1, fov = 7, kit = 1, figures = 60, shadows = "all", particles = 1, lightRange = 1, lightShadows = true, crowd = 1 },
	medium = { moves = 1, fx = 0.7, fxLights = true, rigid = 4, chains = 4, shake = 1, fov = 7, kit = 0.6, figures = 40, shadows = "big", particles = 0.7, lightRange = 1, lightShadows = true, crowd = 0.75 },
	low = { moves = 0, fx = 0.45, fxLights = false, rigid = 0, chains = 2, shake = 0, fov = 0, kit = 0.3, figures = 22, shadows = "none", particles = 0.4, lightRange = 0.7, lightShadows = false, crowd = 0.5 },
}
-- a part with no side longer than this casts no shadow on Medium
Graphics.SMALL = 3
-- the crowd and the cars are only thinned past this many studs from the camera
Graphics.CROWD_NEAR = 80
-- Auto: seconds measured, and the frame times (seconds) that pick Low and Medium
Graphics.MEASURE = 5
Graphics.LOW_DT = 1 / 30
Graphics.MEDIUM_DT = 1 / 48

Graphics.level = "auto"
Graphics.applied = "high"

-- Auto's choice from an average frame time
function Graphics.pick(avgDt: number): string
	if avgDt >= Graphics.LOW_DT then
		return "low"
	elseif avgDt >= Graphics.MEDIUM_DT then
		return "medium"
	end
	return "high"
end

local function sibling(name: string): any
	local m = script.Parent:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok then mod else nil
end
local function ui(name: string): any
	local folder = script.Parent:FindFirstChild("UI")
	local m = folder and folder:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok then mod else nil
end

-- ── the world passes (what streams in is fitted as it arrives, a few hundred a frame) ──
local base: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any
local queue: { Instance } = {}
local started = false

local function fit(d: Instance, P: any)
	if d:IsA("ParticleEmitter") then
		local b = base[d]
		if b == nil then
			b = d.Rate
			base[d] = b
		end
		d.Rate = b * P.particles
	elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
		local b = base[d]
		if b == nil then
			b = { range = d.Range, shadows = d.Shadows, on = d.Enabled }
			base[d] = b
		end
		d.Range = b.range * P.lightRange
		d.Shadows = b.shadows and P.lightShadows
		-- (Low: the small lamps go out; a light that was already off stays off)
		if P.lightRange < 1 and b.range <= 10 then
			d.Enabled = false
		else
			d.Enabled = b.on
		end
	elseif d:IsA("BasePart") then
		local b = base[d]
		if b == nil then
			b = d.CastShadow
			base[d] = b
		end
		if P.shadows == "all" or not b then
			d.CastShadow = b
		elseif P.shadows == "none" then
			d.CastShadow = false
		else
			local s = d.Size
			d.CastShadow = math.max(s.X, s.Y, s.Z) > Graphics.SMALL
		end
	end
end
Graphics.fit = fit

local function wanted(d: Instance): boolean
	return d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") or d:IsA("BasePart")
end

local function requeue()
	queue = {}
	for _, d in Workspace:GetDescendants() do
		if wanted(d) then
			table.insert(queue, d)
		end
	end
end

-- ── the crowd and the cars: some of the far ones aren't drawn for this client ──
local hidden: { [Instance]: Instance } = {} -- [model] = the folder it came from
local roll: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local holder: Folder? = nil

local function isCrowd(m: Instance): boolean
	if not m:IsA("Model") then
		return false
	end
	if m.Name == "TrafficCar" then
		return true
	end
	-- (a citizen: never a monster, a Hunter with a part to play, a boss or a player)
	return m:FindFirstChildOfClass("Humanoid") ~= nil and m:GetAttribute("Kind") == nil and m:GetAttribute("Incident") == nil
		and m:GetAttribute("NpcHunter") == nil and m:GetAttribute("Boss") == nil and m:GetAttribute("Ally") == nil
		and m:GetAttribute("Rank") == nil and m:GetAttribute("NeedsEscort") == nil and Players:GetPlayerFromCharacter(m) == nil
		and m:FindFirstChildWhichIsA("ProximityPrompt", true) == nil
end
Graphics.isCrowd = isCrowd

local function showAll()
	for m, from in hidden do
		if m.Parent == holder and from.Parent ~= nil then
			m.Parent = from
		end
	end
	hidden = {}
end

local function thin(share: number)
	if share >= 1 then
		showAll()
		return
	end
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local at = cam.CFrame.Position
	if not holder then
		holder = Instance.new("Folder")
		holder.Name = "GraphicsHidden"
		holder.Parent = ReplicatedStorage
	end
	-- (back when the camera comes near, or the share went up)
	for m, from in hidden do
		local ok, pos = pcall(function()
			return (m :: Model):GetPivot().Position
		end)
		if m.Parent ~= holder then
			hidden[m] = nil
		elseif from.Parent == nil then
			hidden[m] = nil
		elseif not ok or (pos - at).Magnitude < Graphics.CROWD_NEAR or (roll[m] or 0) <= share then
			m.Parent = from
			hidden[m] = nil
		end
	end
	for _, name in { "Traffic", "LiveNPCs" } do
		local folder = Workspace:FindFirstChild(name, true)
		if folder then
			for _, m in folder:GetChildren() do
				if isCrowd(m) then
					local r = roll[m]
					if r == nil then
						r = math.random()
						roll[m] = r
					end
					if r > share and ((m :: Model):GetPivot().Position - at).Magnitude > Graphics.CROWD_NEAR then
						hidden[m] = folder
						m.Parent = holder
					end
				end
			end
		end
	end
end

-- ── the knobs ──
local kitBase: any = nil
local function apply(level: string)
	local P = Graphics.PROFILE[level] or Graphics.PROFILE.high
	Graphics.applied = level
	-- effects (the "3D fight effects" choice still wins when it asks for less)
	local Fx3D = ui("Fx3D")
	if Fx3D then
		local own = if Fx3D.quality == "lite" or Fx3D.quality == "flat" then 0.45 else 1
		Fx3D.scale = math.min(own, P.fx)
		Fx3D.lights = P.fxLights and own >= 1
	end
	-- (moves) how many pieces every move's body is built from, and a mage beam's layers
	-- (client/SkillFx.QUALITY: client/MoveForms and client/MageBeamFx read it)
	local SkillFx = sibling("SkillFx")
	if SkillFx then
		SkillFx.QUALITY = P.moves
	end
	local Cloth = sibling("ClothPhysics")
	if Cloth then
		Cloth.MAX_RIGID, Cloth.MAX_CHAINS = P.rigid, P.chains
	end
	local Kit = ui("Kit")
	if Kit then
		Kit.gfxShake = P.shake -- (client/CombatFx.shakeScale multiplies by it)
	end
	local Cam = sibling("PlayerCamera")
	if Cam then
		Graphics.fovBase = Graphics.fovBase or Cam.SPRINT_FOV
		Cam.SPRINT_FOV = math.min(Graphics.fovBase, P.fov)
	end
	local Dresser = sibling("KitDresser")
	if Dresser then
		kitBase = kitBase or { cap = Dresser.CAP, units = Dresser.UNITS, radius = Dresser.RADIUS, unitRadius = Dresser.UNIT_RADIUS }
		Dresser.CAP = math.floor(kitBase.cap * P.kit)
		Dresser.UNITS = math.max(12, math.floor(kitBase.units * P.kit))
		Dresser.RADIUS = kitBase.radius * (0.5 + 0.5 * P.kit)
		Dresser.UNIT_RADIUS = kitBase.unitRadius * (0.5 + 0.5 * P.kit)
	end
	pcall(function()
		-- (how far off a figure still wears every piece, and how many do: Hunter/GarbClient)
		(require(ReplicatedStorage:WaitForChild("LifeSim").Hunter.Garb) :: any).near = P.figures
	end)
	pcall(function()
		Graphics.shadowsBase = if Graphics.shadowsBase == nil then Lighting.GlobalShadows else Graphics.shadowsBase
		Lighting.GlobalShadows = Graphics.shadowsBase and P.shadows ~= "none"
	end)
	local me = Players.LocalPlayer
	if me then
		pcall(function()
			me:SetAttribute("Graphics", level)
		end)
	end
	if started then
		requeue()
		pcall(thin, P.crowd)
	end
end

local measuring: any = nil
local function measure()
	measuring = { t = 0, n = 0, wait = 3 }
end

function Graphics.set(level: string?)
	local l = if level == "low" or level == "medium" or level == "high" then level else "auto"
	Graphics.level = l
	if l == "auto" then
		-- (what Auto last chose stays in force while it measures again)
		apply(Graphics.autoPick or Graphics.applied or "high")
		if started then
			measure()
		end
	else
		measuring = nil
		apply(l)
	end
end

function Graphics.start()
	if started then
		return
	end
	started = true
	requeue()
	Workspace.DescendantAdded:Connect(function(d)
		if wanted(d) and Graphics.applied ~= "high" then
			table.insert(queue, d)
		end
	end)
	if Graphics.level == "auto" then
		measure()
	end
	local slow, crowdAt = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		-- the world, a few hundred pieces a frame
		local P = Graphics.PROFILE[Graphics.applied] or Graphics.PROFILE.high
		local n = math.min(#queue, 300)
		for _ = 1, n do
			local d = table.remove(queue)
			if d and d.Parent ~= nil then
				pcall(fit, d, P)
			end
		end
		-- the crowd, once a second
		crowdAt += dt
		if crowdAt >= 1 then
			crowdAt = 0
			pcall(thin, P.crowd)
		end
		if Graphics.level ~= "auto" then
			return
		end
		-- Auto: a few seconds measured (after a moment for the city to settle), then a choice
		local M = measuring
		if M then
			if M.wait > 0 then
				M.wait -= dt
			elseif dt < 0.5 then -- (a long hitch is loading, not the frame rate)
				M.t += dt
				M.n += 1
				if M.t >= Graphics.MEASURE then
					measuring = nil
					Graphics.autoPick = Graphics.pick(M.t / math.max(1, M.n))
					apply(Graphics.autoPick)
				end
			end
		elseif Graphics.applied ~= "low" then
			-- (poor for twenty seconds running: one step down, never up)
			slow = if dt > Graphics.LOW_DT * 1.15 and dt < 0.5 then slow + dt else math.max(0, slow - dt * 2)
			if slow > 20 then
				slow = 0
				Graphics.autoPick = if Graphics.applied == "high" then "medium" else "low"
				apply(Graphics.autoPick)
			end
		end
	end)
end

return Graphics
