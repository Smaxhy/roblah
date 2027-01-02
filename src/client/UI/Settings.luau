--[[
	The menu sheet: sound, display, controls, help, your family name, and (for admins) the mod menu.
		Settings.open(ctx, layer)
		Settings.openControls(ctx, layer, opts?)   the keys and the camera: rebind any key (click
		                                 it, press the new one), a clash is flagged in red, and
		                                 RESET TO DEFAULT puts everything back. Rules and defaults:
		                                 shared/Hunter/Controls; this player's copy: client/Binds.
		                                 opts.save(diff): where to save when there is no ctx (the
		                                 walked city opens it too).
	Saves through ctx.actions.setSetting(key, value).
]]

local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Sheets = require(script.Parent.Sheets)
local Layout = require(script.Parent.Layout)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local Settings = {}

-- A 0-1 slider with - and + buttons (so it works with a gamepad too).
function Settings.slider(parent: Instance, order: number, label: string, value: number, onChange, format: ((number) -> string)?)
	local holder = new("Frame", {
		Name = "Slider_" .. label,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 52),
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	})
	local title = new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Text = label, FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -52, 0, 20), ZIndex = 2, Parent = holder })
	local readout = Kit.caps({
		Text = "",
		FontFace = F.title,
		TextSize = 14,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(50, 18),
		ZIndex = 2,
		Parent = holder,
	})
	local track = new("TextButton", {
		Name = "Track",
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 40, 0, 22),
		Size = UDim2.new(1, -80, 0, 30),
		ZIndex = 2,
		Parent = holder,
	})
	-- (a thin line with a knob: the whole height answers a finger)
	local line = new("Frame", { Name = "Line", BackgroundColor3 = C.stroke, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 6), ZIndex = 2, Parent = track }, { Kit.round() })
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 3, Parent = line }, { Kit.round() })
	local knob = new("Frame", { Name = "Knob", BackgroundColor3 = C.text, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16, 16), ZIndex = 4, Parent = line }, { Kit.round() })
	local v = math.clamp(value, 0, 1)
	local function show()
		fill.Size = UDim2.fromScale(v, 1)
		knob.Position = UDim2.fromScale(v, 0.5)
		readout.Text = if format then format(v) else math.floor(v * 100 + 0.5) .. "%"
	end
	local function set(nv: number, commit: boolean)
		v = math.clamp(math.floor(nv * 20 + 0.5) / 20, 0, 1)
		show()
		if commit then
			onChange(v)
		end
	end
	local dragging = false
	local function fromX(x: number)
		local abs, pos = track.AbsoluteSize.X, track.AbsolutePosition.X
		if abs > 0 then
			set((x - pos) / abs, false)
		end
	end
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			onChange(v)
		end
	end)
	Kit.button({
		name = "Less",
		text = "-",
		style = "ghost",
		size = UDim2.fromOffset(32, 30),
		position = UDim2.new(0, 0, 0, 22),
		textSize = 17,
		zIndex = 2,
		onClick = function()
			set(v - 0.1, true)
		end,
	}).Parent = holder
	Kit.button({
		name = "More",
		text = "+",
		style = "ghost",
		size = UDim2.fromOffset(32, 30),
		position = UDim2.new(1, -32, 0, 22),
		textSize = 17,
		zIndex = 2,
		onClick = function()
			set(v + 0.1, true)
		end,
	}).Parent = holder
	show()
	return holder, title
end

-- A setting on one line: its name at the left, its choices at the right as one control with the
-- picked part filled. Two choices called On and Off are a switch. Where the name and the choices
-- don't fit side by side (a phone, four choices), the choices go under it.
-- `about`: what it does, in one line under its name.
function Settings.choice(parent: Instance, order: number, label: string, options, current: string, onPick, about: string?)
	local switch = #options == 2 and options[1].id == "on" and options[2].id == "off"
	local width = 0
	pcall(function()
		width = (parent :: any).AbsoluteSize.X
		if width <= 0 then
			width = (parent :: any).Parent.AbsoluteSize.X -- (a part only just made)
		end
	end)
	local room = if width > 0 then width else 360
	local letters = 0
	for _, opt in options do
		letters += #opt.name
	end
	local controlW = if switch then 48 else math.max(#options * 56, letters * 9 + #options * 24)
	-- (its line about it needs room for two short rows beside the choices, or it goes over them: on
	-- a phone it ran four lines and lay on the next setting)
	local under = not switch and (controlW + #label * 8 + 24 > room or (about ~= nil and (room - controlW - 16) * 2 < #about * 6.6))
	local holder = new("Frame", { Name = "Setting", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, (if under then 66 else 44) + (if about then 14 else 0)), LayoutOrder = order, ZIndex = 2, Parent = parent })
	-- (one thin line under each, as under every row of the game)
	new("Frame", { Name = "Rule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.88, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 3), Size = UDim2.new(1, 0, 0, 1), ZIndex = 2, Parent = holder })
	new("TextLabel", {
		Name = "Label", BackgroundTransparency = 1, Text = label, TextWrapped = true, FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = if about and not under then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(2, 0), Size = if under then UDim2.new(1, -4, 0, 24) elseif about then UDim2.new(1, -controlW - 16, 0.5, 0) else UDim2.new(1, -controlW - 16, 1, 0), ZIndex = 2, Parent = holder,
	})
	if about then
		new("TextLabel", {
			Name = "About", BackgroundTransparency = 1, Text = about, TextWrapped = true, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			Position = if under then UDim2.fromOffset(2, 23) else UDim2.new(0, 2, 0.5, 1), Size = if under then UDim2.new(1, -4, 0, 15) else UDim2.new(1, -controlW - 16, 0.5, 0), ZIndex = 2, Parent = holder,
		})
	end
	local picked = current
	if switch then
		-- (a press anywhere on the line turns it; the pad's focus lands on the line too)
		local b = new("TextButton", { Name = "Choice_switch", AutoButtonColor = false, BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 12, 1, 0), Position = UDim2.fromOffset(-6, 0), ZIndex = 1, Parent = holder }, { Kit.corner(8) })
		local track = new("Frame", { Name = "Track", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(46, 26), BorderSizePixel = 0, ZIndex = 3, Parent = b }, { Kit.round() })
		local knob = new("Frame", { Name = "Knob", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(20, 20), BorderSizePixel = 0, ZIndex = 4, Parent = track }, { Kit.round() })
		local function paint()
			local on = picked == "on"
			b:SetAttribute("Value", picked)
			track.BackgroundColor3 = if on then C.accent else C.stroke
			knob.BackgroundColor3 = if on then C.onAccent else C.text
			knob.Position = if on then UDim2.new(1, -23, 0.5, 0) else UDim2.new(0, 3, 0.5, 0)
		end
		Kit.lit(b)
		b.Activated:Connect(function()
			picked = if picked == "on" then "off" else "on"
			paint()
			onPick(picked)
		end)
		paint()
		return holder
	end
	local row = new("Frame", { Name = "Choices", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, AnchorPoint = if under then Vector2.new(0, 1) else Vector2.new(1, 0.5), Position = if under then UDim2.new(0, 0, 1, -2) else UDim2.new(1, 0, 0.5, 0), Size = if under then UDim2.new(1, 0, 0, 36) else UDim2.fromOffset(controlW, 34), ZIndex = 2, Parent = holder }, {
		Kit.corner(8),
		Kit.padding(3, 3, 3, 3),
		Kit.list(0, Enum.FillDirection.Horizontal),
	})
	local buttons = {}
	local function paint()
		for id, b in buttons do
			local on = id == picked
			-- (the same pick as in every row of parts: a raised face and your colour under the word)
			b.BackgroundColor3 = C.panelHi:Lerp(C.strokeHi, 0.14)
			b.BackgroundTransparency = if on then 0 else 1
			b.TextColor3 = if on then C.text else C.sub
			b.Mark.Visible = on
		end
	end
	for i, opt in options do
		local b = new("TextButton", {
			Name = "Choice_" .. opt.id, AutoButtonColor = false, BorderSizePixel = 0, Text = opt.name, FontFace = F.uiBold, TextSize = 13,
			Size = UDim2.new(1 / #options, 0, 1, 0), LayoutOrder = i, ZIndex = 3, Parent = row,
		}, { Kit.corner(5), new("Frame", { Name = "Mark", BackgroundColor3 = C.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromOffset(18, 2), ZIndex = 4 }) })
		buttons[opt.id] = b
		b.MouseEnter:Connect(function()
			b.TextColor3 = C.text
		end)
		b.MouseLeave:Connect(function()
			b.TextColor3 = if opt.id == picked then C.text else C.sub
		end)
		b.Activated:Connect(function()
			picked = opt.id
			paint()
			onPick(opt.id)
		end)
	end
	paint()
	return holder
end

-- ── CONTROLS: the keys and the camera ─────────────────────────────────────────────────────────
local function bindsModule(): any
	local ok, m = pcall(function()
		return require(script.Parent.Parent:FindFirstChild("Binds") :: any)
	end)
	return if ok then m else nil
end
local function hasKeyboard(): boolean
	local ok, yes = pcall(function()
		return UserInputService.KeyboardEnabled or not UserInputService.TouchEnabled
	end)
	return not ok or yes ~= false
end

function Settings.openControls(ctx, layer: Instance, opts: any?)
	local Binds = bindsModule()
	local listening: any = nil -- { id, button } while a key is being picked
	local conn: any = nil
	local function stopListening()
		if Binds then
			Binds.capturing = false
		end
		listening = nil
	end
	local sheet = Sheets.open(layer, "Controls", function()
		stopListening()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		if opts and opts.onClosed then
			opts.onClosed()
		end
	end, { tall = true, center = true })
	local content = sheet.content
	if not Binds then
		Kit.text({ Text = "Controls can't be changed here.", FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, ZIndex = 2, Parent = content })
		return sheet
	end
	local Rules = Binds.rules()
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local function save()
		local diff = Binds.diff()
		if ctx and ctx.actions and ctx.actions.setSetting then
			task.spawn(ctx.actions.setSetting, "controls", diff)
		elseif opts and opts.save then
			task.spawn(opts.save, diff)
		end
	end

	local rows: { [string]: any } = {}
	local function paintRow(id: string)
		local r = rows[id]
		if not r then
			return
		end
		local clash = Binds.conflictText(id)
		local picking = listening ~= nil and listening.id == id
		r.key.Text = if picking then "PRESS A KEY" else Binds.label(id)
		r.key.BackgroundColor3 = if picking then C.accent elseif clash then Theme.dim.red else C.panelLo
		r.key.TextColor3 = if picking then C.onAccent else C.text
		r.stroke.Color = if clash then C.crimsonHi elseif picking then C.accentHi else C.stroke
		r.note.Text = r.error or clash or r.hint or ""
		r.note.TextColor3 = if r.error or clash then C.crimsonHi else C.faint
		r.note.Visible = r.note.Text ~= ""
	end
	local function paintAll()
		for id in rows do
			paintRow(id)
		end
	end

	if hasKeyboard() then
		Kit.text({
			Text = "Click a key here, then press the new one. Esc cancels. Always the same: left click attacks, right click is the heavy attack.",
			FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextWrapped = true, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content,
		})
		for _, group in Rules.GROUPS do
			Sheets.sectionTitle(content, group, nextOrder())
			for _, a in Rules.ACTIONS do
				if a.group == group and not (Rules.hidden and Rules.hidden(a)) then
					local holder = new("Frame", {
						Name = "Bind_" .. a.id, BackgroundColor3 = C.panelHi, BorderSizePixel = 0,
						Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content,
					}, { Kit.corner(8), Kit.padding(8, 12, 8, 12) })
					local words = new("Frame", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.new(1, -116, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 2, Parent = holder }, { Kit.list(2) })
					Kit.text({ Name = "Name", Text = a.name, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 2, Parent = words })
					local note = Kit.text({ Name = "Note", Text = a.hint or "", FontFace = F.ui, TextSize = 12, TextColor3 = C.faint, TextWrapped = true, LayoutOrder = 2, ZIndex = 2, Parent = words })
					local key = new("TextButton", {
						Name = "Key", AutoButtonColor = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(108, 32),
						BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Text = "", FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, ZIndex = 3, Parent = holder,
					}, { Kit.corner(5) })
					local stroke = Kit.stroke(C.stroke, 1, 0.2)
					stroke.Parent = key
					local r = { key = key, stroke = stroke, note = note, hint = a.hint, error = nil :: string? }
					rows[a.id] = r
					key.Activated:Connect(function()
						if listening and listening.id == a.id then
							stopListening()
						else
							listening = { id = a.id }
							Binds.capturing = true
						end
						for _, other in rows do
							other.error = nil
						end
						paintAll()
					end)
				end
			end
		end
		conn = UserInputService.InputBegan:Connect(function(input)
			local l = listening
			if not l or input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			local name = input.KeyCode.Name
			stopListening()
			if name ~= "Escape" then
				local ok, why = Binds.bind(l.id, name)
				if ok then
					save()
				else
					rows[l.id].error = why
				end
			end
			paintAll()
		end)
	else
		Kit.text({
			Text = "On a phone the buttons are on the screen. The LOCK button on the right is the shift lock.",
			FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextWrapped = true, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content,
		})
	end

	Sheets.sectionTitle(content, "Camera and sprint", nextOrder())
	local function onOff(id: string, label: string)
		Settings.choice(content, nextOrder(), label, { { id = "on", name = "On" }, { id = "off", name = "Off" } }, if Binds.opt(id) == false then "off" else "on", function(pick)
			Binds.setOption(id, pick == "on")
			save()
		end)
	end
	onOff("shiftLock", "Shift lock")
	Settings.choice(content, nextOrder(), "Sprint", { { id = "hold", name = "Hold the key" }, { id = "toggle", name = "Press once" } }, Binds.opt("sprintMode") or "hold", function(pick)
		Binds.setOption("sprintMode", pick)
		save()
	end)
	local sens = Rules.OPTIONS.sensitivity
	Settings.slider(content, nextOrder(), "Camera speed", ((tonumber(Binds.opt("sensitivity")) or 1) - sens.min) / (sens.max - sens.min), function(v)
		Binds.setOption("sensitivity", sens.min + v * (sens.max - sens.min))
		save()
	end, function(v)
		return string.format("%.1fx", sens.min + v * (sens.max - sens.min))
	end)
	onOff("fovFx", "Speed zoom (the view widens when you sprint or dash)")
	onOff("landShake", "Landing shake")
	onOff("camLag", "Soft camera follow")
	onOff("fightCam", "Cinematic fights (the camera moves with your blows and dodges)")

	Kit.button({
		name = "ResetControls",
		text = "Reset to default",
		style = "ghost",
		size = UDim2.new(1, 0, 0, 40),
		order = nextOrder(),
		textSize = 14,
		zIndex = 2,
		onClick = function()
			stopListening()
			Binds.reset()
			save()
			for _, r in rows do
				r.error = nil
			end
			paintAll()
			-- (the options above are drawn again from the defaults)
			sheet.close()
			task.delay(0.3, function()
				Settings.openControls(ctx, layer, opts)
			end)
		end,
	}).Parent = content
	paintAll()
	return sheet
end

-- what is playing now, as the music library names it (only here: never on the screen)
function Settings.nowPlaying(parent: Instance, order: number)
	local line = new("TextLabel", {
		Name = "NowPlaying",
		BackgroundTransparency = 1,
		Text = "",
		FontFace = F.uiMedium,
		TextSize = 13,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, 0, 0, 20),
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	})
	local function show()
		local ok, now = pcall(function()
			return (require(script.Parent.Parent.Music) :: any).now()
		end)
		line.Text = if ok and now then string.format("Playing now: %s, by %s", tostring(now.name), tostring(now.by)) else "Nothing is playing right now"
	end
	show()
	task.spawn(function()
		while line.Parent do
			task.wait(2)
			if line.Parent then
				show()
			end
		end
	end)
	return line
end

function Settings.open(ctx, layer: Instance)
	-- four short parts instead of one long list: how you play, the screen, the sound, and the rest
	local sheet = Sheets.open(layer, "Settings", nil, { tall = true, center = true, tabs = true, maxWidth = 680 })
	local list = sheet.content
	local settings = (ctx.state.meta and ctx.state.meta.settings) or {}
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local pages: { [string]: any } = {}
	local fill: { [string]: () -> () } = {}
	local content: any = list
	-- (a part is made the first time it is opened; all of them are as tall, so the window stays)
	local function show(id: string)
		for pid, page in pages do
			page.Visible = pid == id
		end
		if not pages[id] then
			local page = new("Frame", { Name = "Part_" .. id, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = 2, Parent = list }, { Kit.list(8), new("UISizeConstraint", { MinSize = Vector2.new(0, 330) }) })
			pages[id] = page
			content = page
			fill[id]()
		end
		list.CanvasPosition = Vector2.zero
	end

	-- (BitLeveling) the live city's cutscenes and camera (client/Cinematics, client/PlayerCamera):
	-- kept on Kit for the session, and offered to the server quietly (kept if it keeps them)
	local function quietSave(key: string, value: any)
		task.spawn(function()
			pcall(function()
				local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim"):FindFirstChild("Remotes")
				remotes:FindFirstChild("Request"):InvokeServer("setSetting", { key = key, value = value })
			end)
		end)
	end
	function fill.play()
		-- the keys and the camera (their own sheet)
		Sheets.row(content, nextOrder(), { title = "Controls", desc = "Change your keys, shift lock, sprint and the camera.", accent = C.accentHi, onClick = function()
			sheet.close()
			task.delay(0.25, function()
				Settings.openControls(ctx, layer)
			end)
		end })

		-- (client/Notices) what comes up by itself: everything, what matters, or only danger. The rest
		-- is on the News page
		Settings.choice(content, nextOrder(), "Notices", { { id = "all", name = "All" }, { id = "important", name = "Important" }, { id = "quiet", name = "Quiet" } }, settings.notices or "important", function(id)
			ctx.actions.setSetting("notices", id)
		end, "What may pop up by itself.")
		-- (UI/FirstTips) one line, the first time you do something
		Settings.choice(content, nextOrder(), "Tips the first time", { { id = "on", name = "On" }, { id = "off", name = "Off" } }, if settings.tips == false then "off" else "on", function(id)
			ctx.actions.setSetting("tips", id == "on")
		end, "One line the first time you do something.")
		-- (UI/PlayedCard) a card with a clock on it; without one, doing nothing is a button
		Settings.choice(content, nextOrder(), "Story clock", { { id = "on", name = "On" }, { id = "off", name = "Off" } }, if settings.storyClock == false then "off" else "on", function(id)
			ctx.actions.setSetting("storyClock", id == "on")
		end, "Some cards must be answered in time.")
		-- Full: a Gate's fade and title, a short look at a boss. Short: name cards only (the camera is
		-- never taken for a Gate or a boss) and fights only on the life screens. Off: none.
		Settings.choice(content, nextOrder(), "Cutscenes", { { id = "full", name = "Full" }, { id = "short", name = "Short" }, { id = "off", name = "Off" } }, if settings.cutscenes == "fights" then "short" else (settings.cutscenes or "full"), function(id)
			ctx.actions.setSetting("cutscenes", id)
			Kit.cineLength = if id == "short" then "short" else "full"
		end, "Short: names only, the camera stays yours.")
		if Theme.isHunter() then
			-- (client/OpeningSeven: seven seconds; whatever was chosen before, it is on or off now)
			Settings.choice(content, nextOrder(), "Opening when you join", { { id = "short", name = "On" }, { id = "off", name = "Off" } }, if settings.intro == "off" then "off" else "short", function(id)
				ctx.actions.setSetting("intro", id)
			end, "Seven seconds. SKIP or Space ends it.")
		else
			Settings.choice(content, nextOrder(), "Intro when you join", { { id = "full", name = "Full" }, { id = "short", name = "Short" }, { id = "off", name = "Off" } }, settings.intro or "short", function(id)
				ctx.actions.setSetting("intro", id)
			end)
		end
		-- back to the title and the main menu (the life waits: Continue picks it up again)
		if ctx.actions.toMainMenu then
			Sheets.row(content, nextOrder(), { title = "Main menu", desc = "Back to the title screen. Your life waits for you.", accent = C.accent, onClick = function()
				sheet.close()
				task.delay(0.25, ctx.actions.toMainMenu)
			end })
		end
	end
	function fill.screen()
		Settings.choice(content, nextOrder(), "Interface size", {
			{ id = "small", name = "Small" },
			{ id = "auto", name = "Auto" },
			{ id = "big", name = "Big" },
			{ id = "huge", name = "Huge" },
		}, settings.uiScale or "auto", function(id)
			ctx.actions.setSetting("uiScale", id)
		end)
		-- (client/Graphics) Low cuts particles, lights, shadows, cloth, the far crowd and the camera's
		-- shake and zoom, for laptops and phones; Auto measures the frame rate and picks
		Settings.choice(content, nextOrder(), "Graphics", {
			{ id = "auto", name = "Auto" },
			{ id = "low", name = "Low" },
			{ id = "medium", name = "Medium" },
			{ id = "high", name = "High" },
		}, settings.graphics or "auto", function(id)
			ctx.actions.setSetting("graphics", id)
		end, "Auto looks at how smooth it runs.")
		Settings.choice(content, nextOrder(), "3D fight effects", { { id = "full", name = "Full" }, { id = "lite", name = "Lite" }, { id = "flat", name = "Off" } }, settings.vfx or "full", function(id)
			-- (v0.18) Lite: fewer particles and no flashing lights; Off: the flat fight screens
			ctx.actions.setSetting("vfx", id)
		end, "Lite and Off are easier on an old phone.")
		-- (client/CrownAura) what S+ Hunters and Monarchs carry all the time: lit eyes, a low aura
		Settings.choice(content, nextOrder(), "Auras", { { id = "on", name = "On" }, { id = "off", name = "Off" } }, if settings.auras == false then "off" else "on", function(id)
			ctx.actions.setSetting("auras", id == "on")
		end, "The light S+ Hunters and Monarchs carry.")
		-- (UI/Motion) Reduced: no idle glows or pulses, no rolling numbers, ripples or sweeps, no
		-- screen shake; things change at once. (Lite fight effects also shorten the menus' motion.)
		Settings.choice(content, nextOrder(), "Motion", { { id = "full", name = "Full" }, { id = "reduced", name = "Reduced" } }, if settings.motion == "reduced" then "reduced" else "full", function(id)
			ctx.actions.setSetting("motion", id)
		end, "Reduced: no pulses, sweeps or shaking.")
		Settings.choice(content, nextOrder(), "Screen shake and flashes", { { id = "on", name = "On" }, { id = "off", name = "Off" } }, if settings.effects == false then "off" else "on", function(id)
			ctx.actions.setSetting("effects", id == "on")
		end)
		Settings.choice(content, nextOrder(), "Camera shake", { { id = "full", name = "Full" }, { id = "gentle", name = "Gentle" }, { id = "off", name = "Off" } }, Kit.cameraShake or settings.camShake or "full", function(id)
			Kit.cameraShake = id
			Kit.shakeScale = ({ full = 1, gentle = 0.45, off = 0 })[id] or 1
			quietSave("camShake", id)
		end)
		Kit.text({
			Text = "Playing on " .. Layout.kind() .. ".",
			FontFace = F.ui,
			TextSize = 12,
			TextColor3 = C.faint,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = content,
		})
	end
	function fill.sound()
		Settings.choice(content, nextOrder(), "Music", { { id = "on", name = "On" }, { id = "off", name = "Off" } }, if settings.music == false then "off" else "on", function(id)
			ctx.actions.setSetting("music", id == "on")
		end)
		Settings.slider(content, nextOrder(), "Music volume", settings.musicVolume or 0.6, function(v)
			ctx.actions.setSetting("musicVolume", v)
		end)
		Settings.nowPlaying(content, nextOrder())
		Settings.slider(content, nextOrder(), "Effects volume", settings.sfxVolume or 0.8, function(v)
			ctx.actions.setSetting("sfxVolume", v)
		end)
		Settings.slider(content, nextOrder(), "Button and menu sounds", settings.uiVolume or 0.7, function(v)
			ctx.actions.setSetting("uiVolume", v)
		end)
	end
	function fill.more()



		local function link(name: string, text: string, desc: string, fn, accent: Color3?)
			Sheets.row(content, nextOrder(), { title = text, desc = desc, accent = accent, onClick = function()
				sheet.close()
				task.delay(0.25, fn)
			end })
		end
		link("Surnames", "Family name", "Roll for a family name. Rarer names carry a small trait.", function()
			ctx.actions.openSurnames()
		end)
		if Theme.isHunter() then
			link("AllKeys", "All keys", "What to press for what, on one page.", function()
				(require(script.Parent:WaitForChild("AllKeys")) :: any).open(layer:FindFirstAncestorOfClass("ScreenGui") :: any, { change = function()
					Settings.openControls(ctx, layer)
				end })
			end, C.accent)
			link("HowTo", "How to play", "Six short cards.", function()
				ctx.actions.openHowTo()
			end, C.accent)
		end
		link("Guide", Theme.word("guide", "Guidebook"), if Theme.isHunter() then "What everything does: stats, fights, talents, gear, guilds." else "How to play, and what everything does: stats, fights, talents, gear, factions.", function()
			ctx.actions.openGuide()
		end, C.accent)
		link("Tutorial", "Quick tour", "The tour of the screen again.", function()
			ctx.actions.startTutorial()
		end)
		if Theme.isHunter() and ctx.actions.watchOpening then
			link("Intro", "Watch the opening", "Seven seconds on the bridge, with your own Hunter.", function()
				ctx.actions.watchOpening()
			end)
			link("StoryFilm", "Watch the story film", "The night you were six. Half a minute.", function()
				ctx.actions.watchOpening(true)
			end)
		else
			link("Intro", "Watch the intro", "The full opening again.", function()
				ctx.actions.playIntro(true)
			end)
		end
		if ctx.info and (ctx.info.storeOpen or (ctx.info.storeOpen == nil and not ctx.info.fanWork)) then
			link("Store", "Store", if Theme.isHunter() then string.format("%s, boosts and looks.", (ctx.info and ctx.info.lunacy) or "Crystals") else "Lunacy, family-name rolls, boosts, passes and looks.", function()
				ctx.actions.openStore()
			end)
		end
		if ctx.state.isAdmin then
			link("Admin", "Mod menu", "Start events, change today's event, edit any player's life, announce.", function()
				ctx.actions.openAdmin()
			end, C.crimson)
		end
		if ctx.info and ctx.info.fanWork then
			Kit.text({
				Text = (ctx.info.meta and ctx.info.meta.fanNote) or "A fan game set in Project Moon's City. Not affiliated with or endorsed by Project Moon.",
				FontFace = F.serifItalic,
				TextSize = 12,
				TextColor3 = C.faint,
				LayoutOrder = nextOrder(),
				ZIndex = 2,
				Parent = content,
			})
		end
	end
	local tabs = Kit.tabs({ name = "SettingsTabs", parent = sheet.tabRow or list, size = UDim2.fromScale(1, 1), at = "play", items = { { "play", "PLAY" }, { "screen", "SCREEN" }, { "sound", "SOUND" }, { "more", "MORE" } }, onPick = show })
	show("play")
	sheet.setTab = function(id: string)
		tabs.set(id)
		show(id)
	end
	return sheet
end

return Settings
