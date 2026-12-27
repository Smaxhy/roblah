--[[
	The death scene: the few seconds between the last blow and the end-of-life screen.
		DeathScene.play(ctx, layer, { life = view, cause = string?, name = string?, lantern = record? })   -- yields
	(lantern: the life's record from the server, for its epitaph and whether its fate is new.)
	In the Hunter style nobody falls: you sit on a bench by the river in the first light, seen from
	behind. What happened is written under it, then a few calm words about the life; your place on
	the bench is empty after them, and the scene ends on the life's FATE: its name in its rarity's
	color, its stars, canon or non-canon, the epitaph, whose life it was, and the record closing.
	(The kit's other games: the City goes dark, the figure falls, the cause is typed out like the
	last line of a report, and the file is stamped CLOSED.) A tap skips to the end. It draws on its
	own full-screen layer and removes itself.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local AvatarView = require(script.Parent.AvatarView)
local HunterUi = require(script.Parent.HunterUi)
local Motion = require(script.Parent.Motion)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local DeathScene = {}

-- THE BENCH BY THE RIVER, in the first light of a day. Two pictures from one camera, one over the other:
-- the place, and you on the bench (with the bench, so its back is in front of you), which can go
-- while the place stays. -> { frame, you } (nil: it can't be drawn, the words stand alone then)
local BENCH = Vector3.new(-9, 0, -1.8)
function DeathScene.place(ctx, root: GuiObject, appearance: any): any?
	local Stage = require(script.Parent.Stage) :: any
	if not Stage.scenes then
		return nil
	end
	local frame = new("Frame", { Name = "Place", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 61, Parent = root })
	local made, vf = pcall(Stage.diorama, ctx, frame, "hunter_riverside", 5, { empty = true, still = true, env = { time = "dawn", weather = "clear", season = "autumn", pose = "stand", noLife = true } })
	if not made or not vf then
		frame:Destroy()
		return nil
	end
	local out: any = { frame = frame }
	-- (the warm edge of the sky lies on the horizon, not under the water)
	local sky = frame:FindFirstChild("SceneSky")
	if sky then
		(sky :: any).Size = UDim2.fromScale(1, 0.36)
	end
	local cam = vf.CurrentCamera
	-- (low behind the bench, you in the upper half of the screen; it rises a little while it lasts. A phone
	-- held upright steps back, so the bench isn't as wide as the picture)
	local view = Kit.sizeOf(root)
	local back, down = if view.X < view.Y then 1.6 else 1, if view.X < view.Y then -1.2 else 0
	local from = CFrame.lookAt(BENCH + Vector3.new(2.4, 3.2, 12.5 * back), BENCH + Vector3.new(0.5, 1.2 + down, 0))
	local to = CFrame.lookAt(BENCH + Vector3.new(1.2, 4.4, 14 * back), BENCH + Vector3.new(0.2, 1.7 + down, 0))
	cam.FieldOfView, cam.CFrame = 50, from
	-- (the grass goes on to where you look from: the set was made for a camera that stands closer)
	for _, p in vf:GetDescendants() do
		if p:IsA("BasePart") and p.Size.X > 130 and p.Position.Z > 1 and p.Position.Z < 3 then
			local more = p:Clone()
			more.Size = Vector3.new(p.Size.X, p.Size.Y, 40)
			more.CFrame = p.CFrame * CFrame.new(0, 0, p.Size.Z / 2 + 20)
			more.Parent = p.Parent
			break
		end
	end
	pcall(function()
		local yours = new("ViewportFrame", { Name = "You", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = vf.Ambient, LightColor = vf.LightColor, LightDirection = vf.LightDirection, ZIndex = 62 })
		local world = new("WorldModel", { Parent = yours })
		local bench = vf:FindFirstChild("Bench", true)
		if bench then
			bench:Clone().Parent = world
		end
		local you = Stage.newActor(ctx, world, { appearance = appearance, name = "", x = BENCH.X, z = BENCH.Z - 0.1, portrait = true })
		if not you then
			yours:Destroy()
			return
		end
		Stage.posePlayer(you, "sit", { seat = 1.65 })
		require(script.Parent.Parent:WaitForChild("FigureReady")).late(you.model, 1.5)
		yours.CurrentCamera = cam
		yours.Parent = frame
		out.you = yours
	end)
	-- (its lower half goes over into the dark the words stand on: higher where the card stands higher)
	new("Frame", { Name = "Edge", BackgroundColor3 = Theme.tint.panelLo, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, if DeathScene.low(root) < 0.6 then 0.94 else 0.68), ZIndex = 63, Parent = frame }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.24, 0.35), NumberSequenceKeypoint.new(0.6, 0.12), NumberSequenceKeypoint.new(1, 0.06) }) }),
	})
	-- (seen once it is all there: a dark that lifts)
	local veil = new("Frame", { Name = "Veil", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 64, Parent = frame })
	Kit.tween(veil, if Motion.reduced() then 0.2 else 1.1, { BackgroundTransparency = 1 })
	if not Motion.reduced() then
		game:GetService("TweenService"):Create(cam, TweenInfo.new(11, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = to }):Play()
	end
	return out
end

-- A FEW CALM WORDS ABOUT THE LIFE: who is alive because of you (or how long it was), who remembers you
function DeathScene.words(life: any): string
	local said = {}
	local did = type(life.loops) == "table" and life.loops.choices
	local alive = type(did) == "table" and tonumber(did.alive) or 0
	local age = tonumber(life.age) or 0
	if alive > 0 then
		table.insert(said, if alive == 1 then "Someone is alive because of you." else string.format("%d people are alive because of you.", alive))
	elseif age <= 1 then
		table.insert(said, "A very short life, and a loved one.")
	else
		table.insert(said, string.format("%d years, and every one of them was yours.", age))
	end
	local best = nil
	for _, r in life.relations or {} do
		local name = r.first or r.name
		if r.alive ~= false and type(name) == "string" and name ~= "" and (tonumber(r.bond) or 0) >= 40 and (not best or r.bond > best.bond) then
			best = { name = string.match(name, "^%S+") or name, bond = r.bond }
		end
	end
	if best then
		table.insert(said, best.name .. " will remember you.")
	end
	return table.concat(said, " ")
end

function DeathScene.play(ctx, layer: Instance, opts)
	local life = opts.life
	if not life then
		return
	end
	local function sfx(name: string, o: any?)
		if ctx.sfx then
			ctx.sfx(name, o)
		end
	end
	local skip = false
	local root = new("TextButton", {
		Name = "DeathScene",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.tint.panelLo,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		ZIndex = 60,
		Parent = layer,
	})
	root.Activated:Connect(function()
		skip = true
	end)
	local function pause(t: number)
		local t0 = os.clock()
		while not skip and os.clock() - t0 < t do
			task.wait(0.03)
		end
	end

	-- red, then black
	Kit.tween(root, 0.25, { BackgroundTransparency = 0.15 })
	pause(0.3)
	Kit.tween(root, 0.7, { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0 })

	local hunter = Theme.isHunter()
	if hunter then
		DeathScene.playHunter(ctx, root, life, opts, pause, sfx, function()
			return skip
		end)
		return
	end
	-- the figure, in a pool of light that shrinks
	local stage = new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromOffset(240, 280),
		ZIndex = 61,
		Parent = root,
	})
	local pool = new("Frame", {
		Name = "Pool",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 8),
		Size = UDim2.fromOffset(240, 34),
		BackgroundColor3 = Theme.dim.red,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 61,
		Parent = stage,
	}, { Kit.round() })
	local holder = new("Frame", { Name = "Fallen", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 1), ZIndex = 62, Parent = stage })
	local appearance = life.appearance or { look = life.look, age = life.age, form = life.form }
	pcall(function()
		local view = AvatarView.new(ctx, { size = UDim2.fromScale(1, 1), framing = "full", zIndex = 62, background = C.panel })
		view.frame.BackgroundTransparency = 1
		view.frame.Parent = holder
		view:set(appearance)
	end)
	pause(0.5)
	-- a stagger, then the fall (reduced motion: they are down already)
	Kit.tween(holder, if Motion.reduced() then 0 else 0.18, { Rotation = -8, Position = UDim2.new(0.5, -8, 1, 0) }, Enum.EasingStyle.Quad)
	pause(0.22)
	sfx("defeat", { volume = 0.7 })
	Kit.tween(holder, 0.55, { Rotation = 84, Position = UDim2.new(0.5, 30, 1, 30) }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
	Kit.tween(pool, 1.4, { Size = UDim2.fromOffset(60, 10), BackgroundTransparency = 0.8 })
	for _, d in holder:GetDescendants() do
		if d:IsA("ViewportFrame") then
			-- the color drains out of them
			Kit.tween(d, 1.2, { ImageColor3 = Theme.tint.faint })
		end
	end
	pause(0.8)

	-- the last line of the report, typed
	local cause = opts.cause or "The City took them."
	local causeLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.66),
		Size = UDim2.new(0.86, 0, 0, 52),
		Text = "",
		FontFace = F.serifItalic,
		TextSize = 22,
		TextColor3 = Theme.tint.red,
		TextWrapped = true,
		ZIndex = 62,
		Parent = root,
	}, { new("UISizeConstraint", { MaxSize = Vector2.new(640, 80) }) })
	for i = 1, #cause do
		if skip or Motion.reduced() then
			break
		end
		causeLabel.Text = string.sub(cause, 1, i)
		if i % 4 == 0 then
			sfx("click", { volume = 0.2, pitch = 1.4 })
		end
		task.wait(0.028)
	end
	causeLabel.Text = cause
	pause(0.35)
	local name = opts.name or ((life.first or "") .. " " .. (life.last or ""))
	local years = if life.bornYear and life.year then string.format("%d – %d", life.bornYear, life.year) else ""
	if Theme.isHunter() and life.yearLabel then
		-- (a pack's own calendar: "Gate Year 13", not two bare numbers)
		years = string.upper(life.yearLabel)
	end
	local line = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.76),
		Size = UDim2.new(0.86, 0, 0, 24),
		Text = string.upper(Format.escape(name)) .. (if years ~= "" then "   ·   " .. years else "") .. "   ·   AGE " .. tostring(life.age or 0),
		FontFace = F.display,
		TextSize = 17,
		TextColor3 = C.text,
		TextTransparency = 1,
		ZIndex = 62,
		Parent = root,
	})
	if Theme.isHunter() then
		line.TextWrapped = true
		line.Size = UDim2.new(0.9, 0, 0, 44)
		line.TextYAlignment = Enum.TextYAlignment.Top
	end
	Kit.tween(line, 0.4, { TextTransparency = 0 })
	-- (a kit pack without the Hunter style keeps its one-line fate, if it has fates at all)
	local fate = life.death and life.death.fate
	if false and fate and fate.name then
		local r = math.clamp(math.floor(fate.rarity or 1), 1, 5)
		local color = if r == 5 then Theme.rankTrim else Theme.rankColors[r]
		local fateLine = new("TextLabel", {
			Name = "Fate",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.76, 48),
			Size = UDim2.new(0.9, 0, 0, 22),
			TextWrapped = true,
			RichText = true,
			Text = Format.color("FATE", C.sub) .. " · " .. string.upper(Format.escape(fate.name)) .. " · " .. string.rep("★", r) .. Format.color(string.rep("★", 5 - r), C.faint) .. (if fate.canon == false then Format.color(" NON-CANON", C.strange) else ""),
			FontFace = F.display,
			TextSize = 17,
			TextColor3 = color,
			TextTransparency = 1,
			ZIndex = 62,
			Parent = root,
		})
		Kit.tween(fateLine, 0.5, { TextTransparency = 0 })
	end
	pause(0.5)
	-- the file is closed
	local stampHolder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(320, 120), ZIndex = 63, Parent = root })
	pcall(function()
		Kit.stamp(stampHolder, Theme.word("closeFile", "File closed"), if Theme.isHunter() then C.accentHi else C.crimsonHi, { Position = UDim2.fromScale(0.5, 0.5), TextSize = if Theme.isHunter() then 28 else 34, Rotation = -8 })
	end)
	sfx("shatter", { volume = 0.6 })
	if not skip and ctx.actions and ctx.actions.shake then
		pcall(ctx.actions.shake, 0.3)
	end
	pause(1.3)
	DeathScene.fadeOut(root)
end

-- (Hunter style) the bench by the river: what happened, the words about the life, your place empty,
-- then the fate
function DeathScene.playHunter(ctx, root: GuiObject, life: any, opts: any, pause: (number) -> (), sfx: (string, any?) -> (), skipped: () -> boolean)
	pause(0.35)
	local appearance = life.appearance or { look = life.look, age = life.age, form = life.form }
	if type(appearance.gear) == "table" and appearance.gear.weapon ~= nil then
		-- (no blade in the last picture of a life)
		appearance = table.clone(appearance)
		appearance.gear = table.clone(appearance.gear)
		appearance.gear.weapon = nil
	end
	local okPlace, place = pcall(DeathScene.place, ctx, root, appearance)
	place = if okPlace then place else nil
	-- (what is said stands on the card's upper edge, however many lines it takes)
	local said = new("Frame", { Name = "Said", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, DeathScene.low(root), -16), Size = UDim2.new(0.86, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 65, Parent = root }, {
		new("UISizeConstraint", { MaxSize = Vector2.new(720, math.huge) }),
		Kit.list(6, nil, Enum.HorizontalAlignment.Center),
	})
	local function line(name: string, text: string, order: number, size: number, color: Color3, font: any): TextLabel
		return Kit.text({ Name = name, Text = Format.escape(text), FontFace = font, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = order, ZIndex = 65, Parent = said })
	end
	local cause = tostring(opts.cause or "Their story ended here.")
	local first = line("Cause", cause, 1, 22, C.text, F.title)
	local words = line("Words", DeathScene.words(life), 2, 15, C.text, F.uiMedium)
	words.TextTransparency = 1
	first.MaxVisibleGraphemes = 0
	pause(if place then 1.2 else 0.3)
	sfx("defeat", { volume = 0.5 })
	for i = 1, #cause do
		if skipped() or Motion.reduced() then
			break
		end
		first.MaxVisibleGraphemes = i
		task.wait(0.028)
	end
	first.MaxVisibleGraphemes = -1
	pause(0.5)
	Kit.tween(words, 0.6, { TextTransparency = 0 })
	pause(1.1)
	-- (your place on the bench is empty; the river and the lights stay)
	if place and place.you then
		Kit.tween(place.you, if Motion.reduced() or skipped() then 0.2 else 1.6, { ImageTransparency = 1 })
	end
	pause(0.7)
	DeathScene.fateReveal(ctx, root, life, opts, pause, skipped)
	pause(2.4)
	DeathScene.fadeOut(root)
end

-- the scene goes out: everything fades, then the layer
function DeathScene.fadeOut(root: GuiObject)
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") then
			Kit.tween(d, 0.3, { TextTransparency = 1 })
		elseif d:IsA("ViewportFrame") then
			Kit.tween(d, 0.3, { ImageTransparency = 1 })
		elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then
			Kit.tween(d, 0.3, { BackgroundTransparency = 1 })
		end
	end
	task.wait(0.32)
	Kit.tween(root, 0.3, { BackgroundTransparency = 1 })
	task.delay(0.32, function()
		if root.Parent then
			root:Destroy()
		end
	end)
end

-- (Hunter style) THE FATE: a system window rises under the fallen figure with the fate this life
-- ended in. Its name in its rarity's color (grey to gold), its stars, its rarity in words, canon
-- or non-canon (the world line where the Gates stayed is non-canon, and says so), the epitaph,
-- whose life it was, and the record closing in the corner.
local FATE_WORDS = { "Common", "Uncommon", "Rare", "Very rare", "One in a lifetime" }
local function fateColor(r: number): Color3
	return if r >= 5 then Theme.rankTrim else Theme.rankColors[math.clamp(r, 1, 5)]
end
DeathScene.fateColor = fateColor
-- where the card stands: under the bench on a tall screen, higher on one that is low (a phone held flat)
function DeathScene.low(root: GuiObject): number
	local h = Kit.sizeOf(root).Y
	return if h >= 640 then 0.6 elseif h >= 480 then 0.5 else 0.42
end
function DeathScene.fateReveal(ctx, root: GuiObject, life, opts, pause, skipped)
	local at = DeathScene.low(root)
	local lantern = opts.lantern or {}
	local fate = (life.death and life.death.fate) or {}
	local name = fate.name or lantern.title or "A Life"
	local r = math.clamp(math.floor(fate.rarity or lantern.fateRarity or 1), 1, 5)
	local canon = if fate.canon ~= nil then fate.canon ~= false elseif lantern.fateCanon ~= nil then lantern.fateCanon else true
	local color = fateColor(r)
	local Z = 64
	local card = new("Frame", {
		Name = "FateReveal",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, at),
		Size = UDim2.new(0.92, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		ZIndex = Z,
		Parent = root,
	}, {
		new("UISizeConstraint", { MaxSize = Vector2.new(560, math.huge) }),
		Kit.corner(12),
		Kit.stroke(C.strokeHi, 1, 0.72),
		Kit.padding(20, 22, 20, 22),
		Kit.list(7, nil, Enum.HorizontalAlignment.Center),
	})
	card:SetAttribute("Rarity", r)
	card:SetAttribute("Canon", canon)
	-- a wash of its color across the top
	local washLayer = new("Folder", { Name = "WashLayer", Parent = card })
	local washHolder = new("Frame", { Name = "WashHolder", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z, Parent = washLayer })
	new("Frame", { Name = "Wash", BackgroundColor3 = color, BackgroundTransparency = 0.86, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 90), ZIndex = Z, Parent = washHolder }, {
		Kit.corner(12),
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	Kit.overPadding(card, washHolder)
	local function line(props)
		props.ZIndex = Z + 1
		props.Parent = card
		props.TextXAlignment = Enum.TextXAlignment.Center
		return Kit.text(props)
	end
	Kit.caps({ Name = "FateWord", Text = if lantern.newFate then "A new fate" else "Fate", FontFace = F.display, TextSize = 12, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 1, ZIndex = Z + 1, Parent = card })
	local nameLabel = line({ Name = "FateName", Text = Format.escape(name), FontFace = F.title, TextSize = 34, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35), LayoutOrder = 2 })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Theme.tint.silver), Parent = nameLabel })
	local tags = new("Frame", { Name = "Tags", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 3, ZIndex = Z + 1, Parent = card }, {
		Kit.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
	})
	local stars = HunterUi.stars(r, 5, 20, color)
	stars.LayoutOrder = 1
	stars.ZIndex = Z + 1
	stars.Parent = tags
	local function pill(text: string, c: Color3, order: number, nm: string)
		return new("TextLabel", {
			Name = nm,
			BackgroundColor3 = c,
			BackgroundTransparency = 0.8,
			Size = UDim2.fromOffset(0, 20),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = text,
			FontFace = F.display,
			TextSize = 12,
			TextColor3 = c:Lerp(Color3.new(1, 1, 1), 0.25),
			LayoutOrder = order,
			ZIndex = Z + 1,
			Parent = tags,
		}, { Kit.round(), Kit.padding(0, 9, 0, 9) })
	end
	pill(string.upper(FATE_WORDS[r]), color, 2, "Rarity")
	pill(if canon then "CANON" else "NON-CANON", if canon then C.accent else C.strange, 3, "Canon")
	local epitaph = lantern.epitaph
	if type(epitaph) == "string" and epitaph ~= "" then
		line({ Name = "Epitaph", Text = "“" .. Format.escape(epitaph) .. "”", FontFace = F.serifItalic, TextSize = 17, TextColor3 = C.text, LayoutOrder = 4 })
	elseif type(fate.desc) == "string" and fate.desc ~= "" then
		line({ Name = "FateDesc", Text = Format.escape(fate.desc) .. (if canon then "" else " (non-canon)"), FontFace = F.serifItalic, TextSize = 14, TextColor3 = C.text:Lerp(C.sub, 0.3), LayoutOrder = 4 })
	end
	new("Frame", { Name = "Rule", BackgroundColor3 = color, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromOffset(56, 2), LayoutOrder = 5, ZIndex = Z + 1, Parent = card }, { Kit.round() })
	-- whose life it was
	local who = opts.name or ((life.first or "") .. " " .. (life.last or ""))
	local years = if life.yearLabel then string.upper(life.yearLabel) elseif life.bornYear and life.year then string.format("%d – %d", life.bornYear, life.year) else ""
	local whoRow = new("Frame", { Name = "Who", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 6, ZIndex = Z + 1, Parent = card }, {
		Kit.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
	})
	local rank = HunterUi.lifeRank(life)
	if rank then
		local badge = HunterUi.rankBadge(rank, 22)
		badge.LayoutOrder = 1
		badge.Parent = whoRow
		Kit.raise(badge, Z + 1)
	end
	new("TextLabel", {
		Name = "Line",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		RichText = true,
		Text = string.upper(Format.escape(who)),
		FontFace = F.display,
		TextSize = 14,
		TextColor3 = C.text,
		LayoutOrder = 2,
		ZIndex = Z + 1,
		Parent = whoRow,
	})
	Kit.caps({
		Name = "WhoWhen",
		Text = (if years ~= "" then years .. "  ·  " else "") .. "AGE " .. tostring(life.age or 0),
		FontFace = F.display,
		TextSize = 12,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 14),
		LayoutOrder = 7,
		ZIndex = Z + 1,
		Parent = card,
	})
	-- the record closes: a seal in the corner
	local sealLayer = new("Folder", { Name = "SealLayer", Parent = card })
	local sealHolder = new("Frame", { Name = "SealHolder", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 2, Parent = sealLayer })
	Kit.overPadding(card, sealHolder)
	local seal = new("TextLabel", {
		Name = "Closed",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.panelLo,
		Text = string.upper(Theme.word("closeFile", "Record closed")),
		FontFace = F.display,
		TextSize = 12,
		TextColor3 = C.sub,
		TextTransparency = 1,
		BackgroundTransparency = 1,
		ZIndex = Z + 2,
		Parent = sealHolder,
	}, { Kit.round(), Kit.padding(0, 10, 0, 10) })
	-- it rises in, and lands
	local sc = new("UIScale", { Scale = 0.9, Parent = card })
	card.Position = UDim2.new(0.5, 0, at, 24)
	Kit.tween(card, 0.45, { Position = UDim2.fromScale(0.5, at) }, Enum.EasingStyle.Quint)
	Kit.tween(sc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	if ctx.sfx then
		pcall(ctx.sfx, if r >= 4 then "resonance" else "shatter", { volume = 0.55 })
	end
	pause(0.6)
	Kit.tween(seal, 0.3, { TextTransparency = 0, BackgroundTransparency = 0.15 })
	if not skipped() and ctx.actions and ctx.actions.shake then
		pcall(ctx.actions.shake, 0.2)
	end
	return card
end

return DeathScene

