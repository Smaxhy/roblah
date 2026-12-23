--[[
	ALERTS: one way the game tells you something (the user: "better alerts"). Every notice, in
	a life or out in the city, is one card in one stack at the top of the screen:

		Alerts.mount(parent)                      where the stack lives (App: the toast layer)
		Alerts.push(text, opts?) -> card          show one
			opts.level   "info" | "good" | "warning" | "danger"   (default "info")
			opts.title   a short heading over the words ("GATE ALERT")
			opts.icon    an Emblem id in place of the level's own
			opts.color   a colour in place of the level's own
			opts.key     the same key (or the same words) on screen again is merged: "x3"
			opts.sticky  stays until tapped (danger does by default)
			opts.hold    seconds before a minor one fades (info 3, good 3.5, warning 5)
			opts.quiet   no sound
		Alerts.dismiss(key)                       close the one with that key
		Alerts.clear()                            close every one
		Alerts.level(color) -> level              a caller's old colour as a level

	Each level has a colour, a drawn icon and a sound (client/UiSounds cues):
		info     gold    bell     "alertInfo"
		good     green   tick     "alertGood"
		warning  amber   "!"      "alertWarn"
		danger   red     swords   "alertDanger"   (stays until you tap it)

	THE QUEUE. At most two show at once (Alerts.MAX). Any more WAIT their turn (danger first,
	then warnings, then the rest in the order they came) and a small "+3 more" line under the
	stack says so; each shows when a card above it goes. The same alert again, on screen or
	waiting, is merged ("x3") and its timer starts over, and a sound plays at most once in a
	short while, so a burst of the same notice is one card and one sound. A card that waits for
	a tap gives way after a few seconds when others are waiting behind it. At most
	Alerts.QUEUE wait: past that the oldest plain one is dropped.
		Alerts.waiting() -> number                how many are waiting
]]

local Players = game:GetService("Players")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Emblem = require(script.Parent.Emblem)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local Alerts = {}

local AMBER = Color3.fromRGB(240, 170, 70)
Alerts.LEVELS = {
	info = { color = C.accentHi, icon = "misc.bell", sound = "alertInfo", hold = 3 },
	good = { color = C.good, icon = "misc.check", sound = "alertGood", hold = 3.5 },
	warning = { color = AMBER, icon = "!", sound = "alertWarn", hold = 5 },
	danger = { color = C.crimsonHi, icon = "misc.fight", sound = "alertDanger", sticky = true },
}
Alerts.MAX = 2
Alerts.QUEUE = 10
Alerts.STALE = 14 -- (seconds a plain alert may wait before it's let go; a warning twice that; danger always shows)
Alerts.STICKY_YIELD = 6 -- (seconds a tap-to-close card stays once others wait behind it)
Alerts.WIDTH = 420
local SOUND_GAP = 0.6 -- (seconds: one sound per level at most this often)

local stack: Frame? = nil
local live: { any } = {} -- the cards on screen, oldest first
local waiting: { any } = {} -- the ones waiting their turn: { text, opts, key, level, count }
local pump: () -> () = function() end
local lastSound: { [string]: number } = {}
Alerts.shown = 0 -- (tests read these)
Alerts.merged = 0
Alerts.queued = 0

-- the stack: a column at the top of `parent`, named "Toasts" (UI/Celebrate steps it down under
-- a celebration banner while one shows)
function Alerts.mount(parent: Instance): Frame
	if stack and stack.Parent == parent then
		return stack :: Frame
	end
	local f = new("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 20,
		Parent = parent,
	}, { Kit.list(Theme.space.s, nil, Enum.HorizontalAlignment.Center), Kit.padding(Theme.space.s, 0, 0, 0) })
	stack = f
	live = {}
	waiting = {}
	return f
end

-- (with no app to mount it, e.g. the city on its own: a layer of its own)
local function ensure(): Frame
	if stack and stack.Parent then
		return stack :: Frame
	end
	local pg = nil
	pcall(function()
		pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	end)
	local gui = new("ScreenGui", { Name = "AlertsGui", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 45, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	pcall(function()
		gui.Parent = pg
	end)
	return Alerts.mount(gui)
end

-- an old caller's colour as a level: red is a warning, green good, the rest info
function Alerts.level(color: any): string
	if typeof(color) ~= "Color3" then
		return "info"
	end
	local function near(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.25
	end
	if near(color, C.crimsonHi) or near(color, C.crimson) or near(color, C.bad) then
		return "warning"
	elseif near(color, C.good) then
		return "good"
	end
	return "info"
end

local function width(): number
	local w = 0
	pcall(function()
		local host: any = stack and stack.Parent
		w = if host and host:IsA("GuiObject") then host.AbsoluteSize.X else 0
		if w <= 0 then
			local cam = game:GetService("Workspace").CurrentCamera
			w = if cam then cam.ViewportSize.X else 0
		end
		-- (the toast layer is scaled: its own width in its own units)
		local scale = host and host:FindFirstChildOfClass("UIScale")
		if scale and scale.Scale > 0 then
			w = w / scale.Scale
		end
	end)
	if w <= 0 then
		w = 800
	end
	return math.max(220, math.min(Alerts.WIDTH, w - 2 * Theme.space.l))
end

-- a drawn "!" (Gotham has the glyph, but a drawn one sits square in its badge at any size)
local function bang(parent: Instance, size: number, color: Color3)
	local f = new("Frame", { Name = "Bang", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = 23, Parent = parent })
	local t = math.max(3, math.floor(size * 0.16))
	new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.1, 0), Size = UDim2.new(0, t, 0.52, 0), ZIndex = 23, Parent = f }, { Kit.corner(t) })
	new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.9, 0), Size = UDim2.fromOffset(t + 1, t + 1), ZIndex = 23, Parent = f }, { Kit.corner(t) })
	return f
end

-- a drawn X (to close a sticky one)
local function cross(parent: Instance, size: number, color: Color3)
	local f = new("Frame", { Name = "Close", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -Theme.space.s, 0, Theme.space.s), Size = UDim2.fromOffset(size, size), ZIndex = 24, Parent = parent })
	for _, r in { 45, -45 } do
		new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 2), Rotation = r, ZIndex = 24, Parent = f }, { Kit.corner(1) })
	end
	return f
end

local function close(card: any)
	if card.gone then
		return
	end
	card.gone = true
	local i = table.find(live, card)
	if i then
		table.remove(live, i)
	end
	task.defer(function()
		pump()
	end)
	local f = card.frame
	Motion.exit(f, 0.94)
	Kit.tween(f, 0.22, { BackgroundTransparency = 1 })
	for _, d in f:GetDescendants() do
		if d:IsA("TextLabel") then
			Kit.tween(d, 0.22, { TextTransparency = 1 })
		elseif d:IsA("UIStroke") then
			Kit.tween(d, 0.22, { Transparency = 1 })
		end
	end
	task.delay(0.24, function()
		f:Destroy()
	end)
end

local function arm(card: any)
	card.serial += 1
	if card.sticky then
		return
	end
	local mine = card.serial
	task.delay(card.hold, function()
		if card.serial == mine then
			close(card)
		end
	end)
end

local function playSound(level: string, quiet: boolean?)
	if quiet then
		return
	end
	local now = os.clock()
	if lastSound[level] and now - lastSound[level] < SOUND_GAP then
		return
	end
	lastSound[level] = now
	Motion.sound(Alerts.LEVELS[level].sound)
	if level == "danger" then
		Motion.haptic("deny")
	end
end

local RANK = { danger = 1, warning = 2, good = 3, info = 3 }
local show: (string, any, string, string, number) -> any
local function moreLine()
	local host = stack
	if not host or not host.Parent then
		return
	end
	local l = host:FindFirstChild("More") :: TextLabel?
	if #waiting == 0 then
		if l then
			l.Visible = false
		end
		return
	end
	if not l then
		l = new("TextLabel", {
			Name = "More",
			BackgroundColor3 = C.panelHi,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(0, 20),
			AutomaticSize = Enum.AutomaticSize.X,
			FontFace = F.uiBold,
			TextSize = 12,
			TextColor3 = C.sub,
			LayoutOrder = 1e9,
			ZIndex = 21,
			Parent = host,
		}, { Kit.corner(10), Kit.padding(0, 10, 0, 10) })
	end
	local line = l :: TextLabel
	line.Text = "+" .. tostring(#waiting) .. " more"
	line.Visible = true
end
pump = function()
	while #live < Alerts.MAX and #waiting > 0 do
		local w = table.remove(waiting, 1)
		-- (old news isn't shown late: a plain one that waited too long is let go)
		local age = os.clock() - (w.at or os.clock())
		if not (RANK[w.level] >= 3 and age > Alerts.STALE) and not (w.level == "warning" and age > Alerts.STALE * 2) then
			show(w.text, w.opts, w.key, w.level, w.count)
		end
	end
	moreLine()
	-- (cards that wait for a tap give way when others wait behind them)
	if #waiting > 0 then
		for _, card in live do
			if card.sticky and not card.yielding then
				card.yielding = true
				task.delay(Alerts.STICKY_YIELD, function()
					if not card.gone and #waiting > 0 then
						close(card)
					else
						card.yielding = nil
					end
				end)
				break
			end
		end
	end
end

function Alerts.push(text: string, opts: any?): any
	local o = opts or {}
	local level = if Alerts.LEVELS[o.level or ""] then o.level else "info"
	text = tostring(text or "")
	if text == "" and not o.title then
		return nil
	end
	local key = o.key or (level .. "|" .. (o.title or "") .. "|" .. text)
	ensure()
	-- the same one again: one card, counted
	for _, card in live do
		if card.key == key and not card.gone then
			card.count += 1
			Alerts.merged += 1
			card.body.Text = text
			card.countLabel.Text = "x" .. tostring(card.count)
			card.countLabel.Visible = true
			Motion.pop(card.frame, 1.05)
			playSound(level, o.quiet)
			arm(card)
			return card
		end
	end
	-- (the same one, still waiting: counted there)
	for _, w in waiting do
		if w.key == key then
			w.count += 1
			w.text = text
			Alerts.merged += 1
			return w
		end
	end
	if #live < Alerts.MAX and #waiting == 0 then
		return show(text, o, key, level, 1)
	end
	-- no room: it waits its turn (danger first, then warnings, then as they came)
	local entry = { text = text, opts = o, key = key, level = level, count = 1, queued = true, at = os.clock() }
	local at = #waiting + 1
	for i, w in waiting do
		if RANK[level] < RANK[w.level] then
			at = i
			break
		end
	end
	table.insert(waiting, at, entry)
	while #waiting > Alerts.QUEUE do
		local drop = nil
		for i, w in waiting do
			if RANK[w.level] >= 3 then
				drop = i
				break
			end
		end
		table.remove(waiting, drop or #waiting)
	end
	Alerts.queued += 1
	pump()
	return entry
end

show = function(text: string, o: any, key: string, level: string, count: number): any
	local def = Alerts.LEVELS[level]
	local host = ensure()
	local color = o.color or def.color
	local sticky = if o.sticky ~= nil then o.sticky == true else def.sticky == true
	local W = width()
	local ICON = 32
	local pad = Theme.space.m
	local f = new("TextButton", {
		Name = "Alert",
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 21,
		LayoutOrder = Alerts.shown + 1,
		Parent = host,
	}, {
		Kit.corner(10),
		Kit.stroke(if level == "danger" or level == "warning" then color else C.strokeHi, 1, if level == "danger" then 0.3 elseif level == "warning" then 0.5 else Kit.KEYLINE),
		new("UISizeConstraint", { MinSize = Vector2.new(0, ICON + 2 * pad) }),
	})
	f:SetAttribute("Level", level)
	f:SetAttribute("Sticky", sticky)
	-- the level's colour down the left edge
	new("Frame", { Name = "Edge", BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(0, 3, 1, -20), ZIndex = 22, Parent = f }, { Kit.round() })
	-- the icon
	local badge = new("Frame", {
		Name = "Icon",
		BackgroundColor3 = color:Lerp(C.panel, 0.84),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(pad + 4, pad),
		Size = UDim2.fromOffset(ICON, ICON),
		ZIndex = 22,
		Parent = f,
	}, { Kit.round() })
	local icon = o.icon or def.icon
	if icon == "!" then
		bang(badge, ICON - 8, color)
	else
		local e = Emblem.make(icon, ICON - 8, color)
		e.AnchorPoint = Vector2.new(0.5, 0.5)
		e.Position = UDim2.fromScale(0.5, 0.5)
		e.ZIndex = 23
		e.Parent = badge
	end
	-- the words: a heading if there's one, and the line
	local left = pad + 4 + ICON + Theme.space.m
	-- (room on the right for the count, and the close mark on a sticky one)
	local right = (if sticky then 30 else pad) + 32
	local words = new("Frame", {
		Name = "Words",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(left, pad),
		Size = UDim2.new(1, -left - right, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 22,
		Parent = f,
	}, { Kit.list(2), Kit.padding(0, 0, pad, 0) })
	if o.title and o.title ~= "" then
		new("TextLabel", {
			Name = "Title",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = string.upper(tostring(o.title)),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			FontFace = F.display,
			TextSize = 14,
			TextColor3 = color,
			LayoutOrder = 1,
			ZIndex = 22,
			Parent = words,
		})
	end
	local body = new("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = text,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = F.uiMedium,
		TextSize = 15,
		LineHeight = 1.1,
		TextColor3 = C.text,
		LayoutOrder = 2,
		ZIndex = 22,
		Parent = words,
	}, { new("UISizeConstraint", { MinSize = Vector2.new(0, ICON) }) })
	body.TextYAlignment = if o.title then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	-- the count when it's merged ("x3"), and a close mark on a sticky one
	local countLabel = new("TextLabel", {
		Name = "Count",
		BackgroundColor3 = color:Lerp(C.panel, 0.6),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, if sticky then -30 else -pad, 0, pad + 6),
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "x1",
		FontFace = F.uiBold,
		TextSize = 12,
		TextColor3 = C.text,
		Visible = false,
		ZIndex = 23,
		Parent = f,
	}, { Kit.corner(10), Kit.padding(0, 6, 0, 6) })
	if sticky then
		cross(f, 14, C.sub)
	end
	local card = { frame = f, body = body, countLabel = countLabel, key = key, count = count, sticky = sticky, hold = o.hold or def.hold or 4, serial = 0, level = level }
	if count > 1 then
		countLabel.Text = "x" .. tostring(count)
		countLabel.Visible = true
	end
	table.insert(live, card)
	Alerts.shown += 1
	f.Activated:Connect(function()
		close(card)
	end)
	-- in: a little drop and pop; danger rings once more
	Motion.enter(f, 0.9)
	if level == "danger" then
		task.delay(0.3, function()
			if not card.gone then
				Motion.pulse(badge, 2)
			end
		end)
	end
	playSound(level, o.quiet)
	arm(card)
	return card
end

function Alerts.dismiss(key: string)
	for i = #waiting, 1, -1 do
		if waiting[i].key == key then
			table.remove(waiting, i)
		end
	end
	for _, card in table.clone(live) do
		if card.key == key then
			close(card)
		end
	end
end

-- (stickyOnly: just the ones that wait for a tap)
function Alerts.clear(stickyOnly: boolean?)
	if not stickyOnly then
		table.clear(waiting)
	end
	for _, card in table.clone(live) do
		if card.sticky or not stickyOnly then
			close(card)
		end
	end
end

-- THE TOP OF THE STACK while you walk the city: `y` screen pixels from the top (client/HudSlots
-- says where: under the boss's bar and the pills), or nil for the stack's own place.
function Alerts.setTop(y: number?)
	local host = stack
	if not host or not host.Parent then
		return
	end
	local pad = host:FindFirstChildOfClass("UIPadding")
	if not pad then
		return
	end
	local want = Theme.space.s
	if y then
		local inset, scale = 0, 1
		pcall(function()
			local g = (host :: Frame):FindFirstAncestorOfClass("ScreenGui")
			if g and not g.IgnoreGuiInset then
				inset = game:GetService("GuiService"):GetGuiInset().Y
			end
			local sc = (host :: Frame).Parent and ((host :: Frame).Parent :: Instance):FindFirstChildOfClass("UIScale")
			if sc and sc.Scale > 0 then
				scale = sc.Scale
			end
		end)
		want = math.max(want, (y - ((host :: Frame).AbsolutePosition.Y + inset)) / scale)
	end
	if math.abs(pad.PaddingTop.Offset - want) > 0.5 then
		pad.PaddingTop = UDim.new(0, math.floor(want + 0.5))
	end
end

function Alerts.count(): number
	return #live
end
function Alerts.waiting(): number
	return #waiting
end

return Alerts
