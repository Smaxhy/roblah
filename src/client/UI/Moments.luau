--[[
	MOMENTS (BitLeveling): the one stage every big moment of a life is played on. An awakening, a
	rank up, a class or subclass, a title, a rare find: the same five beats, in the moment's own
	colour (docs/GUI.md, Motion):

		cue       0.00 - 0.38   the screen dims and a broken ring gathers, turning, round a point
		hit       0.36 - 0.62   a thin bright line crosses the screen; one ring leaves it
		assemble  0.46 - 1.20   the badge, then the title, the words under it, what you gained
		settle    1.40 -        still and readable: a tap (or its own time) closes it
		exit      0.20          faster than it came

	A tap, a key or a pad's A or B before the settle jumps to it; after it, closes. With reduced
	motion there is a fade to the settled picture and nothing else. Lite effects: no sparks.

		local m = Moments.play(layer, {
			kind = "rank",         (a kind outside Notices.MIDDLE is a small card instead)
			kicker = "RANK UP", title = "B-RANK HUNTER", sub = "Guilds know your name now.",
			color = Color3, badge = function() -> GuiObject,   (drawn in the middle, about 96 px)
			gains = { { text = "+40 Vitality", color? }, ... },  up to four
			hold = 2.4,          closes itself this long after it settles (nil: waits for a tap)
			sound = "rankUp",    a cue of client/UiSounds
			onDone = function() end,
		})
		m.skip()   m.close()   m.alive()
		Moments.busy() -> boolean          one is on the screen
		Moments.build(layer, opts) -> stage     stage.draw(t): the picture at a time (offline shots)
		Moments.burst(parent, color, opts?)     only the hit: the line, the ring, the sparks, over
		                                        something already on the screen (Rank Day, a fight)

	Everything is drawn from frames by one function of time, so any beat can be pictured and an
	interruption never leaves a piece behind. One clock, dropped when the moment ends.
]]

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Notices = require(script.Parent.Parent:WaitForChild("Notices")) :: any

local C, F = Theme.colors, Theme.fonts
local new = Kit.new
local WHITE = Color3.new(1, 1, 1)

local Moments = {}
Moments.SETTLE = 1.4 -- everything is in place
Moments.EXIT = 0.2

local function span(t: number, from: number, to: number): number
	return math.clamp((t - from) / math.max(0.001, to - from), 0, 1)
end
local function out(x: number): number
	return 1 - (1 - x) ^ 3
end
-- up past its size once, and back (one small overshoot)
local function spring(x: number): number
	if x <= 0 then
		return 0
	elseif x >= 1 then
		return 1
	end
	return 1 + (0.09 * math.sin(x * math.pi)) - (1 - x) ^ 3
end

-- the broken ring: three arcs of short bars, each arc tapering from a thick head to a thin tail
local function swirl(parent: Instance, size: number, color: Color3, z: number): (Frame, { Frame })
	local holder = new("Frame", { Name = "Swirl", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = parent })
	local bars = {}
	local arcs = { { 0, 118, 0.5 }, { 140, 86, 0.43 }, { 236, 98, 0.36 } }
	for _, arc in arcs do
		local n = 11
		for i = 0, n - 1 do
			local k = i / (n - 1)
			local a = math.rad(arc[1] + arc[2] * k)
			local r = arc[3]
			local w = size * (0.008 + 0.03 * math.sin(math.pi * k ^ 0.7))
			local bar = new("Frame", {
				Name = "Arc",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r),
				Size = UDim2.fromOffset(math.ceil(2 * math.pi * r * size * (arc[2] / 360) / n) + 3, math.max(2, w)),
				Rotation = math.deg(a) + 90,
				BackgroundColor3 = color:Lerp(WHITE, 0.55 * k),
				BorderSizePixel = 0,
				ZIndex = z,
				Parent = holder,
			}, { Kit.round() })
			table.insert(bars, bar)
		end
	end
	return holder, bars
end

local FADE_ENDS = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1) })

-- the hit: a line across, its glow, a ring, sparks. draw(t) with t from the moment it lands
local function hitParts(parent: Instance, color: Color3, center: UDim2, size: number, z: number, sparks: number)
	local line = new("Frame", { Name = "Line", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, 0, 0, 3), BackgroundColor3 = color:Lerp(WHITE, 0.8), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z + 1, Parent = parent }, { new("UIGradient", { Transparency = FADE_ENDS }) })
	local glow = new("Frame", { Name = "LineGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, 0, 0, 44), BackgroundColor3 = color, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z, Parent = parent }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.7), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(0.58, 0.7), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	local ring = new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = z, Parent = parent }, { Kit.round() })
	local edge = new("UIStroke", { Color = color:Lerp(WHITE, 0.35), Thickness = 5, Transparency = 1, Parent = ring })
	local bits = {}
	local seed = 7
	for i = 1, sparks do
		seed = (seed * 48271) % 2147483647
		local a = (i / sparks) * math.pi * 2 + (seed % 100) / 100 * 0.5
		local far = size * (0.55 + (seed % 37) / 37 * 0.5)
		local s = 4 + seed % 5
		local f = new("Frame", { Name = "Spark", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(s, s), Rotation = 45, BackgroundColor3 = if i % 3 == 0 then WHITE else color, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z, Parent = parent })
		table.insert(bits, { f = f, a = a, far = far })
	end
	local function draw(t: number)
		local grow = out(span(t, 0, 0.16))
		local gone = span(t, 0.12, 0.5)
		local on = t > 0 and t < 0.5
		line.Size = UDim2.new(grow, 0, 0, math.max(1, 3 * (1 - gone)))
		line.BackgroundTransparency = if on then gone else 1
		glow.Size = UDim2.new(grow, 0, 0, 44 * (1 - 0.7 * gone))
		glow.BackgroundTransparency = if on then 0.25 + 0.75 * gone else 1
		local r = out(span(t, 0.02, 0.62))
		local d = size * (0.24 + 1.1 * r)
		ring.Size = UDim2.fromOffset(d, d)
		edge.Thickness = math.max(0.5, 6 * (1 - r))
		edge.Transparency = if t > 0.02 and t < 0.62 then 0.1 + 0.9 * r ^ 1.6 else 1
		for _, b in bits do
			local k = out(span(t, 0.03, 0.75))
			b.f.Position = center + UDim2.fromOffset(math.cos(b.a) * b.far * k, math.sin(b.a) * b.far * k + 26 * k * k)
			b.f.BackgroundTransparency = if t > 0.03 and t < 0.75 then k ^ 2 else 1
		end
	end
	draw(-1)
	return draw
end

-- only the hit, over what is already there
function Moments.burst(parent: Instance, color: Color3, o: any?)
	if Motion.level == "reduced" then
		return
	end
	local opts = o or {}
	local holder = new("Frame", { Name = "Burst", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = opts.z or 60, Parent = parent })
	local draw = hitParts(holder, color, opts.at or UDim2.fromScale(0.5, 0.5), opts.size or 260, opts.z or 60, if Motion.level == "lite" then 0 else opts.sparks or 14)
	local t = 0
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function(dt)
		t += dt
		if t > 0.8 or not Kit.alive(holder) then
			conn:Disconnect()
			if Kit.alive(holder) then
				holder:Destroy()
			end
			return
		end
		draw(t)
	end)
end

function Moments.build(layer: Instance, o: any): any
	local color: Color3 = o.color or C.accent
	local z = o.zIndex or 70
	local w, h = 1280, 720
	pcall(function()
		local a = (layer :: any).AbsoluteSize
		if a.X > 1 then
			w, h = a.X, a.Y
		end
	end)
	local narrow = w < 700
	local size = math.clamp(math.min(w, h) * 0.46, 170, 300) -- the ring's width
	local root = new("TextButton", { Name = "MomentStage", AutoButtonColor = false, Text = "", Active = true, BackgroundColor3 = C.shade, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 160), Position = UDim2.fromOffset(0, -80), ZIndex = z, Parent = layer })
	root:SetAttribute("Moment", o.kind or o.kicker)
	local center = UDim2.new(0.5, 0, 0.42, 0)
	local ring, bars = swirl(root, size, color, z + 1)
	ring.Position = center
	local ringScale = new("UIScale", { Parent = ring })
	local drawHit = hitParts(root, color, center, size, z + 1, if Motion.level == "full" then 12 else 0)
	-- a soft disc of the colour behind the badge, so its silhouette stands off the dark
	local halo = new("Frame", { Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(size * 0.62, size * 0.62), BackgroundColor3 = C.panel:Lerp(color, 0.18), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z + 2, Parent = root }, { Kit.round() })
	local haloEdge = new("UIStroke", { Color = color, Thickness = 1.5, Transparency = 1, Parent = halo })
	local badgeAt = new("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(size * 0.5, size * 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = z + 3, Parent = root })
	local badgeScale = new("UIScale", { Parent = badgeAt })
	local made = o.badge and o.badge(math.floor(size * 0.42))
	if made then
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.Position = UDim2.fromScale(0.5, 0.5)
		made.Parent = badgeAt
		for _, d in made:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex += z + 3
			end
		end
		made.ZIndex = z + 3
	end
	-- the words, a column under the ring
	local words = new("Frame", { Name = "Words", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = center + UDim2.fromOffset(0, size * 0.36), Size = UDim2.new(1, -40, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = z + 3, Parent = root }, {
		new("UISizeConstraint", { MaxSize = Vector2.new(560, 1000) }),
		Kit.list(6, nil, Enum.HorizontalAlignment.Center),
	})
	local function line(name: string, order: number, text: string?, face: Font, px: number, tone: Color3): any
		if not text or text == "" then
			return nil
		end
		local t = Kit.text({ Name = name, Text = text, FontFace = face, TextSize = px, TextColor3 = tone, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = order, ZIndex = z + 3, TextTransparency = 1, Parent = words })
		return t
	end
	local kicker = line("Kicker", 1, o.kicker and string.upper(o.kicker), F.display, 14, color:Lerp(WHITE, 0.25))
	local title = line("Title", 2, o.title, F.title, if narrow then 30 else 40, C.text)
	local sub = line("Sub", 3, o.sub, F.ui, if narrow then 14 else 16, C.sub)
	local gains = {}
	if o.gains and #o.gains > 0 then
		local row = new("Frame", { Name = "Gains", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, ZIndex = z + 3, Parent = words }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Wraps = true, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			Kit.padding(8, 0, 0, 0),
		})
		for i, g in o.gains do
			if i > 4 then
				break
			end
			local c = new("TextLabel", { Name = "Gain", BackgroundColor3 = C.panelHi, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.X, Text = g.text, FontFace = F.display, TextSize = 14, TextColor3 = g.color or C.text, TextTransparency = 1, LayoutOrder = i, ZIndex = z + 3, Parent = row }, { Kit.corner(8), Kit.padding(0, 12, 0, 12) })
			table.insert(gains, c)
		end
	end
	-- (above the one line an answer takes at the foot of the screen)
	local hint = new("TextLabel", { Name = "Hint", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -142), Size = UDim2.new(1, -40, 0, 18), Text = "Tap to go on", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.faint, TextTransparency = 1, ZIndex = z + 3, Parent = root })

	local stage: any = { root = root, size = size }
	-- the picture `t` seconds in; `leave` (0..1): how far it has gone
	function stage.draw(t: number, leave: number?)
		local g = leave or 0
		local reduced = Motion.level == "reduced"
		if reduced then
			t = if t < 0.2 then Moments.SETTLE else math.max(t, Moments.SETTLE)
		end
		root.BackgroundTransparency = 1 - (0.95 * span(t, 0, 0.3)) * (1 - g)
		-- cue
		local c = span(t, 0, 0.42)
		ringScale.Scale = 0.3 + 0.75 * out(c)
		ring.Rotation = -150 + 200 * out(span(t, 0, 0.9))
		local ringAlpha = if t < 0.42 then 1 - out(span(t, 0, 0.16)) else span(t, 0.42, 0.85)
		for _, b in bars do
			b.BackgroundTransparency = math.max(ringAlpha, g)
		end
		-- hit
		drawHit(if reduced then -1 else t - 0.36)
		-- assemble
		local b = span(t, 0.44, 0.78)
		badgeAt.Visible = b > 0 and g < 0.98
		badgeScale.Scale = math.max(0.01, (0.55 + 0.45 * spring(b)) * (1 - 0.2 * g))
		halo.Size = UDim2.fromOffset(size * 0.62 * (0.6 + 0.4 * spring(b)), size * 0.62 * (0.6 + 0.4 * spring(b)))
		halo.BackgroundTransparency = math.max(1 - b, g)
		haloEdge.Transparency = math.max(1 - 0.65 * b, g)
		local rise = 14 * (1 - out(span(t, 0.6, 0.95)))
		words.Position = center + UDim2.fromOffset(0, size * 0.36 + rise + 6 * g)
		local function show(l: any, from: number)
			if l then
				l.TextTransparency = math.max(1 - span(t, from, from + 0.22), g)
			end
		end
		show(kicker, 0.6)
		show(title, 0.68)
		show(sub, 0.82)
		for i, l in gains do
			show(l, 0.94 + i * 0.07)
			l.BackgroundTransparency = l.TextTransparency
		end
		hint.TextTransparency = math.max(1 - span(t, Moments.SETTLE + 0.5, Moments.SETTLE + 0.9), g)
		if g > 0.6 then
			badgeAt.Visible = false
		end
	end
	stage.draw(0)
	return stage
end

local queue: { any } = {}
local showing: any = nil

function Moments.busy(): boolean
	return showing ~= nil
end
-- (whatever only tells you something waits till the moment is over)
Notices.busyWhen("moment", Moments.busy)

local run: (any) -> ()
local function nextUp()
	showing = nil
	local q = table.remove(queue, 1)
	if q then
		run(q)
	end
end

run = function(m: any)
	if not Kit.alive(m.layer) then
		nextUp()
		return
	end
	Notices.aside() -- (a card that is up lay right over the badge: it comes back after)
	local stage = Moments.build(m.layer, m.o)
	m.stage = stage
	showing = m
	local t, leaving = 0, nil :: number?
	local conns: { RBXScriptConnection } = {}
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		for _, c in conns do
			c:Disconnect()
		end
		if Kit.alive(stage.root) then
			stage.root:Destroy()
		end
		if m.o.onDone then
			task.spawn(m.o.onDone)
		end
		nextUp()
	end
	function m.skip()
		t = math.max(t, Moments.SETTLE)
	end
	function m.close()
		if not leaving then
			leaving = 0
		end
	end
	local function press()
		if t < Moments.SETTLE - 0.05 then
			m.skip()
		else
			m.close()
		end
	end
	stage.root.Activated:Connect(press)
	pcall(function()
		table.insert(conns, UserInputService.InputBegan:Connect(function(input: InputObject)
			local k = input.KeyCode
			if k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.ButtonB then
				press()
			end
		end))
	end)
	local hitSaid = false
	table.insert(conns, RunService.Heartbeat:Connect(function(dt: number)
		if not Kit.alive(stage.root) then
			finish()
			return
		end
		t += math.min(dt, 0.1)
		if not hitSaid and t >= 0.36 then
			hitSaid = true
			if m.o.sound then
				Motion.sound(m.o.sound)
			end
			Motion.haptic("land")
		end
		if m.o.hold and not leaving and t > Moments.SETTLE + m.o.hold then
			leaving = 0
		end
		if leaving then
			leaving += dt / Moments.EXIT
			if leaving >= 1 then
				finish()
				return
			end
		end
		stage.draw(t, leaving)
	end))
end

function Moments.play(layer: Instance, o: any): any
	-- (the middle of the screen is for five things: client/Notices.MIDDLE. Anything else that
	-- names itself is a small card in the one queue)
	if o.kind and not Notices.middle(o.kind) then
		Notices.send({ title = o.title, text = o.sub or o.kicker or "", tone = "good", color = o.color, icon = "misc.star", level = "important", sound = o.sound, key = "moment|" .. tostring(o.kind) .. "|" .. tostring(o.title) })
		local none = function() end
		return { layer = layer, o = o, skip = none, close = none, alive = function() return false end }
	end
	local m: any = { layer = layer, o = o }
	function m.alive(): boolean
		return showing == m or table.find(queue, m) ~= nil
	end
	m.skip = function() end
	m.close = function()
		local at = table.find(queue, m)
		if at then
			table.remove(queue, at)
		end
	end
	if showing then
		-- (two at once wait their turn; never a third of the same kind)
		if #queue < 3 then
			table.insert(queue, m)
		end
	else
		run(m)
	end
	return m
end

return Moments
