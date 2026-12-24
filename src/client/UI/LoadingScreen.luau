--[[
	THE LOADING SCREEN (BitLeveling): the first thing a player sees, while the game loads and the
	Blender meshes are built (Hunter/KitFromData), before the opening.

	A night street drawn from frames (no images, nothing to download): a skyline, one Gate on
	the street turning slowly, a Hunter standing in front of it, a few motes of mana. Under it
	BITLEVELING, a bar with what's loading and how far it's got, and a short tip that changes
	every few seconds. No glow, no neon: the game's graphite, warm windows
	and the Gate's blue. The logo is UI/Logo's, the one the opening ends on and the title keeps.

	If loading takes a while, START NOW (low on the right, where the opening's SKIP is) goes on
	without waiting: what isn't built yet shows as parts until it is.

		local ls = LoadingScreen.show(parent?, opts?)   -> handle (parent: the PlayerGui)
		    opts = { music = Config.music? (the opening's track starts here, quietly, and the
		             opening carries it on), narrow = bool? }
		ls.set(fraction, step?)      the bar (eased) and what's loading
		LoadingScreen.run(ls, steps)  yields: each step { text, weight?, max?, done = fn() ->
		                              (finished, fraction?) } until it's done, START NOW, or its max.
		                              Never under MIN seconds in all, never over MAX
		LoadingScreen.figureStep(ls, make)   the step that waits for your character to be whole
		ls.finish(ready?, max?)      the bar full; once ready() (or max s) it fades to black and goes
		LoadingScreen.curtain(parent, ready, max)   black until ready() (after the opening, while
		                              the title builds), then it fades away
	Every frame's work is in a pcall: a broken frame never holds the game.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local LoadingScreen = {}

-- what a newcomer needs, in the order they need it; then what helps later
LoadingScreen.TIPS = {
	"Press +1 YEAR to live a year. Your choices shape what comes next.",
	"At 12 you can get your Hunter licence. Then the city opens.",
	"The city is where Gates, shops and other players are.",
	"Gates go from E, the easiest, to S. Start with E.",
	"MY LIFE takes you back from the city whenever you want.",
	"Hits build a combo. End it with a heavy blow.",
	"Moves cost mana. Hits and rest bring it back.",
	"Low on HP? Step back and let a Healer do their work.",
	"The Forge makes the weapon you have stronger.",
	"Death isn't the end: the next life starts with what you earned.",
	"Bring friends: start a life together, or raid as a party.",
}
LoadingScreen.MIN = 7 -- seconds on screen at least: what's shown next is being built meanwhile
LoadingScreen.MAX = 20 -- and at most, whatever isn't ready
LoadingScreen.OFFER = 7 -- START NOW shows after this many seconds of waiting

-- (docs/GUI.md) the screen's own colours, and the few the night street is painted in
local Theme = require(script.Parent:WaitForChild("Theme"))
local Logo = require(script.Parent:WaitForChild("Logo"))
local T, F = Theme.colors, Theme.fonts
local C = {
	top = T.panel, bottom = T.shade, near = T.panelLo, street = T.shade, panel = T.panel,
	far = T.panelLo:Lerp(T.panelHi, 0.55),
	window = Color3.fromRGB(255, 210, 140), -- art: the picture's own light
	deep = Color3.fromRGB(58, 92, 150), pale = Color3.fromRGB(200, 226, 255), rim = Color3.fromRGB(120, 176, 240), -- art: the picture's own light
	eye = T.shade, silhouette = T.shade,
	text = T.text, sub = T.sub, gold = T.faint, track = T.panelHi, fill = T.accent,
}

local function make(className: string, props: any, parent: Instance?): any
	local i = Instance.new(className)
	for k, v in props do
		(i :: any)[k] = v
	end
	if parent then
		i.Parent = parent
	end
	return i
end
local function tween(obj: Instance, t: number, goal: any)
	local ok, tw = pcall(function()
		return TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	end)
	if ok and tw then
		tw:Play()
	end
end
local function round(p: Instance, r: number?)
	make("UICorner", { CornerRadius = if r then UDim.new(0, r) else UDim.new(0.5, 0) }, p)
end

-- a phone held upright: the Gate smaller, the words wider
local function isNarrow(parent: Instance?): boolean
	local w = 1280
	pcall(function()
		local cam = workspace.CurrentCamera
		if cam and cam.ViewportSize.X > 1 then
			w = cam.ViewportSize.X
		end
	end)
	pcall(function()
		if parent and parent:IsA("GuiBase2d") and (parent :: any).AbsoluteSize.X > 1 then
			w = (parent :: any).AbsoluteSize.X
		end
	end)
	return w < 700
end

local function playerGui(): Instance?
	local player = Players.LocalPlayer
	return player and player:WaitForChild("PlayerGui", 10)
end

-- ── the art: a skyline, the street, one Gate on it, a Hunter in front ────────
local function art(root: Frame, narrow: boolean): any
	local horizon = if narrow then 0.5 else 0.6
	local sky = make("Frame", { Name = "Sky", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.top, BorderSizePixel = 0, ZIndex = 1 }, root)
	make("UIGradient", { Color = ColorSequence.new(C.top, C.bottom), Rotation = 90 }, sky)

	-- the city far off, then nearer (the same seed every time: the same skyline)
	local rng = Random.new(11)
	local windows = 0
	local function skyline(color: Color3, lo: number, hi: number, z: number, lit: boolean)
		local x = -0.02
		while x < 1.02 do
			local w = rng:NextNumber(0.03, 0.075)
			local h = rng:NextNumber(lo, hi)
			-- (lower in the middle, where the Gate stands)
			if math.abs(x + w / 2 - 0.5) < 0.12 then
				h *= 0.55
			end
			local b = make("Frame", { Name = "Building", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(x, horizon), Size = UDim2.fromScale(w, h), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z }, root)
			if lit and windows < 46 and math.abs(x + w / 2 - 0.5) > 0.14 then
				for _ = 1, rng:NextInteger(1, 3) do
					windows += 1
					make("Frame", { Name = "Window", Position = UDim2.fromScale(rng:NextNumber(0.15, 0.75), rng:NextNumber(0.1, 0.8)), Size = UDim2.fromOffset(3, 4), BackgroundColor3 = C.window, BackgroundTransparency = rng:NextNumber(0.45, 0.75), BorderSizePixel = 0, ZIndex = z }, b)
				end
			end
			x += w + rng:NextNumber(0, 0.01)
		end
	end
	skyline(C.far, 0.1, 0.26, 2, false)
	skyline(C.near, 0.04, 0.14, 4, true)
	local street = make("Frame", { Name = "Street", Position = UDim2.fromScale(0, horizon), Size = UDim2.fromScale(1, 1 - horizon), BackgroundColor3 = C.street, BorderSizePixel = 0, ZIndex = 5 }, root)
	make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(14, 16, 30), C.bottom), Rotation = 90 }, street) -- art: the picture's own light
	make("Frame", { Name = "Kerb", Position = UDim2.fromScale(0, horizon), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(44, 56, 96), BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 6 }, root) -- art: the picture's own light

	-- the Gate: a ring, a whirlpool of strokes turning into a dark eye, a soft light round it
	local size = if narrow then 0.26 else 0.4 -- (of the screen's height)
	local gate = make("Frame", { Name = "Gate", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, horizon - 0.008), Size = UDim2.fromScale(size, size), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 6 }, root)
	-- (its light behind the near skyline, under the street: the Gate stands in front of both)
	for i, s in { 1.7, 1.38 } do
		local glow = make("Frame", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, horizon - 0.008 - size / 2), Size = UDim2.fromScale(size * s, size * s), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = C.deep, BackgroundTransparency = 0.9 + i * 0.02, BorderSizePixel = 0, ZIndex = 3 }, root)
		round(glow)
	end
	local disc = make("Frame", { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 22, 48), BorderSizePixel = 0, ZIndex = 6 }, gate) -- art: the picture's own light
	round(disc)
	make("UIStroke", { Color = C.rim, Transparency = 0.3, Thickness = 3 }, disc)
	local eye = make("Frame", { Name = "Eye", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.26, 0.26), BackgroundColor3 = C.eye, BorderSizePixel = 0, ZIndex = 7 }, gate)
	round(eye)
	local strokes = {}
	local ARMS, PER = 4, 17
	for a = 1, ARMS do
		for k = 1, PER do
			local u = (k - 1) / (PER - 1) -- 0 at the rim, 1 at the eye
			local f = make("Frame", { Name = "Swirl", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.2 * (1 - u * 0.65), 0.024 * (1 - u * 0.45)), BackgroundColor3 = C.deep:Lerp(C.pale, u), BackgroundTransparency = 0.1 + 0.35 * u, BorderSizePixel = 0, ZIndex = 7 }, gate)
			round(f)
			table.insert(strokes, { f = f, u = u, a = (a - 1) / ARMS * math.pi * 2 })
		end
	end
	-- the light on the street under it
	local pool = make("Frame", { Name = "Pool", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, horizon + 0.012), Size = UDim2.fromScale(size * 1.5, 0.018), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = C.rim, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 6 }, root)
	round(pool)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, pool)

	-- a Hunter in front of it, back to us: blocky, a round head, no hands
	local hs = if narrow then 0.085 else 0.11
	local hunter = make("Frame", { Name = "Hunter", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, horizon + 0.035), Size = UDim2.fromScale(hs * 0.62, hs), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 8 }, root)
	local function piece(name: string, x: number, y: number, w: number, h: number, r: number?)
		local p = make("Frame", { Name = name, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = C.silhouette, BorderSizePixel = 0, ZIndex = 8 }, hunter)
		make("UIStroke", { Color = C.rim, Transparency = 0.65, Thickness = 1 }, p)
		if r then
			make("UICorner", { CornerRadius = UDim.new(r, 0) }, p)
		end
		return p
	end
	piece("Head", 0.3, 0, 0.4, 0.22, 0.5)
	piece("Torso", 0.22, 0.22, 0.56, 0.38, 0.08)
	piece("ArmL", 0.02, 0.23, 0.19, 0.36, 0.25)
	piece("ArmR", 0.79, 0.23, 0.19, 0.36, 0.25)
	piece("LegL", 0.23, 0.6, 0.26, 0.4, 0.1)
	piece("LegR", 0.51, 0.6, 0.26, 0.4, 0.1)
	-- (a long blade on the back)
	local blade = piece("Blade", 0.6, 0.02, 0.07, 0.6, 0.3)
	blade.Rotation = 24

	-- mana drifting up out of the Gate
	local motes = {}
	local mrng = Random.new(5)
	for i = 1, 10 do
		local m = make("Frame", { Name = "Mote", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(mrng:NextInteger(3, 5), mrng:NextInteger(3, 5)), BackgroundColor3 = C.pale, BackgroundTransparency = mrng:NextNumber(0.45, 0.7), BorderSizePixel = 0, ZIndex = 5 }, root)
		round(m)
		table.insert(motes, { f = m, x = 0.5 + mrng:NextNumber(-0.14, 0.14), y = horizon - mrng:NextNumber(0, 0.45), speed = mrng:NextNumber(0.015, 0.04), phase = i })
	end

	local a: any = { horizon = horizon, gate = gate }
	function a.step(t: number, dt: number)
		local spin = -t * 0.55
		for _, s in strokes do
			local ang = s.a + s.u * math.pi * 1.25 + spin * (1 + s.u * 0.8)
			local r = 0.45 * (1 - s.u * 0.76)
			s.f.Position = UDim2.fromScale(0.5 + math.cos(ang) * r, 0.5 + math.sin(ang) * r)
			s.f.Rotation = math.deg(ang) + 72
		end
		for _, m in motes do
			m.y -= m.speed * dt
			if m.y < horizon - 0.5 then
				m.y = horizon - 0.02
			end
			m.f.Position = UDim2.fromScale(m.x + math.sin(t * 0.8 + m.phase) * 0.006, m.y)
		end
		eye.Size = UDim2.fromScale(0.26 + math.sin(t * 1.3) * 0.01, 0.26 + math.sin(t * 1.3) * 0.01)
	end
	a.step(0, 0)
	return a
end

-- ── the screen ────────────────────────────────────────────────────────────────
function LoadingScreen.show(parent: Instance?, opts: any?): any
	opts = opts or {}
	local host = parent or playerGui()
	local narrow = if opts.narrow ~= nil then opts.narrow else isNarrow(host)
	local gui = make("ScreenGui", { Name = "BitLevelingLoading", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 200, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local root = make("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bottom, BorderSizePixel = 0, ZIndex = 1, Active = true }, gui)
	local scene = art(root, narrow)
	local below = scene.horizon

	local logo = Logo.build(root, { size = if narrow then 46 else 64, line = false, z = 10 })
	logo.frame.AnchorPoint = Vector2.new(0.5, 0)
	logo.frame.Position = UDim2.fromScale(0.5, below + (if narrow then 0.1 else 0.075))

	-- the bar, what's loading under it on the left, how far on the right
	local barW = if narrow then UDim2.new(1, -64, 0, 6) else UDim2.new(0, 460, 0, 6)
	local barY = below + (if narrow then 0.2 else 0.19)
	local bar = make("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, barY), Size = barW, BackgroundColor3 = C.track, BorderSizePixel = 0, ZIndex = 10 }, root)
	round(bar, 3)
	local fill = make("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.fill, BorderSizePixel = 0, ZIndex = 11 }, bar)
	round(fill, 3)
	make("UIGradient", { Color = ColorSequence.new(C.fill, C.pale) }, fill)
	local step = make("TextLabel", { Name = "Step", Position = UDim2.new(0, 0, 1, 10), Size = UDim2.new(1, -60, 0, 18), BackgroundTransparency = 1, Text = "Getting ready", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 14, ZIndex = 10 }, bar)
	local pct = make("TextLabel", { Name = "Percent", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 1, 10), Size = UDim2.new(0, 56, 0, 18), BackgroundTransparency = 1, Text = "0%", TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.text, FontFace = F.uiBold, TextSize = 14, ZIndex = 10 }, bar)

	-- a tip, low down, changing every few seconds
	local tipBox = make("Frame", { Name = "Tip", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if narrow then -104 else -36), Size = if narrow then UDim2.new(1, -48, 0, 0) else UDim2.new(0, 620, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.panel, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 10 }, root)
	round(tipBox, 10)
	make("UIStroke", { Color = T.strokeHi, Transparency = 0.86, Thickness = 1 }, tipBox)
	make("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, tipBox)
	make("TextLabel", { Name = "Kicker", Size = UDim2.new(0, 34, 0, 18), BackgroundTransparency = 1, Text = "TIP", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.gold, FontFace = F.display, TextSize = 14, ZIndex = 11 }, tipBox)
	local tipText = make("TextLabel", { Name = "Words", Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = "", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.text, FontFace = F.uiMedium, TextSize = 14, LineHeight = 1.1, ZIndex = 11 }, tipBox)
	local tips = opts.tips or LoadingScreen.TIPS
	-- (from the top: the first are what a newcomer needs; who has been here starts further on)
	local tipAt = 1
	pcall(function()
		local pref = Players.LocalPlayer:GetAttribute("IntroPref")
		if pref ~= nil and pref ~= "full" then
			tipAt = math.random(1, math.max(#tips, 1))
		end
	end)
	tipText.Text = tips[tipAt] or ""

	-- START NOW (only once loading has taken a while)
	local startNow = make("TextButton", { Name = "StartNow", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24), Size = UDim2.fromOffset(if narrow then 176 else 196, 56), BackgroundColor3 = C.panel, BackgroundTransparency = 0.1, Text = "START NOW", TextColor3 = C.text, FontFace = F.display, TextSize = 22, AutoButtonColor = true, Visible = false, ZIndex = 12 }, root)
	round(startNow, 8)
	make("UIStroke", { Color = T.strokeHi, Transparency = 0.7, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, startNow)
	pcall(function()
		startNow:SetAttribute("UiSound", "confirm")
	end)

	-- black over it all: lifts as it opens, falls as it goes
	local black = make("Frame", { Name = "Black", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bottom, BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 20 }, root)
	gui.Parent = host
	tween(black, 0.5, { BackgroundTransparency = 1 })

	local h: any = { gui = gui, shown = 0, target = 0, began = os.clock(), finished = false, started = false }
	LoadingScreen.current = h
	local t, sinceTip = 0, 0
	local conn: RBXScriptConnection? = nil
	local function frame(dt: number)
		t += dt
		scene.step(t, dt)
		h.shown += (h.target - h.shown) * math.min(1, dt * 5)
		if math.abs(h.target - h.shown) < 0.002 then
			h.shown = h.target
		end
		fill.Size = UDim2.fromScale(math.clamp(h.shown, 0, 1), 1)
		pct.Text = tostring(math.floor(math.clamp(h.shown, 0, 1) * 100 + 0.5)) .. "%"
		sinceTip += dt
		if sinceTip > 4.5 and #tips > 1 then
			sinceTip = 0
			tipAt = tipAt % #tips + 1
			tipText.Text = tips[tipAt]
			tipText.TextTransparency = 1
			tween(tipText, 0.4, { TextTransparency = 0 })
		end
	end
	pcall(function()
		conn = RunService.RenderStepped:Connect(function(dt)
			pcall(frame, dt)
		end)
	end)

	-- (music) the opening's own track starts here, quietly, and the opening carries it on
	pcall(function()
		local m = opts.music
		if type(m) ~= "table" or m.enabled == false then
			return
		end
		local list = m.moods and m.moods[(m.places and m.places.opening) or "hero"]
		if type(list) ~= "table" or #list == 0 then
			return
		end
		local ss = game:GetService("SoundService")
		if ss:FindFirstChild("OpeningMusic") then
			return
		end
		local s = Instance.new("Sound")
		s.Name = "OpeningMusic"
		s.SoundId = "rbxassetid://" .. tostring(list[math.random(1, #list)])
		s.Volume = 0
		s.Looped = true
		s:SetAttribute("Early", true)
		s.Parent = ss
		s:Play()
		tween(s, 3, { Volume = (m.volume or 0.35) * 0.9 })
		h.music = s
	end)

	function h.set(fraction: number, text: string?)
		h.target = math.max(h.target, math.clamp(tonumber(fraction) or 0, 0, 1))
		if text then
			step.Text = text
		end
	end
	function h.step(text: string)
		step.Text = text
	end
	function h.offerStart(onPress: () -> ())
		if h.finished or startNow.Visible then
			return
		end
		startNow.Visible = true
		startNow.BackgroundTransparency = 1
		tween(startNow, 0.3, { BackgroundTransparency = 0.1 })
		startNow.Activated:Connect(function()
			if not h.started then
				h.started = true
				startNow.Visible = false
				pcall(onPress)
			end
		end)
	end
	function h.destroy()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		if LoadingScreen.current == h then
			LoadingScreen.current = nil
		end
		gui:Destroy()
	end
	-- the bar full; once ready() says so (or after max seconds), to black and gone. Doesn't yield.
	function h.finish(ready: (() -> boolean)?, max: number?)
		if h.finished then
			return
		end
		h.finished = true
		startNow.Visible = false
		h.set(1, "Nearly there")
		task.spawn(function()
			local t0 = os.clock()
			while ready and os.clock() - t0 < (max or 12) do
				local ok, yes = pcall(ready)
				if not ok or yes then
					break
				end
				task.wait(0.05)
			end
			-- (an early track nobody took up: the opening didn't play)
			local m = h.music
			if m and m.Parent and m:GetAttribute("Early") then
				tween(m, 1.2, { Volume = 0 })
				task.delay(1.3, function()
					pcall(m.Destroy, m)
				end)
			end
			tween(black, 0.35, { BackgroundTransparency = 0 })
			task.wait(0.4)
			h.destroy()
		end)
	end
	return h
end

-- works through the steps (yields): the bar moves with each, START NOW cuts the wait short
function LoadingScreen.run(h: any, steps: { any }, opts: any?)
	opts = opts or {}
	local total = 0
	for _, s in steps do
		total += s.weight or 1
	end
	total = math.max(total, 1)
	local began = os.clock()
	local before = 0
	local min, max = opts.min or LoadingScreen.MIN, opts.max or LoadingScreen.MAX
	-- (the bar never waits at the end: with everything done early it fills over what's left of MIN)
	local function show(real: number, text: string?)
		pcall(h.set, if min > 0 then math.min(real, (os.clock() - began) / min) else real, text)
	end
	for _, s in steps do
		local w = s.weight or 1
		show(before / total, s.text)
		local t0 = os.clock()
		while not h.started do
			local ok, fin, part = pcall(s.done, t0)
			if not ok or fin or os.clock() - t0 > (s.max or 10) or os.clock() - began > max then
				break
			end
			show((before + w * math.clamp(tonumber(part) or 0, 0, 0.98)) / total)
			if os.clock() - began > (opts.offer or LoadingScreen.OFFER) then
				pcall(h.offerStart, function() end)
			end
			task.wait(0.1)
		end
		before += w
		show(before / total)
	end
	while not h.started and os.clock() - began < min do
		show(1)
		task.wait(0.05)
	end
	pcall(h.set, 1)
end

-- the figures you're about to see, built out of sight: their body, hair, clothes and weapon become
-- models here (client/FigureReady says how far), so the next screen shows them whole.
-- `make(world)` puts them into a place of its own (it may yield)
function LoadingScreen.figureStep(h: any, make: (Instance) -> (), text: string?, max: number?): any
	local room: any, builtAt = nil, math.huge
	local Ready: any = nil
	pcall(function()
		Ready = require((script.Parent :: any).Parent:FindFirstChild("FigureReady"))
	end)
	return {
		text = text or "Dressing your character",
		weight = 4,
		max = max or 14,
		done = function(): (boolean, number?)
			if not Ready or not h.gui.Parent then
				return true
			end
			if not room then
				local view = Instance.new("ViewportFrame")
				view.Name = "Fitting"
				view.BackgroundTransparency, view.ImageTransparency = 1, 1
				view.Size = UDim2.fromOffset(2, 2)
				view.ZIndex = 1
				view.Parent = h.gui
				room = Instance.new("WorldModel")
				room.Parent = view
				task.spawn(function()
					pcall(make, room)
					builtAt = os.clock()
				end)
			end
			local d, t = 0, 0
			for _, m in room:GetDescendants() do
				if m:IsA("Model") and m:FindFirstChild("Torso") then
					local ok, a, b = pcall(Ready.count, m)
					if ok then
						d, t = d + a, t + b
					end
				end
			end
			return os.clock() - builtAt > 0.3 and d >= t, if t > 0 then d / t else 0
		end,
	}
end

-- black over everything until ready() (or max seconds), then it fades: after the opening, while
-- the title builds (so the old loading words never flash up between them)
function LoadingScreen.curtain(parent: Instance?, ready: () -> boolean, max: number?): any
	local host = parent or playerGui()
	local gui = make("ScreenGui", { Name = "BitLevelingCurtain", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 150 })
	local black = make("Frame", { Name = "Black", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bottom, BorderSizePixel = 0, Active = true }, gui)
	local mark = make("TextLabel", { Name = "Words", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(260, 30), BackgroundTransparency = 1, Text = "One moment", TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 17, TextTransparency = 1 }, black)
	gui.Parent = host
	task.spawn(function()
		local t0 = os.clock()
		local shown = false
		while os.clock() - t0 < (max or 15) do
			local ok, yes = pcall(ready)
			if not ok or yes then
				break
			end
			-- (a quick hand-off is just black; a slow one says what it is)
			if not shown and os.clock() - t0 > 0.8 then
				shown = true
				tween(mark, 0.5, { TextTransparency = 0.3 })
			end
			task.wait(0.05)
		end
		tween(mark, 0.3, { TextTransparency = 1 })
		black.Active = false
		tween(black, 0.6, { BackgroundTransparency = 1 })
		task.wait(0.65)
		gui:Destroy()
	end)
	return gui
end

return LoadingScreen
