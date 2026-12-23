--[[
	RANK DAY (BitLeveling): the orb's cutscene, played before a Rank Day card (and a
	re-assessment's), over everything (App's cinema layer). Games/BitLeveling/Events/RankDay.luau
	has the cards; Engine/HunterWorld deals them.

		RankDay.kindOf(cardId) -> "rankday" | "leveler" | "reassess" | nil
		RankDay.play(ctx, layer, pending)     -- yields until it's over (or skipped)
		RankDay.build(layer, pending, o?)     -- the frames alone (tools/ui/states draws a beat:
		                                         o.beat = "touch" | "climb" | "reveal")

	Four beats: the hall and the line ("RANK DAY", hand flat on the orb); the orb lighting from
	its core while the ladder E D C B A S lights letter by letter; a flash and the rank's letter
	slamming in, in the rank's colour, with a line under it (an S-rank's orb cracks and the
	camera flashes pop round the edges; an A-rank's a single flash); and the fade. THE LEVELER's
	reading climbs past S: the letters turn to question marks, the orb flashes three times, and
	UNBOUNDED comes down instead of a letter. Tap once to hurry to the reveal, again (or SKIP,
	Space, Enter, a pad's A or B) to close it. Reduced motion: no flashes, a shorter climb.
	Shapes and light only.
]]

local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local UI = script.Parent
local Theme = require(UI:WaitForChild("Theme"))
local Motion = require(UI:WaitForChild("Motion"))
local NpcProfile = require(UI:WaitForChild("NpcProfile"))
local Moments = require(UI:WaitForChild("Moments"))
local Kit = NpcProfile.kit -- (the Hunter screens' kit: label, button, narrow, tween)

local C = Kit.C or Theme.colors
local F = Theme.fonts

local RankDay = {}

local LETTERS = { "E", "D", "C", "B", "A", "S" }
local LINES = {
	"Most Hunters ever are E-rank.",
	"Enough to work. A real start.",
	"Guilds will know your name.",
	"A real asset. Phones are out.",
	"A few hundred in the country.",
	"The whole country will know tonight.",
}
local WHITE = Color3.new(1, 1, 1)
local function tween(inst: Instance, t: number, goals: any)
	pcall(function()
		TweenService:Create(inst, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals):Play()
	end)
end

local function new(class: string, props: any, children: { Instance }?): any
	local inst = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

-- what a card is to this scene
function RankDay.kindOf(id: any): string?
	if type(id) ~= "string" then
		return nil
	end
	if id == "aw_leveler" then
		return "leveler"
	elseif string.sub(id, 1, 11) == "aw_rankday_" then
		return "rankday"
	elseif string.sub(id, 1, 12) == "aw_reassess_" then
		return "reassess"
	end
	return nil
end
local function rankOf(id: string): number
	local L = string.sub(id, -1)
	return table.find(LETTERS, L) or 1
end

function RankDay.build(layer: Instance, pending: any, o: any?): any
	local opts = o or {}
	local id = tostring(pending and pending.id or "aw_rankday_E")
	local kind = RankDay.kindOf(id) or "rankday"
	local rank = if kind == "leveler" then 1 else rankOf(id)
	local narrow = Kit.narrow(layer)
	local orbPx = if narrow then 170 else 230
	local S: any = { kind = kind, rank = rank, chips = {} }
	S.root = new("TextButton", {
		Name = "RankDay", AutoButtonColor = false, BackgroundColor3 = C.shade, BackgroundTransparency = 0,
		BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 60, Parent = layer,
	})
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 192, 200)), Parent = S.root })
	-- the hall: a soft light on the floor under the orb
	new("Frame", {
		Name = "Floor", BackgroundColor3 = C.accent or Color3.fromRGB(90, 150, 255), BackgroundTransparency = 0.86, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 0.4), ZIndex = 60, Parent = S.root,
	}, { new("UIGradient", { Rotation = 270, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }) }) })
	S.title = Kit.label(S.root, {
		Name = "Title", Text = if kind == "reassess" then "Second reading" else "Rank Day", FontFace = F.display, TextSize = if narrow then 26 else 34,
		TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if narrow then 70 else 60),
		Size = UDim2.new(1, -32, 0, 40), ZIndex = 62,
	})
	S.sub = Kit.label(S.root, {
		Name = "Sub", Text = "The Association's exam centre", FontFace = F.ui, TextSize = if narrow then 12 else 13,
		TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if narrow then 104 else 100),
		Size = UDim2.new(1, -32, 0, 18), ZIndex = 62,
	})
	-- the orb: cold glass, lit from its core outward
	S.orb = new("Frame", {
		Name = "Orb", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(orbPx, orbPx),
		BackgroundColor3 = Color3.fromRGB(40, 43, 50), BorderSizePixel = 0, ZIndex = 62, Parent = S.root,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIGradient", { Rotation = 120, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(110, 114, 124)) }),
	})
	S.orbStroke = new("UIStroke", { Color = C.strokeHi, Thickness = 1.5, Transparency = 0.4, Parent = S.orb })
	S.core = new("Frame", {
		Name = "Core", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 0),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 63, Parent = S.orb,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	S.coreGrad = new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.55) }), Parent = S.core })
	-- the big letter (or UNBOUNDED) over the orb
	S.letter = Kit.label(S.root, {
		Name = "Letter", Text = "", FontFace = F.display, TextSize = if narrow then 96 else 128, TextColor3 = WHITE, TextTransparency = 1,
		TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(orbPx + 160, orbPx), ZIndex = 66,
	})
	S.letterScale = new("UIScale", { Scale = 1, Parent = S.letter })
	-- the ladder: E D C B A S
	local chipW = if narrow then 40 else 48
	S.ladder = new("Frame", {
		Name = "Ladder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.44, orbPx / 2 + 22),
		Size = UDim2.fromOffset(chipW * 6 + 8 * 5, chipW), ZIndex = 62, Parent = S.root,
	})
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = S.ladder })
	for i, L in LETTERS do
		local col = Theme.rankColors[i] or WHITE
		local chip = new("TextLabel", {
			Name = "Rank" .. L, LayoutOrder = i, Size = UDim2.fromOffset(chipW, chipW), BackgroundColor3 = col:Lerp(Color3.new(0, 0, 0), 0.75),
			BackgroundTransparency = 0.2, Text = L, TextColor3 = col:Lerp(Color3.new(0, 0, 0), 0.4), FontFace = F.display, TextSize = if narrow then 20 else 24, ZIndex = 63, Parent = S.ladder,
		}, { new("UICorner", { CornerRadius = UDim.new(0, 8) }) })
		S.chips[i] = { label = chip, stroke = new("UIStroke", { Color = col, Thickness = 1.5, Transparency = 0.7, Parent = chip }), color = col }
	end
	S.caption = Kit.label(S.root, {
		Name = "Caption", Text = "Hand flat on top.", FontFace = F.uiBold, TextSize = if narrow then 15 else 18, TextColor3 = C.text or WHITE,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.44, orbPx / 2 + chipW + 40),
		Size = UDim2.new(1, -48, 0, 48), ZIndex = 62,
	})
	S.flash = new("Frame", { Name = "Flash", BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 70, Parent = S.root })
	S.skip = Kit.button(S.root, "SKIP", C.mana or WHITE, function()
		S.done = true
	end, { name = "Skip", anchor = Vector2.new(1, 1), position = UDim2.new(1, -16, 1, -16), size = UDim2.fromOffset(96, 40), zIndex = 72 })
	-- a beat drawn still (offline pictures)
	local beat = opts.beat
	if beat == "climb" or beat == "reveal" then
		local upTo = if kind == "leveler" then 6 else rank
		for i = 1, (if beat == "climb" then math.max(1, upTo - 1) else upTo) do
			RankDay.light(S, i)
		end
		S.core.Size = UDim2.fromScale(0.2 + 0.12 * upTo, 0.2 + 0.12 * upTo)
		S.core.BackgroundColor3 = (Theme.rankColors[upTo] or WHITE):Lerp(WHITE, 0.4)
		S.caption.Text = "The light climbs..."
	end
	if beat == "reveal" then
		RankDay.reveal(S, true)
	end
	return S
end

-- a letter of the ladder lights
function RankDay.light(S: any, i: number)
	local chip = S.chips[i]
	if not chip then
		return
	end
	chip.label.BackgroundColor3 = chip.color:Lerp(Color3.new(0, 0, 0), 0.35)
	chip.label.TextColor3 = WHITE
	chip.stroke.Transparency = 0
	chip.stroke.Thickness = 2
end

-- the reading, written: the letter (or UNBOUNDED) and its line
function RankDay.reveal(S: any, still: boolean?)
	local col = Theme.rankColors[S.rank] or WHITE
	if S.kind == "leveler" then
		col = Color3.fromRGB(255, 224, 120)
		S.letter.Text = "?"
		S.caption.Text = "UNBOUNDED. The orb can't read you. You're a Leveler (1 in 250)."
		for _, chip in S.chips do
			chip.label.Text = "?"
		end
	else
		S.letter.Text = LETTERS[S.rank]
		S.caption.Text = string.format("%s-RANK. %s", LETTERS[S.rank], LINES[S.rank])
	end
	S.letter.TextColor3 = col
	S.letter.TextTransparency = 0
	S.orbStroke.Color = col
	S.orbStroke.Transparency = 0
	S.core.Size = UDim2.fromScale(0.95, 0.95)
	-- (a pale core, so the letter in the rank's colour stands out on it)
	S.core.BackgroundColor3 = col:Lerp(WHITE, 0.72)
	S.letter.TextStrokeColor3 = col:Lerp(Color3.new(0, 0, 0), 0.7)
	S.letter.TextStrokeTransparency = 0
	if still then
		S.letterScale.Scale = 1
	end
end

local function sfx(ctx: any, name: string)
	if ctx and ctx.sfx then
		pcall(ctx.sfx, name)
	end
end

-- the whole scene: yields until it's done
function RankDay.play(ctx: any, layer: Instance, pending: any)
	local S = RankDay.build(layer, pending)
	local reduced = Motion.reduced()
	local hurry = false
	S.root.Activated:Connect(function()
		if hurry then
			S.done = true
		end
		hurry = true
	end)
	local conn = UserInputService.InputBegan:Connect(function(inp: any)
		local k = inp.KeyCode
		if k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.ButtonB then
			S.done = true
		end
	end)
	-- waits that a tap cuts short (hurry) and SKIP ends (done)
	local function wait(t: number): boolean
		local left = if reduced then t * 0.5 else t
		while left > 0 and not S.done and not hurry do
			left -= task.wait()
		end
		return S.done
	end
	local function flash(strength: number)
		if reduced then
			return
		end
		S.flash.BackgroundTransparency = 1 - strength
		tween(S.flash, 0.45, { BackgroundTransparency = 1 })
	end
	local ok = pcall(function()
		S.root.BackgroundTransparency = 1
		tween(S.root, 0.35, { BackgroundTransparency = 0 })
		sfx(ctx, "resonance")
		if wait(1.1) then
			return
		end
		-- the climb
		local upTo = if S.kind == "leveler" then 6 else S.rank
		S.caption.Text = "The light climbs..."
		local step = if upTo >= 5 then 0.42 else 0.5
		for i = 1, upTo do
			RankDay.light(S, i)
			local col = (Theme.rankColors[i] or WHITE):Lerp(WHITE, 0.4)
			tween(S.core, step, { Size = UDim2.fromScale(0.2 + 0.12 * i, 0.2 + 0.12 * i), BackgroundColor3 = col })
			sfx(ctx, "tick")
			if not hurry and wait(step) then
				return
			end
		end
		if S.kind == "leveler" and not hurry then
			-- past the top, and still climbing
			S.caption.Text = "Past S... and still climbing."
			for k = 1, 3 do
				flash(0.6)
				sfx(ctx, "shatter")
				for _, chip in S.chips do
					chip.label.Text = if (k + chip.label.LayoutOrder) % 2 == 0 then "?" else chip.label.Text
				end
				if wait(0.45) then
					return
				end
			end
		end
		-- the reveal
		flash(if S.rank >= 5 or S.kind == "leveler" then 0.95 else 0.6)
		RankDay.reveal(S)
		Moments.burst(S.root, if S.kind == "leveler" then Color3.fromRGB(255, 224, 120) else (Theme.rankColors[S.rank] or WHITE), { at = UDim2.fromScale(0.5, 0.44), size = S.orb.Size.X.Offset * 1.5, z = 64 })
		S.letterScale.Scale = if reduced then 1 else 2.2
		S.letter.TextTransparency = 1
		tween(S.letter, 0.28, { TextTransparency = 0 })
		tween(S.letterScale, 0.32, { Scale = 1 })
		sfx(ctx, "slam")
		if S.kind == "leveler" then
			sfx(ctx, "ending")
			task.delay(0.9, function()
				if S.letter.Parent then
					S.letter.Text = "UNBOUNDED"
					S.letter.TextSize = math.floor(S.letter.TextSize * 0.42)
				end
			end)
		elseif S.rank >= 6 then
			sfx(ctx, "shatter")
			sfx(ctx, "spinWin")
			-- the cameras: flashes round the edges
			if not reduced then
				for k = 1, 8 do
					local x = if k % 2 == 0 then 0.06 + math.random() * 0.2 else 0.74 + math.random() * 0.2
					local pop = new("Frame", { Name = "Camera", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.2 + math.random() * 0.6), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 69, Parent = S.root }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
					task.delay(0.12 * k, function()
						if pop.Parent then
							tween(pop, 0.35, { BackgroundTransparency = 1, Size = UDim2.fromOffset(90, 90) })
						end
					end)
				end
			end
		elseif S.rank >= 4 then
			sfx(ctx, "rankUp")
		end
		hurry = false
		wait(if S.rank >= 6 or S.kind == "leveler" then 3.2 else 2.2)
	end)
	if not ok then
		S.done = true
	end
	conn:Disconnect()
	pcall(function()
		tween(S.root, 0.3, { BackgroundTransparency = 1 })
		for _, d in S.root:GetDescendants() do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				tween(d, 0.25, { TextTransparency = 1 })
			end
		end
	end)
	task.wait(0.3)
	S.root:Destroy()
end

return RankDay
