--[[
	POST-PROCESSING FOR THE PC TIER (BitLeveling): the picture answering the fight, on a PC at a
	high graphics level only (client/CombatFx decides the tier; a phone, a low graphics level,
	the "Screen shake and flashes" setting off or Reduced motion keep the picture as it is).

	  BLOOM     while a fight is on, the place's bloom (Lighting.LifeSimBloom, or our own
	            FxBloom) leans in for the flash layer's Neon and the textured sprites (their
	            Brightness runs over 1): a lower threshold, a little more intensity; a big blow
	            kicks it for a blink. It eases back to the place's own when the fight goes quiet.
	  PUNCH     a ColorCorrection (FxPunch) kick on a crit, a finisher and an ultimate: contrast
	            and saturation up, a breath of the element's colour, gone in a fraction of a second.
	  LIGHT     an S-rank move or an ultimate: the exposure flashes up and the sun's rays
	            (FxRays) flare, then settle.
	  FOCUS     a depth of field (FxFocus) on an ultimate's point for a moment, and in a cutscene
	            whose shot has no focus of its own (client/Cinematics' CinematicsFocus wins).
	  FRINGE    an impact frame's colour split: red and cyan fringes at the screen's edges for two
	            or three frames (Roblox has no chromatic aberration; this is the look of one).
	Every kick replaces the last one's height and decays; nothing stacks or stays.

		PostFx.tune(tier, reduced, effectsOn)    client/CombatFx.quality calls it
		PostFx.activity()                        a fight is on (every blow calls it)
		PostFx.kick(kind, color?)                "hit" | "crit" | "heavy" | "ult" | "srank" | "execute"
		PostFx.ultimate(at, color, o?)           the whole set: punch, light, focus, fringe
		PostFx.cutscene(on)                      client/Cinematics' two hooks
		PostFx.step(dt) / PostFx.cleanup() / PostFx.state()
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local PostFx = {}

local WHITE = Color3.new(1, 1, 1)
PostFx.enabled = false
-- the fight's bloom (lerped in from the place's own by how much of a fight is on)
PostFx.BLOOM = { intensity = 0.32, size = 17, threshold = 1.15 }

local st = {
	tier = "base",
	reduced = false,
	active = 0, -- 0..1: how much of a fight is on
	lastActive = -100,
	bloomKick = 0,
	punch = 0,
	punchColor = WHITE,
	punchSat = 0,
	rays = 0,
	exposure = 0,
	exposureWrote = 0, -- (what we've added to Lighting.ExposureCompensation)
	focus = 0, -- seconds of focus left
	focusAt = nil :: Vector3?,
	cutscene = false,
	fringe = 0,
	effects = true, dim = 0, tint = 0, dimTo = 0, dimUntil = -1, dimWrote = false, -- (PostFx.dim)
}
local fx: any = {}
local bloomBase: any = nil -- the place's own bloom, before we leaned on it
local bloomWrote: any = nil

local function cam(): Camera?
	local ok, c = pcall(function()
		return Workspace.CurrentCamera
	end)
	return if ok then c else nil
end

local function make(class: string, name: string, props: any): Instance?
	local ok, inst = pcall(function()
		local e = Lighting:FindFirstChild(name)
		if not e then
			e = Instance.new(class)
			e.Name = name
			for k, v in props do
				(e :: any)[k] = v
			end
			e.Parent = Lighting
		end
		return e
	end)
	return if ok then inst else nil
end

-- a limit client/LightGuard keeps (an attribute on Lighting), or nil
local function guard(name: string): number?
	local ok, v = pcall(function()
		return Lighting:GetAttribute(name)
	end)
	return if ok and type(v) == "number" then v else nil
end

local function bloom(): any
	if fx.bloom and fx.bloom.Parent then
		return fx.bloom
	end
	local ok, b = pcall(function()
		return Lighting:FindFirstChild("LifeSimBloom") or Lighting:FindFirstChild("FxBloom")
	end)
	if ok and b then
		fx.bloom = b
		fx.ownBloom = b.Name == "FxBloom"
	else
		fx.bloom = make("BloomEffect", "FxBloom", { Intensity = 0.4, Size = 24, Threshold = 0.95, Enabled = true })
		fx.ownBloom = true
	end
	bloomBase, bloomWrote = nil, nil
	return fx.bloom
end

local function punchFx(): any
	if not (fx.punch and fx.punch.Parent) then
		fx.punch = make("ColorCorrectionEffect", "FxPunch", { Enabled = false, Brightness = 0, Contrast = 0, Saturation = 0, TintColor = WHITE })
	end
	return fx.punch
end
local function raysFx(): any
	if not (fx.rays and fx.rays.Parent) then
		fx.rays = make("SunRaysEffect", "FxRays", { Enabled = false, Intensity = 0, Spread = 0.7 })
	end
	return fx.rays
end
local function focusFx(): any
	if not (fx.focus and fx.focus.Parent) then
		fx.focus = make("DepthOfFieldEffect", "FxFocus", { Enabled = false, FarIntensity = 0, NearIntensity = 0, FocusDistance = 30, InFocusRadius = 14 })
	end
	return fx.focus
end
local function fringeGui(): any
	if fx.fringe and fx.fringe.gui.Parent then
		return fx.fringe
	end
	local ok = pcall(function()
		local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "FxFringe"
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 36
		gui.Enabled = false
		local frames = {}
		for i, side in { { 0, Color3.fromRGB(255, 40, 60), 0 }, { 0.86, Color3.fromRGB(40, 220, 255), 180 } } do
			local f = Instance.new("Frame")
			f.Name = if i == 1 then "Red" else "Cyan"
			f.BorderSizePixel = 0
			f.BackgroundColor3 = side[2]
			f.BackgroundTransparency = 1
			f.Position = UDim2.fromScale(side[1], 0)
			f.Size = UDim2.fromScale(0.14, 1)
			local g = Instance.new("UIGradient")
			g.Rotation = side[3]
			g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
			g.Parent = f
			f.Parent = gui
			table.insert(frames, f)
		end
		gui.Parent = pg
		fx.fringe = { gui = gui, frames = frames }
	end)
	return if ok then fx.fringe else nil
end

-- (a cutscene's own focus is Cinematics'; ours only fills a shot that has none)
local function cinematicFocusOn(): boolean
	local ok, on = pcall(function()
		local f = Lighting:FindFirstChild("CinematicsFocus")
		return f ~= nil and (f :: any).Enabled == true
	end)
	return ok and on == true
end

-- ── the picture back as it was ─────────────────────────────────────────────────────
local function neutral()
	st.dimUntil = -1
	pcall(function()
		local b = fx.bloom
		if b and bloomBase then
			b.Intensity, b.Size, b.Threshold = bloomBase.Intensity, bloomBase.Size, bloomBase.Threshold
		end
		if b and fx.ownBloom then
			b.Enabled = false
		end
	end)
	bloomBase, bloomWrote = nil, nil
	pcall(function()
		if fx.punch then
			fx.punch.Enabled = false
			fx.punch.Brightness, fx.punch.Contrast, fx.punch.Saturation, fx.punch.TintColor = 0, 0, 0, WHITE
		end
	end)
	pcall(function()
		if fx.rays then
			fx.rays.Enabled = false
			fx.rays.Intensity = 0
		end
	end)
	pcall(function()
		if fx.focus then
			fx.focus.Enabled = false
		end
	end)
	pcall(function()
		if st.exposureWrote ~= 0 then
			Lighting.ExposureCompensation -= st.exposureWrote
			Lighting:SetAttribute("PunchExposure", 0)
		end
	end)
	st.exposureWrote = 0
	pcall(function()
		if fx.fringe then
			fx.fringe.gui.Enabled = false
		end
	end)
	st.active, st.bloomKick, st.punch, st.punchSat, st.rays, st.exposure, st.focus, st.fringe = 0, 0, 0, 0, 0, 0, 0, 0
	st.lastActive = -100
end

function PostFx.tune(tier: string?, reduced: boolean?, effectsOn: boolean?)
	local was = PostFx.enabled
	st.tier = tier or "base"
	st.reduced = reduced == true
	st.effects = effectsOn ~= false
	PostFx.enabled = st.tier == "high" and not st.reduced and effectsOn ~= false
	if was and not PostFx.enabled then
		neutral()
	end
end

function PostFx.activity()
	if not PostFx.enabled then
		return
	end
	st.lastActive = os.clock()
end

local KICK = {
	hit = { bloom = 0.15, punch = 0, rays = 0, exposure = 0, fringe = 0 },
	crit = { bloom = 0.4, punch = 0.55, rays = 0, exposure = 0.05, fringe = 0.18 },
	heavy = { bloom = 0.3, punch = 0.4, rays = 0, exposure = 0.05, fringe = 0 },
	execute = { bloom = 0.5, punch = 0.85, rays = 0.1, exposure = 0.07, fringe = 0.3 },
	srank = { bloom = 0.35, punch = 0.7, rays = 0.14, exposure = 0.08, fringe = 0.2 },
	ult = { bloom = 0.42, punch = 0.9, rays = 0.18, exposure = 0.1, fringe = 0.35 },
}
PostFx.KICK = KICK
function PostFx.kick(kind: string, color: Color3?)
	if not PostFx.enabled then
		return
	end
	local k = KICK[kind] or KICK.hit
	st.lastActive = os.clock()
	-- (each kick sets a height and decays from it: never added on top of the last)
	st.bloomKick = math.max(st.bloomKick, k.bloom)
	if k.punch > 0 and k.punch >= st.punch * 0.8 then
		st.punch = math.max(st.punch, k.punch)
		st.punchColor = if typeof(color) == "Color3" then WHITE:Lerp(color, 0.18) else WHITE
	end
	st.rays = math.max(st.rays, k.rays)
	st.exposure = math.max(st.exposure, k.exposure)
	st.fringe = math.max(st.fringe, k.fringe)
end

-- an S-rank move or an ultimate: the whole set, and the focus on where it lands
function PostFx.ultimate(at: Vector3, color: Color3, o: any?)
	if not PostFx.enabled then
		return
	end
	PostFx.kick(if o and o.ult then "ult" else "srank", color)
	st.focusAt = at
	st.focus = if o and o.ult then 1.1 else 0.8
end

function PostFx.cutscene(on: boolean)
	st.cutscene = on == true
	if on and PostFx.enabled then
		-- (the clock that steps us is client/CombatFx's: make sure it's running)
		pcall(function()
			local C = script.Parent:FindFirstChild("CombatFx")
			local m = if C then require(C :: any) else nil
			if m and m._clock then
				m._clock()
			end
		end)
	end
	if not on then
		pcall(function()
			if fx.focus then
				fx.focus.Enabled = false
			end
		end)
	end
end

-- THE WORLD DIMS under a big blow, so its small hot core has darkness to shine against
-- (client/FxPieces.dim): the darks go down and the whites stay, for `hold` seconds, then it comes
-- back. k 0..1. hue: the blow's colour, which the whole scene leans toward while it lasts. On every tier (one ColorCorrection), never with the effects off.
function PostFx.dim(k: number, hold: number, hue: Color3?)
	if not st.effects then
		return
	end
	local to = math.clamp(k, 0, 1) * (if st.reduced then 0.4 else 1)
	local now = os.clock()
	if now < st.dimUntil and to < st.dimTo then
		return
	end
	st.dimTo = to
	st.dimHue = hue or st.dimHue
	st.dimUntil = now + math.clamp(hold, 0, 3)
	st.lastActive = now
end
local function writeExposure()
	pcall(function()
		-- (what's ours is added on the place's own exposure, inside the guard's ceiling: a clamp
		-- never eats the place's own, and taking ours off never leaves it lower than it was)
		-- (while you walk, client/WorldLight says what the place's own is)
		local base = guard("PlaceExposure") or Lighting.ExposureCompensation - st.exposureWrote
		local gExp = guard("GuardExposureMax")
		local add = st.exposure
		if gExp then
			add = math.clamp(add, 0, math.max(0, gExp - base))
		end
		add -= st.dim * PostFx.DIM.exposure
		if math.abs(add) < 1e-3 then
			add = 0
		end
		if math.abs(add - st.exposureWrote) > 1e-3 or (add == 0 and st.exposureWrote ~= 0) then
			Lighting.ExposureCompensation = base + add
			st.exposureWrote = add
			Lighting:SetAttribute("PunchExposure", add)
		end
	end)
end
PostFx.DIM = { exposure = 0.55, contrast = 0.3, brightness = -0.1, saturation = 0.12, tint = 0.85 }
-- (client/CombatFx's clock, on every tier, before the rest)
function PostFx.stepDim(dt: number)
	local want = if os.clock() < st.dimUntil then st.dimTo else 0
	-- (the colour stays on the scene a while after the dark has gone)
	st.tint = if want > st.tint then st.tint + (want - st.tint) * (1 - math.exp(-dt * 13)) else st.tint + (want - st.tint) * (1 - math.exp(-dt * 1.7))
	if want == 0 and st.dim < 0.004 and st.tint < 0.03 then
		if st.dimWrote then
			st.dim, st.tint, st.dimWrote = 0, 0, false
			pcall(function()
				fx.dim.Enabled = false
			end)
			writeExposure()
		end
		return
	end
	-- (down in a few frames, back slowly)
	st.dim += (want - st.dim) * (1 - math.exp(-dt * (if want > st.dim then 13 else 4.5)))
	st.dimWrote = true
	if not (fx.dim and fx.dim.Parent) then
		fx.dim = make("ColorCorrectionEffect", "FxDim", { Enabled = false })
	end
	pcall(function()
		local D, d = PostFx.DIM, fx.dim
		d.Contrast, d.Brightness, d.Saturation = D.contrast * st.dim, D.brightness * st.dim, D.saturation * st.dim
		-- (only the channels the hue lacks go down, so nothing gets brighter)
		local h = st.dimHue
		if h then
			local top = math.max(h.R, h.G, h.B, 0.01)
			d.TintColor = Color3.new(1, 1, 1):Lerp(Color3.new(h.R / top, h.G / top, h.B / top), D.tint * st.tint)
		end
		d.Enabled = true
	end)
	if not PostFx.enabled then
		writeExposure()
	end
end

-- ── one step (client/CombatFx's clock; real time, not slowed) ─────────────────────────
function PostFx.step(dt: number)
	if not PostFx.enabled then
		return
	end
	local now = os.clock()
	local want = if now - st.lastActive < 3.5 then 1 else 0
	st.active += (want - st.active) * math.min(1, dt * (if want > st.active then 6 else 0.8))
	st.bloomKick *= math.exp(-dt * 9)
	st.punch *= math.exp(-dt * 7)
	st.rays *= math.exp(-dt * 2.6)
	st.exposure *= math.exp(-dt * 5)
	st.fringe = math.max(0, st.fringe - dt * 9)
	st.focus = math.max(0, st.focus - dt)
	-- the bloom: the place's own, leaning to the fight's, a kick over it
	local b = bloom()
	if b then
		pcall(function()
			-- (someone else set the place's bloom since: that's the new base)
			if bloomWrote and (math.abs(b.Intensity - bloomWrote.Intensity) > 1e-3 or math.abs(b.Threshold - bloomWrote.Threshold) > 1e-3) then
				bloomBase = nil
			end
			if not bloomBase then
				bloomBase = { Intensity = b.Intensity, Size = b.Size, Threshold = b.Threshold }
			end
			local a = st.active
			local B = PostFx.BLOOM
			local inten = bloomBase.Intensity + (math.max(bloomBase.Intensity, B.intensity) - bloomBase.Intensity) * a + st.bloomKick
			local thr = bloomBase.Threshold + (math.min(bloomBase.Threshold, B.threshold) - bloomBase.Threshold) * a - st.bloomKick * 0.08
			local size = bloomBase.Size + (B.size - bloomBase.Size) * a * 0.5
			-- (inside client/LightGuard's limits, so the two never write over each other a frame,
			-- and the fight's bloom doesn't stack on the place's)
			local gMax, gThr, gSize = guard("GuardBloomMax"), guard("GuardBloomThreshold"), guard("GuardBloomSize")
			if gMax then
				inten = math.min(inten, gMax)
			end
			if gThr then
				thr = math.max(thr, gThr)
			end
			if gSize then
				size = math.min(size, gSize)
			end
			thr = math.clamp(thr, 0.5, 4)
			if math.abs(b.Intensity - inten) > 1e-3 then
				b.Intensity = inten
			end
			if math.abs(b.Threshold - thr) > 1e-3 then
				b.Threshold = thr
			end
			if math.abs(b.Size - size) > 1e-2 then
				b.Size = size
			end
			if fx.ownBloom then
				b.Enabled = a > 0.01 or st.bloomKick > 0.01
			end
			bloomWrote = { Intensity = b.Intensity, Threshold = b.Threshold }
		end)
	end
	-- the punch
	local p = punchFx()
	if p then
		pcall(function()
			local k = st.punch
			p.Enabled = k > 0.01
			p.Contrast = 0.22 * k
			p.Saturation = 0.26 * k
			p.Brightness = 0.03 * k
			p.TintColor = WHITE:Lerp(st.punchColor, math.min(1, k))
		end)
	end
	-- the light: the sun's rays and the exposure
	local r = raysFx()
	if r then
		pcall(function()
			local on = st.rays > 0.005
			if r.Enabled ~= on then
				r.Enabled = on
			end
			local gRays = guard("GuardRaysMax")
			local want = if gRays then math.min(st.rays, gRays) else st.rays
			if math.abs(r.Intensity - want) > 1e-3 then
				r.Intensity = want
			end
		end)
	end
	writeExposure()
	-- the focus
	local f = focusFx()
	if f then
		pcall(function()
			local on = (st.focus > 0 or st.cutscene) and not cinematicFocusOn()
			f.Enabled = on
			if on then
				local c = cam()
				local at = st.focusAt
				local d = if c and at and st.focus > 0 then (c.CFrame.Position - at).Magnitude else 24
				local k = if st.focus > 0 then math.min(1, st.focus * 3) else 0.6
				f.FocusDistance = math.clamp(d, 2, 200)
				f.InFocusRadius = math.clamp(d * 0.35, 8, 40)
				f.FarIntensity = 0.42 * k
				f.NearIntensity = 0.25 * k
			end
		end)
	end
	-- the fringe
	if st.fringe > 0 then
		local g = fringeGui()
		if g then
			pcall(function()
				g.gui.Enabled = true
				for i, fr in g.frames do
					fr.BackgroundTransparency = 1 - math.min(0.55, st.fringe * 0.55)
					fr.Position = UDim2.fromScale(if i == 1 then -0.01 * st.fringe else 0.86 + 0.01 * st.fringe, 0)
				end
			end)
		end
	elseif fx.fringe then
		pcall(function()
			fx.fringe.gui.Enabled = false
		end)
	end
end

function PostFx.cleanup()
	st.cutscene = false
	neutral()
end

-- (tests, the contact sheets)
function PostFx.state(): any
	local b = fx.bloom
	local function read(inst: any, prop: string): any
		local ok, v = pcall(function()
			return inst[prop]
		end)
		return if ok then v else nil
	end
	return {
		enabled = PostFx.enabled, tier = st.tier, reduced = st.reduced, active = st.active,
		bloom = b and { intensity = read(b, "Intensity"), threshold = read(b, "Threshold"), size = read(b, "Size"), enabled = read(b, "Enabled") } or nil,
		punch = st.punch, punchOn = fx.punch ~= nil and read(fx.punch, "Enabled") == true,
		contrast = fx.punch and read(fx.punch, "Contrast") or 0, saturation = fx.punch and read(fx.punch, "Saturation") or 0,
		tint = st.punchColor and { st.punchColor.R, st.punchColor.G, st.punchColor.B } or nil,
		rays = st.rays, raysOn = fx.rays ~= nil and read(fx.rays, "Enabled") == true,
		exposure = st.exposureWrote,
		focus = st.focus, focusOn = fx.focus ~= nil and read(fx.focus, "Enabled") == true,
		focusDistance = fx.focus and read(fx.focus, "FocusDistance") or 0, focusRadius = fx.focus and read(fx.focus, "InFocusRadius") or 0,
		far = fx.focus and read(fx.focus, "FarIntensity") or 0,
		fringe = st.fringe, cutscene = st.cutscene, dim = st.dim, dimTint = st.tint * PostFx.DIM.tint, dimHue = if st.dimHue then { st.dimHue.R, st.dimHue.G, st.dimHue.B } else nil,
	}
end

return PostFx
