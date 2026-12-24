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
		group = opts.group, hold = opts.hold and math.clamp(opts.hold, 3, 5), sound = opts.sound,
	})
end

function Celebrate.daily(ctx, layer: Instance, daily)
	local scrim = Kit.scrim(layer, 1)
	Kit.tween(scrim, 0.2, { BackgroundTransparency = 0.35 })
	local card = Kit.panel({
		Name = "Daily",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -24, 0, 0),
		ZIndex = 2,
		Parent = layer,
	}, nil, C.accentHi)
	Kit.padding(18, 16, 18, 16).Parent = card
	Kit.list(10, nil, Enum.HorizontalAlignment.Center).Parent = card
	Kit.caps({ Text = (ctx.info and ctx.info.meta and ctx.info.meta.dailyTitle) or "Daily lantern", FontFace = F.type, TextSize = 14, TextColor3 = C.crimsonHi, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1, ZIndex = 2, Parent = card })
	Kit.caps({
		Text = string.format("Day %d of your streak", daily.streak or 1),
		FontFace = F.display,
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 30),
		LayoutOrder = 2,
		ZIndex = 2,
		Parent = card,
	})
	local row = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 58),
		LayoutOrder = 3,
		ZIndex = 2,
		Parent = card,
	}, { Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center) })
	local glowName = ((ctx.info and ctx.info.meta and ctx.info.meta.glowName) or "Glow")
	for i, amount in daily.rewards or {} do
		local done = i <= (daily.day or 1)
		local today = i == (daily.day or 1)
		local box = new("Frame", {
			BackgroundColor3 = if today then C.accent elseif done then C.panelHi else C.panelLo,
			BorderSizePixel = 0,
			Size = UDim2.new(1 / 7, -6, 1, 0),
			LayoutOrder = i,
			ZIndex = 2,
			Parent = row,
		}, { Kit.corner(8), Kit.stroke(if today then C.accentHi else C.strokeHi, 1, if today then 0.2 else 0.86) })
		new("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = string.format('DAY %d\n<font size="17">+%d</font>', i, amount),
			RichText = true,
			FontFace = F.displayMed,
			TextSize = 12,
			TextColor3 = if today then C.onAccent elseif done then C.text else C.faint,
			ZIndex = 3,
			Parent = box,
		})
	end
	Kit.text({
		Text = string.format("+%d %s today.", daily.glow or 1, glowName)
			.. (if daily.unlocked then "  Unlocked: " .. Format.escape(daily.unlocked) .. "." else "")
			.. "  Come back tomorrow to keep the streak going.",
		FontFace = F.serif,
		TextSize = 14,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = 4,
		ZIndex = 2,
		Parent = card,
	})
	local close
	local button = Kit.button({
		text = "Collect",
		style = "primary",
		size = UDim2.new(1, 0, 0, 44),
		order = 5,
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
		TextColor3 = C.paperHi,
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
		TextColor3 = C.paperHi,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 7,
		Parent = strip,
	})
	local current = nil
	local endsAt = 0
	strip.Activated:Connect(function()
		if current and ctx.prompt then
			local buttons = { { label = "OK", style = "ghost" } }
			if current.expedition and ctx.actions.openCrew then
				table.insert(buttons, 1, { label = "Find a " .. Theme.word("crew", "crew"), style = "danger", onClick = function()
					ctx.actions.openCrew()
				end })
			end
			ctx.prompt({ title = current.name, text = current.text, buttons = buttons })
		end
	end)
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
