--[[
	ALERTS: the small card at the top of the screen, and the old way in to it. What may be shown,
	when and to whom is decided in ONE place, client/Notices; this file draws the card.

		Alerts.mount(parent)                      where the card lives (App: the toast layer)
		Alerts.push(text, opts?)                  say something (it goes through Notices)
			opts.notice  its level there: "reply" (the default: the answer to a press), "important",
			             "say", "place", "small", "news", "fight"
			opts.level   its tone: "info" | "good" | "warning" | "danger"
			opts.title, opts.icon, opts.color, opts.key, opts.hold, opts.quiet, opts.gearId,
			opts.group, opts.ends, opts.actions, opts.onTap     (client/Notices says what each is)
		Alerts.dismiss(key)                       it's over
		Alerts.clear()                            nothing on the screen, nothing waiting
		Alerts.level(color) -> level              a caller's old colour as a tone

	Each tone has a colour, a drawn icon and a sound (client/UiSounds cues):
		info     gold    bell     "alertInfo"
		good     green   tick     "alertGood"
		warning  amber   "!"      "alertWarn"
		danger   red     swords   "alertDanger"
]]

local Players = game:GetService("Players")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Emblem = require(script.Parent.Emblem)
local Format = require(script.Parent.Format)
local Layers = require(script.Parent:WaitForChild("Layers")) :: any
local Notices = require(script.Parent.Parent:WaitForChild("Notices")) :: any

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local Alerts = {}

local AMBER = Theme.tint.gold
Alerts.LEVELS = {
	info = { color = C.accentHi, icon = "misc.bell", sound = "alertInfo", hold = 3 },
	good = { color = C.good, icon = "misc.check", sound = "alertGood", hold = 3.5 },
	warning = { color = AMBER, icon = "!", sound = "alertWarn", hold = 5 },
	danger = { color = C.crimsonHi, icon = "misc.fight", sound = "alertDanger" },
}
Alerts.WIDTH = 420
local SOUND_GAP = 0.6 -- (seconds: one sound per tone at most this often)

local stack: Frame? = nil
local live: { any } = {} -- the card on screen (one; a closing one may still be fading)
local lastSound: { [string]: number } = {}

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

local makeRoom: () -> () -- (below)
local function close(card: any)
	if card.gone then
		return
	end
	card.gone = true
	local i = table.find(live, card)
	if i then
		table.remove(live, i)
	end
	task.delay(0.26, function()
		makeRoom()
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
		pcall(f.Destroy, f) -- (its whole layer may be gone by now)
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

-- the old way in: words and a few options (Notices decides)
function Alerts.push(text: string, opts: any?): any
	local o = opts or {}
	return Notices.send({
		text = text, title = o.title, level = o.notice or "reply", tone = if Alerts.LEVELS[o.level or ""] then o.level else "info",
		key = o.key, icon = o.icon, color = o.color, hold = o.hold, quiet = o.quiet, gearId = o.gearId, group = o.group, ends = o.ends,
		actions = o.actions, onTap = o.onTap, sound = o.sound,
	})
end

-- A WINDOW IS UP (UI/Layers): an answer is one slim line in the room beside it, so it never lies
-- over what the window says; anything that isn't an answer waits until the window is gone.
Notices.busyWhen("window", function()
	return Layers.up()
end)
Notices.busyWhen("opened", function()
	return (require(script.Parent:WaitForChild("ChestPop")) :: any).up()
end)
local seat: string? = nil
local HEAD = 72 -- (what stays free at the right of a page's top line: its X)
-- (your life on a wide screen: the strip over the panels, beside Roblox's own buttons, is free. Under
-- it a card would lie on NEXT GOAL)
local strip = false -- (it lies on that strip now: its card is slimmer, or its foot lay on NEXT GOAL)
local function rest(host: Frame): UDim2
	local up = 0
	strip = false
	pcall(function()
		local g = host:FindFirstAncestorOfClass("ScreenGui") :: any
		if not Kit.inCity and g.AbsoluteSize.X >= 900 and not g.IgnoreGuiInset then
			local sc = (host.Parent :: Instance):FindFirstChildOfClass("UIScale")
			local k = if sc and sc.Scale > 0 then sc.Scale else 1
			up = math.floor((game:GetService("GuiService"):GetGuiInset().Y + 3) / k)
			strip = true
		end
	end)
	return UDim2.fromOffset(0, -up)
end
-- (the page under the cards may have a place of its own for them: UI/Hud.roomForAlert, set by the app)
Alerts.room = nil :: ((number) -> number?)?
makeRoom = function()
	local ask, host = Alerts.room, stack
	if not ask or not host or not host.Parent or host.Parent.Name ~= "Column" then
		return
	end
	local h = 0
	if #live > 0 and seat == nil and not Layers.up() and not Kit.inCity then
		local sc = (host.Parent :: Instance):FindFirstChildOfClass("UIScale")
		local tall = Kit.measure(host, "AbsoluteSize").Y / (if sc and sc.Scale > 0 then sc.Scale else 1)
		h = if tall > 20 then math.ceil(tall) else 64
	end
	local ok, y = pcall(ask :: any, h)
	if ok and y then
		host.Position = UDim2.fromOffset(0, y)
		local pad = host:FindFirstChildOfClass("UIPadding")
		if pad then
			pad.PaddingTop = UDim.new(0, 0)
		end
	end
end
local function sit(host: Frame, where: string?)
	seat = where
	local low = where == "bottom"
	host.AnchorPoint = Vector2.new(0, if low then 1 else 0)
	host.Position = if low then UDim2.new(0, 0, 1, 4) elseif where == "head" then UDim2.fromOffset(-HEAD / 2, 4) elseif where then UDim2.new() else rest(host)
	local pad = host:FindFirstChildOfClass("UIPadding")
	if pad and where then
		pad.PaddingTop = UDim.new(0, 0)
	end
end
Layers.onChange(function()
	local host = stack
	if host and host.Parent then
		if #live == 0 and not Layers.up() then
			sit(host, nil)
		end
		makeRoom()
		Notices.redraw()
	end
end)
local function slim(host: Frame, o: any, color: Color3, order: number, done: () -> ()): any
	local f = new("TextButton", {
		Name = "Alert", AutoButtonColor = false, Text = "", BackgroundColor3 = C.panelHi, BorderSizePixel = 0,
		Size = UDim2.fromOffset(if seat == "head" then math.max(200, width() - HEAD + 2 * Theme.space.l - 8) else width(), 32), ZIndex = 21, LayoutOrder = order, Parent = host,
	}, { Kit.corner(8), Kit.stroke(color, 1, 0.5) })
	f:SetAttribute("Level", o.tone or "info")
	new("Frame", { Name = "Dot", BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(8, 8), ZIndex = 22, Parent = f }, { Kit.round() })
	local function words(n: any): string
		local t = if n.title and n.title ~= "" then tostring(n.title) .. ": " .. Format.story(n.text) else Format.story(n.text)
		return if (n.count or 1) > 1 then t .. "  x" .. tostring(n.count) else t
	end
	local body = new("TextLabel", {
		Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -38, 1, 0), Text = words(o), TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.uiMedium, TextSize = if #words(o) > 56 then 12 else 13, TextColor3 = C.text, ZIndex = 22, Parent = f,
	})
	local card: any = { frame = f, key = o.key, level = o.tone or "info" }
	function card.set(n: any)
		body.Text = words(n)
		Motion.pop(f, 1.03)
	end
	function card.close()
		close(card)
	end
	f.Activated:Connect(done)
	table.insert(live, card)
	return card
end

-- the card (Notices.draw): a small plate, an icon, a heading if there's one, the words
local shownN = 0
local function show(o: any, done: () -> ()): any
	local text: string, level: string, count: number = o.text, o.tone or "info", o.count or 1
	local def = Alerts.LEVELS[level]
	local host = ensure()
	local color = o.color or def.color
	shownN += 1
	local where = Layers.gap()
	sit(host, where)
	if where then
		local c = slim(host, o, color, shownN, done)
		if o.sound and not o.again then
			Motion.sound(o.sound)
		elseif not o.again then
			playSound(level, o.quiet)
		end
		return c
	end
	local W = width()
	local ICON = if o.gearId then 56 else 32 -- (a thing you got is shown big enough to know it)
	local pad = if strip and not o.actions then Theme.space.s else Theme.space.m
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
		LayoutOrder = shownN,
		Parent = host,
	}, {
		Kit.corner(10),
		Kit.stroke(if level == "danger" or level == "warning" then color else C.strokeHi, 1, if level == "danger" then 0.3 elseif level == "warning" then 0.5 else Kit.KEYLINE),
		new("UISizeConstraint", { MinSize = Vector2.new(0, ICON + 2 * pad) }),
	})
	f:SetAttribute("Level", level)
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
	local pictured = o.gearId and pcall(function()
		-- (a find: the thing itself in place of the icon)
		require(script.Parent.ItemPreview).item(badge, o.gearId, { size = UDim2.fromScale(1, 1), frame = false, tag = false, zIndex = 23 })
	end)
	if pictured then
		badge.BackgroundColor3 = C.panelHi:Lerp(color, 0.14)
		badge:FindFirstChildOfClass("UICorner").CornerRadius = Theme.round(8)
	elseif icon == "!" then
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
	-- (room on the right for the count)
	local right = pad + (if count > 1 then 32 else 0)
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
		TextSize = 14,
		LineHeight = 1.1,
		TextColor3 = C.text,
		LayoutOrder = 2,
		ZIndex = 22,
		Parent = words,
	}, { new("UISizeConstraint", { MinSize = Vector2.new(0, if o.title and o.title ~= "" then ICON - 19 else ICON) }) }) -- (the heading's line is part of the picture's height)
	body.TextYAlignment = if o.title then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	-- the count when it's merged ("x3")
	local countLabel = new("TextLabel", {
		Name = "Count",
		BackgroundColor3 = color:Lerp(C.panel, 0.6),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -pad, 0, pad + 6),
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
	-- (an invitation: its answers under the words)
	if type(o.actions) == "table" and #o.actions > 0 then
		local row = new("Frame", { Name = "Actions", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 3, ZIndex = 22, Parent = words }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, Theme.space.s), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom }),
		})
		for i, a in o.actions do
			Kit.button({
				text = a.text, plain = true, style = a.style or (if i == 1 then "primary" else "secondary"), textSize = 13,
				size = UDim2.new(1 / #o.actions, -Theme.space.s, 0, 36), order = i, zIndex = 23, parent = row,
				onClick = function()
					done()
					if a.onClick then
						a.onClick()
					end
				end,
			})
		end
	end
	local card: any = { frame = f, key = o.key, level = level }
	function card.set(n: any)
		body.Text = Format.story(n.text)
		countLabel.Text = "x" .. tostring(n.count or 1)
		countLabel.Visible = (n.count or 1) > 1
		words.Size = UDim2.new(1, -left - pad - (if (n.count or 1) > 1 then 32 else 0), 0, 0)
		Motion.pop(f, 1.03)
	end
	function card.close()
		close(card)
	end
	if count > 1 then
		countLabel.Text = "x" .. tostring(count)
		countLabel.Visible = true
	end
	table.insert(live, card)
	makeRoom()
	task.defer(makeRoom) -- (once its words are laid out, and their height is known)
	f.Activated:Connect(function()
		done()
		if o.onTap then
			task.spawn(o.onTap)
		end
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
	if o.again then
		return card -- (the same card in its other place: no second sound)
	elseif o.sound then
		Motion.sound(o.sound)
	else
		playSound(level, o.quiet or o.level == "place")
	end
	return card
end
Notices.draw = show
-- (what a chest, a box or a gift held: its own pop-up, UI/ChestPop)
Notices.pop = function(card: any)
	(require(script.Parent:WaitForChild("ChestPop")) :: any).show(card)
end

function Alerts.dismiss(key: string)
	Notices.finish(key)
end
function Alerts.clear(_stickyOnly: boolean?)
	Notices.clear()
end

-- THE TOP OF THE STACK while you walk the city: `y` screen pixels from the top (client/HudSlots
-- says where: under the boss's bar and the pills), or nil for the stack's own place.
function Alerts.setTop(y: number?)
	local host = stack
	if not host or not host.Parent then
		return
	end
	local pad = host:FindFirstChildOfClass("UIPadding")
	if not pad or seat then
		return
	end
	local want = Theme.space.s
	if y then
		local inset, scale = 0, 1
		pcall(function()
			-- (Roblox counts AbsolutePosition from under its own top bar, whatever the layer)
			inset = game:GetService("GuiService"):GetGuiInset().Y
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

-- how much of the screen the card that is up takes, in pixels (client/HudSlots keeps the small pieces off it)
function Alerts.box(): { w: number, h: number }?
	local host: any = stack
	if #live == 0 or seat or not host or not host.Parent then
		return nil
	end
	local w, h = 0, 0
	for _, c in host:GetChildren() do
		if c:IsA("GuiObject") and c.Visible then
			w, h = math.max(w, c.AbsoluteSize.X), h + c.AbsoluteSize.Y
		end
	end
	return if h > 1 then { w = w, h = h } else nil
end
function Alerts.count(): number
	return if Notices.current() then 1 else 0
end
function Alerts.waiting(): number
	return Notices.waiting()
end

return Alerts
