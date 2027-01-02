--[[
	THE WARDROBE (BitLeveling): your one character (the life screens, the menus and the live city
	all draw it), built on the real R6 rig (Hunter/R6Rig.luau) as everywhere else
	(Hunter/OneLook: your rank, class, weapon, charm and what you wear on top of the look).
	What you own and what's locked (Hunter/Unlocks): every piece shows; a locked one has a lock,
	how to get it (a rank, an age, a job, a Journal quest) or its price, and picking it tries it
	on. BUY pays Mana (or the life's won) and it's yours in every life. RANK SETS shows each
	class's six sets, E to S, yours and still to earn, each one to try on. A locked piece tried on
	comes off when you save.

	Left, a lit stage: the rig on a glowing dais before a curved backdrop, turning slowly; drag
	to turn it, scroll or pinch to zoom, BODY / FACE to frame it. Along its top: RANK E..S
	previews any rank (its presence as a ring and motes, never other clothes), STANCE holds the
	weapon in its fighting stance (client/PlayerAnim).
	Right, the tabs (Looks.TABS, without its Presets): clothes are picked one piece at a time,
	and nothing puts on a whole outfit in one click.
		Body & Face, Hair, Outfit, Gear by Class
		             every option; each piece is followed by its own colour swatches (the gear's
		             armour grouped by class and rank, each piece a pick of its own)
		Colours      every colour on one page
		Accessories  eight slots (head, face, neck, ears, wrists, hands, waist, back), by class with
		             their grade: rings, earrings, pendants, belts, bracers, gloves, masks, goggles,
		             circlets, capes, cloaks, wings (up to six at once; picking one looks at it,
		             and a slot of head, face or ears frames the face)
	Along the bottom: UNDO, RANDOM (a new face and a basic outfit, Hunter/Wardrobe), SAVE, CLOSE.
	A new character already wears a basic outfit (server/HunterLive deals it).

		Creator.open(gui, call, R6Rig, opts?)   opts.tab / opts.slot open on a tab, a slot; opts.cat
		                                        (a class) the accessories made for it
		Creator.close()
		Creator.onSaved = fn(look)               -- the app: a look was saved (its screens redraw you)
	Server calls: r6Get -> { look, rank, class?, gear, worn, owned, mana, won }, r6Save { look },
	r6Unlock { field, id | acc, pay = "mana" | "won" }, r6Hair { id }.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local FigureReady = require(script.Parent.Parent:WaitForChild("FigureReady")) :: any
local LookPics = require(script.Parent:WaitForChild("LookPics")) :: any -- (a picture for every option)
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview")) :: any -- (an accessory's own picture)
local C, F = Theme.colors, Theme.fonts
-- (Kit: the tab strip that scrolls, its ends that fade, the tab you're on brought into view)
local okKit, Kit = pcall(function()
	return require(script.Parent:WaitForChild("Kit")) :: any
end)

local Creator: any = {}
Creator.SLOW = "The server is slow. Your look comes as soon as it answers."
Creator.onSaved = nil :: ((any) -> ())?
local open: Frame? = nil
local ground: any = nil -- (the dark behind it; a press on it does nothing: a look not saved would be gone)
local conns: { any } = {}

-- (the interface's own colours, docs/GUI.md: graphite, silver, and the class's one accent, which
-- can change between two openings, so they are read again each time: skin)
local ACCENT, CARD_HI = C.accent, C.panelHi
local INK, CARD, GOLDISH = C.shade, C.panelHi, C.money
local function skin()
	ACCENT = C.accent
	INK, CARD, CARD_HI = C.shade, C.panelHi, C.panelHi:Lerp(Color3.new(1, 1, 1), 0.08)
end

local function make(className: string, props: any, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local function corner(inst: Instance, r: number?)
	make("UICorner", { CornerRadius = if r and r >= 100 then UDim.new(1, 0) else Theme.round(Theme.snapRadius(r or 8)) }, inst)
end
local function stroke(inst: Instance, color: Color3, t: number?, thick: number?)
	make("UIStroke", { Color = color, Transparency = t or 0, Thickness = thick or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inst)
end
local function pad(inst: Instance, l: number, t: number?, r: number?, b: number?)
	make("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t or l), PaddingRight = UDim.new(0, r or l), PaddingBottom = UDim.new(0, b or t or l) }, inst)
end
-- (signals the test harness may not have are skipped quietly)
-- (a phone: a low button takes a press a little above and below itself too; nothing on the page moves)
local function reach(b: any, height: number, pressed: () -> ())
	if okKit and Kit.reach then
		Kit.reach(b, height, pressed)
	end
end
local function connect(obj: any, event: string, fn: (...any) -> ())
	local ok, c = pcall(function()
		return obj[event]:Connect(fn)
	end)
	if ok and c then
		table.insert(conns, c)
	end
end
-- a camera at `eye` looking at `target` (built from its axes: the same everywhere the rig is drawn)
local function lookAt(eye: Vector3, target: Vector3): CFrame
	local look = (target - eye).Unit
	local right = look:Cross(Vector3.new(0, 1, 0)).Unit
	local up = right:Cross(look)
	return CFrame.new(eye.X, eye.Y, eye.Z, right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z)
end
local function c3(t: { number }?): Color3
	local v = t or { 200, 200, 200 }
	return Color3.fromRGB(v[1], v[2], v[3])
end

function Creator.close()
	for _, c in conns do
		pcall(function()
			c:Disconnect()
		end)
	end
	table.clear(conns)
	-- (whoever held it may have gone already)
	local was = open
	open = nil
	if ground then
		pcall(ground.Destroy, ground)
		ground = nil
	end
	if was then
		pcall(was.Destroy, was)
	end
end

local SWATCH_LISTS = { SKIN = true, PALETTE = true, EYES = true, EYES2 = true, HAIR_DYES = true, EYE_GLOW = true }
local TOP_GROUPS = { "Everyday", "Coats", "Uniforms", "Robes", "Combat", "Traditional" }
-- fields the creator never offers: the gear tier ("my class's gear at my rank") is a whole set
-- in one pick
local NOT_OFFERED = { gear = true, weapon = true }

function Creator.open(gui: ScreenGui, call: (string, any?) -> any, R6Rig: any, opts: any?)
	Creator.close()
	skin()
	opts = opts or {}
	local Shared = ReplicatedStorage:WaitForChild("LifeSim")
	local Looks = require(Shared:WaitForChild("Hunter"):WaitForChild("Looks"))
	local Accessories = Looks.Accessories
	-- (RANDOM's outfit: a basic mix from Hunter/Wardrobe, if it's there)
	local okW, Wardrobe = pcall(function()
		return require(Shared:WaitForChild("Hunter"):WaitForChild("Wardrobe") :: any)
	end)
	if not okW then
		Wardrobe = nil
	end
	local hairCache = ReplicatedStorage:FindFirstChild("HunterHairCache") -- (not there: block hair, and no wait for it)
	-- (what's owned, and the options every place builds your character with)
	local okU, Unlocks = pcall(function()
		return require(Shared:WaitForChild("Hunter"):WaitForChild("Unlocks", 5) :: any)
	end)
	if not okU then
		Unlocks = nil
	end
	local okO, OneLook = pcall(function()
		return require(Shared:WaitForChild("Hunter"):WaitForChild("OneLook", 5) :: any)
	end)
	if not okO then
		OneLook = nil
	end

	-- the tabs: Looks.TABS without its Presets, and no field that wears a whole set
	local TABS = {}
	for _, t in Looks.TABS do
		if not t.presets then
			local fields = {}
			for _, f in t.fields or {} do
				if not NOT_OFFERED[f] then
					table.insert(fields, f)
				end
			end
			table.insert(TABS, { id = t.id, name = t.name, accessories = t.accessories, fields = fields })
		end
	end
	-- (and the rank sets: each class's six, yours and still to earn)
	table.insert(TABS, 1, { id = "sets", name = "Rank Sets", sets = true, fields = {} })

	-- ── state ──
	local look = Looks.clean(nil)
	local savedLook = look
	local history: { any } = {}
	local myRank, myClass = 0, nil
	local myGear, myWorn = nil, nil
	-- (the Monarch's crown held, and whether its outfit is worn over these clothes: Hunter/CrownSets)
	local crownId: string?, crownOn, crownTouched = nil, false, false
	local owned: any = {}
	local mana, won = 0, nil
	local function locked(field: string, id: any): boolean
		return Unlocks ~= nil and not Unlocks.owns(owned, field, id)
	end
	local function accLocked(id: string): boolean
		return Unlocks ~= nil and not Unlocks.ownsAcc(owned, id)
	end
	local currentTab = TABS[2]
	for _, t in TABS do
		if t.id == opts.tab then
			currentTab = t
		end
	end
	local accClass = if opts.cat and table.find(Accessories.CLASSES, opts.cat) then opts.cat else "all"
	local accSlot: string? = if opts.slot and Accessories.slotInfo(opts.slot) then opts.slot else nil
	local randomSeed = math.random(1, 1000000)
	local function classColor(id: string?): Color3
		local cls = id and Looks.find("CLASSES", id)
		return if cls then c3(cls.color) else ACCENT
	end
	local function rankColor(letter: string?): Color3
		local i = table.find(Looks.RANK_LETTERS, letter or "") or 0
		return c3(Looks.RANK_COLORS[i] or Looks.RANK_COLORS[0])
	end

	-- ── the frame ──
	-- (a narrow screen, a phone held upright: the stage across the top, the dice under it, then the
	-- tabs and their options the whole width, and the buttons in two rows along the bottom)
	local narrow = false
	pcall(function()
		-- (a screen just made has no size until its first frame: the window's then)
		local w = (gui :: any).AbsoluteSize.X
		if w <= 1 then
			w = workspace.CurrentCamera.ViewportSize.X
		end
		narrow = w > 1 and w < 700
	end)
	local M = if narrow then 10 else 18
	ground = Kit.scrim(gui, 29)
	Kit.tween(ground, 0.18, { BackgroundTransparency = Kit.back() })
	local frame = make("Frame", { Name = "R6Creator", AnchorPoint = Vector2.new(0.5, 0.5), Position = if narrow then UDim2.new(0.5, 0, 0.5, 18) else Kit.MIDDLE, Size = if narrow then UDim2.new(1, -10, 1, -52) else UDim2.fromScale(0.95, 0.88), BackgroundColor3 = C.panel, ZIndex = 30 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(1240, 800) }, frame)
	-- (the plate, the place at its head and the X of every other window)
	Kit.pane(frame)
	Kit.headScene(frame, "Wardrobe", if narrow then 40 else 66, 0)
	Kit.closeButton(frame, function()
		Creator.close()
	end, 6).Position = if narrow then UDim2.new(1, -2, 0, 0) else UDim2.new(1, -10, 0, 10)
	open = frame
	-- (one window at a time, and Backspace knows it: it used to stay up over whatever came next)
	;(require(script.Parent:WaitForChild("Layers")) :: any).open(frame, { kind = "full", scrim = ground, close = Creator.close })
	make("TextLabel", { Position = UDim2.fromOffset(M, if narrow then 8 else 12), Size = UDim2.new(0.5, 0, 0, 26), BackgroundTransparency = 1, Text = "Wardrobe", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.text, FontFace = F.title, TextSize = 22 }, frame)
	if not narrow then
		make("TextLabel", { Position = UDim2.fromOffset(18, 39), Size = UDim2.new(0.62, -18, 0, 18), BackgroundTransparency = 1, Text = "One look everywhere: your life, the menus and the city. Locked pieces show how to get them.", TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.sub, FontFace = F.ui, TextSize = 13 }, frame)
	end
	local rankChip = make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if narrow then -44 else -62, 0, if narrow then 8 else 12), Size = UDim2.fromOffset(0, if narrow then 24 else 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "UNAWAKENED", TextColor3 = C.text, FontFace = F.display, TextSize = if narrow then 12 else 14 }, frame)
	-- your Mana (what BUY pays with)
	local manaChip = make("TextLabel", { Name = "Mana", AnchorPoint = Vector2.new(1, 0), ZIndex = 4, Position = UDim2.new(1, if narrow then -M - 10 else -62, 0, if narrow then 78 else 38), Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "", TextColor3 = C.sub, FontFace = F.display, TextSize = if narrow then 12 else 13 }, frame)

	-- ── the stage ──
	local LEFT = 0.5
	-- (PC: the stage down to the buttons; narrow: across the top, the options panel under it)
	local STAGE_H = 290
	local stage = make("Frame", { Name = "Stage", Position = if narrow then UDim2.fromOffset(M, 40) else UDim2.fromOffset(18, 70), Size = if narrow then UDim2.new(1, -M * 2, 0, STAGE_H) else UDim2.new(LEFT, -26, 1, -136), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, frame)
	corner(stage, 10)
	stroke(stage, C.stroke, 0.35)
	local stageGrad = make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(48, 52, 60), Color3.fromRGB(12, 13, 16)) }, stage) -- art: the room the character stands in
	-- a spotlight behind the rig: soft rings of light
	local spots = {}
	for i, s in { 0.95, 0.7, 0.46 } do
		local sp = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(s, s * 0.8), BackgroundColor3 = ACCENT, BackgroundTransparency = 0.955 - i * 0.01, BorderSizePixel = 0 }, stage)
		corner(sp, 100)
		table.insert(spots, sp)
	end
	local view = make("ViewportFrame", { Name = "Preview", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true, Ambient = Color3.fromRGB(128, 126, 150), LightColor = Color3.fromRGB(255, 242, 228), LightDirection = Vector3.new(-0.55, -1, -0.75) }, stage) -- art: the room the character stands in
	local worldModel = make("WorldModel", {}, view)
	local cam = make("Camera", { FieldOfView = 30 }, view)
	view.CurrentCamera = cam
	-- the dais: a dark disc on a ring of light (the ring takes the outfit's trim colour)
	local up = CFrame.Angles(0, 0, math.rad(90))
	make("Part", { Name = "Dais", Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 7.4, 7.4), CFrame = CFrame.new(0, -0.18, 0) * up, Color = Color3.fromRGB(30, 32, 37), Material = Enum.Material.Metal }, worldModel) -- art: the room the character stands in
	local ring = make("Part", { Name = "DaisRing", Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.34, 6.5, 6.5), CFrame = CFrame.new(0, -0.14, 0) * up, Color = ACCENT, Material = Enum.Material.Neon }, worldModel)
	make("Part", { Name = "DaisTop", Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.38, 6.1, 6.1), CFrame = CFrame.new(0, -0.12, 0) * up, Color = Color3.fromRGB(20, 21, 25), Material = Enum.Material.Glass }, worldModel) -- art: the room the character stands in
	-- the backdrop: a curved wall of dark panels behind the dais, lines of light along it, a floor
	make("Part", { Name = "Floor", Anchored = true, Size = Vector3.new(60, 0.2, 60), CFrame = CFrame.new(0, -0.45, 0), Color = Color3.fromRGB(15, 16, 19), Material = Enum.Material.SmoothPlastic }, worldModel) -- art: the room the character stands in
	local wallLines = {}
	for k = -5, 5 do
		local a = math.rad(k * 13)
		local at = CFrame.Angles(0, a, 0) * CFrame.new(0, 5, 13)
		make("Part", { Name = "Wall", Anchored = true, Size = Vector3.new(3.1, 11, 0.4), CFrame = at, Color = Color3.fromRGB(26, 28, 33), Material = Enum.Material.SmoothPlastic }, worldModel) -- art: the room the character stands in
		table.insert(wallLines, make("Part", { Name = "WallLine", Anchored = true, Size = Vector3.new(0.12, 9, 0.1), CFrame = at * CFrame.new(1.55, 0, -0.22), Color = ACCENT, Material = Enum.Material.Neon, Transparency = 0.35 }, worldModel))
	end
	-- the rank's presence, previewed (particles don't show in a viewport: a ring of light at the
	-- feet and motes circling, in the class's colour, as many as the rank)
	local auraRing = make("Part", { Name = "AuraRing", Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 4.2, 4.2), CFrame = CFrame.new(0, 0.06, 0) * up, Color = ACCENT, Material = Enum.Material.Neon, Transparency = 1 }, worldModel)
	local motes: { BasePart } = {}
	for k = 1, 14 do
		table.insert(motes, make("Part", { Name = "AuraMote", Anchored = true, Shape = Enum.PartType.Ball, Size = Vector3.one * 0.22, CFrame = CFrame.new(0, -5, 0), Color = ACCENT, Material = Enum.Material.Neon, Transparency = 1 }, worldModel))
	end
	local auraRank, auraColor = 0, ACCENT
	local hint = make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.new(0.38, 0, 0, 16), BackgroundTransparency = 1, Text = "Drag to turn, scroll to zoom", TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.sub, TextTransparency = 0.2, FontFace = F.displayMed, TextSize = 12 }, stage)
	local _ = hint
	-- (its name in the corner, the ranks under it: at the foot it stood across the dais)
	local outfitName = make("TextLabel", { Name = "OutfitName", Position = UDim2.fromOffset(12, 9), Size = UDim2.new(0.58, 0, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Text = "", TextColor3 = Color3.new(1, 1, 1), FontFace = F.display, TextSize = 22, TextStrokeTransparency = 0.6 }, stage)
	local outfitSub = make("TextLabel", { Name = "OutfitSub", Position = UDim2.fromOffset(12, 31), Size = UDim2.new(0.5, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Text = "", TextColor3 = C.sub, FontFace = F.ui, TextSize = 12 }, stage)
	-- the camera's controls
	local camBar = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(0, if narrow then 28 else 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1 }, stage)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }, camBar)

	local angle, angleGoal = math.rad(200), math.rad(200)
	local zoom, zoomGoal = 1, 1
	local focus = "body"
	local dragging, lastX, lastTouch, pinchBase = false, 0, 0, 1
	local function camButton(text: string, onClick: () -> ())
		local b = make("TextButton", { Size = UDim2.fromOffset(if #text > 3 then 58 else (if narrow then 32 else 28), if narrow then 28 else 24), BackgroundColor3 = CARD, BackgroundTransparency = 0.15, Text = text, TextColor3 = C.text, FontFace = F.display, TextSize = 13 }, camBar)
		corner(b, 12)
		stroke(b, C.stroke, 0.3)
		local function pressed()
			lastTouch = os.clock()
			onClick()
		end
		b.Activated:Connect(pressed)
		reach(b, 28, pressed)
		return b
	end
	camButton("–", function()
		zoomGoal = math.clamp(zoomGoal + 0.15, 0.45, 1.6)
	end)
	camButton("+", function()
		zoomGoal = math.clamp(zoomGoal - 0.15, 0.45, 1.6)
	end)
	local function setFocus(f: string)
		focus, zoomGoal = f, 1
		lastTouch = os.clock()
	end
	camButton("BODY", function()
		focus, zoomGoal = "body", 1
	end)
	camButton("FACE", function()
		focus, zoomGoal = "face", 1
	end)
	camButton("BACK", function()
		angleGoal = math.rad(20) + math.floor(angleGoal / (2 * math.pi)) * 2 * math.pi
	end)
	-- (along the top of the stage: preview a rank's presence, hold the stance)
	local rankBar = make("Frame", { Name = "RankBar", Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 26), BackgroundTransparency = 1 }, stage)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, rankBar)
	local rankButtons: { [number]: TextButton } = {}
	local toggles: { [string]: TextButton } = {}
	local previewRank: number? = nil -- (the rank chips on the stage: nil is your own)
	local posedAs = false -- (how the figure on the stage stands)
	local posing = false -- (STANCE: the weapon's fighting stance, client/PlayerAnim)
	local stageRebuild: () -> () = function() end
	local function paintStage()
		local r = previewRank or myRank
		for i, b in rankButtons do
			local on = i == r
			local col = c3(Looks.RANK_COLORS[i])
			b.BackgroundColor3 = if on then col:Lerp(Color3.new(0, 0, 0), 0.25) else CARD
			b.TextColor3 = if on then Color3.new(1, 1, 1) else col
		end
		for key, b in toggles do
			local on = key == "pose" and posing
			b.BackgroundColor3 = if on then ACCENT:Lerp(C.panel, 0.6) else CARD
		end
	end
	make("TextLabel", { LayoutOrder = 0, Size = UDim2.fromOffset(if narrow then 36 else 44, 22), BackgroundTransparency = 1, Text = "RANK", TextColor3 = C.sub, FontFace = F.displayMed, TextSize = 12 }, rankBar)
	for i, letter in { "E", "D", "C", "B", "A", "S" } do
		local b = make("TextButton", { LayoutOrder = i, Size = UDim2.fromOffset(if narrow then 24 else 26, if narrow then 26 else 22), BackgroundColor3 = CARD, Text = letter, TextColor3 = C.text, FontFace = F.display, TextSize = 13, AutoButtonColor = true }, rankBar)
		corner(b, 5)
		rankButtons[i] = b
		local function pressed()
			previewRank = if previewRank == i then nil else i
			paintStage()
			stageRebuild()
		end
		b.Activated:Connect(pressed)
		reach(b, 26, pressed)
	end
	for k, t in { { "pose", "STANCE" } } do
		local b = make("TextButton", { LayoutOrder = 10 + k, Size = UDim2.fromOffset(if narrow then 64 else 76, if narrow then 26 else 22), BackgroundColor3 = CARD, Text = t[2], TextColor3 = C.text, FontFace = F.display, TextSize = 12, AutoButtonColor = true }, rankBar)
		corner(b, 5)
		stroke(b, C.stroke, 0.3)
		toggles[t[1]] = b
		local function pressed()
			posing = not posing
			paintStage()
			stageRebuild()
		end
		b.Activated:Connect(pressed)
		reach(b, 26, pressed)
	end
	connect(RunService, "RenderStepped", function(dt: number)
		if not dragging and focus~="face" and os.clock()-lastTouch>4 then angleGoal+=math.min(dt,.05)*.23 end
		local roomy = camBar.Parent.AbsoluteSize.Y > 370 and focus ~= "face"
		outfitName.Visible = roomy
		outfitSub.Visible = roomy
		hint.Visible = roomy
		rankBar.Position = UDim2.fromOffset(10, if roomy then 54 else 8)
		angle += (angleGoal - angle) * (1-math.exp(-dt*10))
		zoom += (zoomGoal - zoom) * (1-math.exp(-dt*8))
		local target = if focus == "face" then Vector3.new(0, 4.6, 0) else Vector3.new(0, 2.55, 0)
		local dist = (if focus == "face" then 6.4 else 17) * zoom
		local lift = if focus == "face" then 0.25 else 2.2
		cam.CFrame = lookAt(target + Vector3.new(math.sin(angle) * dist, lift, math.cos(angle) * dist), target)
		-- (the light stands behind your shoulder and turns with you: from the wall it left the face dark)
		view.LightDirection = Vector3.new(-math.sin(angle - 0.55), -0.85, -math.cos(angle - 0.55))
		-- (the rank's motes circle and rise)
		local t = os.clock()
		for k, mo in motes do
			if k <= auraRank * 2 + 2 and auraRank > 0 then
				local ph = (t * (0.35 + k * 0.03) + k / #motes) % 1
				local a = k * 2.4 + t * 0.6
				local r = 1.6 + 0.4 * math.sin(k)
				mo.CFrame = CFrame.new(math.cos(a) * r, 0.2 + ph * 5.2, math.sin(a) * r)
				mo.Transparency = 0.15 + 0.85 * ph
				mo.Color = auraColor
			else
				mo.Transparency = 1
			end
		end
	end)
	connect(view, "InputBegan", function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging, lastX, lastTouch = true, input.Position.X, os.clock()
		end
	end)
	connect(view, "InputChanged", function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			zoomGoal = math.clamp(zoomGoal - input.Position.Z * 0.12, 0.45, 1.6)
			lastTouch = os.clock()
		end
	end)
	connect(UserInputService, "InputChanged", function(input: InputObject)
		local t = input.UserInputType
		if dragging and (t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch) then
			local dx = input.Position.X - lastX
			lastX = input.Position.X
			angleGoal -= dx * 0.013
			lastTouch = os.clock()
		end
	end)
	connect(UserInputService, "InputEnded", function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	connect(UserInputService, "TouchPinch", function(_positions: any, scale: number, _velocity: number, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			pinchBase = zoomGoal
		end
		zoomGoal = math.clamp(pinchBase / math.max(scale, 0.1), 0.45, 1.6)
		lastTouch = os.clock()
	end)

	-- ── the rig ──
	local rig: Model? = nil
	local function hairFor(id: number): Instance?
		if not hairCache or id == 0 then
			return nil
		end
		local a = hairCache:FindFirstChild(tostring(id))
		return a and a:Clone()
	end
	local function describe()
		local crown = if crownOn then Looks.crownSet(crownId) else nil
		if crown then
			outfitName.Text = string.upper(crown.name)
			outfitSub.Text = "your crown's outfit"
			return
		end
		local top = Looks.find("TOPS", look.top)
		outfitName.Text = string.upper(top and top.name or "")
		local n = #(look.accessories or {})
		outfitSub.Text = if n > 0 then n .. " accessor" .. (if n == 1 then "y" else "ies") else "your own look"
	end
	local building = false
	local function stageClass(): string
		return myClass or "fighter"
	end
	local Anim: any = nil
	pcall(function()
		Anim = require(script.Parent.Parent:FindFirstChild("PlayerAnim") :: any)
	end)
	local loaded = false -- (your own look is here: before that nothing is shown, and nothing saved)
	local function rebuildInner()
		local rank = previewRank or myRank
		-- (built as your life and the city build you: Hunter/OneLook; a rank chip previews one)
		local bo: any = if OneLook then OneLook.opts({ r6 = look, rank = rank, class = myClass or stageClass(), gear = myGear, worn = myWorn, crown = if crownOn then crownId else nil }) else { rank = rank, class = myClass or stageClass() }
		bo.name = "Preview"
		bo.hair = hairFor(look.hair)
		local ok, m = pcall(R6Rig.build, look, bo)
		if ok and m then
			-- (the root holds still; the rest stays free for the idle animation)
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d.Name == "HumanoidRootPart" then
					d.Anchored = true
				end
			end
			-- (the same stance: only the pieces that differ change hands, on the figure standing there.
			-- Else what stood there stays until this one is whole: client/FigureReady)
			local stands = if rig and posedAs == posing then FigureReady.change(worldModel, m) else nil
			if not stands then
				posedAs = posing
				FigureReady.present(worldModel, m)
				rig = m
			end
			-- (the weapon's fighting stance, held: the joints turned the way client/PlayerAnim turns them)
			if not stands and posing and Anim and Anim.STANCES then
				pcall(function()
					local kind = Anim.kindOf(m:GetAttribute("WeaponFamily"))
					local c0 = Anim.toC0((function()
						local p = Anim.blank()
						for key, v in Anim.STANCES[kind] do
							for i, x in v do
								p[key][i] = x
							end
						end
						return p
					end)())
					for _, d in m:GetDescendants() do
						if d:IsA("Motor6D") and c0[d.Name] then
							d.C0 = d.C0 * c0[d.Name]
						end
					end
				end)
			end
			-- (the presence at this rank, as the stage can show it)
			auraRank = if look.presence ~= "plain" then rank else 0
			auraColor = R6Rig.presence and select(1, R6Rig.presence(myClass or stageClass(), math.max(rank, 1))) or ACCENT
			auraRing.Color = auraColor
			auraRing.Transparency = if auraRank > 0 then 0.75 - auraRank * 0.08 else 1
			pcall(function()
				local hum = not stands and m:FindFirstChildOfClass("Humanoid")
				local animator = hum and hum:FindFirstChildOfClass("Animator")
				if animator and R6Rig.ANIMS then
					local anim = Instance.new("Animation")
					anim.AnimationId = R6Rig.ANIMS.idle
					local track = (animator :: any):LoadAnimation(anim)
					track.Looped = true
					track:Play()
				end
			end)
		end
		local trim = Looks.color("PALETTE", look.trim)
		ring.Color = if trim then c3(trim) else ACCENT
		describe()
	end
	local function rebuild()
		if building or not loaded then
			return
		end
		building = true
		-- (one that broke used to leave this set, and no pick after it changed anything)
		local ok, err = pcall(rebuildInner)
		building = false
		if not ok then
			warn("[BitLeveling] the wardrobe's figure couldn't be built: " .. tostring(err))
		end
	end

	stageRebuild = rebuild
	paintStage()

	-- ── the layout on the right ──
	local TABS_Y = 40 + STAGE_H + 6 -- (narrow: under the stage)
	local BAR_H = if narrow then 40 else 42 -- (the buttons along the bottom: one row)
	local tabs = make("ScrollingFrame", { Name = "Tabs", Position = if narrow then UDim2.fromOffset(M, TABS_Y) else UDim2.new(LEFT, 0, 0, 70), Size = if narrow then UDim2.new(1, -M * 2, 0, 34) else UDim2.new(1 - LEFT, -18, 0, 36), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 0 }, frame)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	-- (six tabs are wider than the room: the end with more past it fades, with an arrow; the
	-- panel's own shading at the strip's height is what it fades into)
	if okKit and Kit.rowHint then
		Kit.rowHint(tabs, C.panel)
	end
	local panel = make("Frame", { Position = if narrow then UDim2.fromOffset(M, TABS_Y + 38) else UDim2.new(LEFT, 0, 0, 108), Size = if narrow then UDim2.new(1, -M * 2, 1, -(TABS_Y + 38) - (BAR_H + 34)) else UDim2.new(1 - LEFT, -18, 1, -174), BackgroundTransparency = 1 }, frame)
	local body = make("ScrollingFrame", { Name = "Options", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.strokeHi, BorderSizePixel = 0 }, panel)
	pad(body, 4, 10, 14, 18)
	Kit.foot(body)
	make("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, body)

	local status: TextLabel
	local renderTab: () -> ()
	local renderSets: () -> () = function() end
	local lastPick: any = nil
	local buyBar: () -> () = function() end
	local renderTabs: () -> ()
	local function snapshot(): any
		local s = table.clone(look)
		s.accessories = table.clone(look.accessories or {})
		return s
	end
	local function remember()
		table.insert(history, snapshot())
		if #history > 40 then
			table.remove(history, 1)
		end
	end
	local function setLook(new: any)
		look = Looks.clean(new)
		rebuild()
		renderTab()
	end
	local CLOTHES = { top = true, topColor = true, trim = true, bottom = true, bottomColor = true, shoes = true, gloves = true, armor = true, armorColor = true, headwear = true, extra = true, back = true, backColor = true }
	local function pick(field: string, value: any)
		remember()
		if crownOn and CLOTHES[field] then
			-- (picking clothes is wearing them: the crown comes off, one press puts it back)
			crownOn, crownTouched = false, true
			if status then
				status.Text = "Your own clothes. Your crown's outfit is under Rank Sets."
			end
		end
		local new = Looks.with(snapshot(), field, value)
		if field == "accessories" then
			-- (the accessory just put on, if any: BUY's)
			local added = nil
			for _, id in value or {} do
				if not table.find(look.accessories or {}, id) then
					added = id
				end
			end
			lastPick = if added then { acc = added } else nil
		else
			lastPick = { field = field, id = value }
		end
		setLook(new)
		buyBar()
	end
	-- RANDOM: a new face and body (Looks.random), in a basic outfit (Hunter/Wardrobe) for your class,
	-- or any class or a civilian's before you awaken
	local function surprise()
		remember()
		local r = Looks.random(function(a, b)
			return math.random(a, b)
		end, if myClass then { class = myClass } else nil)
		if Wardrobe and Wardrobe.basicFor then
			randomSeed += 1
			local cat = myClass
			if not cat then
				local cats = { "civilian" }
				for _, cls in Looks.CLASSES do
					table.insert(cats, cls.id)
				end
				cat = cats[math.random(1, #cats)]
			end
			local okB, b = pcall(Wardrobe.basicFor, cat, randomSeed)
			if okB and b then
				r = Wardrobe.applyBasic(r, b)
			end
		end
		r.gear = "none"
		if Unlocks then
			-- (only what you own: RANDOM never puts on a locked piece)
			r = Unlocks.restrict(r, owned)
		end
		setLook(r)
	end

	-- ── small pieces ──
	local function header(parent: Instance, text: string, order: number, sub: string?)
		local h = make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1 }, parent)
		make("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = string.upper(text), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub, FontFace = F.display, TextSize = 12 }, h)
		-- (no room beside the heading on a narrow screen: the note goes)
		if sub and not narrow then
			make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.6, 0, 1, 0), BackgroundTransparency = 1, Text = sub, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.sub, FontFace = F.ui, TextSize = 12 }, h)
		end
		return h
	end
	local function chip(parent: Instance, text: string, on: boolean, color: Color3?, onClick: () -> (), order: number?)
		-- (a label longer than its cell, HAIR JEWELS 0/1 or ASSOCIATION on a phone, gives a point or
		-- two of size instead of running past the pill's ends)
		local b = make("TextButton", { LayoutOrder = order or 0, BackgroundColor3 = if on then (color or ACCENT):Lerp(C.panel, 0.68) else CARD, Text = string.upper(text), TextColor3 = if on then Color3.new(1, 1, 1) else C.text, FontFace = F.display, TextSize = 13, TextScaled = true, AutoButtonColor = true }, parent)
		make("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 12 }, b)
		make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, b)
		corner(b, 8)
		stroke(b, if on then color or ACCENT else C.stroke, if on then 0 else 0.4, 1)
		b.Activated:Connect(onClick)
		return b
	end
	-- (`count`: how many there will be, so none is left alone on the last row)
	local function grid(parent: Instance, order: number, cell: UDim2, gap: number?, count: number?): Frame
		if narrow and cell.X.Scale == 0 and cell.X.Offset >= 100 then
			-- (a narrow screen: chips three across, cards and options two across)
			local n = if cell.X.Offset < 150 then 3 else 2
			n = if count then Kit.inRow(count, n) else n
			cell = UDim2.new(1 / n, -(gap or 6), 0, cell.Y.Offset)
		elseif cell.X.Scale == 0 and cell.X.Offset >= 100 then
			-- (a wide one: as many as fit, and together they fill the column)
			local n = math.max(1, math.floor(580 / (cell.X.Offset + (gap or 6))))
			n = if count then Kit.inRow(count, n) else n
			cell = UDim2.new(1 / n, -(gap or 6), 0, cell.Y.Offset)
		end
		local g = make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, parent)
		make("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(gap or 6, gap or 6), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		return g
	end
	local function swatches(parent: Instance, order: number, field: string, listName: string)
		local g = grid(parent, order, UDim2.fromOffset(30, 30), 7)
		for i, o in Looks[listName] do
			local on = look[field] == o.id
			local b = make("TextButton", { LayoutOrder = i, BackgroundColor3 = if o.color then c3(o.color) else CARD_HI, Text = if o.color then "" else "–", TextColor3 = C.text, FontFace = F.uiBold, TextSize = 14, AutoButtonColor = true }, g)
			corner(b, 100)
			stroke(b, if on then Color3.new(1, 1, 1) else Color3.fromRGB(0, 0, 0), if on then 0 else 0.5, if on then 3 else 1)
			b.Activated:Connect(function()
				pick(field, o.id)
			end)
		end
	end
	local function option(parent: Instance, i: number, o: any, field: string)
		local on = Looks.wearing(look, field, o.id)
		local shut = locked(field, o.id)
		local b = make("TextButton", { Name = "Option", LayoutOrder = i, BackgroundColor3 = if on then ACCENT:Lerp(C.panel, 0.68) else CARD, Text = "", AutoButtonColor = true }, parent)
		b:SetAttribute("Field", field)
		b:SetAttribute("Option", tostring(o.id))
		b:SetAttribute("Locked", shut)
		corner(b, 6)
		stroke(b, if on then ACCENT else C.stroke, if on then 0 else 0.7)
		if LookPics.has(field) then
			-- (the thing itself, its name under it; locked: a lock and the short way to get it)
			LookPics.tile(b, field, o.id, function()
				return look
			end, { name = o.name, on = on, why = if shut then Unlocks.short(Unlocks.rule(field, o.id)) else nil })
		elseif shut then
			-- (locked: the name, and under it a lock and the short way to get it; a long name
			-- gives a point or two of size; the whole way shows when it is tried on)
			local name = make("TextLabel", { Position = UDim2.fromOffset(12, 3), Size = UDim2.new(1, -16, 0, 17), BackgroundTransparency = 1, Text = o.name, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, TextColor3 = if on then Color3.new(1, 1, 1) else C.sub, FontFace = if on then F.uiBold else F.ui, TextSize = 13 }, b)
			make("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 12 }, name)
			local lockIcon = make("Frame", { Name = "Lock", Position = UDim2.fromOffset(13, 26), Size = UDim2.fromOffset(9, 7), BackgroundColor3 = GOLDISH, BorderSizePixel = 0 }, b)
			corner(lockIcon, 2)
			local shackle = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 1), Size = UDim2.fromOffset(5, 5), BackgroundTransparency = 1 }, lockIcon)
			corner(shackle, 100)
			stroke(shackle, GOLDISH, 0, 1.5)
			make("TextLabel", { Name = "Why", Position = UDim2.fromOffset(26, 20), Size = UDim2.new(1, -30, 0, 16), BackgroundTransparency = 1, Text = Unlocks.short(Unlocks.rule(field, o.id)), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = GOLDISH, FontFace = F.ui, TextSize = 12 }, b)
		else
			make("TextLabel", { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -16, 1, 0), BackgroundTransparency = 1, Text = o.name, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LineHeight = 1.1, TextColor3 = if on then Color3.new(1, 1, 1) else C.text, FontFace = if on then F.uiBold else F.ui, TextSize = 13 }, b)
		end
		-- a stripe in the colour of the class it suits
		local cls = type(o.cls) == "string" and string.match(o.cls, "^[^,]+")
		if cls then
			local bar = make("Frame", { Position = UDim2.fromOffset(4, 6), Size = UDim2.new(0, 3, 1, -12), BackgroundColor3 = classColor(cls), BorderSizePixel = 0, ZIndex = 3 }, b)
			corner(bar, 2)
		end
		b.Activated:Connect(function()
			pick(field, o.id)
		end)
	end
	local function fieldSection(order: number, field: string)
		local CELL = if LookPics.has(field) then UDim2.fromOffset(108, 122) else UDim2.fromOffset(160, 40)
		local listName = Looks.listOf(field)
		local list = Looks[listName]
		if field == "headwear" or field == "back" or field == "armor" then
			-- (a Monarch's own pieces: here once they're yours; Rank Sets shows the ones to win)
			local open_ = {}
			for _, o in list do
				if not o.crown or not locked(field, o.id) then
					table.insert(open_, o)
				end
			end
			list = open_
		end
		local cur = Looks.chosen(look, field)
		local section = make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, body)
		make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, section)
		header(section, Looks.LABELS[field] or field, 0, cur and cur.name or nil)
		if SWATCH_LISTS[listName] then
			swatches(section, 1, field, listName)
		elseif field == "top" then
			-- the tops by kind
			for gi, groupName in TOP_GROUPS do
				make("TextLabel", { LayoutOrder = gi * 2, Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = groupName, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.faint, FontFace = F.uiBold, TextSize = 12 }, section)
				local g = grid(section, gi * 2 + 1, CELL)
				for i, o in list do
					if o.group == groupName then
						option(g, i, o, field)
					end
				end
			end
		elseif field == "hair" or field == "armor" then
			-- (by group: haircuts by their kind; everyday armour, then each class's gear tiers, E to S)
			local groups, seen = {}, {}
			for _, o in list do
				local gname = o.group or "Everyday armor"
				if not seen[gname] then
					seen[gname] = true
					table.insert(groups, gname)
				end
			end
			for gi, gname in groups do
				make("TextLabel", { LayoutOrder = gi * 2, Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = gname, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.faint, FontFace = F.uiBold, TextSize = 12 }, section)
				local g = grid(section, gi * 2 + 1, CELL)
				for i, o in list do
					if (o.group or "Everyday armor") == gname then
						option(g, i, o, field)
					end
				end
			end
		else
			local g = grid(section, 1, CELL)
			for i, o in list do
				option(g, i, o, field)
			end
		end
	end

	-- ── accessories: eight slots (head, face, neck, ears, wrists, hands, waist, back), by class,
	-- with their grade; up to MAX_ACCESSORIES at once ──
	local SLOT_FOCUS = { head = "face", face = "face", ears = "face" }
	local function renderAccessories()
		local worn = look.accessories or {}
		local wornIn: { [string]: number } = {}
		for _, id in worn do
			local a = Accessories.find(id)
			if a then
				wornIn[a.slot] = (wornIn[a.slot] or 0) + 1
			end
		end
		header(body, "Worn", 0, #worn .. " of " .. Looks.MAX_ACCESSORIES .. " · tap one to take it off")
		local wornRow = grid(body, 1, UDim2.fromOffset(190, 30), 6)
		for i, id in worn do
			local a = Accessories.find(id)
			if a then
				chip(wornRow, a.grade .. " " .. a.name .. " ×", true, rankColor(a.grade), function()
					pick("accessories", Looks.toggleAccessory(look.accessories, id))
				end, i)
			end
		end
		if #worn == 0 then
			make("TextLabel", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, BackgroundTransparency = 1, Text = "Nothing yet. Pick a slot, then a piece: higher grades are stronger in a life.", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.faint, FontFace = F.ui, TextSize = 12 }, body)
		end
		-- the slots: what each holds, how many are on
		header(body, "Slot", 2, "where it's worn")
		local slots = grid(body, 3, UDim2.fromOffset(104, 30), 6, #Accessories.SLOTS + 1)
		chip(slots, "All", accSlot == nil, nil, function()
			accSlot = nil
			renderTab()
		end, 0)
		for i, s in Accessories.SLOTS do
			local label = s.name:gsub(" &.*$", "") .. " " .. (wornIn[s.id] or 0) .. "/" .. s.max
			chip(slots, label, accSlot == s.id, if (wornIn[s.id] or 0) > 0 then ACCENT else nil, function()
				accSlot = if accSlot == s.id then nil else s.id
				-- (the stage looks at what's worn there)
				setFocus(if accSlot and SLOT_FOCUS[accSlot] then SLOT_FOCUS[accSlot] else "body")
				renderTab()
			end, i)
		end
		-- whose: a class's pieces, or every class's
		header(body, "Made for", 4, nil)
		local shelves = grid(body, 5, UDim2.fromOffset(104, 30), 6, #Accessories.CLASSES + 1)
		chip(shelves, "Every class", accClass == "all", nil, function()
			accClass = "all"
			renderTab()
		end, 0)
		for i, cls in Accessories.CLASSES do
			chip(shelves, Accessories.CLASS_NAMES[cls], accClass == cls, classColor(cls), function()
				accClass = cls
				renderTab()
			end, i)
		end
		local list = {}
		for _, a in (if accSlot then Accessories.inSlot(accSlot) else Accessories.list) do
			if accClass == "all" or a.class == accClass then
				table.insert(list, a)
			end
		end
		if not accSlot then
			table.sort(list, function(x, y)
				local gx, gy = Accessories.GRADE_OF[x.grade], Accessories.GRADE_OF[y.grade]
				if gx ~= gy then
					return gx < gy
				end
				return x.name < y.name
			end)
		end
		local slotInfo = accSlot and Accessories.slotInfo(accSlot)
		local title = (if slotInfo then slotInfo.name else "Every slot") .. " · " .. (if accClass == "all" then "every class" else Accessories.CLASS_NAMES[accClass])
		header(body, title, 6, #list .. " pieces · E to S" .. (if slotInfo then " · " .. slotInfo.max .. " at once" else ""))
		local PIC = 68
		local g = grid(body, 7, UDim2.fromOffset(236, 76), 6)
		for i, a in list do
			local on = table.find(worn, a.id) ~= nil
			local shut = accLocked(a.id)
			local b = make("TextButton", { Name = "Accessory", LayoutOrder = i, BackgroundColor3 = if on then CARD_HI else CARD, Text = "", AutoButtonColor = true }, g)
			b:SetAttribute("Accessory", a.id)
			b:SetAttribute("Locked", shut)
			corner(b, 8)
			stroke(b, if on then ACCENT else C.stroke, if on then 0 else 0.6, 1)
			if shut then
				-- (the lock, then what opens it: the word "locked" left no room for the price)
				local lockIcon = make("Frame", { Name = "Lock", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, PIC + 13, 1, -8), Size = UDim2.fromOffset(9, 7), BackgroundColor3 = GOLDISH, BorderSizePixel = 0, ZIndex = 2 }, b)
				corner(lockIcon, 2)
				local shackle = make("Frame", { Name = "Shackle", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 1), Size = UDim2.fromOffset(5, 5), BackgroundTransparency = 1, ZIndex = 2 }, lockIcon)
				corner(shackle, 100)
				stroke(shackle, GOLDISH, 0, 1.5)
				make("TextLabel", { Name = "Why", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -5), Size = UDim2.new(1, -PIC - 30, 0, 13), BackgroundTransparency = 1, Text = Unlocks.short(Unlocks.accRule(a.id)), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = GOLDISH, FontFace = F.uiBold, TextSize = 12, ZIndex = 2 }, b)
			end
			local badge = make("TextLabel", { Name = "Grade", ZIndex = 4, Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = rankColor(a.grade):Lerp(Color3.new(0, 0, 0), 0.45), Text = a.grade, TextColor3 = rankColor(a.grade):Lerp(Color3.new(1, 1, 1), 0.4), FontFace = F.display, TextSize = 14 }, b)
			corner(badge, 5)
			-- (the piece itself, its grade in the corner)
			local box = make("Frame", { Name = "PictureBox", Active = false, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(0, PIC, 1, -8), BackgroundColor3 = C.panelHi:Lerp(Color3.new(1, 1, 1), 0.3), BorderSizePixel = 0, ClipsDescendants = true }, b)
			corner(box, 6)
			ItemPreview.lazy(box, a.id, { size = UDim2.fromScale(1, 1), frame = false, tag = false, zIndex = 2 })
			make("TextLabel", { Name = "Name", Position = UDim2.fromOffset(PIC + 12, 6), Size = UDim2.new(1, -PIC - 18, 0, 18), BackgroundTransparency = 1, Text = a.name, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.text, FontFace = F.uiBold, TextSize = 13 }, b)
			local si = Accessories.slotInfo(a.slot)
			local slotName = if si then si.name:gsub(" &.*$", "") else a.slot
			local who = if a.class == "any" then "" else Accessories.CLASS_NAMES[a.class] .. " · "
			-- (locked: who and where on one line, the way to get it under it; its effect shows on
			-- the buy card when it is tried on)
			make("TextLabel", { Position = UDim2.fromOffset(PIC + 12, 25), Size = UDim2.new(1, -PIC - 18, 0, if shut then 28 else 46), BackgroundTransparency = 1, Text = if shut then who .. slotName else who .. slotName .. " · " .. string.gsub(Accessories.effect(a), "%. Made for.*$", ""), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.sub, FontFace = F.ui, TextSize = 12 }, b)
			b.Activated:Connect(function()
				pick("accessories", Looks.toggleAccessory(look.accessories, a.id))
				local foc = SLOT_FOCUS[a.slot]
				setFocus(foc or "body")
			end)
		end
	end

	-- ── the rank sets: each class's six, E to S; yours to wear, the rest to try on ──
	renderSets = function()
		-- (a set's card: you in it, its letter on the picture's corner; the words beside)
		local SET_CELL = UDim2.fromOffset(236, 84)
		local function setPicture(b: TextButton, id: string, letter: string, ground: Color3, ink: Color3)
			local box = make("Frame", { Name = "PictureBox", Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(60, 74), BackgroundColor3 = C.panelHi:Lerp(ground, 0.35), BorderSizePixel = 0, ClipsDescendants = true, ZIndex = b.ZIndex }, b)
			corner(box, 6)
			LookPics.mount(box, "set", id, snapshot)
			local badge = make("TextLabel", { Name = "Letter", Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = ground, Text = letter, TextColor3 = ink, FontFace = F.display, TextSize = 13, ZIndex = b.ZIndex + 3 }, b)
			corner(badge, 5)
		end
		local classes = {}
		if myClass then
			table.insert(classes, myClass)
		end
		for _, cls in Looks.CLASSES do
			if cls.id ~= myClass then
				table.insert(classes, cls.id)
			end
		end
		local order = 0
		for _, cls in classes do
			local first = Looks.gearSet(cls, 1)
			if not (first and first.cls == cls) then
				-- (a class with no sets of its own)
				continue
			end
			local cdef = Looks.find("CLASSES", cls)
			local lines = Looks.GEAR_LINES and Looks.GEAR_LINES[cls] or { "" }
			order += 1
			header(body, (cdef and cdef.name or cls) .. (if cls == myClass then " (your class)" else ""), order, if #lines > 1 then #lines .. " looks, a set for each rank" else "a set for each rank")
			local crownAt = order + 1 -- (a Monarch's own three stand first, under the class's name)
			order += 2
			-- (each of the class's lines: its name, then its six sets, E to S)
			for style, lineName in lines do
				if #lines > 1 then
					order += 1
					local lab = make("Frame", { Name = "SetLine", LayoutOrder = order, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1 }, body)
					make("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = string.upper(lineName), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub, FontFace = F.uiBold, TextSize = 12 }, lab)
				end
				order += 1
				local g = grid(body, order, SET_CELL, 6)
				for i = 1, 6 do
					local letter = Looks.RANK_LETTERS[i]
					local set = Looks.gearSet(cls, i, style)
					if set and set.cls == cls and (set.style or 1) == style then
						local mine = Unlocks == nil or owned[Unlocks.setKey(cls, letter)] == true
						local b = make("TextButton", { Name = "RankSet", LayoutOrder = i, BackgroundColor3 = CARD, Text = "", AutoButtonColor = true }, g)
						b:SetAttribute("Set", cls .. ":" .. letter .. (if style > 1 then ":" .. style else ""))
						b:SetAttribute("Locked", not mine)
						corner(b, 8)
						stroke(b, C.stroke, if mine then 0.2 else 0.75, 1)
						setPicture(b, cls .. ":" .. i .. ":" .. style, letter, rankColor(letter):Lerp(Color3.new(0, 0, 0), 0.45), rankColor(letter):Lerp(Color3.new(1, 1, 1), 0.4))
						-- (a long name gives a point or two of size on a phone)
						local setName = make("TextLabel", { Position = UDim2.fromOffset(74, 9), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1, Text = set.name, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, TextColor3 = C.text, FontFace = F.uiBold, TextSize = 13 }, b)
						make("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 12 }, setName)
						make("TextLabel", { Position = UDim2.fromOffset(74, 31), Size = UDim2.new(1, -80, 0, 46), BackgroundTransparency = 1, Text = if mine then "Yours. Tap to try it on." else "Reach " .. letter .. "-rank as a " .. (cdef and cdef.name or cls) .. ".", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = if mine then C.sub else GOLDISH, FontFace = F.ui, TextSize = 12 }, b)
						b.Activated:Connect(function()
							-- (each piece goes on as a pick of its own; the stage shows the set's rank)
							remember()
							local new = Looks.wearSet(snapshot(), set)
							new.gear = "none"
							if crownOn then
								crownOn, crownTouched = false, true
							end
							previewRank = i
							paintStage()
							setLook(new)
							lastPick = nil
							if status then
								status.Text = if mine then set.name .. ": yours to wear." else set.name .. ": tried on. Earn it to keep it."
							end
						end)
					end
				end
			end
			-- the class's three Monarchs, above S: their outfits go on by themselves with the crown
			local mineFirst = false
			for _, set in Looks.crownSets(cls) do
				mineFirst = mineFirst or set.id == crownId
			end
			if not mineFirst then
				crownAt = order + 1
				order += 2
			end
			local lab = make("Frame", { Name = "SetLine", LayoutOrder = crownAt, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1 }, body)
			make("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "MONARCHS · ABOVE S", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub, FontFace = F.uiBold, TextSize = 12 }, lab)
			local g = grid(body, crownAt + 1, SET_CELL, 6)
			for i, set in Looks.crownSets(cls) do
				local held = crownId == set.id
				local mine = held or (Unlocks ~= nil and owned[Unlocks.crownKey(set.id)] == true)
				local hue = Color3.fromHex(set.paint.trim)
				local b = make("TextButton", { Name = "CrownSet", LayoutOrder = i, BackgroundColor3 = CARD, Text = "", AutoButtonColor = true }, g)
				b:SetAttribute("Set", "crown:" .. set.id)
				b:SetAttribute("Locked", not mine)
				corner(b, 8)
				stroke(b, if held and crownOn then hue else C.stroke, if mine then 0.2 else 0.75, if held and crownOn then 2 else 1)
				setPicture(b, "crown:" .. set.id, "M", hue:Lerp(Color3.new(0, 0, 0), 0.6), hue)
				local setName = make("TextLabel", { Position = UDim2.fromOffset(74, 9), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1, Text = set.name, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if mine then C.text else C.sub, FontFace = F.uiBold, TextSize = 13, TextScaled = true }, b)
				make("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 12 }, setName)
				local say = if held and crownOn then "You wear it. Tap for your own clothes." elseif held then "Yours. Tap to wear your crown." elseif mine then "Yours. Tap to wear it as clothes." else "Become the " .. set.name .. " to get it."
				make("TextLabel", { Position = UDim2.fromOffset(74, 31), Size = UDim2.new(1, -80, 0, 46), BackgroundTransparency = 1, Text = say, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.faint, FontFace = F.ui, TextSize = 12 }, b)
				b.Activated:Connect(function()
					if held then
						-- (on or off, over the clothes as they are)
						crownOn, crownTouched = not crownOn, true
						previewRank, lastPick = nil, nil
						paintStage()
						rebuild()
						renderTab()
						status.Text = if crownOn then "Your crown is on. Save to keep it so." else "Your own clothes. Save to keep them on."
						return
					end
					remember()
					local new = Looks.crowned(snapshot(), set.id)
					new.gear = "none"
					if crownOn then
						crownOn, crownTouched = false, true
					end
					setLook(new)
					lastPick = nil
					status.Text = if mine then set.name .. ": yours to wear." else set.name .. ": tried on. Become the " .. set.name .. " to keep it."
				end)
			end
		end
	end

	renderTab = function()
		LookPics.hold() -- (the pictures that are still right go back into the new list)
		for _, c in body:GetChildren() do
			if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
				c:Destroy()
			end
		end
		if currentTab.sets then
			renderSets()
		elseif currentTab.accessories then
			renderAccessories()
		else
			for order, field in currentTab.fields do
				fieldSection(order, field)
			end
		end
		renderTabs()
	end
	renderTabs = function()
		for _, c in tabs:GetChildren() do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		local onButton: TextButton? = nil
		for i, t in TABS do
			local on = currentTab == t
			local b = make("TextButton", { LayoutOrder = i, Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = string.upper(t.name), TextColor3 = if on then C.text else C.sub, FontFace = F.display, TextSize = 14, AutoButtonColor = true }, tabs)
			pad(b, 14, 0)
			corner(b, 6)
			if on then
				make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = ACCENT, BorderSizePixel = 0 }, b)
				onButton = b
			end
			b.Activated:Connect(function()
				currentTab = t
				body.CanvasPosition = Vector2.new(0, 0)
				renderTab()
			end)
		end
		-- (the strip is wider than its room, on a phone and beside the stage on a PC: the tab
		-- you're on, ACCESSORIES at the end, is never the one left out of sight)
		if onButton and okKit and Kit.showInRow then
			Kit.showInRow(tabs, onButton)
		end
	end

	-- ── the buttons along the bottom ──
	local bar = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, M, 1, if narrow then -8 else -12), Size = if narrow then UDim2.new(1, -M * 2, 0, BAR_H) else UDim2.new(1, -36, 0, BAR_H), BackgroundTransparency = 1 }, frame)
	if narrow then
		-- (one row of three, and what just happened in a line above it)
		make("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, BAR_H), CellPadding = UDim2.fromOffset(8, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, bar)
		status = make("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, M, 1, -(BAR_H + 14)), Size = UDim2.new(1, -M * 2, 0, 16), BackgroundTransparency = 1, Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.sub, FontFace = F.ui, TextSize = 12 }, frame)
	else
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, bar)
		status = make("TextLabel", { LayoutOrder = 0, Size = UDim2.new(1, -390, 1, 0), BackgroundTransparency = 1, Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextColor3 = C.sub, FontFace = F.ui, TextSize = 13 }, bar)
	end
	local function button(order: number, text: string, style: string, w: number, onClick: () -> ())
		return (Kit.button({ name = text, text = text, style = style, plain = true, font = F.display, size = UDim2.fromOffset(w, BAR_H), textSize = 14, order = order, zIndex = 2, parent = bar, onClick = onClick }))
	end
	button(2, "UNDO", "secondary", 90, function()
		local prev = table.remove(history)
		if prev then
			setLook(prev)
			status.Text = "Undone."
		end
	end)
	button(3, "RANDOM", "secondary", 110, function()
		surprise()
		status.Text = "A whole new Hunter, face and all."
	end)
	button(4, "SAVE", "primary", 150, function()
		if not loaded then
			-- (saving now would put a stranger's look over yours)
			status.Text = Creator.SLOW
			return
		end
		status.Text = "Saving..."
		local res = call("r6Save", { look = look, crown = if crownTouched then crownOn else nil })
		if res and res.ok then
			owned = if type(res.owned) == "table" then res.owned else owned
			local tried = Unlocks ~= nil and select(2, Unlocks.restrict(look, owned)) == true
			look = Looks.clean(res.look or look)
			savedLook = look
			previewRank = nil
			paintStage()
			rebuild()
			renderTab()
			status.Text = if tried then "Saved. The locked pieces you tried on came off." else "Saved. This is you in your life and in the city."
			-- (the life's screens draw the same character: the app hears of it)
			if Creator.onSaved then
				pcall(Creator.onSaved, look)
			end
		else
			status.Text = "Couldn't save. Try again."
		end
	end)
	local _ = savedLook

	-- ── BUY: the locked piece just tried on, with its price (Mana, or this life's won) ──
	-- (over the piece's name under the figure, which it says itself, so the figure stays in sight)
	local buyCard = make("Frame", { Name = "BuyCard", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -36), Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = INK, BackgroundTransparency = 0.1, Visible = false, ZIndex = 5 }, stage)
	corner(buyCard, 8)
	stroke(buyCard, C.stroke, 0.2)
	pad(buyCard, 8, 6)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, buyCard)
	local buyText = make("TextLabel", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = "", TextWrapped = true, TextColor3 = C.text, FontFace = F.uiBold, TextSize = 12, ZIndex = 5 }, buyCard)
	local buyRow = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, ZIndex = 5 }, buyCard)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, buyRow)
	local function buyButton(order: number, name: string, pay: string): TextButton
		local b = make("TextButton", { Name = name, LayoutOrder = order, Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = ACCENT, Text = "", TextColor3 = C.onAccent, FontFace = F.display, TextSize = 13, AutoButtonColor = true, ZIndex = 5 }, buyRow)
		pad(b, 12, 0)
		corner(b, 6)
		b.Activated:Connect(function()
			local p = lastPick
			if not p then
				return
			end
			local res = call("r6Unlock", { field = p.field, id = p.id, acc = p.acc, pay = pay })
			if res and res.ok then
				owned = if type(res.owned) == "table" then res.owned else owned
				mana = tonumber(res.mana) or mana
				won = tonumber(res.won) or won
				manaChip.Text = mana .. " MANA"
				status.Text = "It's yours now, in every life."
				if Creator.onBought then
					pcall(Creator.onBought, res)
				end
				renderTab()
				buyBar()
			else
				status.Text = (res and res.error) or "Couldn't buy it. Try again."
			end
		end)
		return b
	end
	local buyMana = buyButton(1, "BuyMana", "mana")
	local buyWon = buyButton(2, "BuyWon", "won")
	buyBar = function()
		local p = lastPick
		local rule = nil
		if p and Unlocks then
			if p.acc and accLocked(p.acc) then
				rule = Unlocks.accRule(p.acc)
			elseif p.field and Unlocks.GATED[p.field] and locked(p.field, p.id) then
				rule = Unlocks.rule(p.field, p.id)
			end
		end
		buyCard.Visible = rule ~= nil
		if not rule then
			return
		end
		local acc = p.acc and Accessories.find(p.acc)
		local def = p.field and Looks.FIELDS[p.field] and Looks.find(Looks.FIELDS[p.field], p.id)
		local name = if acc then acc.name elseif def then def.name else nil
		buyText.Text = (if name then string.upper(name) .. " IS LOCKED: " else "LOCKED: ") .. Unlocks.why(rule)
		if acc then
			buyText.Text ..= "\n" .. string.gsub(Accessories.effect(acc), "%. Made for.*$", "")
		end
		buyMana.Visible = rule.mana ~= nil
		buyMana.Text = if rule.mana then "BUY · " .. rule.mana .. " MANA" else ""
		buyWon.Visible = rule.won ~= nil and won ~= nil
		buyWon.Text = if rule.won then "BUY · " .. rule.won .. "M WON" else ""
	end

	-- ── what the server knows: your look, your rank, your class ──
	-- (one question may take a quarter of a minute: the line says so by itself, not when it is over. It asks again
	-- until your look is here, so there is nothing for you to press)
	task.delay(2, function()
		if not loaded and open == frame then
			status.Text = Creator.SLOW
		end
	end)
	task.spawn(function()
		local res = call("r6Get")
		local tries = 0
		while not (res and res.look) and open == frame do
			tries += 1
			task.wait(1)
			res = if open == frame then call("r6Get") else nil
		end
		if open ~= frame then
			return
		end
		loaded = true
		if status.Text == Creator.SLOW then
			status.Text = ""
		end
		myRank = (res and tonumber(res.rank)) or 0
		myClass = res and (res.class or res.hunterClass)
		if res then
			owned = if type(res.owned) == "table" then res.owned else owned
			mana = tonumber(res.mana) or 0
			won = tonumber(res.won)
			myGear = if type(res.gear) == "table" then res.gear else nil
			myWorn = if type(res.worn) == "table" then res.worn else nil
			if type(res.crown) == "table" and Looks.crownSet(res.crown.id) then
				crownId, crownOn, crownTouched = res.crown.id, res.crown.on == true, false
			end
			manaChip.Text = mana .. " MANA"
		end
		if type(myClass) ~= "string" or not Looks.find("CLASSES", myClass) then
			myClass = nil
		end
		if res and res.look then
			look = Looks.clean(res.look)
			-- (an old save whose gear follows the rank: that set's pieces, each one now a pick of
			-- its own, so it looks the same and every piece can be changed)
			if look.gear == "rank" then
				local g = myClass and myRank >= 1 and Looks.gearSet(myClass, myRank)
				look = if g then Looks.wearSet(look, g) else look
				look.gear = "none"
			end
			savedLook = look
		end
		local letter = Looks.RANK_LETTERS[myRank] or "-"
		rankChip.Text = (if myRank > 0 then letter .. "-RANK" else "UNAWAKENED") .. (if myClass then " · " .. string.upper((Looks.find("CLASSES", myClass) or {}).name or myClass) else "")
		paintStage()
		local glow = if myClass then classColor(myClass) else ACCENT
		for _, sp in spots do
			sp.BackgroundColor3 = glow
		end
		if myClass and not opts.cat then
			accClass = myClass
		end
		if open then
			rebuild()
			renderTab()
		end
	end)
	local _g = stageGrad
	rebuild()
	renderTab()
end

return Creator
