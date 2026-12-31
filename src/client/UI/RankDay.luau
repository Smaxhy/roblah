--[[
	RANK DAY (BitLeveling): the orb's cutscene, played before a Rank Day card (and a
	re-assessment's), over everything (App's cinema layer). Games/BitLeveling/Events/RankDay.luau
	has the cards; Engine/HunterWorld deals them.

		RankDay.kindOf(cardId) -> "rankday" | "leveler" | "reassess" | nil
		RankDay.play(ctx, layer, pending)     -- yields until it's over (or skipped)
		RankDay.build(layer, pending, o?)     -- the frames alone (tools/ui/states draws a beat:
		                                         o.beat = "touch" | "climb" | "reveal"; o.hall: the
		                                         words and the ladder that lie over the hall)

	IT IS A PLACE (client/ExamHall): you step out of the line, lay your hand on the orb, and the light
	climbs through the hall while the ladder E D C B A S lights with it; the rank's letter comes to stand
	in the ring behind the orb, the people who are there show what they think of it, and you turn round.
	THE LEVELER's reading climbs past S and ends in a question mark: UNBOUNDED. Tap once to hurry to the
	letter, again (or SKIP, Space, Enter, a pad's A or B) to close it. Reduced motion: the lens hardly
	moves, no flashes.
	Where that place can't be had ("3D effects" off, or nobody could be built in time) the same beats are
	drawn flat: the orb, the ladder and the letter over it. There is never nothing to see.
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
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Theme.tint.sub), Parent = S.root })
	-- the hall: a soft light on the floor under the orb
	new("Frame", {
		Name = "Floor", BackgroundColor3 = C.accent or Theme.tint.blue, BackgroundTransparency = 0.86, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 0.4), ZIndex = 60, Parent = S.root,
	}, { new("UIGradient", { Rotation = 270, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }) }) })
	S.title = Kit.label(S.root, {
		Name = "Title", Text = if kind == "reassess" then "Second reading" else "Rank Day", FontFace = F.display, TextSize = if narrow then 28 else 34,
		TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if narrow then 70 else 60),
		Size = UDim2.new(1, -32, 0, 40), ZIndex = 62,
	})
	S.sub = Kit.label(S.root, {
		Name = "Sub", Text = "The Association's exam center", FontFace = F.ui, TextSize = if narrow then 12 else 13,
		TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if narrow then 104 else 100),
		Size = UDim2.new(1, -32, 0, 18), ZIndex = 62,
	})
	-- the orb: cold glass, lit from its core outward
	S.orb = new("Frame", {
		Name = "Orb", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(orbPx, orbPx),
		BackgroundColor3 = C.panelHi, BorderSizePixel = 0, ZIndex = 62, Parent = S.root,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIGradient", { Rotation = 120, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Theme.tint.faint) }),
	})
	S.orbStroke = new("UIStroke", { Color = C.strokeHi, Thickness = 1.5, Transparency = 0.4, Parent = S.orb })
	S.core = new("Frame", {
		Name = "Core", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 0),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 63, Parent = S.orb,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	S.coreGrad = new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.55) }), Parent = S.core })
	-- the big letter (or UNBOUNDED) over the orb
	S.letter = Kit.label(S.root, {
		Name = "Letter", Text = "", FontFace = F.display, TextSize = if narrow then 72 else 120, TextColor3 = WHITE, TextTransparency = 1,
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
			BackgroundTransparency = 0.2, Text = L, TextColor3 = col:Lerp(Color3.new(0, 0, 0), 0.4), FontFace = F.display, TextSize = if narrow then 22 else 22, ZIndex = 63, Parent = S.ladder,
		}, { new("UICorner", { CornerRadius = Theme.round(8) }) })
		S.chips[i] = { label = chip, stroke = new("UIStroke", { Color = col, Thickness = 1.5, Transparency = 0.7, Parent = chip }), color = col }
	end
	S.caption = Kit.label(S.root, {
		Name = "Caption", Text = "Hand flat on top.", FontFace = F.uiBold, TextSize = if narrow then 14 else 17, TextColor3 = C.text or WHITE,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.44, orbPx / 2 + chipW + 40),
		Size = UDim2.new(1, -48, 0, 48), ZIndex = 62,
	})
	-- (over the hall: the words and the ladder at the foot of the picture, no drawn orb and no drawn letter)
	if opts.hall then
		RankDay.over(S, narrow, chipW)
	end
	S.flash = new("Frame", { Name = "Flash", BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 70, Parent = S.root })
	S.skip = Kit.button(S.root, "SKIP", C.mana or WHITE, function()
		S.done = true
	end, { name = "Skip", anchor = Vector2.new(1, 1), position = UDim2.new(1, -16, 1, -16), size = UDim2.fromOffset(96, 44), zIndex = 72 })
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

-- the frames as they lie over the hall
function RankDay.over(S: any, narrow: boolean, chipW: number)
	S.hall = true
	S.root.BackgroundTransparency = 1
	S.root:FindFirstChildOfClass("UIGradient").Enabled = false
	for _, drawn in { S.root:FindFirstChild("Floor"), S.orb, S.letter } do
		drawn.Parent = nil -- (the orb and the letter are real here)
	end
	S.caption.Text = "Your turn."
	-- (a shade at the foot and at the head, so that the words can be read over anything)
	for _, side in { { "Foot", 1, 90, 0.42 }, { "Head", 0, 270, 0.22 } } do
		new("Frame", {
			Name = side[1], BackgroundColor3 = C.shade, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, side[2]), Position = UDim2.fromScale(0, side[2]),
			Size = UDim2.fromScale(1, side[4]), ZIndex = 61, Parent = S.root,
		}, { new("UIGradient", { Rotation = side[3], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.22) }) }) })
	end
	S.title.Position = UDim2.new(0.5, 0, 0, if narrow then 44 else 40)
	S.sub.Position = UDim2.new(0.5, 0, 0, if narrow then 78 else 82)
	S.ladder.AnchorPoint = Vector2.new(0.5, 1)
	S.ladder.Position = UDim2.new(0.5, 0, 1, if narrow then -26 else -34)
	S.caption.AnchorPoint = Vector2.new(0.5, 1)
	S.caption.Position = UDim2.new(0.5, 0, 1, -(chipW + (if narrow then 34 else 46)))
	S.caption.Size = UDim2.new(1, if narrow then -32 else -48, 0, if narrow then 40 else 26)
	S.big = Kit.label(S.root, {
		Name = "Big", Text = "", FontFace = F.display, TextSize = if narrow then Theme.type.big else Theme.type.stage, TextColor3 = WHITE, TextTransparency = 1,
		TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(chipW + (if narrow then 76 else 76))), Size = UDim2.new(1, -32, 0, if narrow then 36 else 56), ZIndex = 64,
	})
	S.bigScale = new("UIScale", { Scale = 1, Parent = S.big })
	-- (until everybody stands there: the dark, with the day's name on it)
	S.cover = new("Frame", { Name = "Cover", BackgroundColor3 = C.shade, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = S.root })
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
		col = Theme.tint.gold
		S.letter.Text = "?"
		S.caption.Text = "UNBOUNDED. The orb can't read you. You're a Leveler (1 in 250)."
		for _, chip in S.chips do
			chip.label.Text = "?"
		end
	else
		S.letter.Text = LETTERS[S.rank]
		S.caption.Text = string.format("%s-RANK. %s", LETTERS[S.rank], LINES[S.rank])
	end
	if S.big then
		-- (the letter itself stands in the hall's ring: here is what it's called)
		S.big.Text = if S.kind == "leveler" then "UNBOUNDED" else LETTERS[S.rank] .. "-RANK"
		S.caption.Text = if S.kind == "leveler" then "The orb can't read you. You're a Leveler (1 in 250)." else LINES[S.rank]
		S.big.TextColor3 = col:Lerp(WHITE, 0.25)
		S.big.TextTransparency = 0
		return
	end
	S.letter.TextColor3 = WHITE
	S.letter.TextTransparency = 0
	S.orbStroke.Color = col
	S.orbStroke.Transparency = 0
	S.core.Size = UDim2.fromScale(0.95, 0.95)
	-- (the orb glows in the rank's colour, deep enough for a white letter: a grey E on a grey orb was no E)
	S.core.BackgroundColor3 = col:Lerp(Color3.new(0, 0, 0), 0.3)
	S.letter.TextStrokeColor3 = col:Lerp(Color3.new(0, 0, 0), 0.7)
	S.letter.TextStrokeTransparency = 0
	if still then
		S.letterScale.Scale = 1
	end
end

local function sfx(ctx: any, name: string, opts: any?)
	if ctx and ctx.sfx then
		pcall(ctx.sfx, name, opts)
	end
end

-- ── THE PLACE ──────────────────────────────────────────────────────────────────────
local function near(name: string, inUI: boolean?): any
	local ok, m = pcall(function()
		return require(((if inUI then UI else UI.Parent) :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
-- how big somebody of that age is, beside a grown person
local function sizeOf(age: any): number
	local a = tonumber(age) or 20
	return if a < 18 then math.clamp(0.5 + a * 0.03, 0.6, 1) else 1
end
-- who is there: you as you are now, and who came with you (your mother and father at twelve, your own
-- family at a second reading). Plain data for client/ExamHall
function RankDay.cast(life: any, kind: string, guests: any?): any
	local RigView = near("RigView", true)
	local look = life and life.appearance and RigView and RigView.lookOf(life.appearance)
	if not look then
		return nil
	end
	local you: any = { look = look, scale = sizeOf(life.age), opts = { civilian = true } }
	if kind == "reassess" then
		-- (a Hunter comes in their own gear)
		pcall(function()
			local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim") :: any
			you.opts = (require(shared.Hunter.OneLook) :: any).opts(life.appearance)
			you.opts.weapon = false
		end)
	end
	local kin = {}
	local wanted = if kind == "reassess" then { "spouse", "partner", "child", "mother", "father" } else { "mother", "father", "grandparent", "sibling" }
	for _, k in wanted do
		for _, r in life.relations or {} do
			if #kin < 2 and r.kind == k and r.alive ~= false and r.appearance then
				local ok, l = pcall(RigView.lookOf, r.appearance)
				if ok and l then
					table.insert(kin, { look = l, scale = sizeOf(r.age) })
				end
			end
		end
	end
	-- (and who else is there for you: the friend from your street, and the Hunter from the day of the siren)
	local function guest(g: any): any
		local ok, l = pcall(function()
			return g and g.appearance and RigView.lookOf(g.appearance)
		end)
		return if ok and l then { look = l, scale = sizeOf(g.age) } else nil
	end
	return { you = you, kin = kin, friend = guest(guests and guests.friend), guest = guest(guests and guests.hunter) }
end

-- true: it has played (or was skipped) in the hall; false: there is no hall to be had
local function inTheHall(ctx: any, layer: Instance, pending: any): boolean
	local World3D, ExamHall = near("World3D", true), near("ExamHall")
	local life = ctx and ctx.state and ctx.state.life
	local kind = RankDay.kindOf(pending and pending.id) or "rankday"
	if not (World3D and ExamHall and life and World3D.available(ctx)) then
		return false
	end
	local cast = RankDay.cast(life, kind, pending and pending.guests)
	if not cast then
		return false
	end
	local S = RankDay.build(layer, pending, { hall = true })
	local w = World3D.open(ctx, layer, { mood = "inside", fov = 52 })
	if not w then
		S.root:Destroy()
		return false
	end
	local reduced = Motion.reduced()
	local gold = Theme.tint.gold
	local great = S.kind == "leveler" or S.rank >= 5
	local Graphics = near("Graphics")
	local lite = (Graphics ~= nil and Graphics.applied == "low") or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
	local cam = workspace.CurrentCamera
	local size = cam and cam.ViewportSize
	local World = near("WorldSfx")
	local function flash(strength: number)
		if not reduced then
			S.flash.BackgroundTransparency = 1 - strength
			tween(S.flash, 0.45, { BackgroundTransparency = 1 })
		end
	end
	local hall = ExamHall.new({
		parent = w.folder, kind = S.kind, rank = S.rank, you = cast.you, kin = cast.kin, friend = cast.friend, guest = cast.guest, lite = lite, calm = reduced,
		aspect = if size and size.Y > 0 then size.X / size.Y else nil,
		color = function(i: number): Color3
			return Theme.rankColors[i] or WHITE
		end,
		gold = gold,
		shake = function(how: string)
			w:shake(how)
		end,
		on = {
			touch = function()
				sfx(ctx, "resonance")
				S.caption.Text = "Hand flat on the orb."
				tween(S.title, 0.5, { TextTransparency = 1 })
				tween(S.sub, 0.5, { TextTransparency = 1 })
			end,
			lit = function(i: number)
				RankDay.light(S, i)
				S.caption.Text = "The light climbs..."
				-- (each rank a step higher)
				sfx(ctx, "tick", { pitch = 0.9 + i * 0.09 })
				if i >= 4 then
					sfx(ctx, "shimmer", { pitch = 0.8 + i * 0.05 })
				end
			end,
			beyond = function(k: number)
				S.caption.Text = "Past S... and still climbing."
				flash(0.5)
				sfx(ctx, "shatter", { pitch = 0.9 + k * 0.1 })
				for i, chip in S.chips do
					if (k + i) % 2 == 0 then
						chip.label.Text = "?"
					end
				end
			end,
			hush = function()
				S.caption.Text = ""
			end,
			reveal = function()
				flash(if great then 0.85 else 0.45)
				RankDay.reveal(S)
				S.bigScale.Scale = if reduced then 1 else 1.7
				S.big.TextTransparency = 1
				tween(S.big, 0.24, { TextTransparency = 0 })
				tween(S.bigScale, 0.3, { Scale = 1 })
				sfx(ctx, "slam")
				if S.kind == "leveler" then
					sfx(ctx, "ending")
				elseif S.rank >= 6 then
					sfx(ctx, "shatter")
					sfx(ctx, "spinWin")
				elseif S.rank >= 4 then
					sfx(ctx, "rankUp")
				end
				if great and World then
					pcall(World.city, "cheer", Vector3.new(0, 4, -8), { duration = 3.5 })
				end
			end,
		},
	})
	if not hall then
		w:close()
		S.root:Destroy()
		return false
	end

	local t, last, hurried = 0, os.clock(), false
	local plan = hall.plan
	local function hurry()
		if t >= plan.reveal then
			S.done = true
		elseif not hurried then
			-- (straight to the letter: the ladder lights with it)
			hurried = true
			hall:jump(plan.reveal - 0.12)
			t = plan.reveal - 0.12
			for i = 1, (if S.kind == "leveler" then 6 else S.rank) do
				RankDay.light(S, i)
			end
			S.title.TextTransparency, S.sub.TextTransparency = 1, 1
		end
	end
	S.root.Activated:Connect(hurry)
	local conn = UserInputService.InputBegan:Connect(function(inp: any)
		local k = inp.KeyCode
		if k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.ButtonB then
			S.done = true
		end
	end)
	local ok, err = pcall(function()
		-- everybody dressed first, behind the day's name; whoever isn't after this long comes as they are
		w:setCamera(hall:lens(0))
		local since = os.clock()
		while not S.done and not (hall:whole() and os.clock() - since > 0.5) and os.clock() - since < 2.5 do
			hall:step(0, task.wait())
		end
		tween(S.cover, 0.45, { BackgroundTransparency = 1 })
		sfx(ctx, "whoosh")
		last = os.clock()
		while t < plan.out and not S.done do
			task.wait()
			local now = os.clock()
			local dt = math.min(0.1, now - last)
			last = now
			t += dt
			hall:step(t, dt)
			w:setCamera(hall:lens(t))
		end
	end)
	conn:Disconnect()
	if not ok then
		warn("[RankDay] " .. tostring(err))
	end
	-- out: into the dark, then the hall is taken down behind it
	S.cover.ZIndex = 71
	S.cover.BackgroundTransparency = if ok then 1 else 0
	tween(S.cover, 0.3, { BackgroundTransparency = 0 })
	local gone = os.clock()
	while ok and os.clock() - gone < 0.32 do
		local dt = math.min(0.1, task.wait())
		t += dt
		pcall(function()
			hall:step(t, dt)
			w:setCamera(hall:lens(t))
		end)
	end
	hall:destroy()
	w:close()
	S.skip.Visible = false
	for _, d in S.root:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			d.Visible = false
		end
	end
	tween(S.cover, 0.25, { BackgroundTransparency = 1 })
	task.wait(0.25)
	S.root:Destroy()
	return true
end

-- the whole scene: yields until it's done
function RankDay.play(ctx: any, layer: Instance, pending: any)
	local World3D = near("World3D", true)
	local Notices = near("Notices")
	if Notices then
		pcall(Notices.aside) -- (a card that is up lay over the day's name: it comes back after)
	end
	local below = World3D and World3D.current and World3D.current()
	local okHall, played = pcall(inTheHall, ctx, layer, pending)
	if okHall and played then
		return
	end
	if not okHall then
		-- (whatever it had put up comes down first)
		warn("[RankDay] " .. tostring(played))
		pcall(function()
			World3D.closeAbove(below)
		end)
		for _, c in layer:GetChildren() do
			if c.Name == "RankDay" then
				c:Destroy()
			end
		end
	end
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
		Moments.burst(S.root, if S.kind == "leveler" then Theme.tint.gold else (Theme.rankColors[S.rank] or WHITE), { at = UDim2.fromScale(0.5, 0.44), size = S.orb.Size.X.Offset * 1.5, z = 64 })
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
