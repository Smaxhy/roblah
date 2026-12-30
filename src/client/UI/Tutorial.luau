--[[
	A short guided tour of the screen: a bright frame around one thing at a time and a small
	card beside it saying what it is. NEXT / SKIP; the last step finishes it.
		Tutorial.start(ctx, gui, steps, onDone)
	steps = { { target = function() -> GuiObject? end, title = "...", text = "..." }, ... }
	`gui` must use the same IgnoreGuiInset as the layers it points at (false here).

	The card is as tall as its words (a plain frame that grows to fit: nothing in it is sized
	off its height, so it can't balloon) and as wide as fits the screen, up to 340. It sits below
	its target, or above it when there's no room, or beside a tall one (a whole panel). SKIP is
	always on it; a tap on the dark around it goes on to the next step.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Motion = require(script.Parent.Motion)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local Tutorial = {}
Tutorial.running = false -- (App: no notice comes up over it)

local CARD_W = 340
local EDGE = 12 -- (never closer than this to the screen's edge)

function Tutorial.start(ctx, gui: ScreenGui, steps, onDone)
	local SP = Theme.space
	local tall = if Kit.thumb() >= 44 then 44 else Theme.buttonH.small
	Tutorial.running = true
	local root = new("Frame", {
		Name = "Tutorial",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 40,
		Parent = gui,
	})
	local shade = new("Frame", {
		BackgroundColor3 = C.shade,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Active = true,
		ZIndex = 40,
		Parent = root,
	})
	local ring = new("Frame", {
		Name = "Highlight",
		BackgroundTransparency = 1,
		ZIndex = 42,
		Visible = false,
		Parent = root,
	}, { Kit.corner(5), Kit.stroke(C.accent, 2, 0) })
	-- the card: grows with its words, nothing in it hangs off its height
	root.Destroying:Connect(function()
		Tutorial.running = false -- (its whole layer can go with it)
	end)
	local card = new("Frame", {
		Name = "TutorialCard",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(CARD_W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 43,
		Parent = root,
	}, {
		Kit.corner(8),
		Kit.stroke(C.strokeHi, 1, 0.6),
		Kit.padding(SP.l, SP.l, SP.l, SP.l),
		Kit.list(SP.s),
	})
	-- a line of the accent along the top (a fixed height, at the top: it can't stretch the card)
	new("Frame", {
		Name = "TopLine",
		BackgroundColor3 = C.accentHi,
		BorderSizePixel = 0,
		Position = UDim2.new(0, -SP.l + 8, 0, -SP.l),
		Size = UDim2.new(1, 2 * SP.l - 16, 0, 2),
		ZIndex = 44,
		Parent = new("Folder", { Parent = card }),
	})
	local count = new("TextLabel", {
		Name = "Count",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 14),
		Text = "",
		FontFace = F.displayMed,
		TextSize = 12,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
		ZIndex = 44,
		Parent = card,
	})
	local heading = Kit.text({ Name = "Title", Text = "", RichText = false, FontFace = F.display, TextSize = 22, TextColor3 = C.text, LayoutOrder = 2, ZIndex = 44, Parent = card })
	local body = Kit.text({ Name = "Body", Text = "", RichText = false, FontFace = F.ui, TextSize = 14, TextColor3 = C.text, LayoutOrder = 3, ZIndex = 44, Parent = card })
	local row = new("Frame", {
		Name = "Buttons",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, tall + SP.xs),
		LayoutOrder = 4,
		ZIndex = 43,
		Parent = card,
	}, {
		Kit.list(SP.s, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom),
	})
	local i = 0
	local finished = false
	local show

	local function finish()
		if finished then
			return
		end
		finished = true
		Tutorial.running = false
		root:Destroy()
		if onDone then
			onDone()
		end
	end
	local skip = Kit.button({ name = "SkipTutorial", text = "Skip", style = "ghost", size = UDim2.fromOffset(84, tall), order = 1, textSize = 14, zIndex = 44, onClick = finish })
	skip.Parent = row
	local nextButton = Kit.button({ name = "NextStep", text = "Next", style = "primary", size = UDim2.fromOffset(112, tall), order = 2, textSize = 14, zIndex = 44, onClick = function()
		show(i + 1)
	end })
	nextButton.Parent = row

	-- where the card goes for a target (screen px, relative to root): below it, above it, or
	-- beside it when it's tall; clamped inside the screen
	local function place(cardW: number, cardH: number, pos: Vector2?, size: Vector2?)
		local abs = root.AbsoluteSize
		local x, y
		if not pos or not size then
			x, y = abs.X / 2 - cardW / 2, abs.Y / 2 - cardH / 2
		elseif size.Y > abs.Y * 0.45 then
			-- a tall target (a whole panel): beside it, level with its middle
			local rightRoom = abs.X - (pos.X + size.X)
			if rightRoom >= cardW + 2 * EDGE or rightRoom >= pos.X then
				x = pos.X + size.X + 16
			else
				x = pos.X - 16 - cardW
			end
			y = pos.Y + size.Y / 2 - cardH / 2
		else
			x = pos.X + size.X / 2 - cardW / 2
			local below = pos.Y + size.Y + 16
			if below + cardH + EDGE <= abs.Y then
				y = below
			else
				y = pos.Y - 16 - cardH
			end
		end
		x = math.clamp(x, EDGE, math.max(EDGE, abs.X - cardW - EDGE))
		y = math.clamp(y, EDGE, math.max(EDGE, abs.Y - cardH - EDGE))
		return x, y
	end

	function show(n: number)
		if n > #steps then
			finish()
			return
		end
		i = n
		local step = steps[n]
		count.Text = string.format("STEP %d OF %d", n, #steps)
		heading.Text = string.upper(step.title or "")
		body.Text = step.text or ""
		nextButton.Text = if n == #steps then "GOT IT" else "NEXT"
		local target = step.target and step.target()
		local abs = root.AbsoluteSize
		local cardW = math.min(CARD_W, abs.X - 2 * EDGE)
		card.Size = UDim2.fromOffset(cardW, 0)
		-- (its height once laid out; before that, a fair guess from the words)
		local function cardH(): number
			local h = Kit.measure(card, "AbsoluteSize").Y
			if h > 40 then
				return h
			end
			local perLine = math.max(1, math.floor((cardW - 2 * SP.l) / (15 * 0.55)))
			local lines = math.max(1, math.ceil(#body.Text / perLine))
			return 2 * SP.l + 14 + 24 + lines * 19 + Theme.buttonH.small + 3 * SP.s + SP.xs
		end
		local pos, size
		if target and target.Parent and target.AbsoluteSize.X > 0 and target.Visible ~= false then
			pos = target.AbsolutePosition - root.AbsolutePosition
			size = target.AbsoluteSize
			ring.Visible = true
			ring.Position = UDim2.fromOffset(pos.X - 6, pos.Y - 6)
			ring.Size = UDim2.fromOffset(size.X + 12, size.Y + 12)
			local stroke = ring:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = 0.8
				Kit.tween(stroke, 0.4, { Transparency = 0 })
			end
		else
			ring.Visible = false
		end
		local x, y = place(cardW, cardH(), pos, size)
		card.AnchorPoint = Vector2.new(0, 0)
		card.Position = UDim2.fromOffset(x, y)
		-- (once its real height is known, it's placed again)
		task.defer(function()
			if not finished and i == n then
				local x2, y2 = place(cardW, cardH(), pos, size)
				card.Position = UDim2.fromOffset(x2, y2)
			end
		end)
		Motion.slideIn(card, 0, 10)
		ctx.sound("click")
	end

	shade.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			show(i + 1)
		end
	end)
	show(1)
	return finish
end

return Tutorial
