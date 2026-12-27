--[[
	A CARD YOU PLAY (Engine/Scenes, docs/CONTENT_GUIDE.md "A card you play"): what stands on an
	event card between its words and its choices when it isn't just "read, press one".

		talk    somebody's face, which changes, and what they say; what you say are the choices
		clock   a bar that runs out, and what happens when it does
		first   the people who need you, with their faces, and how many you have time for
		look    things in the picture to press (UI/PlayedLook)
		hands   something to do yourself (UI/PlayedHands)

	UI/EventCard mounts it, makes the buttons and sends what was pressed; the server says what it
	leads to. A step of it changes what's here and the choices under it: the card stays where it is.

		local played = PlayedCard.mount(ctx, {
			body, choices, card, banner, narrow, order, color,
			late = function(from, index) end,       the time is up
			hands = function(from, presses) end,    it's done: these were the presses
			press = function(choice) end,           a spot in the picture
		}, pending)
		played.word                    what kind it is, for the card's band ("TALK", "QUICK"...)
		played.update(pending)         the next step
		played.button(parent, choice, order) -> TextButton?     a button of its own look, or nil
		played.skips(choice) -> bool   drawn here, not as a button in the list
		played.said(choice)            it was pressed: shown before the server has answered
		played.again()                 no answer came: the same things can be pressed again (or nil)
		played.keys() -> { { btn, press } }   more things a number key presses (or nil)
		played.stop()                  the card goes, or a choice was made
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local AvatarView = require(script.Parent.AvatarView)
local RigView = require(script.Parent.RigView)
local Emblem = require(script.Parent.Emblem)
local Keys = require(script.Parent.Keys)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local PlayedCard = {}

-- what each kind is called on the card's band
PlayedCard.WORDS = { talk = "TALK", clock = "QUICK", look = "LOOK AROUND", hands = "YOUR HANDS", first = "WHO FIRST" }

local function part(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:WaitForChild(name, 5)) :: any
	end)
	return if ok then m else nil
end

-- ── a face ──────────────────────────────────────────────────────────────────
-- somebody's head and shoulders, in the mood they're in. face.mood("sad") changes it.
-- how a mood tints the ring round it: warm, cold, or neither
local WARM = { smile = 1, joy = 1, grin = 1, soft = 1, shy = 1, playful = 1 }
local COLD = { stern = 1, fierce = 1, shout = 1 }
local LOW = { sad = 1, tired = 1, afraid = 1 }
local function ringOf(mood: string?): Color3
	return if WARM[mood or ""] then Theme.tint.green elseif COLD[mood or ""] then Theme.tint.red elseif LOW[mood or ""] then Theme.tint.blue else C.strokeHi
end
function PlayedCard.face(ctx: any, o: any): any
	local holder = new("Frame", { Name = "Face", BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = o.size, Position = o.position, AnchorPoint = o.anchor, LayoutOrder = o.order or 0, ClipsDescendants = true, ZIndex = o.zIndex or 3, Parent = o.parent }, { Kit.corner(8) })
	local ring = Kit.stroke(ringOf(o.mood), 1.5, 0.25)
	ring.Parent = holder
	local out = { frame = holder }
	local who = o.who or {}
	local view = nil
	if o.mark then
		-- (a thing, not a person)
		local m = Emblem.make(o.mark, 28, o.color or C.accent, C.text)
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		m.Position = UDim2.fromScale(0.5, 0.5)
		m.Parent = holder
		Kit.raise(m, (o.zIndex or 3) + 1)
	elseif who.appearance then
		view = AvatarView.new(ctx, { size = UDim2.fromScale(1, 1), framing = "portrait", zIndex = o.zIndex or 3, background = C.panel })
		view.frame.Parent = holder
	else
		-- (nobody you can see: a shape, and two eyes when it has some)
		new("Frame", { Name = "Shape", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.74, 0.42), BackgroundColor3 = C.stroke, BorderSizePixel = 0, ZIndex = o.zIndex or 3, Parent = holder }, { Kit.corner(8) })
		new("Frame", { Name = "Shape", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.46, 0.4), BackgroundColor3 = C.stroke, BorderSizePixel = 0, ZIndex = o.zIndex or 3, Parent = holder }, { Kit.round() })
		if who.creature and who.creature.eye then
			for _, x in { 0.42, 0.58 } do
				new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.39), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Theme.rgb(who.creature.eye), BorderSizePixel = 0, ZIndex = (o.zIndex or 3) + 1, Parent = holder }, { Kit.round() })
			end
		end
	end
	local at: string? = nil
	function out.mood(mood: string?)
		mood = mood or "calm"
		if mood == at then
			return
		end
		at = mood
		holder:SetAttribute("Mood", mood)
		Motion.tween(ring, 0.2, { Color = ringOf(mood) })
		if not view then
			return
		end
		-- (the same person with another face: the look they have, and this mood on it)
		local ap = who.appearance
		if RigView.on() then
			local ok, look = pcall(RigView.lookOf, ap)
			if ok and type(look) == "table" then
				local mine = table.clone(look)
				mine.face, mine.mouth = PlayedCard.MOOD[mood :: string] or mood, "auto"
				ap = table.clone(ap)
				ap.r6 = mine
			end
		end
		view:set(ap)
	end
	out.mood(o.mood)
	return out
end
-- (three moods are a scene's only: their nearest that any face can wear)
PlayedCard.MOOD = { afraid = "surprised", shout = "fierce" }

-- ── words that write themselves ─────────────────────────────────────────────
-- the label is its whole size from the start, so nothing moves while they come
local function write(label: any, text: string, seconds: number?): any
	local w = { done = false }
	local n = utf8.len(text) or #text
	label.Text = Format.escape(text)
	local function finish()
		w.done = true
		label.MaxVisibleGraphemes = -1
	end
	w.finish = finish
	if Motion.reduced() or n == 0 then
		finish()
		return w
	end
	label.MaxVisibleGraphemes = 0
	local total = math.clamp(seconds or n / 55, 0.25, 2.2)
	label.Destroying:Connect(function()
		w.done = true
	end)
	task.spawn(function()
		local t0 = os.clock()
		while not w.done do
			local at = math.floor((os.clock() - t0) / total * n)
			if at >= n then
				break
			end
			label.MaxVisibleGraphemes = at
			task.wait()
		end
		if not w.done then
			finish()
		end
	end)
	return w
end

-- ── a button of a card you play ─────────────────────────────────────────────
-- the choices of a talk and the people of a who-first are choices like any (Name "Choice", the
-- same attributes: keys, a controller and the tests find them), drawn their own way
local function rowButton(o: any, parent: Instance, choice: any, order: number, high: number, pad: number): any
	local b: any = new("TextButton", { Name = "Choice", AutoButtonColor = false, BackgroundColor3 = C.paperHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = "", LayoutOrder = order, ZIndex = 2, Parent = parent }, {
		Kit.corner(8), Kit.stroke(C.strokeHi, 1, 0.82), Kit.padding(pad, 12, pad, pad), new("UISizeConstraint", { MinSize = Vector2.new(0, high) }),
	})
	b:SetAttribute("Label", choice.label)
	Motion.attach(b, { press = 0.985, ripple = true })
	local edge: any = b:FindFirstChildOfClass("UIStroke")
	b.MouseEnter:Connect(function()
		Kit.tween(edge, 0.1, { Color = o.color or C.accent, Transparency = 0.1 })
	end)
	b.MouseLeave:Connect(function()
		Kit.tween(edge, 0.12, { Color = C.strokeHi, Transparency = 0.82 })
	end)
	return b
end

-- ── a talk ──────────────────────────────────────────────────────────────────
local function mountTalk(ctx: any, o: any, pending: any, out: any)
	local z = 3
	local faceW, faceH = if o.narrow then 76 else 92, if o.narrow then 88 else 106
	local box: any = new("TextButton", { Name = "Talk", AutoButtonColor = false, Text = "", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order, ZIndex = 2, Parent = o.body }, {
		Kit.corner(10), Kit.stroke(o.color or C.accent, 1, 0.65), Kit.padding(10, 10, 10, 10),
		new("UISizeConstraint", { MinSize = Vector2.new(0, faceH + 20) }),
	})
	box:SetAttribute("UiSound", "none")
	local play = pending.play
	local face = PlayedCard.face(ctx, { parent = box, who = play.who, mood = play.mood, size = UDim2.fromOffset(faceW, faceH), zIndex = z })
	local side = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(faceW + 12, 0), Size = UDim2.new(1, -faceW - 12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = z, Parent = box }, { Kit.list(5) })
	local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1, ZIndex = z, Parent = side })
	local name = Kit.caps({ Name = "Name", Text = string.upper(Format.escape(play.who.name or "")), Size = UDim2.new(1, -70, 1, 0), FontFace = F.display, TextSize = 14, TextColor3 = C.accentHi, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = top })
	-- (on a phone only when both fit)
	if play.who.title and play.who.title ~= "" and not (o.narrow and #play.who.title + #tostring(play.who.name) > 17) then
		name.RichText = true
		name.Text = name.Text .. "  " .. Format.color(string.upper(Format.escape(play.who.title)), C.faint)
	end
	-- how far the talk has come: a dot for each thing said
	local dots = new("Frame", { Name = "Dots", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(66, 8), ZIndex = z, Parent = top }, { Kit.list(5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
	-- what you said last, and what they say to it
	local you = Kit.text({ Name = "You", Text = "", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, Visible = false, LayoutOrder = 2, ZIndex = z, Parent = side })
	local line = Kit.text({ Name = "Line", Text = "", FontFace = F.serif, TextSize = 17, LineHeight = 1.15, TextColor3 = C.text, LayoutOrder = 3, ZIndex = z, Parent = side })
	local felt = new("TextLabel", { Name = "Felt", BackgroundColor3 = Theme.dim.gold, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22), Text = "", FontFace = F.uiMedium, TextSize = 12, TextColor3 = Theme.tint.gold, Visible = false, LayoutOrder = 4, ZIndex = z, Parent = side }, { Kit.round(), Kit.padding(0, 10, 0, 10) })
	local writing: any = nil
	local function show(p: any, first: boolean)
		local pl = p.play
		for _, d in dots:GetChildren() do
			if d:IsA("GuiObject") then
				d:Destroy()
			end
		end
		local of = math.clamp(pl.of or 1, 1, 6)
		for i = 1, of do
			local on = i <= pl.n
			new("Frame", { Name = "Dot", BackgroundColor3 = if on then (o.color or C.accent) else C.stroke, BorderSizePixel = 0, Size = UDim2.fromOffset(if i == pl.n then 14 else 7, 7), LayoutOrder = i, ZIndex = z, Parent = dots }, { Kit.round() })
		end
		you.Visible = pl.you ~= nil
		you.Text = if pl.you then "You: " .. Format.escape(pl.you) else ""
		felt.Visible = pl.felt ~= nil
		felt.Text = Format.escape(pl.felt or "")
		if pl.felt then
			Motion.pop(felt, 1.06)
		end
		face.mood(pl.mood)
		if not first then
			Motion.pop(face.frame, 1.05)
			Motion.sound("talkLine")
		end
		if writing then
			writing.finish()
		end
		writing = write(line, pl.say or "")
	end
	box.Activated:Connect(function()
		if writing and not writing.done then
			writing.finish()
		end
	end)
	show(pending, true)
	function out.update(p: any)
		show(p, false)
	end
	-- what you can say: a line each, its number on it at a computer
	function out.button(parent: Instance, choice: any, order: number): any
		local b = rowButton(o, parent, choice, order, 46, 8)
		local badge = new("Frame", { Name = "Badge", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.fromOffset(30, 30), ZIndex = z, Parent = b }, { Kit.corner(8) })
		if Keys.shown() then
			Keys.cap("", { Name = "KeyCap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false, ZIndex = z + 1, Parent = badge })
		else
			Kit.chevron(badge, 16, C.text, "right", z + 1)
		end
		local mid = new("Frame", { Name = "Mid", BackgroundTransparency = 1, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = z, Parent = b })
		local label = Kit.text({ Name = "Label", Text = Format.escape(choice.label), FontFace = F.uiBold, TextSize = 14, LineHeight = 1.15, TextColor3 = C.ink, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = z, Parent = mid })
		new("UISizeConstraint", { MinSize = Vector2.new(0, 30), Parent = label })
		return b
	end
	function out.said(choice: any)
		-- (your words are there before their answer is)
		you.Visible = true
		you.Text = "You: " .. Format.escape(choice.label or "")
		felt.Visible = false
	end
end

-- ── a clock ─────────────────────────────────────────────────────────────────
-- it waits while you read, then runs. Switched off in Settings: there's no bar, and doing
-- nothing is a choice like the others.
function PlayedCard.timed(ctx: any): boolean
	local s = ctx.state and ctx.state.meta and ctx.state.meta.settings
	return not (type(s) == "table" and s.storyClock == false)
end
function PlayedCard.readTime(pending: any): number
	local n = #tostring(pending.text or "") + #tostring(pending.title or "")
	for _, c in pending.choices or {} do
		n += #tostring(c.label or "")
	end
	return math.clamp(n / 26, 2.5, 12)
end
local function mountClock(ctx: any, o: any, pending: any, out: any)
	local play = pending.play
	local on = PlayedCard.timed(ctx)
	local z = 3
	local gold, red = Theme.tint.gold, Theme.tint.red
	local box = new("Frame", { Name = "Clock", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if on then 66 else 40), LayoutOrder = o.order, ZIndex = 2, Parent = o.body }, { Kit.corner(10) })
	local edge = Kit.stroke(gold, 1.2, 0.5)
	edge.Parent = box
	local mark = Emblem.make("misc.clock", 20, gold, gold)
	mark.AnchorPoint = Vector2.new(0, 0.5)
	mark.Position = UDim2.fromOffset(12, 20)
	mark.Parent = box
	Kit.raise(mark, z)
	Kit.text({ Name = "ClockLine", Text = Format.escape(play.line or "There isn't much time."), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(42, 4), Size = UDim2.new(1, -42 - (if on then 66 else 12), 0, 32), TextYAlignment = Enum.TextYAlignment.Center, ZIndex = z, Parent = box })
	function out.skips(choice: any): boolean
		return on and choice.index == play.late
	end
	if not on then
		return
	end
	local number = new("TextLabel", { Name = "Seconds", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(54, 28), Text = tostring(play.seconds), FontFace = F.display, TextSize = 28, TextColor3 = gold, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z, Parent = box })
	local track = new("Frame", { Name = "Track", BackgroundColor3 = C.stroke, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 40), Size = UDim2.new(1, -24, 0, 6), ZIndex = z, Parent = box }, { Kit.round() })
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = gold, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = track }, { Kit.round() })
	local small = Kit.text({ Name = "ClockNote", Text = "Read first. It starts in a moment.", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 0, 16), TextYAlignment = Enum.TextYAlignment.Center, ZIndex = z, Parent = box })
	box:SetAttribute("Left", play.seconds)
	local stopped = false
	local breath: any = nil
	function out.stop()
		stopped = true
		if breath then
			breath.stop()
		end
	end
	-- (away from the window, or in Roblox's own menu: it waits for you)
	local away = false
	local conns = {}
	pcall(function()
		table.insert(conns, UserInputService.WindowFocusReleased:Connect(function()
			away = true
		end))
		table.insert(conns, UserInputService.WindowFocused:Connect(function()
			away = false
		end))
	end)
	box.Destroying:Connect(function()
		stopped = true
		for _, c in conns do
			c:Disconnect()
		end
	end)
	local function menu(): boolean
		local ok, shown = pcall(function()
			return game:GetService("GuiService").MenuIsOpen
		end)
		return ok and shown == true
	end
	-- (a window over the card hides it, UI/Layers: what you can't see doesn't run out)
	local function covered(): boolean
		local at: any = box
		while at and not at:IsA("ScreenGui") do
			if at:IsA("GuiObject") and not at.Visible then
				return true
			end
			at = at.Parent
		end
		return at == nil or at.Enabled == false
	end
	task.spawn(function()
		local read, left = PlayedCard.readTime(pending), play.seconds :: number
		local last, said = os.clock(), play.seconds
		while not stopped and box.Parent do
			task.wait()
			local now = os.clock()
			local dt = math.min(now - last, 0.25)
			last = now
			if away or menu() or covered() then
				continue
			end
			if read > 0 then
				read -= dt
				if read <= 0 then
					small.Text = "Doing nothing is an answer too."
					Motion.sound("clockStart")
				end
				continue
			end
			left -= dt
			fill.Size = UDim2.fromScale(math.clamp(left / play.seconds, 0, 1), 1)
			local whole = math.max(0, math.ceil(left))
			if whole ~= said then
				said = whole
				number.Text = tostring(whole)
				box:SetAttribute("Left", whole)
				if whole <= 3 and whole > 0 then
					if not breath then
						fill.BackgroundColor3, number.TextColor3, edge.Color = red, red, red
						breath = Motion.loop(edge, 0.3, { Transparency = 0.05 }) or { stop = function() end }
					end
					Motion.pop(number, 1.12)
					Motion.sound("clockTick")
				end
			end
			if left <= 0 then
				out.stop()
				small.Text = "Time's up."
				o.late(box, play.late)
				return
			end
		end
	end)
end

-- ── who first ───────────────────────────────────────────────────────────────
local ORD = { "1ST", "2ND", "3RD" }
local function mountFirst(ctx: any, o: any, pending: any, out: any)
	local z = 3
	local box = new("Frame", { Name = "First", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = o.order, ZIndex = 2, Parent = o.body })
	local text = Kit.text({ Name = "FirstLine", Text = "", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, -90, 1, 0), TextYAlignment = Enum.TextYAlignment.Center, ZIndex = z, Parent = box })
	local slots = new("Frame", { Name = "Slots", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(84, 22), ZIndex = z, Parent = box }, { Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
	local at = pending
	local function show(p: any)
		at = p
		local pl = p.play
		text.Text = Format.escape(if #pl.picks == 0 then (pl.line or "There's time for two of them.") else (if pl.left == 1 then "And then?" else "Who's next?"))
		for _, d in slots:GetChildren() do
			if d:IsA("GuiObject") then
				d:Destroy()
			end
		end
		for i = 1, pl.most do
			local on = pl.picks[i] ~= nil
			new("TextLabel", { Name = "Slot", BackgroundColor3 = if on then (o.color or C.accent) else C.panelLo, BorderSizePixel = 0, Size = UDim2.fromOffset(22, 22), Text = tostring(i), FontFace = F.display, TextSize = 12, TextColor3 = if on then C.panelLo else C.faint, LayoutOrder = i, ZIndex = z, Parent = slots }, { Kit.round(), Kit.stroke(if on then (o.color or C.accent) else C.stroke, 1, 0.2) })
		end
	end
	show(pending)
	function out.update(p: any)
		show(p)
	end
	-- each place: a face, who and where, and what they need
	function out.button(parent: Instance, choice: any, order: number): any
		local place = nil
		for _, pl in at.play.places or {} do
			if pl.index == choice.index then
				place = pl
			end
		end
		if not place then
			return nil
		end
		local b = rowButton(o, parent, choice, order, 70, 8)
		b:SetAttribute("Place", choice.index)
		local face = PlayedCard.face(ctx, { parent = b, who = place.who, mark = place.mark, color = o.color, mood = place.mood, size = UDim2.fromOffset(48, 54), zIndex = z })
		if Keys.shown() then
			-- (beside the words, not over the face)
			local badge = new("Frame", { Name = "Badge", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(26, 26), ZIndex = z, Parent = b })
			Keys.cap("", { Name = "KeyCap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false, ZIndex = z + 1, Parent = badge })
		end
		local side = new("Frame", { Name = "Mid", BackgroundTransparency = 1, Position = UDim2.fromOffset(60, 4), Size = UDim2.new(1, -92, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = z, Parent = b }, { Kit.list(3) })
		Kit.text({ Name = "Label", Text = Format.escape(choice.label), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.ink, LayoutOrder = 1, ZIndex = z, Parent = side })
		if place.line then
			Kit.text({ Name = "Need", Text = Format.escape(place.line), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = z, Parent = side })
		end
		return b
	end
	-- (one you've been to stays on the card, with its number)
	out.places = function(parent: Instance, order: number)
		for i, n in at.play.picks do
			for _, pl in at.play.places do
				if pl.index == n then
					local row = new("Frame", { Name = "Been", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = order - 20 + i, ZIndex = 2, Parent = parent }, { Kit.corner(8), Kit.stroke(o.color or C.accent, 1, 0.5) })
					Kit.caps({ Text = ORD[i] or tostring(i), Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0, 34, 1, 0), FontFace = F.display, TextSize = 14, TextColor3 = o.color or C.accent, ZIndex = z, Parent = row })
					Kit.text({ Name = "BeenName", Text = Format.escape(pl.label), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -64, 1, 0), TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = row })
				end
			end
		end
	end
end

local MOUNT = { talk = mountTalk, clock = mountClock, first = mountFirst }

function PlayedCard.of(pending: any): boolean
	return type(pending) == "table" and type(pending.play) == "table" and PlayedCard.WORDS[pending.play.kind] ~= nil
end

function PlayedCard.mount(ctx: any, o: any, pending: any): any
	local kind = pending.play.kind
	local out: any = {
		kind = kind,
		word = PlayedCard.WORDS[kind],
		update = function(_p: any) end,
		said = function(_c: any) end,
		stop = function() end,
		skips = function(_c: any): boolean
			return false
		end,
		button = function(_parent: Instance, _c: any, _order: number): any
			return nil
		end,
	}
	-- (for the kinds that are files of their own: words that write themselves, and the card as it is now)
	local at = pending
	o.write = write
	o.now = function(): any
		return at
	end
	local mount: any = MOUNT[kind]
	if not mount then
		local m = part(if kind == "look" then "PlayedLook" else "PlayedHands")
		mount = m and m.mount
	end
	if mount then
		local ok, err = pcall(mount, ctx, o, pending, out)
		if not ok then
			-- (it still can be answered: the choices are there as buttons)
			warn("[PlayedCard] " .. kind .. ": " .. tostring(err))
		end
	end
	local update = out.update
	out.update = function(p: any)
		at = p
		update(p)
	end
	return out
end

return PlayedCard
