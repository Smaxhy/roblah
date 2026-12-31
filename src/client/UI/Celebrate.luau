--[[
	Celebrations:
		Celebrate.banner(ctx, layer, { title, sub, color })   something good: a small card (client/Notices)
		Celebrate.daily(ctx, layer, daily)                     the login-streak reward
		Celebrate.world(ctx, parent)                           the world-event strip (returns an updater)
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local Vfx = require(script.Parent.Vfx)
local Notices = require(script.Parent.Parent:WaitForChild("Notices")) :: any

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local Celebrate = {}

-- Something good happened. Never a banner over the middle any more: a small card in the one queue
-- (client/Notices). opts: title, sub, color, sound, hold, notice (its level, "important" by
-- default), group (several of the same group are one card: what a year brought)
function Celebrate.banner(_ctx, _layer: Instance?, opts)
	Notices.send({
		title = opts.title, text = opts.sub or "", tone = "good", color = opts.color, icon = opts.icon or "misc.star",
		level = opts.notice or "important", key = "celebrate|" .. tostring(opts.title) .. "|" .. tostring(opts.sub or ""),
		group = opts.group, line = opts.line, hold = opts.hold and math.clamp(opts.hold, 3, 5), sound = opts.sound,
	})
end

-- THE DAY'S REWARD: once a day, when the life screen is clear (client/App). The seven days in a row with
-- today's lit, then everything today gave and what each is for. The seventh day's prize by its name.
function Celebrate.daily(ctx, layer: Instance, daily)
	local meta = (ctx.info and ctx.info.meta) or {}
	local glowName = meta.glowName or "Glow"
	local today = daily.day or 1
	local scrim = Kit.scrim(layer, 1)
	Kit.tween(scrim, 0.2, { BackgroundTransparency = 0.35 })
	local card = Kit.panel({
		Name = "Daily",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -24, 0, 0),
		ZIndex = 2,
		Parent = layer,
	}, { new("UISizeConstraint", { MaxSize = Vector2.new(580, 4000) }) }, C.accentHi)
	Kit.padding(18, 16, 16, 16).Parent = card
	Kit.list(12, nil, Enum.HorizontalAlignment.Center).Parent = card
	local head = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = 2, Parent = card }, { Kit.list(2) })
	Kit.caps({ Text = meta.dailyTitle or "Daily reward", FontFace = F.type, TextSize = 13, TextColor3 = C.accentHi, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1, ZIndex = 2, Parent = head })
	Kit.text({
		Name = "Streak",
		Text = if (daily.streak or 1) > 1 then string.format("%d days in a row", daily.streak) else "Welcome back",
		FontFace = F.display,
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = 2,
		ZIndex = 2,
		Parent = head,
	})
	-- a small mark: a crystal standing on its corner, a name plate, a star
	local function mark(parent: any, kind: string, color: Color3, px: number, z: number): any
		if kind == "gem" then
			return new("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, Size = UDim2.fromOffset(px * 0.7, px * 0.7), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z, Parent = parent }, {
				Kit.corner(3), new("UIGradient", { Rotation = 45, Color = ColorSequence.new(color:Lerp(C.light, 0.55), color:Lerp(C.shade, 0.15)) }),
			})
		end
		local e = (require(script.Parent:WaitForChild("Emblem")) :: any).make(if kind == "name" then "act.pen" else "act.star", px, color)
		e.AnchorPoint = Vector2.new(0.5, 0.5)
		e.Parent = parent
		Kit.raise(e, z)
		return e
	end
	-- ── the seven days ──
	local row = new("Frame", { Name = "Days", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 78), LayoutOrder = 2, ZIndex = 2, Parent = card }, { Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center) })
	local lit: any = nil
	for i, amount in daily.rewards or {} do
		local past, now = i < today, i == today
		local big = i == daily.prizeDay
		local box = new("Frame", {
			Name = "Day" .. i,
			BackgroundColor3 = if now then C.accent elseif past then C.panelHi else C.panelLo,
			BorderSizePixel = 0,
			Size = UDim2.new(1 / 7, -6, 1, 0),
			LayoutOrder = i,
			ZIndex = 2,
			Parent = row,
		}, { Kit.corner(8), Kit.stroke(if now then C.accentHi elseif big then C.money else C.strokeHi, if now or big then 1.5 else 1, if now then 0.1 elseif big then 0.35 else 0.8) })
		local word = if now then C.onAccent elseif past then C.sub else C.faint
		Kit.caps({ Name = "Day", Text = "Day " .. i, TextSize = 12, TextColor3 = word, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 6), ZIndex = 3, Parent = box })
		local m = mark(box, if past then "gem" elseif big then "prize" else "gem", if big then C.money elseif now then C.accentHi else C.accent, if big then 22 else 17, 3)
		m.Position = UDim2.new(0.5, 0, 0, 38)
		if not now and m:IsA("Frame") and m.Name == "Mark" then
			m.BackgroundTransparency = 0.45
		end
		Kit.caps({ Name = "Gives", Text = if past then "Got it" elseif big then "Outfit" else "+" .. amount, FontFace = F.displayMed, TextSize = if past or big then 12 else 14, TextColor3 = word, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 55), ZIndex = 3, Parent = box })
		if now then
			lit = box
		end
	end
	-- ── what today gave, and what it is for ──
	local got = {}
	table.insert(got, { kind = "gem", color = C.accent, text = string.format("+%d %s", daily.glow or 1, glowName), use = "Buys clothes and looks" })
	if (daily.rolls or 0) > 0 then
		table.insert(got, { kind = "name", color = C.strange, text = string.format("+%d name roll%s", daily.rolls, if daily.rolls == 1 then "" else "s"), use = "Try for a better family name" })
	end
	if (daily.lunacy or 0) > 0 then
		table.insert(got, { kind = "gem", color = C.good, text = string.format("+%d %s", daily.lunacy, (ctx.info and ctx.info.lunacy) or meta.premiumName or "Gems"), use = "Spend them in the store" })
	end
	local tiles = new("Frame", { Name = "Got", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 62), LayoutOrder = 3, ZIndex = 2, Parent = card }, { Kit.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center) })
	for i, g in got do
		local t = new("Frame", { Name = "Gain" .. i, BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.new(1 / #got, -6, 1, 0), LayoutOrder = i, ZIndex = 2, Parent = tiles }, { Kit.corner(8) })
		mark(t, g.kind, g.color, 18, 3).Position = UDim2.fromOffset(18, 20)
		Kit.text({ Name = "Gain", Text = g.text, FontFace = F.title, TextSize = 14, TextColor3 = C.text, AutomaticSize = Enum.AutomaticSize.None, TextWrapped = false, Position = UDim2.fromOffset(36, 11), Size = UDim2.new(1, -40, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3, Parent = t })
		Kit.text({ Name = "For", Text = g.use, TextSize = 12, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -16, 0, 28), TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = t })
	end
	local prize = (daily.prize and daily.prize.name) or daily.unlocked
	if prize then
		local plate = new("Frame", { Name = "Prize", BackgroundColor3 = C.money:Lerp(C.panel, 0.82), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 50), LayoutOrder = 4, ZIndex = 2, Parent = card }, { Kit.corner(8), Kit.stroke(C.money, 1.5, 0.3) })
		mark(plate, "prize", C.money, 24, 3).Position = UDim2.fromOffset(26, 25)
		Kit.text({ Name = "Name", Text = Format.escape(prize), FontFace = F.title, TextSize = 17, TextColor3 = C.money, AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(50, 6), Size = UDim2.new(1, -60, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3, Parent = plate })
		Kit.text({ Name = "For", Text = if daily.prize and daily.prize.field then "A new piece to wear. It's in your wardrobe." else "Seven days in a row.", TextSize = 12, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(50, 27), Size = UDim2.new(1, -60, 0, 16), ZIndex = 3, Parent = plate })
	end
	local nextDay = today % 7 + 1
	Kit.text({
		Name = "Tomorrow",
		Text = if nextDay == daily.prizeDay then "Come back tomorrow: a new piece of clothing." else string.format("Come back tomorrow for +%d %s.", (daily.rewards or {})[nextDay] or 1, glowName),
		TextSize = 13,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = 5,
		ZIndex = 2,
		Parent = card,
	})
	local close
	local button = Kit.button({
		name = "Collect",
		text = "Collect",
		style = "primary",
		size = UDim2.new(1, 0, 0, 44),
		order = 6,
		zIndex = 2,
		onClick = function()
			close()
		end,
	})
	button.Parent = card
	local done = false
	function close()
		if done then
			return
		end
		done = true
		ctx.sound("money")
		-- (UI/Motion) out like a prompt: a quick scale down as the shade lifts
		Motion.exit(card, 0.94)
		Kit.tween(scrim, 0.15, { BackgroundTransparency = 1 })
		task.delay(0.16, function()
			pcall(function()
				scrim:Destroy()
				card:Destroy()
			end)
		end)
	end
	-- (UI/Layers: the one thing on the screen until it is collected; Backspace collects it)
	;(require(script.Parent:WaitForChild("Layers")) :: any).open(card, { kind = "ask", name = "Daily", close = close, scrim = scrim })
	Motion.enter(card, 0.92)
	ctx.sound("unlock")
	-- today's box answers: a ring and a few sparks (a big day has more)
	task.delay(0.28, function()
		if done or not lit or not lit.Parent then
			return
		end
		Motion.bump(lit)
		Vfx.ring(lit, nil, C.accentHi, 120, 3)
		Vfx.burst(lit, nil, if prize then C.money else C.accentHi, if prize then 26 else 12, if prize then 150 else 80)
	end)
	return close
end

-- The world-event strip. Returns set(world | nil).
function Celebrate.world(ctx, parent: Instance)
	local strip = new("TextButton", {
		Name = "WorldEvent",
		AutoButtonColor = false,
		BackgroundColor3 = C.crimson,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 38),
		Text = "",
		Visible = false,
		ZIndex = 6,
		Parent = parent,
	}, { Kit.corner(3), Kit.padding(0, 12, 0, 12) })
	local stripes = Kit.stripes(strip, Color3.fromRGB(0, 0, 0), 0.78, 6)
	stripes.ZIndex = 6
	local head = Kit.caps({
		Text = "",
		FontFace = F.display,
		TextSize = 14,
		TextColor3 = C.light,
		Size = UDim2.new(1, -64, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 7,
		Parent = strip,
	})
	local timer = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 60, 1, 0),
		Text = "",
		FontFace = F.mono,
		TextSize = 13,
		TextColor3 = C.light,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 7,
		Parent = strip,
	})
	local current = nil
	local endsAt = 0
	local function pressed()
		if current and ctx.prompt then
			local buttons = { { label = "OK", style = "ghost" } }
			if current.expedition and ctx.actions.openCrew then
				table.insert(buttons, 1, { label = "Find a " .. Theme.word("crew", "crew"), style = "danger", onClick = function()
					ctx.actions.openCrew()
				end })
			end
			ctx.prompt({ title = current.name, text = current.text, buttons = buttons })
		end
	end
	strip.Activated:Connect(pressed)
	Kit.reach(strip, 38, pressed)
	task.spawn(function()
		while strip.Parent do
			task.wait(1)
			if current then
				local left = math.max(0, math.floor(endsAt - os.clock()))
				timer.Text = string.format("%d:%02d", left // 60, left % 60)
			end
		end
	end)
	return function(world)
		if not world or world.ended then
			current = nil
			strip.Visible = false
			return
		end
		current = world
		endsAt = os.clock() + (world.secondsLeft or 0)
		strip.BackgroundColor3 = if world.tone == "danger" then C.crimson elseif world.tone == "strange" then Theme.dim.teal else C.accentLo
		stripes.Visible = world.tone == "danger"
		head.Text = string.upper(world.headline or world.name or "")
		strip.Visible = true
	end
end

return Celebrate
