--[[
	WITH YOUR OWN HANDS (a card you play: Engine/Scenes "hands", mounted by UI/PlayedCard). The rules
	are Engine/Hands, the same on the server: this draws them, writes down what was pressed and sends
	that. How well it went is shown here at once and worked out again there.

		hold    keep the mark inside the band while the band wanders: hold to push, let go to rest
		beat    press when the dot is in the ring
		trace   draw along the line, from its lit end to the other

	Mouse, touch, a controller (A; the left stick and A to draw) and the keyboard (Space). Nothing
	starts until you do; "Let it play out", under it, leaves it to how good this life is at it.
]]

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local Emblem = require(script.Parent.Emblem)
local Hands: any = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("Hands") :: any)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local PlayedHands = {}

-- what it is you're doing: a mark, and what it says when it went well, so-so and badly
PlayedHands.SKINS = {
	door = { mark = "act.house", good = "It held.", fair = "Only just.", poor = "It gave way." },
	rope = { mark = "act.flag", good = "You held on.", fair = "Only just.", poor = "It slipped." },
	warm = { mark = "act.stall", good = "Golden.", fair = "A bit crisp.", poor = "Charcoal." },
	light = { mark = "act.lantern", good = "Every word.", fair = "Most of it.", poor = "Just blinking." },
	pipe = { mark = "misc.lock", good = "Not a drop.", fair = "A few drops.", poor = "Indoor rain." },
	water = { mark = "act.mic", good = "You held it.", fair = "It wobbled.", poor = "It cracked." },
	child = { mark = "act.music", good = "Slow and easy.", fair = "Nearly.", poor = "Too fast." },
	drum = { mark = "act.music", good = "What a beat!", fair = "Close enough.", poor = "Was that a beat?" },
	letter = { mark = "act.pen", good = "Perfect.", fair = "It'll do.", poor = "Oh dear." },
	carry = { mark = "act.map", good = "Straight out.", fair = "The long way.", poor = "Lost." },
	seam = { mark = "act.pen", good = "Neat as new.", fair = "It holds.", poor = "Oh dear." },
	badge = { mark = "act.medal", good = "Perfect.", fair = "It'll do.", poor = "Oh dear." },
}
local HOW = {
	hold = "Hold to push, let go to rest. Keep the mark in the band.",
	beat = "Press when the dot is in the ring.",
	trace = "Draw along the line, from the light to the end.",
}
local GRADE = { good = "green", fair = "gold", poor = "red" }

-- a press anywhere it should count: the button, the board, Space, a controller's A
local function pressesOn(list: { any }, o: any): { any }
	local conns = {}
	for _, b in list do
		table.insert(conns, b.InputBegan:Connect(function(input: any)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				o.down(input)
			end
		end))
	end
	table.insert(conns, UserInputService.InputBegan:Connect(function(input: any, _used: boolean)
		-- (somebody writing in the chat isn't holding a door)
		local ok, writing = pcall(function()
			return UserInputService:GetFocusedTextBox()
		end)
		if ok and writing ~= nil then
			return
		end
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.ButtonR2 then
			o.down(input)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input: any)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.ButtonR2 then
			o.up(input)
		end
	end))
	return conns
end

function PlayedHands.mount(ctx: any, o: any, pending: any, out: any)
	local play = pending.play
	local plan = Hands.plan({ how = play.how, level = play.level, seconds = play.seconds, shape = play.shape }, play.seed, play.skill)
	local skin = PlayedHands.SKINS[play.skin or ""] or PlayedHands.SKINS[if plan.how == "trace" then "letter" elseif plan.how == "beat" then "drum" else "door"]
	local color = o.color or C.accent
	local z = 3
	local box = new("Frame", { Name = "Hands", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order, ZIndex = 2, Parent = o.body }, {
		Kit.corner(10), Kit.stroke(color, 1, 0.65), Kit.padding(10, 12, 12, 12), Kit.list(8, nil, Enum.HorizontalAlignment.Center),
	})
	box:SetAttribute("How", plan.how)
	-- the line that says what you're doing, and how
	local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = z, Parent = box })
	local mark = Emblem.make(skin.mark, 22, color, C.text)
	mark.AnchorPoint = Vector2.new(0, 0.5)
	mark.Position = UDim2.fromScale(0, 0.5)
	mark.Parent = top
	Kit.raise(mark, z)
	-- (each its whole length: on a phone that can be two lines)
	local said = new("Frame", { Name = "Said", BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -32, 0, 36), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = z, Parent = top }, { Kit.list(2) })
	local line = Kit.text({ Name = "HandsLine", Text = Format.escape(play.line or ""), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = z, Parent = said })
	local how = Kit.text({ Name = "HandsHow", Text = HOW[plan.how], FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = z, Parent = said })
	-- how much of it is left
	local track = new("Frame", { Name = "Track", BackgroundColor3 = C.stroke, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 4), LayoutOrder = 2, ZIndex = z, Parent = box }, { Kit.round() })
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = track }, { Kit.round() })

	local raw: { number } = {}
	local started, over = false, false
	local conns: { any } = {}
	local big: any = nil -- (the big button, when there is one)
	-- (a controller starts on the thing to do, not on "Let it play out"; and once it runs, A is
	-- for the thing to do alone)
	local function focus(on: any)
		pcall(function()
			local GuiService: any = game:GetService("GuiService")
			local last = UserInputService:GetLastInputType()
			if string.sub(last.Name, 1, 7) == "Gamepad" then
				GuiService.SelectedObject = on
			end
		end)
	end
	local function alone()
		for _, b in o.choices:GetChildren() do
			if b:IsA("GuiButton") then
				b.Selectable = false
			end
		end
	end
	local scrolls: { any } = {}
	local function letScroll(on: boolean)
		-- (a finger that draws or holds mustn't push the card up and down)
		if on then
			for _, s in scrolls do
				s.ScrollingEnabled = true
			end
			table.clear(scrolls)
			return
		end
		local at: any = box.Parent
		while at do
			if at:IsA("ScrollingFrame") and at.ScrollingEnabled then
				at.ScrollingEnabled = false
				table.insert(scrolls, at)
			end
			at = at.Parent
		end
	end
	local function clean()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		letScroll(true)
	end
	function out.stop()
		over = true
		clean()
	end
	box.Destroying:Connect(function()
		over = true
		clean()
	end)
	-- it's done: how it went, in a word, and the presses go to the server
	local function finish(score: number, from: any)
		if over then
			return
		end
		over = true
		clean()
		local grade = Hands.grade(score)
		local tone = Theme.tint[GRADE[grade]]
		box:SetAttribute("Grade", grade)
		line.Text = skin[grade]
		line.TextColor3 = tone
		how.Text = ({ good = "That went well.", fair = "It was close.", poor = "It didn't go well. That's a story too." })[grade]
		fill.BackgroundColor3 = tone
		fill.Size = UDim2.fromScale(math.clamp(score, 0.04, 1), 1)
		if big then
			big.BackgroundColor3, big.TextTransparency = C.stroke, 0.4
		end
		Motion.pop(top, 1.05)
		Motion.sound(if grade == "poor" then "handsPoor" else "handsGood")
		task.delay(Motion.time(0.9, true), function()
			o.hands(from, raw)
		end)
	end
	-- (in Roblox's menu, or under another window, time stands still: UI/PlayedCard's clock does too)
	local function covered(): boolean
		local at: any = box
		while at and not at:IsA("ScreenGui") do
			if at:IsA("GuiObject") and not at.Visible then
				return true
			end
			at = at.Parent
		end
		return at == nil
	end
	-- time goes by in the rules' own steps, however fast the screen draws
	local function run(step: (number) -> boolean, draw: (number) -> ())
		task.spawn(function()
			local last, owed, k = os.clock(), 0, 0
			while not over and box.Parent do
				local now = os.clock()
				local dt = math.min(now - last, 0.2)
				last = now
				if not covered() then
					owed += dt
					while owed >= Hands.STEP and not over do
						owed -= Hands.STEP
						k += 1
						if not step(k) then
							return
						end
					end
					draw(owed / Hands.STEP)
				end
				task.wait()
			end
		end)
	end
	local function bigButton(text: string): any
		local b: any = new("TextButton", { Name = "HandsButton", AutoButtonColor = false, BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 52), Text = string.upper(text), FontFace = F.display, TextSize = 17, TextColor3 = Theme.tint.white, LayoutOrder = 4, ZIndex = z, Parent = box }, { Kit.corner(8) })
		b:SetAttribute("UiSound", "none")
		b.Active = true
		big = b
		focus(b)
		return b
	end
	local function down(b: any, on: boolean)
		Motion.tween(b, 0.08, { BackgroundColor3 = if on then color:Lerp(C.panelLo, 0.35) else color })
	end

	if plan.how == "hold" then
		-- ── hold ──
		local bar = new("TextButton", { Name = "Board", AutoButtonColor = false, Text = "", BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 46), ClipsDescendants = true, LayoutOrder = 3, ZIndex = z, Parent = box }, { Kit.corner(8), Kit.stroke(C.stroke, 1, 0.2) })
		bar:SetAttribute("UiSound", "none")
		local st = Hands.holdStart()
		local band = new("Frame", { Name = "Zone", AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = color, BackgroundTransparency = 0.55, BorderSizePixel = 0, Position = UDim2.fromScale(Hands.band(plan, 0), 0), Size = UDim2.fromScale(plan.half * 2, 1), ZIndex = z + 1, Parent = bar }, { Kit.corner(5) })
		local pin = new("Frame", { Name = "Pin", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.tint.white, BorderSizePixel = 0, Position = UDim2.fromScale(st.at, 0.5), Size = UDim2.new(0, 8, 1, -8), ZIndex = z + 2, Parent = bar }, { Kit.round() })
		local b = bigButton(play.button or "Hold")
		local held, was, before = false, false, { at = st.at, band = Hands.band(plan, 0) }
		conns = pressesOn({ b, bar }, {
			down = function(_input: any)
				if over then
					return
				end
				held = true
				down(b, true)
				if not started then
					started = true
					letScroll(false)
					alone()
					Motion.sound("clockStart")
					run(function(k: number): boolean
						before = { at = st.at, band = Hands.band(plan, k - 1) }
						if held ~= was and #raw < Hands.MOST.hold - 2 then
							was = held
							table.insert(raw, k)
						end
						Hands.holdStep(plan, st, was)
						if k >= plan.steps then
							finish(Hands.holdScore(st), b)
							return false
						end
						return true
					end, function(part: number)
						-- (between two steps: no judder on a fast screen)
						local mid = Hands.band(plan, st.k)
						band.Position = UDim2.fromScale(before.band + (mid - before.band) * part, 0)
						pin.Position = UDim2.fromScale(math.clamp(before.at + (st.at - before.at) * part, 0.012, 0.988), 0.5)
						local tone = if st.ok then color else Theme.tint.red
						band.BackgroundColor3 = if st.k > plan.grace then tone else color
						pin.BackgroundColor3 = if st.ok or st.k <= plan.grace then Theme.tint.white else Theme.tint.red
						fill.Size = UDim2.fromScale(1 - st.k / plan.steps, 1)
					end)
				end
			end,
			up = function(_input: any)
				held = false
				if not over then
					down(b, false)
				end
			end,
		})
	elseif plan.how == "beat" then
		-- ── beat ──
		local lane = new("TextButton", { Name = "Board", AutoButtonColor = false, Text = "", BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 70), ClipsDescendants = true, LayoutOrder = 3, ZIndex = z, Parent = box }, { Kit.corner(8), Kit.stroke(C.stroke, 1, 0.2) })
		lane:SetAttribute("UiSound", "none")
		local RING_AT, AHEAD = 0.2, 2.1 -- (where the ring is, and how many seconds fit between it and the right edge)
		new("Frame", { Name = "Rail", AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.stroke, BorderSizePixel = 0, Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 3), ZIndex = z, Parent = lane })
		local ring = new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, BackgroundTransparency = 0.75, BorderSizePixel = 0, Position = UDim2.fromScale(RING_AT, 0.5), Size = UDim2.fromOffset(46, 46), ZIndex = z + 1, Parent = lane }, { Kit.round(), Kit.stroke(color, 3, 0) })
		local dots = {}
		for i, at in plan.beats do
			dots[i] = new("Frame", { Name = "Beat", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.tint.white, BorderSizePixel = 0, Position = UDim2.fromScale(RING_AT + (at / AHEAD) * (1 - RING_AT), 0.5), Size = UDim2.fromOffset(20, 20), ZIndex = z + 2, Parent = lane }, { Kit.round() })
		end
		local b = bigButton(play.button or "Tap")
		local t, met = 0, {}
		local function hit()
			-- (the nearest beat nobody has met yet, as the rules find it)
			local ms = math.floor(t * 1000)
			table.insert(raw, ms)
			local best, gap = nil, math.huge
			for i, at in plan.beats do
				local d = math.abs(at - ms / 1000)
				if not met[i] and d < gap then
					best, gap = i, d
				end
			end
			if best and gap <= plan.wide then
				met[best] = true
				local dot: any = dots[best]
				dot.BackgroundColor3 = if gap <= plan.near then Theme.tint.green else Theme.tint.gold
				Motion.pop(ring, if gap <= plan.near then 1.18 else 1.08)
				Motion.tween(dot, 0.25, { Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1 })
				Motion.sound("beatHit")
			else
				Motion.sound("beatMiss")
				Motion.tween(ring, 0.08, { BackgroundColor3 = Theme.tint.red })
				Motion.tween(ring, 0.25, { BackgroundColor3 = color }, nil, nil, 0.1)
			end
		end
		conns = pressesOn({ b, lane }, {
			down = function(_input: any)
				if over then
					return
				end
				down(b, true)
				if started then
					if #raw < Hands.MOST.beat - 2 then
						hit()
					end
					return
				end
				-- (the first press only starts it)
				started = true
				letScroll(false)
				alone()
				Motion.sound("clockStart")
				run(function(k: number): boolean
					t = k * Hands.STEP
					if t >= plan.seconds then
						finish(Hands.beatScore(plan, raw), b)
						return false
					end
					return true
				end, function(part: number)
					local now = t + part * Hands.STEP
					for i, at in plan.beats do
						local dot: any = dots[i]
						local x = RING_AT + ((at - now) / AHEAD) * (1 - RING_AT)
						if not met[i] then
							dot.Position = UDim2.fromScale(x, 0.5)
							if at < now - plan.wide then
								dot.BackgroundColor3, dot.BackgroundTransparency = C.faint, 0.4
							end
						end
						dot.Visible = x > -0.05 and x < 1.05
					end
					fill.Size = UDim2.fromScale(math.clamp(1 - now / plan.seconds, 0, 1), 1)
				end)
			end,
			up = function(_input: any)
				if not over then
					down(b, false)
				end
			end,
		})
		b.Text = "START"
		local started0 = false
		task.spawn(function()
			while not over and box.Parent do
				if started and not started0 then
					started0 = true
					b.Text = string.upper(play.button or "Tap")
					return
				end
				task.wait()
			end
		end)
	else
		-- ── trace ──
		-- (as wide as the box on a phone, and never wider)
		local wide = box.AbsoluteSize.X - 24
		local high = if o.narrow then math.floor(math.clamp(if wide > 200 then wide else 306, 220, 446) / Hands.ASPECT) else 186
		local pad: any = new("TextButton", { Name = "Board", AutoButtonColor = false, Text = "", BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.new(0, math.floor(high * Hands.ASPECT), 0, high), ClipsDescendants = true, LayoutOrder = 3, ZIndex = z, Parent = box }, { Kit.corner(8), Kit.stroke(C.stroke, 1, 0.2) })
		pad:SetAttribute("UiSound", "none")
		-- the line, mark by mark; what's done lights up
		local marks = {}
		for i, m in plan.line do
			local nxt = plan.line[i + 1]
			marks[i] = new("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.tint.faint, BorderSizePixel = 0, Position = UDim2.fromScale(m[1] / Hands.ASPECT, m[2]), Size = UDim2.fromOffset(8, 8), ZIndex = z + 1, Parent = pad }, { Kit.round() })
			if nxt then
				-- (a bar from this mark to the next: a line, not a row of dots)
				local dx, dy = (nxt[1] - m[1]) * high, (nxt[2] - m[2]) * high
				local bar = new("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.tint.faint, BorderSizePixel = 0, Position = UDim2.fromScale((m[1] + nxt[1]) / 2 / Hands.ASPECT, (m[2] + nxt[2]) / 2), Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 8), Rotation = math.deg(math.atan2(dy, dx)), ZIndex = z + 1, Parent = pad })
				marks[i] = { marks[i], bar }
			else
				marks[i] = { marks[i] }
			end
		end
		local first, last = plan.line[1], plan.line[#plan.line]
		local goal = new("Frame", { Name = "Goal", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Position = UDim2.fromScale(last[1] / Hands.ASPECT, last[2]), Size = UDim2.fromOffset(26, 26), ZIndex = z + 1, Parent = pad }, { Kit.round(), Kit.stroke(C.strokeHi, 2, 0) })
		local pen = new("Frame", { Name = "Pen", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromScale(first[1] / Hands.ASPECT, first[2]), Size = UDim2.fromOffset(24, 24), ZIndex = z + 4, Parent = pad }, { Kit.round(), Kit.stroke(Theme.tint.white, 2, 0) })
		local breath = Motion.loop(pen, 0.7, { Size = UDim2.fromOffset(32, 32) }, Enum.EasingStyle.Sine)
		local st = Hands.traceStart()
		local lit, near, total = 0, 0, 0
		local function touch(x: number, y: number)
			-- (whole thousandths, as the server will read them)
			local tx, ty = math.floor(x * 1000 + 0.5), math.floor(y * 1000 + 0.5)
			local lx, ly = raw[#raw - 1], raw[#raw]
			if lx and lx >= 0 and math.abs(lx - tx) + math.abs(ly - ty) < 14 then
				return
			end
			if #raw >= Hands.MOST.trace - 4 or tx < 0 or ty < 0 then
				return
			end
			table.insert(raw, tx)
			table.insert(raw, ty)
			Hands.traceTo(plan, st, tx / 1000, ty / 1000)
			pen.Position = UDim2.fromScale(math.clamp(x / Hands.ASPECT, 0, 1), math.clamp(y, 0, 1))
			local good = st.near - near >= (st.total - total) * 0.5
			near, total = st.near, st.total
			pen.BackgroundColor3 = if good then color else Theme.tint.red
			while lit < st.done do
				lit += 1
				for _, part in marks[lit] or {} do
					part.BackgroundColor3 = color
				end
			end
			if Hands.traceDone(plan, st) then
				goal.BackgroundColor3, goal.BackgroundTransparency = color, 0
				finish(Hands.traceScore(plan, st), pad)
			end
		end
		local drawing, by = false, nil :: any
		focus(pad)
		local cursor = { first[1], first[2] }
		local function begin()
			if started then
				return
			end
			started = true
			letScroll(false)
			alone()
			if by == "pad" then
				focus(nil) -- (or the stick would walk from button to button)
			end
			if breath then
				breath.stop()
				pen.Size = UDim2.fromOffset(24, 24)
			end
			run(function(k: number): boolean
				-- (a controller's stick moves the pen; A held is the pen down)
				if by == "pad" then
					local dx, dy = 0, 0
					for _, s in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
						if s.KeyCode == Enum.KeyCode.Thumbstick1 and s.Position.Magnitude > 0.18 then
							dx, dy = s.Position.X, -s.Position.Y
						end
					end
					cursor[1] = math.clamp(cursor[1] + dx * 0.03, 0, Hands.ASPECT)
					cursor[2] = math.clamp(cursor[2] + dy * 0.03, 0, 1)
					if drawing then
						touch(cursor[1], cursor[2])
					else
						pen.Position = UDim2.fromScale(cursor[1] / Hands.ASPECT, cursor[2])
					end
				end
				if k * Hands.STEP >= plan.seconds and not over then
					finish(Hands.traceScore(plan, st), pad)
					return false
				end
				return not over
			end, function(_part: number)
				fill.Size = UDim2.fromScale(math.clamp(1 - st.done / #plan.line, 0, 1), 1)
			end)
		end
		local function at(input: any): (number, number)
			local p, s = pad.AbsolutePosition, pad.AbsoluteSize
			local h = math.max(1, s.Y)
			return (input.Position.X - p.X) / h, (input.Position.Y - p.Y) / h
		end
		conns = pressesOn({ pad }, {
			down = function(input: any)
				if over then
					return
				end
				drawing = true
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					by = "pointer"
					begin()
					touch(at(input))
				elseif input.KeyCode ~= Enum.KeyCode.Space then
					by = "pad"
					begin()
				end
			end,
			up = function(_input: any)
				if drawing and not over and #raw > 0 and raw[#raw] >= 0 and #raw < Hands.MOST.trace - 4 then
					table.insert(raw, -1)
					table.insert(raw, -1)
					Hands.traceTo(plan, st, nil, nil)
				end
				drawing = false
			end,
		})
		table.insert(conns, UserInputService.InputChanged:Connect(function(input: any)
			if drawing and not over and by == "pointer" and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				touch(at(input))
			end
		end))
	end
	local _ = ctx
end

return PlayedHands
