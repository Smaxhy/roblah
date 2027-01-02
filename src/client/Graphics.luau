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
	  kit meshes       1.3      0.6      0.22                       (KitDresser.CAP, UNITS, RADIUS)
	  monsters         32 near  6 near   far versions only          (KitDresser.LITE_FROM, FULL_UNITS, LITE_BOSS)
	  lamps            90       36       the 16 nearest             (client/Lamps; a boss's and a way out's always)
	  figures' detail  60       40       22 studs                   (Hunter/Garb.near)
	  people in full   13, 22   5,10,16  nobody, 3, 6              (Hunter/Garb.most: so many others in full, so many
	                                                               at mid range, so many far, the rest plain; on Low
	                                                               you are at mid range too)
	  sun rays         yes      yes      no                         (client/WorldLight.RICH)
	  shadows          all      big and  none                       (Lighting.GlobalShadows; small parts' CastShadow)
	                            people
	  particles        all      0.7      0.4 of each emitter's Rate (the world's, as it streams in)
	  lights           all      all      no shadows, 0.7 range; small ones off
	  crowd and cars   all      3 in 4   1 in 2, past 80 studs      (hidden for this client only)

	Streaming radius is the place's own (Workspace.StreamingTargetRadius can't be set by a client);
	what Low does instead is draw less of what has streamed in.

	AUTO starts from a safe guess (Graphics.guess: touch only, screen size, Roblox's own graphics
	slider), then follows the frame rate: a level down within about three seconds of a poor one (a
	heavy fight), a level up only after a long steady stretch with room, and a level that turned
	out too much isn't tried again for a while (longer each time). A change waits for the end of
	your own blow, and a step up for the end of the fight. The player's own choice always wins.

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
	high = { moves = 2, fx = 1, fxLights = true, rigid = 8, chains = 8, shake = 1, fov = 7, kit = 0.9, monsters = { 90, 12, false }, lamps = { 50, 220, 0.02 }, people = { 5, 12, 24 }, figures = 45, shadows = "all", particles = 1, lightRange = 1, lightShadows = true, crowd = 1 },
	medium = { moves = 1, fx = 0.7, fxLights = true, rigid = 4, chains = 4, shake = 1, fov = 7, kit = 0.42, monsters = { 40, 4, false }, lamps = { 26, 170, 0.05 }, people = { 2, 6, 14 }, figures = 30, shadows = "big", particles = 0.7, lightRange = 1, lightShadows = true, crowd = 0.75 },
	low = { moves = 0, fx = 0.45, fxLights = false, rigid = 0, chains = 2, shake = 0, fov = 0, kit = 0.22, monsters = { 0, 0, true }, lamps = { 14, 110, 0.09 }, people = { 0, 2, 5 }, figures = 22, shadows = "none", particles = 0.4, lightRange = 0.7, lightShadows = false, crowd = 0.4 },
}
-- a part with no side longer than this casts no shadow on Medium
Graphics.SMALL = 8
-- the crowd and the cars are only thinned past this many studs from the camera
Graphics.CROWD_NEAR = 80
-- the frame times (seconds) that pick Low and Medium when a level is picked outright
Graphics.LOW_DT = 1 / 30
Graphics.MEDIUM_DT = 1 / 48
-- Auto's pace (Graphics.autoStep)
Graphics.AUTO = {
	WINDOW = 2.5, -- seconds of frames looked at
	SETTLE = 4, -- after a change or at the start: the world still arriving isn't the frame rate
	DOWN = { high = 1 / 45, medium = 1 / 31 }, -- a level goes when the average frame is longer than this
	STRAIGHT = 1 / 22, -- this bad on High: straight to Low
	UP = { low = 1 / 48, medium = 1 / 56 }, -- room: every window shorter than this...
	STEADY = 20, -- ...for this many seconds
	RETRY = 60, RETRY_MOST = 900, -- a level that was too much waits this long, doubled each time
}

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

-- everything a level sets, worked out: what client/KitDresser and the world pass really keep to, on a
-- PC or on a phone (tests/device_budget_check counts what is drawn with these)
-- the most one player draws at once: triangles in view (shadows apart), and lamps that burn
Graphics.BUDGET = { low = { tris = 150000, lights = 20 }, medium = { tris = 350000, lights = 40 }, high = { tris = 800000, lights = 100 } }
Graphics.DRESSER = { CAP = 2600, UNITS = 70, RADIUS = 260, UNIT_RADIUS = 220, BOSS_RADIUS = 420, ARM_RADIUS = 95 } -- (client/KitDresser's own)
Graphics.PHONE = { CAP = 1000, UNITS = 30, RADIUS = 170, UNIT_RADIUS = 150, BOSS_RADIUS = 300, ARM_RADIUS = 60 }
function Graphics.limits(level: string, phone: boolean?): any
	local P = Graphics.PROFILE[level] or Graphics.PROFILE.high
	local D = if phone then Graphics.PHONE else Graphics.DRESSER
	local L = table.clone(P)
	L.cap = math.floor(D.CAP * P.kit)
	L.units = math.max(12, math.floor(D.UNITS * P.kit))
	L.radius = D.RADIUS * (0.5 + 0.5 * P.kit)
	L.unitRadius = D.UNIT_RADIUS * (0.5 + 0.5 * P.kit)
	L.bossRadius = D.BOSS_RADIUS
	L.armRadius = D.ARM_RADIUS * math.min(1, 0.5 + 0.5 * P.kit)
	L.liteFrom, L.fullUnits, L.liteBoss = P.monsters[1], P.monsters[2], P.monsters[3]
	L.crowdNear, L.small = Graphics.CROWD_NEAR, Graphics.SMALL
	return L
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

-- somebody who stands on the ground keeps the shadow of their body and limbs on Medium: without it they float
Graphics.BODY_SMALL = 1.7
local function standing(d: Instance): boolean
	local m = d:FindFirstAncestorOfClass("Model")
	for _ = 1, 3 do
		if not m then
			return false
		elseif m:FindFirstChildOfClass("Humanoid") then
			return true
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return false
end
local function fitPart(d: any, P: any)
	local b = base[d]
	if b == nil then
		b = d.CastShadow
		base[d] = b
	end
	local cast = b
	if b and P.shadows == "none" then
		cast = false
	elseif b and P.shadows ~= "all" then
		local s = d.Size
		local long = math.max(s.X, s.Y, s.Z)
		cast = long > Graphics.SMALL or (long > Graphics.BODY_SMALL and standing(d))
	end
	if d.CastShadow ~= cast then -- (most are right already: nothing is drawn again for those)
		d.CastShadow = cast
	end
end
local function fit(d: Instance, P: any)
	if d:IsA("BasePart") then -- (most of them: asked first)
		fitPart(d, P)
	elseif d:IsA("ParticleEmitter") then
		local b = base[d]
		if b == nil then
			b = d.Rate
			base[d] = b
		end
		d.Rate = b * P.particles
	elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
		local b = base[d]
		if b == nil then
			b = { range = d.Range, shadows = d.Shadows }
			base[d] = b
		end
		d.Range = b.range * P.lightRange
		d.Shadows = b.shadows and P.lightShadows
		-- (Low: the small lamps go out; a light that was already off stays off)
		-- (only what this put out is lit again: the street lamps come on and go off by themselves)
		if P.lightRange < 1 and b.range <= 10 then
			if d.Enabled then
				b.put = true
				d.Enabled = false
			end
		elseif b.put then
			b.put = nil
			d.Enabled = true
		end
	end
end
Graphics.fit = fit

local function wanted(d: Instance): boolean
	return d:IsA("BasePart") or d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight")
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
		and m:GetAttribute("NpcHunter") == nil and m:GetAttribute("Boss") == nil and m:GetAttribute("Ally") == nil and m:GetAttribute("RisenBy") == nil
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
	-- (client/SkillFx.QUALITY: client/FxPieces and client/MageBeamFx read it)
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
		kitBase = kitBase or { cap = Dresser.CAP, units = Dresser.UNITS, radius = Dresser.RADIUS, unitRadius = Dresser.UNIT_RADIUS, armRadius = Dresser.ARM_RADIUS }
		Dresser.CAP = math.floor(kitBase.cap * P.kit)
		Dresser.UNITS = math.max(12, math.floor(kitBase.units * P.kit))
		Dresser.RADIUS = kitBase.radius * (0.5 + 0.5 * P.kit)
		Dresser.UNIT_RADIUS = kitBase.unitRadius * (0.5 + 0.5 * P.kit)
		Dresser.ARM_RADIUS = kitBase.armRadius * math.min(1, 0.5 + 0.5 * P.kit)
		Dresser.LITE_FROM, Dresser.FULL_UNITS, Dresser.LITE_BOSS = P.monsters[1], P.monsters[2], P.monsters[3]
	end
	-- (the world's lamps: how many burn, how far off, and how much the shade is lifted for the rest)
	local Lamps = sibling("Lamps")
	if Lamps then
		Lamps.COUNT, Lamps.FAR = P.lamps[1], P.lamps[2]
	end
	local WorldLight = sibling("WorldLight")
	if WorldLight then
		WorldLight.LIFT, WorldLight.RICH = P.lamps[3], P.shadows ~= "none"
	end
	pcall(function()
		-- (how far off a figure's buckles and thin trims are still drawn: Hunter/Garb)
		local Garb = require(ReplicatedStorage:WaitForChild("LifeSim").Hunter.Garb) :: any
		Garb.near, Garb.most = P.figures, P.people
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

-- ── Auto ──
local UP: { [string]: string } = { low = "medium", medium = "high" }
local DOWN: { [string]: string } = { high = "medium", medium = "low" }
local ORDER: { [string]: number } = { low = 1, medium = 2, high = 3 }

-- the first level, before anything is measured, and the highest Auto goes to (a phone stays at
-- Medium: High would only make it hot). d = { touch, keyboard, gamepad, short = the screen's short
-- side, slider = Roblox's own graphics slider (0 automatic, 1 to 10) }
function Graphics.guess(d: any): (string, string)
	local slider = tonumber(d.slider) or 0
	-- (High only for who turned Roblox's own slider up, or picks it: Auto climbed to it on a laptop and the game stuttered)
	local first, most = "medium", "medium"
	if d.touch and not d.keyboard then
		first = if (tonumber(d.short) or 400) < 700 then "low" else "medium"
	end
	if slider >= 1 and slider <= 3 then
		first = "low"
	elseif slider >= 8 and not (d.touch and not d.keyboard) then
		first, most = "high", "high"
	end
	return first, most
end

function Graphics.autoNew(first: string, most: string?): any
	return { level = first, most = most or "high", t = 0, n = 0, settle = Graphics.AUTO.SETTLE, steady = 0, clock = 0, tries = {}, notBefore = {} }
end
-- a frame of `dt`: the level to change to now, or nil. ctx = { blow = in the middle of your own blow,
-- fight = in a fight, away = the window isn't in front }
function Graphics.autoStep(A: any, dt: number, ctx: any?): string?
	local C = Graphics.AUTO
	A.clock += dt
	if (ctx and ctx.away) or dt > 0.5 then -- (a long hitch is loading, not the frame rate)
		A.t, A.n = 0, 0
		return nil
	end
	if A.settle > 0 then
		A.settle -= dt
		return nil
	end
	A.t += dt
	A.n += 1
	if A.t >= C.WINDOW then
		local avg = A.t / A.n
		A.t, A.n = 0, 0
		local limit = C.DOWN[A.level]
		if limit and avg > limit then
			A.want = if avg > C.STRAIGHT then "low" else DOWN[A.level]
			A.steady = 0
			-- (this level was too much: not again for a while)
			A.tries[A.level] = (A.tries[A.level] or 0) + 1
			A.notBefore[A.level] = A.clock + math.min(C.RETRY_MOST, C.RETRY * 2 ^ (A.tries[A.level] - 1))
		else
			if A.want and ORDER[A.want] < ORDER[A.level] then
				A.want = nil -- (it passed before the change could be made)
			end
			local room = C.UP[A.level]
			A.steady = if room and avg < room then A.steady + C.WINDOW else 0
			local up = UP[A.level]
			A.want = if up and ORDER[up] <= ORDER[A.most] and A.steady >= C.STEADY and A.clock >= (A.notBefore[up] or 0) then up else nil
		end
	end
	local want = A.want
	if not want then
		return nil
	end
	-- (never in the middle of a blow, and nothing is added while you fight)
	if ctx and (ctx.blow or (ctx.fight and ORDER[want] > ORDER[A.level])) then
		return nil
	end
	A.level, A.want, A.settle, A.steady = want, nil, C.SETTLE, 0
	return want
end

local auto: any = nil
local away = false
local function device(): any
	local d: any = { short = 1080, slider = 0 }
	pcall(function()
		local UIS = game:GetService("UserInputService")
		d.touch, d.keyboard, d.gamepad = UIS.TouchEnabled == true, UIS.KeyboardEnabled == true, UIS.GamepadEnabled == true
	end)
	pcall(function()
		local v = (Workspace.CurrentCamera :: Camera).ViewportSize
		d.short = math.min(v.X, v.Y)
	end)
	pcall(function()
		d.slider = (UserSettings() :: any).GameSettings.SavedQualityLevel.Value
	end)
	return d
end
Graphics.device = device
local Anim: any = nil
local function busy(): any
	local ctx: any = { away = away }
	pcall(function()
		local ch = Players.LocalPlayer.Character
		if not ch then
			return
		end
		ctx.fight = (tonumber(ch:GetAttribute("CombatUntil")) or 0) > Workspace:GetServerTimeNow()
		Anim = Anim or sibling("PlayerAnim")
		local phase = Anim and Anim.phase(ch)
		ctx.blow = phase == "wind" or phase == "strike"
	end)
	return ctx
end

-- may a window draw a small picture that stands still? Yes, unless you chose Low yourself or Auto
-- has measured that this device can't keep up (a phone only STARTS at Low)
function Graphics.pictures(): boolean
	return Graphics.applied ~= "low" or (Graphics.level == "auto" and (auto == nil or next(auto.tries) == nil))
end

function Graphics.set(level: string?)
	local l = if level == "low" or level == "medium" or level == "high" then level else "auto"
	Graphics.level = l
	if l == "auto" then
		-- (what Auto last chose stays in force while it measures again)
		if not auto then
			local first, most = Graphics.guess(device())
			auto = Graphics.autoNew(first, most)
		end
		auto.want, auto.settle, auto.t, auto.n = nil, Graphics.AUTO.SETTLE, 0, 0
		apply(auto.level)
	else
		apply(l)
	end
end

function Graphics.start()
	if started then
		return
	end
	started = true
	requeue()
	;(sibling("Arrivals") :: any).on({ "BasePart", "ParticleEmitter", "PointLight", "SpotLight", "SurfaceLight" }, function(d)
		if Graphics.applied ~= "high" then
			table.insert(queue, d)
		end
	end)
	-- (the city's street lamps: the nearest few burn)
	task.spawn(function()
		local Lamps = sibling("Lamps")
		local city = Lamps and Workspace:WaitForChild("BitLevelingCity", 120)
		if city then
			Lamps.city(city)
		end
	end)
	if Graphics.level == "auto" then
		Graphics.set("auto")
	end
	pcall(function()
		local UIS = game:GetService("UserInputService")
		UIS.WindowFocusReleased:Connect(function()
			away = true
		end)
		UIS.WindowFocused:Connect(function()
			away = false
		end)
	end)
	local crowdAt = 0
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
		if auto then
			local to = Graphics.autoStep(auto, dt, busy())
			if to then
				apply(to)
			end
		end
	end)
end

return Graphics
