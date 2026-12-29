--[[
	WHAT YOU DID, AND WHAT YOU GOT (the Monarch Invasion, client): one plate, once, when the Monarch has
	fallen or left and you have seen it. Your place and your damage big, the five who did the most, and under
	them everything that is yours now, counting up. One button; it goes by itself after a while.
	SOMETHING OF THE MONARCH'S OWN is rare, so it gets a moment of its own: a band stays shut while the numbers run
	up, a line of light opens in it, and there it is, turning, with its name. The plate waits longer for it.
	Whoever only watched sees how it ended and who did it, without rows of zeros.

		result = { won, outcome, lord, rank, line, place, of, dealt, best, helped, share, top = { { name, dealt, me } },
		           money, xp, shards, items = { { id, name, text, color, own? } }, seconds }
]]
local RunService = game:GetService("RunService")
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local U, O = UDim2.new, UDim2.fromOffset

local Plate = {}
Plate.WAIT = { won = 6.6, lost = 5.4 } -- (its fall is worth seeing first: client/Invasion/Body)
Plate.STAYS = 16
Plate.SHUT = 1.7 -- (seconds before the band opens on something of the Monarch's own)
Plate.up = false

function Plate.new(env: any): any
	local ui = script.Parent.Parent:WaitForChild("UI")
	local Theme = require(ui:WaitForChild("Theme")) :: any
	local UiKit = require(ui:WaitForChild("Kit")) :: any
	local Format = require(ui:WaitForChild("Format")) :: any
	local Notices = env.kit.mod("Notices")
	local C, FN, T, TY = Theme.colors, Theme.fonts, Theme.tint, Theme.type
	local new = UiKit.new
	local it: any = {}
	local card: any = nil
	local waiting: any = nil
	if Notices and Notices.busyWhen then
		Notices.busyWhen("monarchPlate", function()
			return Plate.up
		end)
	end

	local function word(props: any): any
		local d: any = { BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = FN.uiBold, TextColor3 = C.text, TextSize = TY.body, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" }
		for k, v in props do
			d[k] = v
		end
		return new("TextLabel", d)
	end
	local function short(n: number): string
		if n >= 1e9 then
			return string.format("%.2fB", n / 1e9)
		elseif n >= 1e6 then
			return string.format("%.2fM", n / 1e6)
		elseif n >= 1e4 then
			return string.format("%.1fk", n / 1e3)
		end
		return tostring(math.floor(n))
	end

	local function close()
		local c = card
		card = nil
		Plate.up = false
		if c then
			if c.loop then
				c.loop:Disconnect()
			end
			c.gui:Destroy()
		end
	end

	-- one of the Monarch's own things: shut, a line of light, and open. step(age): the plate's own clock
	local function treasure(f: any, item: any, color: Color3, lord: any, at: any, size: any): any
		local h = size.Y.Offset
		local row = new("Frame", { Name = "Treasure", BackgroundColor3 = C.panelLo:Lerp(BLACK, 0.35), BorderSizePixel = 0, ClipsDescendants = true, Position = at, Size = size, Parent = f }, { UiKit.corner(6) })
		local edge = new("UIStroke", { Color = color, Thickness = 1.5, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = row })
		-- what is behind it: its light, the thing itself, its name
		local inside = new("Frame", { Name = "Inside", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = row })
		new("Frame", { Name = "Light", BackgroundColor3 = color, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = inside }, {
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.72), NumberSequenceKeypoint.new(1, 0.9) }) }),
		})
		local px = h - 8
		local stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = O(px / 2 + 6, h / 2), Size = O(px, px), ZIndex = 2, Parent = inside })
		pcall(function()
			(require(ui:WaitForChild("ItemPreview")) :: any).item(stage, item.id, { size = UDim2.fromScale(1, 1), frame = false, tag = false, zIndex = 3, speed = 1.1 })
		end)
		local x = px + 20
		-- (a long name on an upright phone: three smaller lines, never one that is cut off)
		local long = size.X.Offset < 400 and #tostring(item.name or "") > 22
		word({ Name = "From", Position = O(x, 12), Size = U(1, -x - 12, 0, 18), TextSize = TY.label, TextColor3 = lord.glow, Text = "LEFT BY " .. string.upper(lord.name), ZIndex = 3, Parent = inside })
		word({ Name = "Name", Position = O(x, 30), Size = U(1, -x - 12, 0, 50), FontFace = FN.display, TextSize = if long then TY.body else TY.title, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Center, Text = tostring(item.name or ""), ZIndex = 3, Parent = inside })
		word({ Name = "What", Position = O(x, 82), Size = U(1, -x - 12, 0, h - 90), FontFace = FN.uiMedium, TextSize = TY.label, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Text = tostring(item.text or ""), ZIndex = 3, Parent = inside })
		-- and in front of it
		local slit = new("Frame", { Name = "Slit", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(0, 2), ZIndex = 5, Parent = row }, {
			new("UIGradient", { Color = ColorSequence.new(lord.glow, color), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }),
		})
		local wait_ = word({ Name = "Waits", Position = U(0, 0, 0.5, 8), Size = U(1, 0, 0, 24), TextSize = TY.body, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, Text = "Something is lying where it fell...", ZIndex = 5, Parent = row })
		local t: any = {}
		function t.step(age: number)
			local left = Plate.SHUT - age
			if left > 0 then
				-- (the line grows, thin, until there is no holding it)
				local k = math.clamp(age / Plate.SHUT, 0, 1)
				slit.Size = U(0.1 + 0.9 * k * k, 0, 0, 2 + math.floor(3 * k * (1 + 0.5 * math.sin(age * 30))))
				edge.Transparency = 0.6 - 0.5 * k
				return
			end
			if not t.open then
				t.open = true
				inside.Visible, wait_.Visible = true, false
				edge.Transparency, edge.Thickness = 0, 2.5
				env.kit.sound(nil, "holy.swell", nil, 0.9, 1.1)
			end
			local k = math.clamp(-left / 0.4, 0, 1)
			slit.Size = U(1, 0, k ^ 0.4, 5)
			slit.BackgroundTransparency = k
			slit.Visible = k < 1
			-- (the thing comes out of the light a little too big, and settles)
			local e = 1 - (1 - math.clamp(-left / 0.35, 0, 1)) ^ 3
			local s = px * (1 + 0.35 * (1 - e))
			stage.Size = O(s, s)
		end
		return t
	end

	local function open(r: any)
		close()
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local wide = v.X >= 700
		local lord = env.lords.byId[r.lord] or env.lords.LIST[1]
		local took = (tonumber(r.dealt) or 0) > 0 or (tonumber(r.helped) or 0) > 0
		local paid = r.money ~= nil or r.xp ~= nil
		local items = type(r.items) == "table" and r.items or {}
		local W = if wide then 620 else math.min(v.X - 20, 420)
		local top = r.top or {}
		local rowsH = #top * 26
		-- (its last words take two lines on an upright phone)
		local two = not wide and #tostring(r.line or "") > 40
		local headH = if two then 108 else 92
		local bodyH = if wide then math.max(if took then 136 else 0, rowsH + 24) else (if took then 104 else 0) + rowsH + 30
		-- (on an upright phone what an item is takes two lines)
		local itemH = if wide then 44 else 60
		-- (something of the Monarch's own stands there as itself, not as a line)
		local ownH = if wide then 132 else 146
		local own = 0
		for _, item in items do
			own += if item.own then 1 else 0
		end
		local paidH = (if paid then 58 else 0) + (#items - own) * (itemH + 6) + own * (ownH + 6)
		local H = headH + bodyH + paidH + 74
		local gui = new("ScreenGui", { Name = "MonarchPlate", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = env.gui and env.gui.Parent })
		-- (solid: the big words in the sky behind it are lit and would shine through)
		local f = new("Frame", { Name = "Plate", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.panelLo, BackgroundTransparency = 0, BorderSizePixel = 0, Position = UDim2.fromScale(0.5, 0.52), Size = O(W, H), Parent = gui }, {
			UiKit.corner(10),
			new("UIStroke", { Color = lord.color, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			new("UIScale", { Name = "Fit", Scale = 1 }),
		})
		-- (never taller than the screen)
		local fits = math.min(1, (v.Y - 24) / H)
		f.Size = O(W, H)
		-- the head: in the Monarch's own light
		new("Frame", { Name = "Glow", BackgroundColor3 = lord.color, BackgroundTransparency = 0.55, BorderSizePixel = 0, Size = U(1, 0, 0, headH - 6), Parent = f }, {
			UiKit.corner(10),
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }) }),
		})
		word({ Name = "Kicker", Position = O(22, 10), Size = U(1, -44, 0, 18), TextSize = TY.label, TextColor3 = lord.glow, Text = "MONARCH INVASION", ZIndex = 2, Parent = f })
		word({ Name = "Title", Position = O(22, 26), Size = U(1, -44, 0, 36), FontFace = FN.display, TextSize = if wide then TY.hero else TY.big, Text = string.upper(lord.name) .. (if r.won then " HAS FALLEN" else " HAS LEFT"), ZIndex = 2, Parent = f })
		word({ Name = "Line", Position = O(22, 62), Size = U(1, -44, 0, if two then 36 else 20), FontFace = FN.uiMedium, TextSize = TY.body, TextWrapped = two, TextYAlignment = if two then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center, TextColor3 = C.sub, Text = tostring(r.line or ""), ZIndex = 2, Parent = f })

		local y = headH
		local left = if wide then 250 else W - 44
		local counters = {}
		-- YOUR PART
		if took then
			local place = tonumber(r.place) or 0
			local big = word({ Name = "Place", Position = O(22, y), Size = O(left, 46), FontFace = FN.display, TextSize = TY.stage, TextColor3 = if place == 1 then T.gold elseif place <= 3 then lord.glow else C.text, Text = "#" .. place, Parent = f })
			word({ Name = "Of", Position = O(22, y + 44), Size = O(left, 18), TextSize = TY.label, TextColor3 = C.sub, Text = if place == 1 then "NOBODY DID MORE THAN YOU" else string.format("OF %d WHO FOUGHT", tonumber(r.of) or 1), Parent = f })
			local function fact(i: number, name: string, value: number)
				local x = if wide then 22 else 22 + left * 0.45
				local yy = if wide then y + 68 + (i - 1) * 22 else y + 4 + (i - 1) * 22
				local w = if wide then left - 20 else left * 0.55
				word({ Name = "Name", Position = O(x, yy), Size = O(w, 20), TextSize = TY.body, TextColor3 = C.sub, Text = name, Parent = f })
				local n = word({ Name = "Value", Position = O(x, yy), Size = O(w, 20), FontFace = FN.display, TextSize = TY.head, TextXAlignment = Enum.TextXAlignment.Right, Text = "0", Parent = f })
				table.insert(counters, { label = n, to = value, say = short })
			end
			fact(1, "Damage", tonumber(r.dealt) or 0)
			fact(2, "Best blow", tonumber(r.best) or 0)
			if (tonumber(r.helped) or 0) > 0 then
				fact(3, "Healed, guarded", tonumber(r.helped) or 0)
			end
			_ = big
		end
		-- WHO DID THE MOST
		do
			local x = if wide then (if took then 292 else 22) else 22
			local w = W - x - 22
			local yy = if wide then y else y + (if took then 104 else 0)
			word({ Name = "Head", Position = O(x, yy), Size = O(w, 18), TextSize = TY.label, TextColor3 = lord.color, Text = "WHO HURT IT THE MOST", Parent = f })
			local most = math.max(1, top[1] and tonumber(top[1].dealt) or 1)
			for i, t in top do
				local row = new("Frame", { Name = "Row" .. i, BackgroundColor3 = if t.me then lord.color else WHITE, BackgroundTransparency = if t.me then 0.8 else 0.95, BorderSizePixel = 0, Position = O(x, yy + 20 + (i - 1) * 26), Size = O(w, 23), Parent = f }, { UiKit.corner(3) })
				new("Frame", { Name = "Bar", BackgroundColor3 = if t.me then lord.color else lord.color:Lerp(C.panelLo, 0.5), BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp((tonumber(t.dealt) or 0) / most, 0.01, 1), 1), Parent = row }, { UiKit.corner(3) })
				word({ Name = "Who", Position = O(8, 0), Size = U(1, -90, 1, 0), ZIndex = 2, Text = string.format("%d  %s", i, tostring(t.name or "")), Parent = row })
				word({ Name = "Dealt", Position = U(1, -88, 0, 0), Size = U(0, 80, 1, 0), FontFace = FN.display, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2, Text = short(tonumber(t.dealt) or 0), Parent = row })
			end
		end
		y += bodyH + 6
		-- WHAT IS YOURS NOW
		if paid then
			local cells = {}
			if (tonumber(r.xp) or 0) > 0 then
				table.insert(cells, { "XP", tonumber(r.xp), T.blue, function(n: number)
					return "+" .. short(n)
				end })
			end
			if (tonumber(r.money) or 0) > 0 then
				table.insert(cells, { "MONEY", tonumber(r.money), T.gold, function(n: number)
					return "+" .. Format.money(math.floor(n))
				end })
			end
			if (tonumber(r.shards) or 0) > 0 then
				table.insert(cells, { "MANA SHARDS", tonumber(r.shards), T.teal, function(n: number)
					return "+" .. math.floor(n)
				end })
			end
			local w = (W - 44 - (#cells - 1) * 8) / math.max(1, #cells)
			for i, c in cells do
				local cell = new("Frame", { Name = c[1], BackgroundColor3 = c[3], BackgroundTransparency = 0.86, BorderSizePixel = 0, Position = O(22 + (i - 1) * (w + 8), y), Size = O(w, 50), Parent = f }, { UiKit.corner(5) })
				local n = word({ Name = "Value", Position = O(0, 5), Size = U(1, 0, 0, 24), FontFace = FN.display, TextSize = TY.title, TextColor3 = c[3], TextXAlignment = Enum.TextXAlignment.Center, Text = c[4](0), Parent = cell })
				-- (a rich Hunter's money is a long word: it gets smaller, never cut)
				n.Size, n.Position = U(1, -10, 0, 24), O(5, 5)
				new("UITextSizeConstraint", { MaxTextSize = TY.title, MinTextSize = 9, Parent = n })
				n.TextScaled = true
				word({ Name = "What", Position = O(0, 28), Size = U(1, 0, 0, 16), TextSize = TY.small, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, Text = c[1], Parent = cell })
				table.insert(counters, { label = n, to = c[2], say = c[4] })
			end
			y += 58
		end
		-- something of its own: the best of all
		local shut: { any } = {}
		for _, item in items do
			local color = if typeof(item.color) == "Color3" then item.color elseif type(item.color) == "table" then Color3.fromRGB(item.color[1], item.color[2], item.color[3]) else T.gold
			if item.own then
				table.insert(shut, treasure(f, item, color, lord, O(22, y), O(W - 44, ownH)))
				y += ownH + 6
				continue
			end
			local row = new("Frame", { Name = "Item", BackgroundColor3 = color, BackgroundTransparency = 0.82, BorderSizePixel = 0, Position = O(22, y), Size = O(W - 44, itemH), Parent = f }, { UiKit.corner(5), new("UIStroke", { Color = color, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
			word({ Name = "Name", Position = O(12, 3), Size = U(1, -24, 0, 21), FontFace = FN.display, TextSize = TY.head, TextColor3 = color, Text = tostring(item.name or ""), Parent = row })
			word({ Name = "What", Position = O(12, 23), Size = U(1, -24, 0, itemH - 27), TextSize = TY.label, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top, Text = tostring(item.text or ""), Parent = row })
			y += itemH + 6
		end
		if not paid then
			word({ Name = "None", Position = O(22, H - 58), Size = O(W - 200, 44), TextWrapped = true, TextTruncate = Enum.TextTruncate.None, FontFace = FN.uiMedium, TextColor3 = C.sub, Text = "Fight it next time: whoever helps gets paid.", Parent = f })
		end
		local ok = UiKit.button({ text = "OK", size = O(130, 42), style = "primary", onClick = close })
		ok.Name = "Ok"
		ok.AnchorPoint = Vector2.new(1, 1)
		ok.Position = U(1, -22, 1, -14)
		ok.Parent = f
		local bar = new("Frame", { Name = "Time", BackgroundColor3 = lord.color, BackgroundTransparency = 0.3, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = U(0, 12, 1, -4), Size = U(1, -24, 0, 2), Parent = f })

		Plate.up = true
		if env.Hud and env.Hud.away then
			env.Hud.away()
		end
		local c: any = { gui = gui }
		card = c
		local age = 0
		local scale = f:FindFirstChild("Fit")
		c.loop = RunService.Heartbeat:Connect(function(dt)
			age += dt
			-- (it comes in once, quickly, and the numbers run up after it)
			local e = 1 - (1 - math.clamp(age / 0.22, 0, 1)) ^ 3
			scale.Scale = fits * (0.86 + 0.14 * e)
			local n = math.clamp((age - 0.25) / 1.1, 0, 1)
			n = 1 - (1 - n) ^ 3
			if not c.done then
				for _, x in counters do
					x.label.Text = x.say(x.to * n)
				end
				c.done = n >= 1
			end
			for _, s in shut do
				s.step(age)
			end
			local stays = Plate.STAYS + (if #shut > 0 then 8 else 0)
			bar.Size = U(math.clamp(1 - age / stays, 0, 1), -24, 0, 2)
			if age >= stays then
				close()
			end
		end)
		env.kit.sound(nil, if r.won then "holy.chime" else "bell.chime", nil, 0.7, 1)
	end

	function it.on_result(_self: any, r: any)
		waiting = { r = r, at = os.clock() + (if r.won then Plate.WAIT.won else Plate.WAIT.lost) }
	end
	function it.step(_self: any, _dt: number)
		if waiting and os.clock() >= waiting.at then
			local r = waiting.r
			waiting = nil
			open(r)
		end
	end
	-- (over: the plate stays until you have read it; anything else, leaving the city too, takes it down)
	function it.clear(_self: any, why: any)
		if why == "over" then
			if waiting then
				local r = waiting.r
				waiting = nil
				open(r)
			end
			return
		end
		waiting = nil
		close()
	end
	_ = BLACK
	return it
end

return Plate
