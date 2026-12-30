--[[
	PICK A POWER (BitLeveling, client): the three cards a Gate shows you on the way in and between its
	halls (Hunter/GatePowers), and the row of what you have. server/HunterLive/GatePowers sends
	{ power = view }; your pick goes back as hwPower { pick = 1..3 }.

		local pick = PowerPick.new(gui, { ask = (i) -> { ok, error }?, screen, input = "keys" | "pad" | "touch" })
		pick:set(view)         view = { have = { { id, level, kept } }, open = { { id, level, pair } }?, n, most,
		                       life = true? (one to keep in every Gate: server/HunterLive/KeepPower) }
		pick:layout(screen, input)
		pick:step(dt, { fight, show, count = (id) -> number? })
		pick:key(i) -> boolean        a key for card i went down: was it ours?
		pick:asking() -> boolean

	SAFE: three cards low in the middle, each a sentence you can read in a breath. IN A FIGHT they shrink to
	one row of names over the move bar (a phone: one button at the side that opens them), so nothing
	is ever covered while something swings at you. Nothing here moves under the mouse.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = script.Parent
local Theme = require(UI.Theme)
local Kit = require(UI.Kit)
local MoveIcon = require(UI.MoveIcon)
local Hunter = (ReplicatedStorage :: any):WaitForChild("LifeSim"):WaitForChild("Hunter")
local P = require(Hunter:WaitForChild("GatePowers")) :: any
local Abilities = require(Hunter:WaitForChild("Abilities")) :: any
local C, F, T = Theme.colors, Theme.fonts, Theme.tint
local new = Kit.new

-- (UiSounds, never in the way of the cards themselves)
local function say(cue: string)
	pcall(function()
		(require(UI.Parent:WaitForChild("UiSounds")) :: any).play(cue)
	end)
end

local Pick = {}
Pick.__index = Pick
Pick.KEYS = { keys = { "1", "2", "3" }, pad = { "LEFT", "UP", "RIGHT" } } -- (a gamepad: its cross)

local function colorOf(p: any): Color3
	if p.deal then
		return T.red -- (it has a price: red, as everything that costs you)
	end
	local c = Abilities.colorOf(P.KINDS[p.kind].element, "core")
	return Color3.fromRGB(c[1], c[2], c[3])
end
Pick.colorOf = colorOf
local function text(props: any): any
	local d: any = { BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = F.uiMedium, TextColor3 = C.text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, Text = "" }
	for k, v in props do
		d[k] = v
	end
	return new("TextLabel", d)
end
local function keycap(parent: any, word: string, z: number, props: any?): any
	local k = new("TextLabel", {
		Name = "Key", BackgroundColor3 = C.shade, BackgroundTransparency = 0.1, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 21), AutomaticSize = Enum.AutomaticSize.X,
		Text = word, FontFace = F.title, TextSize = 14, TextColor3 = C.text, ZIndex = z, Parent = parent,
	}, { Kit.corner(5), new("UIStroke", { Color = C.strokeHi, Thickness = 1, Transparency = 0.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }), new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })
	for name, v in props or {} do
		(k :: any)[name] = v
	end
	return k
end
-- its mark on its kind's colour
local function badge(parent: any, p: any, px: number, z: number, props: any?): any
	local color = colorOf(p)
	local f = new("Frame", { Name = "Mark", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromOffset(px, px), ZIndex = z, Parent = parent }, {
		Kit.corner(if px > 34 then 8 else 6),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelHi:Lerp(color, 0.2), C.panel:Lerp(color, 0.55)) }),
		new("UIStroke", { Color = color, Thickness = 1, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	for name, v in props or {} do
		(f :: any)[name] = v
	end
	local icon = MoveIcon.make(p.mark, math.floor(px * 0.66), color:Lerp(Color3.new(1, 1, 1), 0.55))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.ZIndex = z + 1
	for _, d in icon:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = z + 1
		end
	end
	icon.Parent = f
	return f
end
-- how strong it is: three small bars, so many of them lit
local function pips(parent: any, level: number, color: Color3, z: number, props: any?): any
	local f = new("Frame", { Name = "Steps", BackgroundTransparency = 1, Size = UDim2.fromOffset(38, 4), ZIndex = z, Parent = parent }, { Kit.list(4, Enum.FillDirection.Horizontal) })
	for i = 1, 3 do
		local step = new("Frame", { Name = "Step", BackgroundColor3 = if i <= level then color:Lerp(Color3.new(1, 1, 1), 0.25) else C.strokeHi, BackgroundTransparency = if i <= level then 0 else 0.7, BorderSizePixel = 0, Size = UDim2.fromOffset(10, 4), LayoutOrder = i, ZIndex = z, Parent = f }, { Kit.corner(3) })
		if i > level and i - level < 1 then
			-- (one they keep, on its own: half of the first step)
			new("Frame", { Name = "Half", BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.25), BorderSizePixel = 0, Size = UDim2.fromScale(1 - (i - level), 1), ZIndex = z, Parent = step }, { Kit.corner(3) })
		end
	end
	for name, v in props or {} do
		(f :: any)[name] = v
	end
	return f
end

function Pick.new(gui: any, o: any?): any
	local self: any = setmetatable({ gui = gui, o = o or {}, view = nil, fight = false, counts = {}, clock = 0, opened = false }, Pick)
	self:layout(self.o.screen, self.o.input)
	return self
end

function Pick:layout(screen: Vector2?, input: string?)
	local size = screen
	if not size or size.X < 50 then
		local ok, abs = pcall(function()
			return self.gui.AbsoluteSize
		end)
		size = if ok and typeof(abs) == "Vector2" and abs.X > 50 then abs else (self.screen or Vector2.new(1280, 720))
	end
	local kind = input or self.input or "keys"
	if self.root and self.screen == size and self.input == kind then
		return
	end
	self.screen, self.input = size, kind
	self.touch = kind == "touch"
	self.wide = size.X >= 700
	-- (the fight HUD's own scale: client/UI/CombatHud.layout)
	local scale = if self.wide then math.clamp(size.Y / 810, 0.84, 1.2) else math.clamp(size.X / 390, 0.78, 1.08)
	self.w, self.h = size.X / scale, size.Y / scale
	if self.root then
		self.root:Destroy()
	end
	self.root = new("Frame", { Name = "Powers", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1 / scale, 1 / scale), Parent = self.gui }, { new("UIScale", { Scale = scale }) })
	self.cards, self.row = nil, nil
	self:paint()
end

function Pick:asking(): boolean
	return self.view ~= nil and self.view.open ~= nil and not self.sent and not self.away
end
function Pick:set(view: any)
	local was = self.view
	self.view = if type(view) == "table" and (view.open or (view.have and #view.have > 0)) then view else nil
	self.sent = nil
	self.opened = false
	-- (a new one in the row lights up)
	self.fresh = nil
	if was and self.view and self.view.have then
		local had = {}
		for _, h in was.have or {} do
			had[h.id] = h.level
		end
		for _, h in self.view.have do
			if had[h.id] ~= h.level then
				self.fresh = self.fresh or {}
				self.fresh[h.id] = true
			end
		end
	end
	self:paint()
	if self.view and self.view.open and not (was and was.open) then
		say("powerOpen")
	end
end

function Pick:press(i: number)
	local v = self.view
	if not v or not v.open or not v.open[i] or self.sent then
		return
	end
	self.sent = i
	say("powerTake")
	-- (at once: the one you took flares, the others step back; the server's answer clears them)
	local cards = self.cards
	if cards then
		for k, c in cards.list or {} do
			if k == i then
				if c.stroke then
					c.stroke.Transparency, c.stroke.Thickness = 0, 2.5
				end
			else
				for _, d in c.frame:GetDescendants() do
					if d:IsA("TextLabel") then
						TweenService:Create(d, TweenInfo.new(0.16), { TextTransparency = 0.75 }):Play()
					end
				end
				TweenService:Create(c.frame, TweenInfo.new(0.16), { BackgroundTransparency = 0.75 }):Play()
			end
		end
	end
	task.spawn(function()
		local ok, res = pcall(self.o.ask or function() end, i)
		if not ok or type(res) ~= "table" or res.ok ~= true then
			-- (refused, or it never got there: they are all yours again)
			if self.view == v and self.sent == i then
				self.sent = nil
				self:paint()
			end
		end
	end)
end
function Pick:key(i: number): boolean
	if not self:asking() or not self.root or not self.root.Visible then
		return false
	end
	self:press(i)
	return true
end

-- ── one card ──
function Pick:card(parent: any, i: number, e: any, w: number, h: number, flat: boolean): any
	local p = P.byId[e.id]
	local color = colorOf(p)
	local white = Color3.new(1, 1, 1)
	local btn = Kit.button({
		name = "Card" .. i, text = "", size = UDim2.fromOffset(w, h), order = i, corner = 10, cut = false, zIndex = 3, sound = "none",
		bg = C.panel:Lerp(color, 0.05), strokeColor = color, onClick = function()
			self:press(i)
		end,
	})
	btn.Parent = parent
	btn.BackgroundTransparency = 0.06
	btn.ClipsDescendants = true
	-- (its kind's colour, coming down from the top edge)
	new("Frame", { Name = "Tint", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(1, 0, if flat then 1 else 0.6, 0), ZIndex = 3, Parent = btn }, {
		Kit.corner(10), new("UIGradient", { Rotation = if flat then 0 else 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	local kind = P.KINDS[p.kind].name
	local keys = Pick.KEYS[self.input]
	local x = if flat then 66 else 14
	badge(btn, p, if flat then 44 else 46, 4, { Position = if flat then UDim2.new(0, 12, 0.5, -22) else UDim2.fromOffset(14, 14) })
	text({ Name = "Kind", Text = kind, Position = if flat then UDim2.fromOffset(x, 8) else UDim2.fromOffset(70, 15), Size = UDim2.fromOffset(90, 15), FontFace = F.displayMed, TextSize = 13, TextColor3 = color:Lerp(white, 0.35), ZIndex = 4, Parent = btn })
	text({ Name = "Name", Text = p.name, Position = if flat then UDim2.fromOffset(x, 22) else UDim2.fromOffset(70, 30), Size = UDim2.new(1, -(if flat then x + 12 else 82), 0, 24), FontFace = F.title, TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = btn })
	text({ Name = "Words", Text = P.words(p, e.level), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = if flat then UDim2.fromOffset(x, 46) else UDim2.fromOffset(14, 70), Size = UDim2.new(1, -(x + 12), 0, if flat then h - 50 else 54), TextSize = if flat then 13 else 14, TextColor3 = C.sub:Lerp(white, 0.35), ZIndex = 4, Parent = btn })
	-- (a second of its kind, or the same again: said here, that's what makes it worth taking)
	local chip = if p.deal then nil elseif e.pair then "PAIR: BOTH STRONGER" elseif e.kept then "YOU KEEP THIS: STRONGER" elseif e.level > 1 then "STRONGER" else nil
	if chip then
		text({ Name = "Pair", Text = chip, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, if flat then 8 else 15), Size = UDim2.fromOffset(150, 15), TextXAlignment = Enum.TextXAlignment.Right, FontFace = F.displayMed, TextSize = 12, TextColor3 = T.gold, ZIndex = 4, Parent = btn })
	end
	if not p.deal then
		pips(btn, e.level, color, 4, if flat then { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 33) } else { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -18) })
	end
	if keys and not flat then
		keycap(btn, keys[i], 4, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10) })
	end
	return { frame = btn, stroke = btn:FindFirstChildOfClass("UIStroke"), power = p }
end

function Pick:paint()
	if not self.root then
		return
	end
	if self.cards then
		self.cards.frame:Destroy()
		self.cards = nil
	end
	if self.row then
		self.row:Destroy()
		self.row = nil
	end
	self.countLabels = {}
	local v = self.view
	if not v then
		return
	end
	self:paintRow(v)
	if not v.open or self.away then
		return
	end
	local small = self.fight and not self.opened
	self.small = small
	local keys = Pick.KEYS[self.input]
	local head = string.format(if v.life then "A POWER TO KEEP   %d OF %d" else "PICK A POWER   %d OF %d", v.n or 1, v.most or 1)
	if small and (self.touch or not keys) then
		-- (a phone in a fight: one button, clear of both thumbs)
		local b = Kit.button({ name = "PickPower", text = if v.life then "KEEP A POWER" else "PICK A POWER", textSize = 14, size = UDim2.fromOffset(142, 44), anchor = Vector2.new(0, 0.5), zIndex = 3, style = "primary",
			position = if self.wide then UDim2.new(0, 16, 0, 268) else UDim2.new(0, 10, 0, 402), onClick = function()
				self.opened = true
				self:paint()
			end })
		b.Parent = self.root
		self.cards = { frame = b, list = {} }
		return
	end
	if small then
		-- (one row of names over the bar)
		local row = new("Frame", { Name = "PickRow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -180), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 3, Parent = self.root }, {
			Kit.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
		})
		local list = {}
		for i, e in v.open do
			local p = P.byId[e.id]
			local color = colorOf(p)
			local b = Kit.button({ name = "Card" .. i, text = "", size = UDim2.fromOffset(0, 34), autoSize = Enum.AutomaticSize.X, order = i, corner = 8, cut = false, zIndex = 3, sound = "none", bg = C.panel:Lerp(color, 0.1), strokeColor = color, onClick = function()
				self:press(i)
			end })
			b.Parent = row
			b.BackgroundTransparency = 0.1
			new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12), Parent = b })
			Kit.list(8, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center).Parent = b
			keycap(b, keys[i], 4, { LayoutOrder = 1 })
			badge(b, p, 24, 4, { LayoutOrder = 2 })
			text({ Name = "Name", Text = p.name, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.uiBold, TextSize = 14, LayoutOrder = 3, ZIndex = 4, Parent = b })
			list[i] = { frame = b, stroke = b:FindFirstChildOfClass("UIStroke"), power = p }
		end
		self.cards = { frame = row, list = list }
		return
	end
	-- the three cards
	local flat = not self.wide
	local w = if flat then math.min(362, self.w - 20) else math.min(268, (self.w - 60) / 3)
	local h = if flat then 88 else 156
	local gap = if flat then 8 else 12
	local n = #v.open
	local W = if flat then w else w * n + gap * (n - 1)
	local H = (if flat then h * n + gap * (n - 1) else h) + 34
	local at = if flat then UDim2.new(0.5, 0, 0, 226) elseif self.touch then UDim2.new(0.5, 0, 0, math.max(96, self.h * 0.5 - H * 0.62)) else UDim2.new(0.5, 0, 1, -(H + 166))
	local f = new("Frame", { Name = "PickCards", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = at, Size = UDim2.fromOffset(W, H), ZIndex = 3, Parent = self.root })
	-- (on a plate of its own: what the last hall gave you may still be listed behind it; and the row of
	-- what you have would peek over its corner)
	if flat then
		if self.row then
			self.row.Visible = false
		end
		new("Frame", { Name = "Plate", BackgroundColor3 = C.shade, BackgroundTransparency = 0.02, BorderSizePixel = 0, Position = UDim2.fromOffset(-6, -4), Size = UDim2.new(1, 12, 1, 10), ZIndex = 2, Parent = f }, { Kit.corner(12) })
	end
	local first = (v.n or 1) == 1
	new("TextLabel", {
		Name = "Head", BackgroundColor3 = C.shade, BackgroundTransparency = if flat then 1 else 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(if flat then 0 else 0.5, 0), Position = UDim2.new(if flat then 0 else 0.5, 0, 0, 0),
		Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, Text = if flat then head elseif v.life then head .. "   ·   YOURS IN EVERY GATE FROM NOW ON" elseif first then head .. "   ·   YOURS UNTIL YOU LEAVE THIS GATE" else head, FontFace = F.title, TextSize = 17, TextColor3 = C.text, ZIndex = 3, Parent = f,
	}, { Kit.corner(8), new("UIPadding", { PaddingLeft = UDim.new(0, if flat then 6 else 14), PaddingRight = UDim.new(0, 14) }) })
	local list = new("Frame", { Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), ZIndex = 3, Parent = f }, { Kit.list(gap, if flat then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal) })
	local cards = {}
	for i, e in v.open do
		cards[i] = self:card(list, i, e, w, h, flat)
	end
	self.cards = { frame = f, list = cards }
end

-- what you have, small, under the Gate's own card: its mark, how strong, and what it holds right now
function Pick:paintRow(v: any)
	if not v.have or #v.have == 0 then
		return
	end
	local px = if self.wide then 30 else 26
	local row = new("Frame", { Name = "HaveRow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = if self.wide then UDim2.new(1, -16, 0, 176) else UDim2.new(1, -10, 0, 214), Size = UDim2.fromOffset(#v.have * (px + 6) - 6, px + 8), ZIndex = 2, Parent = self.root }, {
		Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right),
	})
	self.row = row
	for i, e in v.have do
		local p = P.byId[e.id]
		if not p then
			continue
		end
		local color = colorOf(p)
		local slot = new("TextButton", { Name = "Have_" .. e.id, AutoButtonColor = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(px, px + 8), LayoutOrder = i, ZIndex = 2, Parent = row })
		local b = badge(slot, p, px, 2)
		if not p.deal then
			pips(slot, e.level, color, 3, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(26, 3) })
			for _, s in slot.Steps:GetChildren() do
				if s:IsA("Frame") then
					s.Size = UDim2.fromOffset(7, 3)
				end
			end
			slot.Steps:FindFirstChildOfClass("UIListLayout").Padding = UDim.new(0, 2.5)
		end
		local count = text({ Name = "Count", Text = "", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 3, 1, 3), Size = UDim2.fromOffset(20, 14), TextXAlignment = Enum.TextXAlignment.Right, FontFace = F.title, TextSize = 13, TextStrokeTransparency = 0.2, ZIndex = 5, Parent = b })
		self.countLabels[e.id] = { label = count, badge = b, power = p, shown = nil }
		-- (what it does, when you ask: beside the row, over nothing)
		local tip: any = nil
		local function hide()
			if tip then
				tip:Destroy()
				tip = nil
			end
		end
		local function show()
			hide()
			tip = new("Frame", { Name = "Tip", BackgroundColor3 = C.panel, BackgroundTransparency = 0.04, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, px + 14), Size = UDim2.fromOffset(232, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 8, Parent = slot }, {
				Kit.corner(8), Kit.stroke(color, 1, 0.5), Kit.padding(9, 11, 10, 11), Kit.list(3),
			})
			text({ Name = "Name", Text = p.name .. (if e.kept then "   (you keep it)" else ""), Size = UDim2.new(1, 0, 0, 18), FontFace = F.title, TextSize = 14, ZIndex = 9, LayoutOrder = 1, Parent = tip })
			text({ Name = "Words", Text = P.words(p, e.level), TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 13, TextColor3 = C.sub:Lerp(Color3.new(1, 1, 1), 0.35), ZIndex = 9, LayoutOrder = 2, Parent = tip })
		end
		slot.MouseEnter:Connect(show)
		slot.MouseLeave:Connect(hide)
		slot.Activated:Connect(function()
			if tip then
				hide()
			else
				show()
			end
		end)
		if self.fresh and self.fresh[e.id] then
			local st = b:FindFirstChildOfClass("UIStroke")
			if st then
				st.Thickness, st.Transparency = 3, 0
				TweenService:Create(st, TweenInfo.new(1.1), { Thickness = 1, Transparency = 0.45 }):Play()
			end
		end
	end
end

-- WHERE A SPOKEN LINE STAYS IN SIGHT while the cards are up (UI/CombatHud say): over them; on a phone under
-- them. nil: its own place is free
function Pick:clear(): (UDim2?, Vector2?)
	local c = self.cards
	if not c or not c.frame.Parent or not (self.root and self.root.Visible) then
		return nil, nil
	elseif self.small then
		return if self.touch or not Pick.KEYS[self.input] then nil else UDim2.new(0.5, 0, 1, -222), if self.touch or not Pick.KEYS[self.input] then nil else Vector2.new(0.5, 1)
	elseif not self.touch and self.wide then
		return UDim2.new(0.5, 0, 1, -(c.frame.Size.Y.Offset + 174)), Vector2.new(0.5, 1)
	end
	return UDim2.new(0.5, 0, 0, c.frame.Position.Y.Offset + c.frame.Size.Y.Offset + 12), Vector2.new(0.5, 0)
end

function Pick:step(dt: number, s: any)
	self.clock += dt
	if not self.root then
		return
	end
	if self.root.Visible ~= (s.show ~= false) then
		self.root.Visible = s.show ~= false
	end
	-- (the one that got away is in the hall: the cards wait until it is gone)
	if (s.away == true) ~= (self.away == true) then
		self.away = s.away == true
		self:paint()
	end
	-- (a fight starts: small at once. It ends: only after a breath, so they don't jump in and out)
	local fight = s.fight == true
	if fight then
		self.calmAt = self.clock + 1.2
	end
	local small = fight or (self.calmAt or 0) > self.clock
	if small ~= self.fight then
		self.fight = small
		if not small then
			self.opened = false
		end
		if self.view and self.view.open and not self.sent then
			self:paint()
		end
	end
	if self.clock < (self.countAt or 0) or not s.count then
		return
	end
	self.countAt = self.clock + 0.12
	for id, e in self.countLabels or {} do
		local n = tonumber((s.count(id)))
		if n ~= e.shown then
			e.shown = n
			-- (a number that means something is worth reading; one that is only on or off lights its mark)
			local full = id == "charge" or id == "calm"
			e.label.Text = if n and n > 0 and not full then tostring(n) else ""
			local st = e.badge:FindFirstChildOfClass("UIStroke")
			if st and full then
				st.Transparency, st.Thickness = if n == 1 then 0 else 0.45, if n == 1 then 2 else 1
			end
			if id == "notyet" and n == 0 then
				e.badge.BackgroundTransparency = 0.6 -- (spent)
			end
		end
	end
end

function Pick:destroy()
	if self.root then
		self.root:Destroy()
		self.root = nil
	end
end

return Pick
