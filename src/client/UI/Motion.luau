--[[
	MOTION: how the menus move and answer you. The feel of every button, card, sheet and number
	lives here, so they all move the same way and all let go the same way.

		Motion.configure(settings)        the player's settings: motion = "reduced", vfx = "lite"
		Motion.level                      "full" | "lite" (shorter and fewer) | "reduced" (no idle
		                                  loops, rolls, sweeps, ripples or shakes: changes land at once)
		Motion.onLevel(fn) -> stop        told when the level changes
		Motion.tween(inst, t, props, style?, dir?, delay?)   a tween that honours the level
		Motion.loop(inst, t, props, style?) -> handle        an idle loop (a breathing glow, a pulse):
		                                  there and back forever on TweenService, so no Lua runs per
		                                  frame; none under reduced motion. handle:stop()
		Motion.onClock(fn) -> stop        the one shared per-frame clock (it only runs while someone
		                                  holds it: a button being held down)

	A BUTTON
		Motion.attach(button, opts)       light under the pointer (never a change of size or place:
		                                  tests/hover_check), a press squash, a ripple, a
		                                  focus ring for gamepads and keys (GuiService selection), and
		                                  a click by kind (opts.sound: "confirm" | "back" | "danger")
		Motion.setEnabled(button, on)     a disabled button doesn't lift, and says "no" when pressed
		Motion.setLoading(button, on)     a spinner; presses are dropped while it spins
		Motion.run(button, fn, opts?)     runs a press's handler once: a second press while it runs is
		                                  dropped (no double submit), a slow one spins
		Motion.setPressed(button, on)     a key or a pad pressing it: the same squash
		Motion.dim(button, on)            a shade over it (the choices you didn't make)
		Motion.stateOf(button)            what it's doing (tests read this)

	NUMBERS AND MOMENTS
		Motion.odometer(props) -> o       digits that roll like an odometer: o:set(26, true); o.text
		Motion.pop(inst, from?)           a soft pop (a new age landing)
		Motion.bump(inst)                 a badge's count changed
		Motion.pulse(inst, beats?)        a few beats of attention (something new)
		Motion.sweep(frame, color?)       a band of light across a frame (a year passing)
		Motion.slideIn(view, delay, dx?)  a line of the year report arriving
		Motion.enter(panel) / exit(panel) a sheet or a prompt opening and closing: a quick scale
		Motion.haptic(kind)               a tap on a phone or a pad that can (guarded)
		Motion.sound(name)                a UI cue (client/UiSounds)

	Cheap on purpose: everything is TweenService, idle loops are looped tweens, the clock runs only
	while something is held, and every tween, loop and connection a button owns is let go when the
	button is destroyed.
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)

local Motion = {}

-- ── how much moves ──────────────────────────────────────────────────────────
Motion.level = "full" :: string
local levelListeners = {}

function Motion.configure(settings: any?)
	local s = if type(settings) == "table" then settings else {}
	local level = if s.motion == "reduced" then "reduced" elseif s.vfx == "lite" then "lite" else "full"
	if level == Motion.level then
		return
	end
	Motion.level = level
	for _, fn in table.clone(levelListeners) do
		pcall(fn, level)
	end
end

function Motion.onLevel(fn: (string) -> ()): () -> ()
	table.insert(levelListeners, fn)
	return function()
		local at = table.find(levelListeners, fn)
		if at then
			table.remove(levelListeners, at)
		end
	end
end

function Motion.reduced(): boolean
	return Motion.level == "reduced"
end

-- a duration at this level: movement (scale, position, size) goes at once under reduced motion;
-- fades stay, short
function Motion.time(t: number, move: boolean?): number
	if Motion.level == "reduced" then
		return if move then 0 else math.min(t, 0.1)
	elseif Motion.level == "lite" then
		return t * (if move then 0.6 else 0.8)
	end
	return t
end

local MOVES = { Scale = true, Position = true, Size = true, Rotation = true, Offset = true, CanvasPosition = true, PaddingLeft = true, PaddingRight = true, PaddingTop = true }
local function moves(props): boolean
	for k in props do
		if MOVES[k] then
			return true
		end
	end
	return false
end

function Motion.tween(inst: Instance, t: number, props: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, delay: number?): Tween
	local d = Motion.time(t, moves(props))
	local wait = if delay and delay > 0 then Motion.time(delay, true) else 0
	local tw = TweenService:Create(inst, TweenInfo.new(d, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, wait), props)
	tw:Play()
	return tw
end

-- ── idle loops ──────────────────────────────────────────────────────────────
-- (counted, so a test can see that an idle screen keeps none it shouldn't, and that a destroyed
-- button took its own with it)
local loops = {}
local loopCount = 0

function Motion.loop(inst: Instance, t: number, props: any, style: Enum.EasingStyle?, reverses: boolean?): any
	if Motion.level == "reduced" then
		return nil
	end
	local period = if Motion.level == "lite" then t * 1.3 else t
	local tw = TweenService:Create(inst, TweenInfo.new(period, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, reverses ~= false), props)
	local handle = { tween = tw }
	function handle.stop()
		if loops[handle] then
			loops[handle] = nil
			loopCount -= 1
		end
		pcall(function()
			tw:Cancel()
		end)
	end
	loops[handle] = true
	loopCount += 1
	tw:Play()
	return handle
end

function Motion.loopCount(): number
	return loopCount
end

-- ── the one shared clock ────────────────────────────────────────────────────
local subs = {}
local nsubs = 0
local clockConn: RBXScriptConnection? = nil

function Motion.onClock(fn: (number) -> ()): () -> ()
	local key = {}
	subs[key] = fn
	nsubs += 1
	if not clockConn then
		clockConn = RunService.Heartbeat:Connect(function(dt)
			for k, f in subs do
				local ok, err = pcall(f, dt)
				if not ok then
					subs[k] = nil
					nsubs -= 1
					warn("[Motion] " .. tostring(err))
				end
			end
			if nsubs <= 0 and clockConn then
				clockConn:Disconnect()
				clockConn = nil
			end
		end)
	end
	local stopped = false
	return function()
		if stopped then
			return
		end
		stopped = true
		if subs[key] then
			subs[key] = nil
			nsubs -= 1
		end
		if nsubs <= 0 and clockConn then
			clockConn:Disconnect()
			clockConn = nil
		end
	end
end

function Motion.clockRunning(): boolean
	return clockConn ~= nil
end

-- ── small builders (Motion can't use Kit: Kit uses Motion) ──────────────────
local function make(className: string, props: any): any
	local inst: any = Instance.new(className)
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

-- the UIScale a thing moves by (one per object: a second UIScale would be ignored)
function Motion.scaleOf(inst: Instance): UIScale
	local own = inst:FindFirstChild("Motion")
	if own and own:IsA("UIScale") then
		return own
	end
	local any = inst:FindFirstChildOfClass("UIScale")
	if any then
		return any
	end
	return make("UIScale", { Name = "Motion", Parent = inst })
end

local function touchOnly(): boolean
	local ok, yes = pcall(function()
		return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	end)
	return ok and yes == true
end
Motion.touchOnly = touchOnly

-- a layer over a button for its ripples, its shade and its spinner, kept on the button's real
-- edges whatever padding it has (in a Folder, so the button's own list layout leaves it be)
local function fitToEdges(owner: GuiObject, holder: GuiObject)
	local pad = owner:FindFirstChildOfClass("UIPadding")
	local l = if pad then pad.PaddingLeft.Offset else 0
	local r = if pad then pad.PaddingRight.Offset else 0
	local t = if pad then pad.PaddingTop.Offset else 0
	local b = if pad then pad.PaddingBottom.Offset else 0
	holder.Position = UDim2.fromOffset(-l, -t)
	holder.Size = UDim2.new(1, l + r, 1, t + b)
end

local function layerOf(owner: GuiObject, name: string, clips: boolean): Frame
	local folder = owner:FindFirstChild("MotionLayer")
	if not folder then
		folder = make("Folder", { Name = "MotionLayer", Parent = owner })
	end
	local holder = (folder :: any):FindFirstChild(name)
	if not holder then
		holder = make("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = clips,
			ZIndex = owner.ZIndex + 1,
			Parent = folder,
		})
	end
	fitToEdges(owner, holder)
	return holder
end

-- (a delayed clean-up can land after whatever held it is gone)
local function gone(inst: Instance)
	pcall(function()
		if inst.Parent then
			inst:Destroy()
		end
	end)
end

local function cornerOf(owner: Instance): UDim
	local c = owner:FindFirstChildOfClass("UICorner")
	return if c then c.CornerRadius else UDim.new(0, 4)
end

-- ── sound and touch ─────────────────────────────────────────────────────────
local UiSounds: any = nil
function Motion.sound(name: string, opts: any?)
	if UiSounds == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any).Parent:FindFirstChild("UiSounds"))
		end)
		UiSounds = if ok and type(m) == "table" then m else false
	end
	if UiSounds then
		pcall(UiSounds.play, name, opts)
	end
end

local HAPTIC = { tap = 0.22, step = 0.4, land = 0.55, deny = 0.3 }
local hapticBroken = false
Motion.haptics = 0 -- (tests read it)
function Motion.haptic(kind: string)
	if hapticBroken then
		return
	end
	local ok = pcall(function()
		local Haptic = game:GetService("HapticService")
		local last = UserInputService:GetLastInputType()
		local target = nil
		if last == Enum.UserInputType.Touch then
			target = last
		elseif string.sub(last.Name, 1, 7) == "Gamepad" then
			target = last
		end
		if not target or not Haptic:IsVibrationSupported(target) then
			return
		end
		local motor = Enum.VibrationMotor.Small
		if not Haptic:IsMotorSupported(target, motor) then
			motor = Enum.VibrationMotor.Large
			if not Haptic:IsMotorSupported(target, motor) then
				return
			end
		end
		local strength = HAPTIC[kind] or 0.25
		Haptic:SetMotor(target, motor, strength)
		Motion.haptics += 1
		task.delay(0.04 + strength * 0.1, function()
			pcall(function()
				Haptic:SetMotor(target, motor, 0)
			end)
		end)
	end)
	if not ok then
		hapticBroken = true -- (a place or a device without it: stop asking)
	end
end

-- ── buttons ─────────────────────────────────────────────────────────────────
local records = setmetatable({}, { __mode = "k" })
Motion.live = 0 -- buttons with motion that haven't been destroyed yet (tests read it)

local PRESS = 0.95

-- the gamepad and keyboard focus ring (GuiService draws it over whatever is selected)
local ringTemplate: Frame? = nil
local ringColor: Color3? = nil
local function focusRing(): Frame
	local color = Theme.colors.accentHi
	if ringTemplate and ringColor == color then
		return ringTemplate
	end
	ringColor = color
	ringTemplate = make("Frame", {
		Name = "FocusRing",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-4, -4),
		Size = UDim2.new(1, 8, 1, 8),
	})
	make("UIStroke", { Color = color, Thickness = 2.5, Transparency = 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = ringTemplate })
	make("UICorner", { CornerRadius = Theme.round(8), Parent = ringTemplate })
	return ringTemplate :: Frame
end

-- (a press moves every button's edges the same few pixels, whatever its size: 5% of a small one, 1%
-- of a row as wide as the page, nothing of a scrim)
local function bySize(rec, k: number, px: number): number
	local w = 0
	pcall(function()
		w = rec.button.AbsoluteSize.X
	end)
	if w <= 0 then
		return k
	end
	local most = px * 2 / w
	return 1 + math.clamp(k - 1, -most, most)
end
-- IS IT IN A ROW? A UIScale counts for a layout: a button that grows in a list, a grid or a frame
-- that fits what it holds pushes everything after it aside (the owner: "menu breaks and shifts when
-- u hover over"). Those keep their size and light up instead; so does one that isn't held by its
-- middle, which would grow away to one side.
local function inRow(inst: any): boolean
	local row = false
	pcall(function()
		local parent = inst.Parent
		row = parent:FindFirstChildWhichIsA("UILayout") ~= nil or (parent:IsA("GuiObject") and parent.AutomaticSize ~= Enum.AutomaticSize.None)
	end)
	return row
end
Motion.inRow = inRow
local function steady(rec): boolean
	if inRow(rec.button) then
		return true
	end
	local middle = false
	pcall(function()
		local at = rec.button.AnchorPoint
		middle = math.abs(at.X - 0.5) < 0.01 and math.abs(at.Y - 0.5) < 0.01
	end)
	return not middle
end
local function target(rec): number
	if not rec.enabled or rec.loading or steady(rec) then
		return 1
	end
	if rec.pressed then
		return bySize(rec, rec.opts.press or PRESS, 4)
	end
	return 1 -- (nothing moves or grows under the mouse, anywhere: it lights up. tests/hover_check)
end

local function settle(rec, t: number?, style: Enum.EasingStyle?)
	if rec.cleaned or not rec.scale.Parent then
		return
	end
	Motion.tween(rec.scale, t or 0.12, { Scale = target(rec) }, style or Enum.EasingStyle.Quad)
	-- (it answers with light: brighter under the pointer; one that keeps its size when it is pressed,
	-- darker then. opts.light = false: it lights itself)
	local want = if not rec.enabled or rec.loading or rec.opts.light == false then nil elseif rec.pressed then (if steady(rec) then "down" else nil) elseif rec.hover or rec.focused then "up" else nil
	if want == rec.lit or (want == nil and not rec.light) then
		return
	end
	rec.lit = want
	pcall(function()
		if not rec.light then
			if rec.button.AutomaticSize ~= Enum.AutomaticSize.None then
				return
			end
			local layer = layerOf(rec.button, "Light", false)
			rec.light = make("Frame", { Name = "Glow", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = layer.ZIndex, Parent = layer })
			make("UICorner", { CornerRadius = cornerOf(rec.button), Parent = rec.light })
		end
		if want then
			rec.light.BackgroundColor3 = if want == "down" then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
		end
		Motion.tween(rec.light, t or 0.12, { BackgroundTransparency = if want == "down" then 0.86 elseif want == "up" then 0.92 else 1 })
	end)
end

local function cleanup(rec)
	if rec.cleaned then
		return
	end
	rec.cleaned = true
	Motion.live -= 1
	for _, h in table.clone(rec.loops) do
		pcall(h.stop)
	end
	table.clear(rec.loops)
	for _, c in rec.conns do
		pcall(function()
			c:Disconnect()
		end)
	end
	table.clear(rec.conns)
	if rec.stopClock then
		rec.stopClock()
		rec.stopClock = nil
	end
end

-- a loop that belongs to a button: stopped with it, and when it's destroyed
function Motion.own(button: Instance, handle: any)
	local rec = records[button]
	if rec and handle then
		table.insert(rec.loops, handle)
		-- (stopped early, it leaves the button's list: a button that changes moods all life long
		-- doesn't collect them)
		local stop = handle.stop
		handle.stop = function()
			local at = table.find(rec.loops, handle)
			if at then
				table.remove(rec.loops, at)
			end
			stop()
		end
	end
	return handle
end

function Motion.attach(button: GuiButton, opts: any?): any
	local existing = records[button]
	if existing then
		for k, v in opts or {} do
			existing.opts[k] = v
		end
		return existing
	end
	local o = opts or {}
	local rec = {
		button = button,
		opts = o,
		scale = o.scale or Motion.scaleOf(button),
		hover = false,
		pressed = false,
		focused = false,
		enabled = true,
		loading = false,
		running = false,
		runs = 0,
		dropped = 0,
		ripples = 0,
		lastPress = -1,
		coolUntil = 0,
		conns = {},
		loops = {},
		cleaned = false,
		ring = false,
	}
	records[button] = rec
	Motion.live += 1
	if o.sound then
		button:SetAttribute("UiKind", o.sound)
	end
	local b: any = button
	local function on(signal: any, fn)
		table.insert(rec.conns, signal:Connect(fn))
	end
	local function pressAt(pos: any)
		if not rec.enabled or rec.loading or rec.pressed then
			return
		end
		rec.pressed = true
		rec.lastPress = os.clock()
		settle(rec, 0.07)
		if o.ripple ~= false then
			Motion.ripple(button, pos)
		end
	end
	rec.pressAt = pressAt
	local function release()
		if rec.pressed then
			rec.pressed = false
			-- back up with a little overshoot: the press lands
			settle(rec, 0.24, Enum.EasingStyle.Back)
		end
	end
	on(b.MouseEnter, function()
		if touchOnly() then
			return -- (a phone's tap sends it too: no lift that stays behind)
		end
		rec.hover = true
		settle(rec, 0.16, Enum.EasingStyle.Back)
		if o.onHover then
			o.onHover(true)
		end
	end)
	on(b.MouseLeave, function()
		rec.hover = false
		rec.pressed = false
		settle(rec, 0.14)
		if o.onHover then
			o.onHover(false)
		end
	end)
	on(b.InputBegan, function(input: any)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			pressAt(input.Position)
			if kind == Enum.UserInputType.Touch and rec.enabled then
				Motion.haptic("tap")
			end
		end
	end)
	on(b.InputEnded, function(input: any)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			release()
		end
	end)
	-- (both fire for one click; whichever comes first presses, the other is ignored)
	on(b.MouseButton1Down, function()
		pressAt(nil)
	end)
	on(b.MouseButton1Up, release)
	on(b.SelectionGained, function()
		rec.focused = true
		settle(rec, 0.16, Enum.EasingStyle.Back)
	end)
	on(b.SelectionLost, function()
		rec.focused = false
		settle(rec, 0.14)
	end)
	on(b.Activated, function()
		-- pressed by a key or a pad (no pointer went down): the same squash, from the middle
		if rec.enabled and not rec.loading and os.clock() - rec.lastPress > 0.4 then
			Motion.setPressed(button, true)
			task.delay(0.08, function()
				Motion.setPressed(button, false)
			end)
		end
	end)
	on(b.Destroying, function()
		cleanup(rec)
	end)
	if o.focusRing ~= false then
		rec.ring = pcall(function()
			b.SelectionImageObject = focusRing()
		end)
	end
	return rec
end

-- (client/UiSounds) a button that was made without UI/Motion gets it as it is first pointed at, and
-- answers this very press. A box as big as the screen (a scrim) stays still.
function Motion.wake(button: GuiButton, kind: string, input: any?)
	if records[button] then
		return
	end
	local rec = Motion.attach(button)
	if kind == "press" then
		rec.pressAt(input and input.Position)
		if input and input.UserInputType == Enum.UserInputType.Touch then
			Motion.haptic("tap")
		end
	elseif kind == "hover" then
		if not touchOnly() then
			rec.hover = true
			settle(rec, 0.16, Enum.EasingStyle.Back)
		end
	else
		rec.focused = true
		settle(rec, 0.16, Enum.EasingStyle.Back)
	end
end

function Motion.stateOf(button: Instance): any
	local rec = records[button]
	if not rec then
		return nil
	end
	-- (a destroyed button's attributes may not be readable any more)
	local okKind, kind = pcall(function()
		return button:GetAttribute("UiKind")
	end)
	return {
		hover = rec.hover,
		pressed = rec.pressed,
		focused = rec.focused,
		enabled = rec.enabled,
		loading = rec.loading,
		running = rec.running,
		dropped = rec.dropped,
		lit = rec.lit,
		ripples = rec.ripples,
		loops = #rec.loops,
		cleaned = rec.cleaned,
		ring = rec.ring,
		scale = rec.scale,
		target = target(rec),
		kind = if okKind then kind else rec.opts.sound,
	}
end

function Motion.setPressed(button: Instance, on: boolean)
	local rec = records[button]
	if not rec or rec.cleaned then
		return
	end
	if on then
		if not rec.enabled or rec.loading then
			return
		end
		rec.pressed = true
		settle(rec, 0.07)
	elseif rec.pressed then
		rec.pressed = false
		settle(rec, 0.24, Enum.EasingStyle.Back)
	end
end

function Motion.setEnabled(button: Instance, on: boolean)
	local rec = records[button] or Motion.attach(button :: any)
	if rec.enabled == on then
		return
	end
	rec.enabled = on
	-- (client/UiSounds: a disabled button says "no" when pressed)
	button:SetAttribute("Disabled", if on then nil else true)
	if not on then
		rec.pressed = false
	end
	settle(rec, 0.12)
end

-- a ring spinning beside the label; presses are dropped while it spins
function Motion.setLoading(button: Instance, on: boolean)
	local rec = records[button] or Motion.attach(button :: any)
	if rec.loading == on or rec.cleaned then
		return
	end
	rec.loading = on
	local owner = button :: any
	if on then
		local layer = layerOf(owner, "Busy", false)
		local spin = make("Frame", {
			Name = "Spinner",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			ZIndex = owner.ZIndex + 2,
			Parent = layer,
		})
		make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = spin })
		local ring = make("UIStroke", { Color = if owner:IsA("TextButton") then owner.TextColor3 else Theme.colors.text, Thickness = 2, Parent = spin })
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.85), NumberSequenceKeypoint.new(1, 1) }), Parent = ring })
		if Motion.level ~= "reduced" then
			local tw = TweenService:Create(spin, TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false), { Rotation = 360 })
			local handle = { tween = tw }
			function handle.stop()
				if loops[handle] then
					loops[handle] = nil
					loopCount -= 1
				end
				pcall(function()
					tw:Cancel()
				end)
			end
			loops[handle] = true
			loopCount += 1
			tw:Play()
			rec.spinLoop = handle
			table.insert(rec.loops, handle)
		end
		rec.restText = if owner:IsA("TextButton") then owner.TextTransparency else nil
		if rec.restText then
			owner.TextTransparency = math.max(rec.restText, 0.45)
		end
	else
		if rec.spinLoop then
			rec.spinLoop.stop()
			local at = table.find(rec.loops, rec.spinLoop)
			if at then
				table.remove(rec.loops, at)
			end
			rec.spinLoop = nil
		end
		local folder = owner:FindFirstChild("MotionLayer")
		local layer = folder and folder:FindFirstChild("Busy")
		if layer then
			layer:Destroy()
		end
		if rec.restText ~= nil and owner:IsA("TextButton") then
			owner.TextTransparency = rec.restText
		end
		rec.restText = nil
	end
	settle(rec, 0.1)
end

-- runs a press's handler once. A press that comes while it runs (or in its short cool-down) is
-- dropped: no double submit. One that takes a while spins; one that never comes back lets go after
-- opts.timeout seconds. An error still surfaces (after the button is let go).
function Motion.run(button: Instance, fn: () -> (), opts: any?): boolean
	local rec = records[button] or Motion.attach(button :: any)
	if rec.running or rec.loading or os.clock() < rec.coolUntil then
		rec.dropped += 1
		return false
	end
	local o = opts or {}
	rec.running = true
	rec.runs += 1
	local token = rec.runs
	local spun = false
	task.delay(o.spinAfter or 0.18, function()
		if rec.running and rec.runs == token and not rec.cleaned then
			spun = true
			Motion.setLoading(button, true)
		end
	end)
	task.delay(o.timeout or 10, function()
		if rec.running and rec.runs == token then
			rec.running = false
			if spun then
				Motion.setLoading(button, false)
			end
		end
	end)
	local ok, err = pcall(fn)
	if rec.runs == token and rec.running then
		rec.running = false
		rec.coolUntil = os.clock() + (o.cooldown or 0)
		if spun then
			Motion.setLoading(button, false)
		end
	end
	if not ok then
		error(err, 0)
	end
	return true
end

-- a shade over a button (a choice you didn't make, while the one you did is answered)
function Motion.dim(button: Instance, on: boolean)
	local owner = button :: any
	local layer = layerOf(owner, "Shade", false)
	local shade = layer:FindFirstChild("Dim")
	if not shade then
		shade = make("Frame", {
			Name = "Dim",
			BackgroundColor3 = Theme.colors.shade,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = owner.ZIndex + 3,
			Parent = layer,
		})
		make("UICorner", { CornerRadius = cornerOf(owner), Parent = shade })
	end
	Motion.tween(shade, 0.16, { BackgroundTransparency = if on then 0.42 else 1 })
end

-- a circle of light from where it was pressed (the middle, for a key or a pad)
function Motion.ripple(button: Instance, at: any?, color: Color3?)
	if Motion.level == "reduced" then
		return
	end
	local owner = button :: any
	local size, pos = owner.AbsoluteSize, owner.AbsolutePosition
	local w, h = size.X, size.Y
	if w <= 0 or h <= 0 then
		return
	end
	local layer = layerOf(owner, "Ripples", true)
	if #layer:GetChildren() >= 3 then
		return
	end
	local rec = records[button]
	if rec then
		rec.ripples += 1
	end
	local lx, ly = w / 2, h / 2
	if at and typeof(at) ~= "nil" then
		local ax, ay = (at :: any).X - pos.X, (at :: any).Y - pos.Y
		if ax >= -4 and ax <= w + 4 and ay >= -4 and ay <= h + 4 then
			lx, ly = math.clamp(ax, 0, w), math.clamp(ay, 0, h)
		end
	end
	-- (in scale units, so the column's UIScale doesn't throw it off; a circle on screen)
	local reach = 2 * math.sqrt(math.max(lx, w - lx) ^ 2 + math.max(ly, h - ly) ^ 2)
	local dot = make("Frame", {
		Name = "Ripple",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(lx / w, ly / h),
		Size = UDim2.fromScale(0.05 * h / w, 0.05),
		BackgroundColor3 = color or Color3.new(1, 1, 1),
		BackgroundTransparency = 0.66,
		BorderSizePixel = 0,
		ZIndex = layer.ZIndex,
		Parent = layer,
	})
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
	local t = if Motion.level == "lite" then 0.32 else 0.5
	TweenService:Create(dot, TweenInfo.new(t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.fromScale(reach / w, reach / h), BackgroundTransparency = 1 }):Play()
	task.delay(t + 0.05, function()
		gone(dot)
	end)
end

-- ── moments ─────────────────────────────────────────────────────────────────
-- a soft pop: up a little, then back with a bounce
function Motion.pop(inst: Instance, from: number?)
	if Motion.level == "reduced" or inRow(inst) then
		return -- (in a row it would push its neighbours)
	end
	local rec = records[inst]
	local s = if rec then rec.scale else Motion.scaleOf(inst)
	local rest = if rec then target(rec) else 1
	s.Scale = rest * (from or 1.16)
	Motion.tween(s, 0.34, { Scale = rest }, Enum.EasingStyle.Back)
end

function Motion.bump(inst: Instance)
	Motion.pop(inst, 1.3)
end

-- a few beats of attention, then still
function Motion.pulse(inst: Instance, beats: number?)
	if Motion.level == "reduced" or inRow(inst) then
		return
	end
	local s = Motion.scaleOf(inst)
	s.Scale = 1
	local n = math.max(1, beats or 3)
	local tw = TweenService:Create(s, TweenInfo.new(Motion.time(0.28, true), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, n - 1, true), { Scale = 1.22 })
	tw:Play()
	return tw
end

-- a band of light across a frame, left to right
function Motion.sweep(frame: Instance, color: Color3?, duration: number?)
	if Motion.level == "reduced" then
		return
	end
	local owner = frame :: any
	local layer = layerOf(owner, "Sweep", true)
	local band = make("Frame", {
		Name = "Light",
		BackgroundColor3 = color or Color3.new(1, 1, 1),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(-0.45, 0),
		Size = UDim2.fromScale(0.45, 1),
		ZIndex = owner.ZIndex + 6,
		Parent = layer,
	})
	layer.ZIndex = owner.ZIndex + 6
	make("UIGradient", {
		Rotation = 0,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.74),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = band,
	})
	local t = Motion.time(duration or 0.75, false)
	TweenService:Create(band, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = UDim2.fromScale(1.05, 0) }):Play()
	task.delay(t + 0.05, function()
		gone(band)
	end)
end

-- WHERE A SLIDE ENDS. A page picked again while it still slides was measured half way: its words kept that
-- half fade for good, and its padding stayed a few pixels out, more with every fast press. So what a
-- thing comes to rest at is remembered while it moves, and the next slide ends there too.
local resting: { [any]: any } = {}
local function restOf(d: any, key: string): any
	local r = resting[d]
	return if r and r[key] ~= nil then r[key] else d[key]
end
local function moving(d: any, key: string, to: any)
	local r = resting[d]
	if not r then
		r = { n = 0 }
		resting[d] = r
	end
	r[key] = to
	r.n += 1
	local n = r.n
	task.delay(0.6, function()
		if resting[d] == r and r.n == n then
			resting[d] = nil
		end
	end)
end

-- a line of the report arriving: its words fade in as it slides the last few pixels into place
function Motion.slideIn(view: Instance, delay: number?, dx: number?, opts: any?)
	local owner = view :: any
	local texts = {}
	local fills = {}
	local fade = not (opts and opts.fade == false)
	local function take(d: any)
		if not fade then
			return
		end
		if #texts + #fills > 48 then
			return
		end
		-- (a button with no words of its own, a card's choice, keeps its TextTransparency: it says
		-- whether the choice can be taken)
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			local to = restOf(d, "TextTransparency")
			if to < 1 then
				table.insert(texts, { d, to })
				d.TextTransparency = 1
			end
		end
		if d:IsA("Frame") then
			local to = restOf(d, "BackgroundTransparency")
			if to < 1 then
				table.insert(fills, { d, to })
				d.BackgroundTransparency = 1
			end
		end
	end
	if fade then
		take(owner)
		for _, d in owner:GetDescendants() do
			take(d)
		end
	end
	-- (the slide moves the padding: left in, right out by the same, so the width the words wrap
	-- in never changes and nothing reflows)
	local pad: any = nil
	local made = false
	local base: UDim? = nil
	local baseR: UDim? = nil
	local shift = if Motion.level == "reduced" then 0 else (dx or 18)
	if shift ~= 0 and owner:IsA("GuiObject") then
		pad = owner:FindFirstChildOfClass("UIPadding")
		if not pad then
			pad = make("UIPadding", { Name = "MotionSlide", Parent = owner })
			made = true
		end
		base, baseR = restOf(pad, "PaddingLeft"), restOf(pad, "PaddingRight")
		pad.PaddingLeft = UDim.new((base :: UDim).Scale, (base :: UDim).Offset + shift)
		pad.PaddingRight = UDim.new((baseR :: UDim).Scale, (baseR :: UDim).Offset - shift)
	end
	local function go()
		if not owner.Parent then
			-- (not on the screen, or not yet: it is as it should be the moment it is. It stayed unseen.
			-- One that was closed for good meanwhile has nothing left to set)
			pcall(function()
				for _, it in texts do
					it[1].TextTransparency = it[2]
				end
				for _, it in fills do
					it[1].BackgroundTransparency = it[2]
				end
				if pad and base then
					pad.PaddingLeft, pad.PaddingRight = base, baseR
				end
			end)
			return
		end
		for _, it in texts do
			if it[1].Parent then
				moving(it[1], "TextTransparency", it[2])
				Motion.tween(it[1], 0.32, { TextTransparency = it[2] })
			end
		end
		for _, it in fills do
			if it[1].Parent then
				moving(it[1], "BackgroundTransparency", it[2])
				Motion.tween(it[1], 0.3, { BackgroundTransparency = it[2] })
			end
		end
		if pad and base then
			moving(pad, "PaddingLeft", base)
			moving(pad, "PaddingRight", baseR)
			local tw = Motion.tween(pad, 0.34, { PaddingLeft = base, PaddingRight = baseR }, Enum.EasingStyle.Quart)
			if made then
				tw.Completed:Connect(function(how: any)
					-- (the next slide took it over: it is that one's now)
					if pad.Parent and how ~= Enum.PlaybackState.Cancelled then
						pad:Destroy()
					end
				end)
			end
		end
	end
	local wait = if delay and delay > 0 then Motion.time(delay, true) else 0
	if wait > 0 then
		task.delay(wait, go)
	else
		go()
	end
end

-- a sheet or a prompt coming in and going out: a quick scale (its scrim fades on its own)
function Motion.enter(panel: Instance, from: number?)
	local s = Motion.scaleOf(panel)
	if Motion.level == "reduced" or inRow(panel) then
		s.Scale = 1
		return s
	end
	s.Scale = from or 0.94
	Motion.tween(s, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
	return s
end

function Motion.exit(panel: Instance, to: number?)
	local s = Motion.scaleOf(panel)
	if Motion.level == "reduced" then
		return s
	end
	Motion.tween(s, 0.18, { Scale = to or 0.95 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	return s
end

-- ── the odometer ────────────────────────────────────────────────────────────
--[[
	Digits in little windows that roll when the number changes: up when it grows, down when it
	shrinks, the ones first and the tens a beat after.
		local o = Motion.odometer({ textSize = 13, font = ..., color = ..., name = "AgeDial" })
		o.frame.Parent = row
		o:set(25)            -- (no roll: a first value, a new life)
		o:set(26, true)      -- rolls
		o.text               -- "26" (what it settles on)
]]
function Motion.odometer(props: any): any
	local size = props.textSize or 14
	local dw = props.digitWidth or math.ceil(size * 0.64)
	local h = props.height or math.ceil(size * 1.2)
	local frame = make("Frame", {
		Name = props.name or "Odometer",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, h),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.layoutOrder or 0,
		ZIndex = props.zIndex or 1,
	})
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = frame,
	})
	local o: any = { frame = frame, text = "", value = nil, cells = {} }
	local function label(ch: string, y: number, z: number): TextLabel
		return make("TextLabel", {
			Name = "Now",
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0, y),
			Size = UDim2.fromScale(1, 1),
			Text = ch,
			FontFace = props.font or Theme.fonts.display,
			TextSize = size,
			TextColor3 = props.color or Theme.colors.text,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = z,
		})
	end
	-- cell k is the k-th character from the right (the ones stay put as the number grows)
	local function cell(k: number)
		local c = o.cells[k]
		if c then
			return c
		end
		local f = make("Frame", {
			Name = "Digit",
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Size = UDim2.fromOffset(dw, h),
			LayoutOrder = -k,
			ZIndex = frame.ZIndex,
			Parent = frame,
		})
		local now = label("", 0, frame.ZIndex)
		now.Parent = f
		c = { frame = f, now = now }
		o.cells[k] = c
		return c
	end
	function o.setColor(_, color: Color3)
		props.color = color
		for _, c in o.cells do
			for _, l in c.frame:GetChildren() do
				if l:IsA("TextLabel") then
					l.TextColor3 = color
				end
			end
		end
	end
	function o.set(_, value: number, animate: boolean?)
		local text = if type(value) == "number" then tostring(math.floor(value + 0.5)) else tostring(value)
		local old = o.text
		local up = not (type(o.value) == "number" and type(value) == "number" and value < o.value)
		o.value = value
		o.text = text
		local n = #text
		local roll = animate == true and Motion.level ~= "reduced" and old ~= ""
		for k = 1, math.max(n, #o.cells) do
			if k > n then
				-- the number got shorter: the extra windows go
				local c = o.cells[k]
				if c then
					c.frame:Destroy()
					o.cells[k] = nil
				end
				continue
			end
			local ch = string.sub(text, n - k + 1, n - k + 1)
			local was = if k <= #old then string.sub(old, #old - k + 1, #old - k + 1) else ""
			local c = cell(k)
			if ch == was and c.now.Text == ch then
				continue
			end
			if not roll then
				for _, l in c.frame:GetChildren() do
					if l:IsA("TextLabel") and l ~= c.now then
						l:Destroy()
					end
				end
				c.now.Position = UDim2.fromScale(0, 0)
				c.now.Text = ch
				c.now.Name = "Now"
				continue
			end
			local dir = if up then 1 else -1
			local cur = c.now
			local nxt = label(ch, dir, frame.ZIndex)
			nxt.Name = "Next"
			nxt.Parent = c.frame
			c.now = nxt
			local wait = (k - 1) * 0.06
			local t = if Motion.level == "lite" then 0.22 else 0.36
			TweenService:Create(cur, TweenInfo.new(t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, wait), { Position = UDim2.fromScale(0, -dir) }):Play()
			TweenService:Create(nxt, TweenInfo.new(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, wait), { Position = UDim2.fromScale(0, 0) }):Play()
			task.delay(t + wait + 0.03, function()
				if cur.Parent and cur ~= c.now then
					cur:Destroy()
				end
				if nxt.Parent and nxt == c.now then
					nxt.Name = "Now"
				end
			end)
		end
	end
	if props.value ~= nil then
		o:set(props.value, false)
	end
	if props.parent then
		frame.Parent = props.parent
	end
	return o
end

-- what an odometer reads on screen right now (the labels in place, left to right)
function Motion.odometerText(o: any): string
	local out = {}
	for k = #o.cells, 1, -1 do
		local c = o.cells[k]
		table.insert(out, if c and c.now then c.now.Text else "?")
	end
	return table.concat(out)
end

return Motion
