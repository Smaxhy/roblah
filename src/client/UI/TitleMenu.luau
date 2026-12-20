--[[
	THE TITLE SCREEN AND MAIN MENU (BitLeveling).

	After the opening: a live 3D title (the Gate swirling behind six Hunters in their class
	gear, mana drifting up, the camera turning slowly round them), BITLEVELING, and a pulsing
	PLAY (any key or a tap works too). PLAY opens the main menu over the same scene:

	  CONTINUE        back into the life you're living (when there is one)
	  NEW LIFE        pick the WORLD (each world is a difficulty: the Normal World follows the
	                  manhwa's pace, the High-Danger World puts Gates everywhere) and the GAME
	                  MODE (solo, or together with friends), then BEGIN: the life creator opens
	  CHARACTER       your Hunter's look for the live city (the R6 creator) and your life's
	                  talent and class leanings (the life creator)
	  SPINS           the talent spin (the talent your next life is born with) and the family
	                  name spin
	  WALK THE CITY   straight into the live 3D city
	  more            Hunter News, Endings, the Hunters' Market, the Guide, Settings
	On the right, your Hunter turns on a lit podium. Everything a button does is the app's own
	action (App passes them in), so this screen only decides what to show.

		local title = TitleMenu.show(parent, env)   -> { gui, menu(), destroy() }
	env = { R6Rig, Looks, OneLook?, GateVfx?, look?, rank?, direct? (straight to the menu), hasLife, lifeLine, difficulties = { { id, name,
	        desc } }, difficulty, modes = { { id, name, desc } }, on = { continue, newLife(difficultyId,
	        modeId), together, character, lifeCreator, talentSpin, surnameSpin, walk, news, endings,
	        market, forge (v0.20), guide, settings } }
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local TitleMenu = {}

-- the small things' icons (UI/Emblem: drawn from frames, no images); none where it can't load
local emblemMod: any = nil
local function emblem(id: string, size: number, color: Color3): Frame?
	if emblemMod == nil then
		local ok, mod = pcall(function()
			return require((script.Parent :: any):FindFirstChild("Emblem"))
		end)
		emblemMod = if ok and type(mod) == "table" then mod else false
	end
	if not emblemMod then
		return nil
	end
	local ok, icon = pcall(emblemMod.make, id, size, color)
	return if ok then icon else nil
end

-- (sound) client/UiSounds clicks every button by itself; these screens pick which sound each
-- button makes (the UiSound / UiHover attributes) and play the PLAY sting. Silent without it.
local uiSounds: any = nil
local function sfx(name: string, opts: any?)
	if uiSounds == nil then
		local ok, mod = pcall(function()
			return require((script.Parent :: any).Parent:FindFirstChild("UiSounds"))
		end)
		uiSounds = if ok and type(mod) == "table" then mod else false
	end
	if uiSounds then
		pcall(uiSounds.play, name, opts)
	end
end
-- (UI/Motion) the lift on hover, the squash under a press, a focus ring for a pad; none where it
-- can't load
local motionMod: any = nil
local function lift(b: Instance)
	if motionMod == nil then
		local ok, mod = pcall(function()
			return require((script.Parent :: any):FindFirstChild("Motion"))
		end)
		motionMod = if ok and type(mod) == "table" then mod else false
	end
	if motionMod and b:IsA("GuiButton") then
		pcall(motionMod.attach, b, { hover = 1.03, press = 0.95 })
	end
end
local function sounds(b: Instance, press: string?, hover: string?)
	pcall(function()
		if press then
			b:SetAttribute("UiSound", press)
		end
		if hover then
			b:SetAttribute("UiHover", hover)
		end
	end)
	lift(b)
end

local C = {
	ink = Color3.fromRGB(3, 7, 16),
	panel = Color3.fromRGB(7, 13, 27),
	panelHi = Color3.fromRGB(15, 27, 52),
	mana = Color3.fromRGB(62, 168, 255),
	manaHi = Color3.fromRGB(156, 216, 255),
	gold = Color3.fromRGB(255, 205, 110),
	text = Color3.fromRGB(232, 236, 248),
	sub = Color3.fromRGB(150, 158, 180),
	red = Color3.fromRGB(255, 96, 96),
}
-- the six classes at the top of their craft (their S-rank presets), with their weapons
local PARTY = {
	{ preset = "tank_s", x = 0, z = 0 },
	{ preset = "fighter_s", x = -4.5, z = 1.5 },
	{ preset = "mage_s", x = 4.5, z = 1.5 },
	{ preset = "assassin_s", x = -8.5, z = 4 },
	{ preset = "ranger_s", x = 8.5, z = 4 },
	{ preset = "healer_s", x = 0, z = 3.5 },
}
local WEAPONS = { tank_s = "bulwark", fighter_s = "ogre_greatsword", mage_s = "sage_staff", assassin_s = "shadowglass", ranger_s = "wyvern_longbow", healer_s = "mercy_lantern" }

local function make(className: string, props: any, parent: Instance?): any
	local i = Instance.new(className)
	for k, v in props do
		(i :: any)[k] = v
	end
	if parent then
		i.Parent = parent
	end
	return i
end
local function tween(obj: Instance, t: number, goal: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
local function corner(p: Instance, r: number?)
	make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, p)
end
local function stroke(p: Instance, color: Color3, t: number?, thick: number?)
	return make("UIStroke", { Color = color, Transparency = t or 0.4, Thickness = thick or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
end

-- ── the 3D scene behind everything ───────────────────────────────────────────
local function scene(gui: Instance, env: any): any
	local vp = make("ViewportFrame", { Name = "Scene", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.ink, Ambient = Color3.fromRGB(70, 80, 120), LightColor = Color3.fromRGB(170, 200, 255), LightDirection = Vector3.new(0.3, -1, 0.6), ZIndex = 1 }, gui)
	local world = make("WorldModel", {}, vp)
	local cam = make("Camera", { FieldOfView = 46 }, vp)
	vp.CurrentCamera = cam
	local function block(props)
		props.Anchored = true
		props.CanCollide = false
		props.TopSurface = Enum.SurfaceType.Smooth
		props.BottomSurface = Enum.SurfaceType.Smooth
		return make("Part", props, world)
	end
	block({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 60, 60), CFrame = CFrame.new(0, -0.5, 6) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(16, 18, 28), Material = Enum.Material.Slate })
	-- (the stage they stand on: dark stone with a quiet rim, not a lit disc)
	block({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.01, 26.8, 26.8), CFrame = CFrame.new(0, -0.495, 4) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(52, 70, 118), Material = Enum.Material.SmoothPlastic })
	block({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.02, 26, 26), CFrame = CFrame.new(0, -0.49, 4) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(22, 26, 40), Material = Enum.Material.Slate })
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		block({ Size = Vector3.new(1.2, 10 + (i % 3) * 4, 1.2), CFrame = CFrame.new(math.cos(a) * 24, 4, 14 + math.sin(a) * 10) * CFrame.Angles(0, a, math.rad(4)), Color = Color3.fromRGB(28, 32, 46), Material = Enum.Material.Slate })
	end
	local gate = nil
	if env.GateVfx then
		local ok, g = pcall(env.GateVfx.new, world, CFrame.new(0, 9, 16), 8.5, { rank = 5, quality="lite" })
		if ok and g then
			gate = g
			pcall(function()
				g:open(0.05)
				g:step(0.1)
				g:step(0.1)
			end)
		end
	end
	local rigs = {}
	if env.R6Rig and env.Looks then
		for i, p in PARTY do
   if i>3 then break end
			local look = env.Looks.applyPreset(env.Looks.DEFAULT, p.preset)
			local def = env.Looks.find and env.Looks.find("PRESETS", p.preset)
			if def and def.acc then
				look.accessories = def.acc
				look = env.Looks.clean(look)
			end
			local ok, m = pcall(env.R6Rig.build, look, { name = p.preset, weapon = { base = WEAPONS[p.preset] or "none", stars = 1 + (i % 3) }, rank = 3 + (i % 4) })
			if ok and m then
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
					end
				end
				pcall(function()
					m:PivotTo(CFrame.lookAt(Vector3.new(p.x, 3, p.z), Vector3.new(p.x * 0.6, 3, -20)))
				end)
				m.Parent = world
				table.insert(rigs, m)
			end
		end
	end
	-- mana drifting up through the scene
	local motes = {}
	local rng = Random.new(7)
	for _ = 1, 9 do
		local pos = Vector3.new(rng:NextNumber(-18, 18), rng:NextNumber(0, 16), rng:NextNumber(-6, 20))
		local p = block({ Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(0.1, 0.24), CFrame = CFrame.new(pos), Color = C.mana:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.3)), Material = Enum.Material.Neon, Transparency = 0.45 })
		table.insert(motes, { p = p, pos = pos, speed = rng:NextNumber(0.6, 1.6), phase = rng:NextNumber(0, 6) })
	end
	local t = 0
	local focus = Vector3.new(0, 4.5, 6)
	local radius, height, zoom = 27, 5, 1
	-- (shift: how far the camera looks to the side of them, so they stand to its right and the
	-- title's words have the left; eased to where it's set)
	local shift, shiftTo = 0, 0
	local s = { vp = vp, world = world, cam = cam, gate = gate, rigs = rigs }
	function s.step(dt: number)
		t += dt
		shift += (shiftTo - shift) * math.min(1, dt * 3)
		local a = math.rad(200) + math.sin(t * 0.07) * 0.35
		local r = radius * zoom
		local eye = focus + Vector3.new(math.sin(a) * r, height + math.sin(t * 0.2) * 0.6, math.cos(a) * r)
		local look = focus + Vector3.new(0, 0.8, 4)
		local side = (look - eye).Unit:Cross(Vector3.yAxis)
		cam.CFrame = CFrame.lookAt(eye, look - side * shift)
		for _, m in motes do
			local pos = m.pos + Vector3.new(math.sin(t + m.phase) * 0.01, m.speed * dt, 0)
			if pos.Y > 18 then
				pos = Vector3.new(pos.X, 0, pos.Z)
			end
			m.pos = pos
			m.p.CFrame = CFrame.new(pos)
		end
		if gate then
			pcall(gate.step, gate, dt)
		end
	end
	function s.setZoom(z: number)
		zoom = z
	end
	function s.setShift(x: number, now: boolean?)
		shiftTo = x
		if now then
			shift = x
		end
	end
	function s.surge()
		if gate then
			pcall(gate.surge, gate, 1)
		end
	end
	return s
end

-- ── a menu tile: a big icon and one word, a glow on hover ─────────────────────
-- hero = true: the main action, full width and lit (icon left, word beside it); otherwise a
-- square-ish tile with the icon over its word (a phone's tiles are narrower: a smaller word)
local tileWord = 16
local function tile(parent: Instance, order: number, glyph: string, title: string, color: Color3, onClick: () -> (), hero: boolean?): TextButton
	local b = make("TextButton", { Name = "Tile_" .. string.gsub(title, "%s", ""), LayoutOrder = order, Size = if hero then UDim2.new(1, 0, 0, 72) else UDim2.new(1, 0, 1, 0), BackgroundColor3 = if hero then color:Lerp(C.panel, 0.55) else C.panel, BackgroundTransparency = if hero then 0.05 else 0.18, Text = "", AutoButtonColor = false, ZIndex = 12 }, parent)
	corner(b, 12)
	local st = stroke(b, color, if hero then 0.2 else 0.68, if hero then 2 else 1.2)
	-- (the icon: an emblem's id ("misc.star") is drawn from frames, UI/Emblem, which every device
	-- shows; plain ASCII ("+") is text. No symbol glyphs: a font without one shows a box)
	local isEmblem = string.match(glyph, "^%a+%.[%w_]+$") ~= nil
	local function icon(parent: Instance, size: number, tint: Color3, textSize: number, props: any)
		local drawn = if isEmblem then emblem(glyph, size, tint) else nil
		if drawn then
			drawn.Name = "Icon"
			drawn.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5)
			drawn.Position = props.Position or UDim2.fromScale(0.5, 0.5)
			drawn.ZIndex = props.ZIndex or 14
			for _, d in drawn:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = (props.ZIndex or 14) + 1
				end
			end
			drawn.Parent = parent
			return
		end
		make("TextLabel", { Name = "Icon", AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5), Position = props.Position or UDim2.fromScale(0.5, 0.5), Size = props.Size or UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = if isEmblem then "" else glyph, TextColor3 = tint, Font = Enum.Font.GothamBlack, TextSize = textSize, ZIndex = props.ZIndex or 14 }, parent)
	end
	if hero then
		local disc = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = color, BackgroundTransparency = 0.1, ZIndex = 13 }, b)
		corner(disc, 23)
		icon(disc, 26, C.ink, 24, { ZIndex = 14 })
		make("TextLabel", { Name = "Word", Position = UDim2.fromOffset(74, 0), Size = UDim2.new(1, -84, 1, 0), BackgroundTransparency = 1, Text = title, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.text, Font = Enum.Font.GothamBlack, TextSize = 24, ZIndex = 13 }, b)
	else
		icon(b, 34, color, 30, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(40, 36), ZIndex = 13 })
		make("TextLabel", { Name = "Word", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -12, 0, 20), BackgroundTransparency = 1, Text = title, TextColor3 = C.text, Font = Enum.Font.GothamBlack, TextSize = tileWord, ZIndex = 13 }, b)
	end
	local rest = st.Transparency
	local restBg = b.BackgroundTransparency
	b.MouseEnter:Connect(function()
		tween(st, 0.15, { Transparency = 0.05 })
		tween(b, 0.15, { BackgroundTransparency = 0.02 })
	end)
	b.MouseLeave:Connect(function()
		tween(st, 0.2, { Transparency = rest })
		tween(b, 0.2, { BackgroundTransparency = restBg })
	end)
	sounds(b, "open", "tile")
	b.Activated:Connect(onClick)
	return b
end

local function chip(parent: Instance, text: string, on: boolean, color: Color3, onClick: () -> ()): TextButton
	local b = make("TextButton", { Size = UDim2.fromOffset(0, 44), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = if on then color else C.panelHi, BackgroundTransparency = if on then 0.15 else 0.3, Text = text, TextColor3 = if on then C.ink else C.text, Font = Enum.Font.GothamBold, TextSize = 15, ZIndex = 14 }, parent)
	corner(b, 22)
	make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, b)
	sounds(b, "tab")
	b.Activated:Connect(onClick)
	return b
end

-- a narrow screen (a phone held upright): the menu is one column, and a page opens over it
local function isNarrow(parent: Instance): boolean
	local w = 1280
	pcall(function()
		local cam = workspace.CurrentCamera
		if cam and cam.ViewportSize.X > 1 then
			w = cam.ViewportSize.X
		end
	end)
	pcall(function()
		if parent:IsA("GuiBase2d") and (parent :: any).AbsoluteSize.X > 1 then
			w = (parent :: any).AbsoluteSize.X
		end
	end)
	return w < 920
end

function TitleMenu.show(parent: Instance, env: any): any
	local on = env.on or {}
	local narrow = isNarrow(parent)
	tileWord = if narrow then 14 else 16
	-- (a frame filling its parent: the app's menu screen, so sheets and modals open over it)
	local gui = make("Frame", { Name = "BitLevelingTitle", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.ink, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1 }, parent)
	local sc = scene(gui, env)
	-- (a wide screen: the Hunters and the Gate to the right, the words on the left over a shade;
	-- a phone: them in the middle, the words above and PLAY below, each over its own shade)
	sc.setShift(if narrow then 0 else 7, true)
	-- (a phone held upright sees less across: the camera stands further back)
	local baseZoom = if narrow then 1.22 else 1.04
	sc.setZoom(baseZoom)
	local shade = make("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.ink, BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 2 }, gui)
	if narrow then
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.28, 0.55), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(0.68, 0.75), NumberSequenceKeypoint.new(1, 0.05) }), Rotation = 90 }, shade)
	else
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.34, 0.3), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) }, shade)
		local low = make("Frame", { Name = "Low", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.ink, BorderSizePixel = 0, ZIndex = 2 }, gui)
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.18, 1), NumberSequenceKeypoint.new(0.78, 1), NumberSequenceKeypoint.new(1, 0.15) }), Rotation = 90 }, low)
	end
	-- (the menu dims the scene further, so its panels read)
	local dim = make("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.ink, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3 }, gui)

	-- the logo: one label for the whole word, revealed a letter at a time (MaxVisibleGraphemes).
	-- (It was a label per letter, each as wide as its glyph: Roblox drops the text of a label too
	-- narrow for it, so the thin letters, an I, an L, a T, went missing on some screens.)
	local LEFT = 0.07
	local logo = make("Frame", { Name = "Logo", AnchorPoint = if narrow then Vector2.new(0.5, 0.5) else Vector2.new(0, 0.5), Position = if narrow then UDim2.fromScale(0.5, 0.15) else UDim2.fromScale(LEFT, 0.38), Size = if narrow then UDim2.fromScale(0.86, 0.07) else UDim2.fromScale(0.44, 0.13), BackgroundTransparency = 1, ZIndex = 10 }, gui)
	local word = "BITLEVELING"
	local wordLabel = make("TextLabel", { Name = "Word", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = word, Font = Enum.Font.GothamBlack, TextScaled = true, TextWrapped = false, TextXAlignment = if narrow then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(240, 244, 255), TextStrokeColor3 = Color3.fromRGB(20, 40, 100), TextStrokeTransparency = 0.7, TextTransparency = 1, ZIndex = 10 }, logo)
	make("UITextSizeConstraint", { MaxTextSize = if narrow then 44 else 104 }, wordLabel)
	local letters = { wordLabel }
	pcall(function()
		wordLabel.MaxVisibleGraphemes = 0
	end)
	task.delay(0.15, function()
		tween(wordLabel, 0.5, { TextTransparency = 0 })
		for i = 1, #word do
			if not wordLabel.Parent then
				return
			end
			pcall(function()
				wordLabel.MaxVisibleGraphemes = i
			end)
			task.wait(0.06)
		end
		pcall(function()
			wordLabel.MaxVisibleGraphemes = -1
		end)
	end)
    local tag=make("TextLabel",{Visible=false,BackgroundTransparency=1,Text=""},gui)

	-- PLAY
	local playW, playH = if narrow then 230 else 280, if narrow then 64 else 72
	local play = make("TextButton", { Name = "Play", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromOffset(playW, playH), BackgroundColor3 = C.mana, BackgroundTransparency = 0.05, Text = "BEGIN", TextColor3 = C.ink, Font = Enum.Font.GothamBlack, TextSize = 34, ZIndex = 11 }, gui)
	corner(play, 36)
	sounds(play, "none", "tile") -- (its sting plays when the menu opens: PLAY or any key)
	local playStroke = stroke(play, C.manaHi, 0.4, 2)
	make("UIGradient", { Color = ColorSequence.new(C.manaHi, C.mana), Rotation = 90 }, play)
	local hint = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.72, 46), Size = UDim2.fromOffset(300, 18), BackgroundTransparency = 1, Text = "Live a life  •  Exam at 12  •  Raid together", TextColor3 = C.sub, Font = Enum.Font.GothamMedium, TextSize = 14, ZIndex = 11 }, gui)
	-- (a phone has no keys: the big button is the whole story there)
	pcall(function()
		if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
			hint.Visible = false
		end
	end)

	-- the menu (built when PLAY is pressed)
	local menuFrame: Frame? = nil
	local preview: any = nil
	local handle: any = { gui = gui }
	local alive = true
	local t = 0
	local accumulated=0
 local conn = RunService.RenderStepped:Connect(function(dt)
  if not gui.Visible or not (parent :: any).Visible then return end
  accumulated+=dt
  if accumulated<1/24 then return end
  dt=math.min(accumulated,.12)
  accumulated=0
  t+=dt
  -- Let Roblox cache the large viewport after the opening camera settles.
  if t<1.6 or not menuFrame then sc.step(dt) end
		-- PLAY breathes
		local pulse = 0.5 + 0.5 * math.sin(t * 3)
		playStroke.Transparency = 0.1 + 0.5 * pulse
		play.Size = UDim2.fromOffset(playW + pulse * 10, playH + pulse * 3)
		if preview and preview.frame.Visible and preview.rig then
			preview.step(dt)
		end
	end)

	-- your Hunter on a podium (the right side of the menu)
	local function podium(host: Instance, strip: boolean?): any
		local vp = if strip
			then make("ViewportFrame", { Name = "Podium", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 168), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 155, 175), LightColor = Color3.fromRGB(255, 244, 230), ZIndex = 12 }, host)
			else make("ViewportFrame", { Name = "Podium", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.54, 0), Size = UDim2.fromScale(0.3, 0.72), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 155, 175), LightColor = Color3.fromRGB(255, 244, 230), ZIndex = 12 }, host)
		local world = make("WorldModel", {}, vp)
		local cam = make("Camera", { FieldOfView = 30 }, vp)
		vp.CurrentCamera = cam
		-- (a dark stand with a quiet blue rim, not a lit disc)
		make("Part", { Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.36, 6.3, 6.3), CFrame = CFrame.new(0, -0.22, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(40, 54, 92), Material = Enum.Material.SmoothPlastic }, world)
		make("Part", { Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 6, 6), CFrame = CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(30, 34, 52), Material = Enum.Material.Slate }, world)
		local p: any = { rig = nil, angle = math.rad(200), frame = vp }
		function p.set(look: any)
			if p.rig then
				p.rig:Destroy()
			end
			if not (env.R6Rig and look) then
				return
			end
			-- (built as everywhere else: Hunter/OneLook, from the life's appearance)
			local opts: any = if env.OneLook then env.OneLook.opts(env.ap or { rank = env.rank }) else { rank = env.rank }
			opts.name = "You"
			local ok, m = pcall(env.R6Rig.build, look, opts)
			if ok and m then
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
					end
				end
				m.Parent = world
				p.rig = m
			end
		end
		function p.step(dt: number)
			p.angle += dt * 0.45
			cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(p.angle) * 18, 4.4, math.cos(p.angle) * 18), Vector3.new(0, 3.2, 0))
		end
		return p
	end

	local function sectionTitle(parent: Instance, order: number, text: string)
		make("TextLabel", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = text, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.mana, Font = Enum.Font.GothamBlack, TextSize = 13, ZIndex = 13 }, parent)
	end

	-- the page area (to the right of the tiles): new life, character, spins
	local page: Frame? = nil
	local function openPage(build: (Frame) -> ())
		if page then
			page:Destroy()
		end
		local host = menuFrame :: Frame
  local podiumView=host:FindFirstChild("Podium")
  if podiumView then podiumView.Visible=false end
  local tiles=host:FindFirstChild("Tiles")
  if narrow and tiles then tiles.Visible=false end
		if narrow then
			-- over the column, the whole width, scrolling if it's long, with a way back
			local f = make("ScrollingFrame", { Name = "Page", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.17, 0), Size = UDim2.new(1, -20, 0.78, 0), BackgroundColor3 = C.panel, BackgroundTransparency = 0.03, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = C.mana, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Active = true, ZIndex = 14 }, host)
			corner(f, 12)
			stroke(f, C.mana, 0.4, 1.4)
			make("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14) }, f)
			make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, f)
			local back = make("TextButton", { Name = "Back", LayoutOrder = -1, Size = UDim2.fromOffset(104, 44), BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.1, Text = "BACK", TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 15 }, f)
			corner(back, 22)
			stroke(back, C.mana, 0.5)
			sounds(back, "open")
			back.Activated:Connect(function()
				if page == f then
     if tiles then tiles.Visible=true end
					page = nil
				end
				f:Destroy()
			end)
			page = f :: any
			build(f :: any)
			return
		end
		local f = make("ScrollingFrame", { Name = "Page", CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=4, BorderSizePixel=0, AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0.5, 12, 0.5, 0), Size = UDim2.new(0.5, -24, .96, 0), BackgroundColor3 = C.panel, BackgroundTransparency = 0.04, ZIndex = 12 }, host)
		make("UISizeConstraint", { MinSize = Vector2.new(0, 0), MaxSize = Vector2.new(540, 388) }, f)
		corner(f, 12)
		stroke(f, C.mana, 0.5, 1.4)
		make("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingBottom = UDim.new(0, 14) }, f)
		make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, f)
		page = f
		build(f)
		-- (its top level with the tiles' top; it slides the last few pixels in as it fades up)
		f.Position = UDim2.new(0.5, 38, 0.5, 0)
		f.BackgroundTransparency = 1
		tween(f, 0.25, { Position = UDim2.new(0.5, 12, 0.5, 0) }, Enum.EasingStyle.Quart)
		tween(f, 0.2, { BackgroundTransparency = 0.04 })
	end
	local function bigButton(parent: Instance, order: number, text: string, color: Color3, onClick: () -> ()): TextButton
		local b = make("TextButton", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = color, Text = text, TextColor3 = C.ink, Font = Enum.Font.GothamBlack, TextSize = 18, ZIndex = 14 }, parent)
		corner(b, 23)
		sounds(b, "begin", "tile")
		b.Activated:Connect(onClick)
		return b
	end
	-- a choice on a page: a mark, its name, and a few words (never a paragraph)
	local function card(parent: Instance, order: number, title: string, desc: string, selected: boolean, color: Color3, onClick: () -> ()): TextButton
		local b = make("TextButton", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = if selected then C.panelHi else C.ink, BackgroundTransparency = 0.1, Text = "", ZIndex = 13 }, parent)
		corner(b, 12)
		stroke(b, color, if selected then 0.05 else 0.7, if selected then 2 else 1)
		local mark = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = if selected then color else C.panelHi, BackgroundTransparency = if selected then 0 else 0.2, ZIndex = 14 }, b)
		corner(mark, 11)
		stroke(mark, color, if selected then 0 else 0.3, 2)
		if selected then
			local tick = emblem("misc.check", 16, C.ink)
			if tick then
				tick.AnchorPoint = Vector2.new(0.5, 0.5)
				tick.Position = UDim2.fromScale(0.5, 0.5)
				tick.ZIndex = 15
				tick.Parent = mark
			end
		end
		local hasDesc = desc ~= ""
		make("TextLabel", { Name = "Title", Position = UDim2.fromOffset(48, if hasDesc then 12 else 0), Size = UDim2.new(1, -58, 0, if hasDesc then 22 else 64), BackgroundTransparency = 1, Text = title, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if selected then color:Lerp(Color3.new(1, 1, 1), 0.3) else C.text, Font = Enum.Font.GothamBlack, TextSize = 17, ZIndex = 14 }, b)
		if hasDesc then
			make("TextLabel", { Name = "Line", Position = UDim2.fromOffset(48, 36), Size = UDim2.new(1, -58, 0, 18), BackgroundTransparency = 1, Text = desc, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub, Font = Enum.Font.GothamMedium, TextSize = 14, ZIndex = 14 }, b)
		end
		sounds(b, "select")
		b.Activated:Connect(onClick)
		return b
	end
	-- the first sentence of a long description, for the line under a choice
	local function firstWords(text: string?): string
		local t = text or ""
		local first = string.match(t, "^(.-[%.!?])%s") or t
		return if #first <= 34 then first else ""
	end

	-- NEW LIFE: the world (difficulty) and the mode, then BEGIN
	local chosenDiff = env.difficulty
	local chosenMode = "solo"
	local function newLifePage()
		openPage(function(f)
            sectionTitle(f,1,"DIFFICULTY")
			local diffs = env.difficulties or {}
			chosenDiff = chosenDiff or (diffs[1] and diffs[1].id)
			for i, d in diffs do
				local color = if string.find(string.lower(d.id), "crisis") or string.find(string.lower(d.name or ""), "danger") then C.red else C.mana
				card(f, 1 + i, d.name or d.id, if d.id=="crisis" then "Stronger enemies and higher stakes." else "Standard difficulty.", d.id == chosenDiff, color, function()
					chosenDiff = d.id
					newLifePage()
				end)
			end
			sectionTitle(f, 20, "PLAY")
			local modeRow = make("Frame", { LayoutOrder = 21, Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 13 }, f)
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, modeRow)
			chip(modeRow, "SOLO", chosenMode == "solo", C.mana, function()
				chosenMode = "solo"
				newLifePage()
			end)
			chip(modeRow, "WITH FRIENDS", chosenMode == "together", C.gold, function()
				chosenMode = "together"
				newLifePage()
			end)
			local go = bigButton(f, 30, "CREATE MY CHARACTER", C.mana, function()
				sc.surge()
				if chosenMode == "together" then
					if on.together then
						on.together(chosenDiff)
					end
				elseif on.newLife then
					on.newLife(chosenDiff, env.modes and env.modes[1] and env.modes[1].id or nil)
				end
			end)
			go.Size = UDim2.new(1, 0, 0, 56)
			go.TextSize = 19
			corner(go, 28)
		end)
	end

	local function characterPage()
		openPage(function(f)
			sectionTitle(f, 1, "CHARACTER")
			card(f, 2, "Hunter Look", "Clothes, hair, face", true, C.mana, function()
				if on.character then
					on.character()
				end
			end)
			card(f, 3, "Life & Class", "Talent and class", false, C.gold, function()
				if on.lifeCreator then
					on.lifeCreator()
				end
			end)
		end)
	end

	local function spinsPage()
		openPage(function(f)
			sectionTitle(f, 1, "SPINS")
			card(f, 2, "Talent Spin", "Odds shown first", true, C.gold, function()
				if on.talentSpin then
					on.talentSpin()
				end
			end)
			card(f, 3, "Family Name Spin", "One roll per life", false, C.manaHi, function()
				if on.surnameSpin then
					on.surnameSpin()
				end
			end)
		end)
	end

	function handle.menu()
		if menuFrame then
			return
		end
		sc.surge()
		sc.setZoom(1.12)
  local line=gui:FindFirstChild("Prologue")
  if line then line:Destroy() end
  play.Visible=false
  hint.Visible=false
		if not env.direct then
			sfx("play") -- (sound) the Gate surges as the menu opens
		end
		tween(play, 0.25, { Position = if narrow then UDim2.fromScale(0.5, 1.3) else UDim2.new(-0.4, 0, 0.6, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tween(hint, 0.2, { TextTransparency = 1 })
		tween(logo, 0.45, if narrow then { Position = UDim2.fromScale(0.5, 0.115), Size = UDim2.fromScale(0.7, 0.05) } else { Position = UDim2.fromScale(0.5, 0.17), Size = UDim2.fromScale(0.38, 0.075) })
		tween(tag, 0.3, { TextTransparency = 1 })
		-- (the scene steps back: dimmer, the Hunters in the middle behind the panels)
		tween(dim, 0.5, { BackgroundTransparency = if narrow then 0.35 else 0.45 })
		sc.setShift(0)
		local f = make("Frame", { Name = "Menu", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 11 }, gui)
        if not narrow then
            f.AnchorPoint=Vector2.new(.5,.5)
            f.Position=UDim2.fromScale(.5,.55)
            f.Size=UDim2.fromScale(.94,.64)
            make("UISizeConstraint",{MaxSize=Vector2.new(1080,410)},f)
        else
            f.AnchorPoint=Vector2.new(.5,.5)
            f.Position=UDim2.fromScale(.5,.5)
            make("UISizeConstraint",{MaxSize=Vector2.new(720,960)},f)
        end
		menuFrame = f
		local col = make("ScrollingFrame", { Name = "Tiles", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(if narrow then -1 else -0.45, 0, 0.56, 0), Size = if narrow then UDim2.fromScale(1, 0.78) else UDim2.fromScale(0.5, .96), BackgroundTransparency = 1, ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, ZIndex = 12 }, f)
		make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, col)
		make("UIPadding", { PaddingLeft = UDim.new(0, if narrow then 16 else 12), PaddingRight = UDim.new(0, if narrow then 16 else 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, if narrow then 30 else 0) }, col)
		tween(col, 0.4, { Position = UDim2.new(0, 0, if narrow then .56 else .5, 0) }, Enum.EasingStyle.Quart)
		-- the main thing to do, big and lit: carry on with your life, or start one
		if env.hasLife then
			sounds(tile(col, 1, "misc.play", "CONTINUE", C.gold, function()
				if on.continue then
					on.continue()
				end
			end, true), "confirm")
		end
		tile(col, 2, "+", "NEW LIFE", C.mana, newLifePage, not env.hasLife)
		-- then three tiles side by side: an icon and a word each
		local trio = make("Frame", { Name = "Trio", LayoutOrder = 3, Size = UDim2.new(1, 0, 0, if narrow then 96 else 104), BackgroundTransparency = 1, ZIndex = 12 }, col)
		-- (the city is walked in a life: CITY is there once a life has started, not before)
		local cells = if env.hasLife then 3 else 2
		make("UIGridLayout", { CellSize = UDim2.new(1 / cells, if cells == 3 then -7 else -5, 1, 0), CellPadding = UDim2.fromOffset(10, 0), SortOrder = Enum.SortOrder.LayoutOrder }, trio)
		tile(trio, 1, "◆", "CREATE", C.manaHi, on.character)
		tile(trio, 2, "★", "SLOTS", C.gold, function()
			local res = on.slots()
			if not res or not res.rows then return end
			openPage(function(page)
				sectionTitle(page,1,"CHARACTER SLOTS")
				for i,label in res.rows do
                    card(page,i*2,"Slot "..i..(if i==res.active then "  •  Active" else ""),label,i==res.active,C.mana,function() on.slots(i) end)
                    if i~=res.active and label~="Empty" and i<=res.limit then
                        local wipe
                        wipe=card(page,i*2+1,"Wipe slot "..i,"Permanently delete this character",false,Color3.fromRGB(255,132,128),function()
                            wipe.Visible=false
                            local confirm,cancel
                            cancel=card(page,i*2+1,"Cancel","Keep "..label,false,C.mana,function()
                                confirm:Destroy() cancel:Destroy() wipe.Visible=true
                            end)
                            confirm=card(page,i*2+1,"Delete slot "..i.." forever?",label,false,Color3.fromRGB(255,110,110),function()
                                if not confirm.Active then return end
                                confirm.Active=false
                                local r=on.slots(i,label,res.ids[tostring(i)])
                                cancel:Destroy() confirm:Destroy()
                                openPage(function(p)
                                    sectionTitle(p,1,if r and r.ok then "Slot cleared" else (r and r.error or "Try again"))
                                    card(p,2,"Continue","Play your active slot.",false,C.mana,function() on.slots(res.active) end)
                                end)
                            end)
                        end)
                    end
                end
                if res.limit==3 and res.passId>0 then
                    card(page,20,"Unlock 3 extra slots","Robux pass • Reopen Slots after purchase",false,C.gold,function()
                        game:GetService("MarketplaceService"):PromptGamePassPurchase(game.Players.LocalPlayer,res.passId)
                    end)
                end
            end)
		end)
		if env.hasLife then
			sounds(tile(trio, 3, "▶", "CITY", Color3.fromRGB(150, 230, 170), function()
				if on.walk then
					on.walk()
				end
			end), "confirm")
		end
		if env.hasLife then
			-- (with a life to go back to, NEW LIFE is a tile like the rest: one lit button)
			local nl = col:FindFirstChild("Tile_NEWLIFE")
			if nl then
				nl.Size = UDim2.new(1, 0, 0, 88)
			end
		end
		-- the smaller things: an icon over a short word each
		local more = make("Frame", { Name = "More", LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 12 }, col)
        local perRow=if narrow then 2 else 4
		make("UIGridLayout", { CellSize = UDim2.new(1 / perRow, -8, 0, 58), CellPadding = UDim2.fromOffset(7, 7), SortOrder = Enum.SortOrder.LayoutOrder }, more)
		local MORE = {
            {"SETTINGS","tab.menu",on.settings},
            {"ENDINGS","misc.star",on.endings},
            {"LEGACY","tab.light",on.legacy},
            {"INTRO","tab.lore",on.replay},
		}
		for i, m in MORE do
			local b = make("TextButton", { Name = "More_" .. m[1], LayoutOrder = i, BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = true, ZIndex = 13 }, more)
			corner(b, 10)
			local icon = emblem(m[2], 22, C.manaHi)
			if icon then
				icon.AnchorPoint = Vector2.new(0.5, 0)
				icon.Position = UDim2.new(0.5, 0, 0, 8)
				icon.ZIndex = 14
				icon.Parent = b
				for _, d in icon:GetDescendants() do
					if d:IsA("GuiObject") then
						d.ZIndex = 14
					end
				end
			end
			make("TextLabel", { Name = "Word", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -4, 0, 16), BackgroundTransparency = 1, Text = m[1], TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 14 }, b)
			sounds(b, "open")
			b.Activated:Connect(function()
				if m[3] then
					m[3]()
				end
			end)
		end
		-- your Hunter on the right (a narrow screen: in a strip at the top of the column)
		preview = podium(if narrow then col else f, narrow)
		if env.look then
			preview.set(env.look)
		end
		local edit = if narrow
			then make("TextButton", { Name = "EditLook", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -6), Size = UDim2.fromOffset(120, 44), BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.15, Text = "EDIT LOOK", TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 13 }, preview.frame)
			else make("TextButton", { Name = "EditLook", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, 49), Size = UDim2.fromOffset(150, 44), BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.15, Text = "EDIT LOOK", TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 15, ZIndex = 13 }, f)
		corner(edit, 22)
		stroke(edit, C.mana, 0.4)
		sounds(edit, "open")
		edit.Activated:Connect(function()
			if on.character then
				on.character()
			end
		end)
		-- (with room for it beside the tiles, a first-time player sees NEW LIFE open already)
		if not env.hasLife and not narrow then
			newLifePage()
		end
	end
	function handle.setLook(look: any, ap: any?)
		env.look = look
		env.ap = ap
		if preview then
			preview.set(look)
		end
	end
	function handle.hide()
		gui.Visible = false
	end
	function handle.showAgain()
		gui.Visible = true
	end
	function handle.destroy()
		alive = false
		conn:Disconnect()
		gui:Destroy()
	end

	play.Activated:Connect(handle.menu)
 do
		for _, l in letters do
			l.TextTransparency = 0
			pcall(function()
				l.MaxVisibleGraphemes = -1
			end)
		end
		handle.menu()
	end
	local keyConn
	keyConn = UserInputService.InputBegan:Connect(function(input, processed)
		if not alive or menuFrame then
			keyConn:Disconnect()
			return
		end
		if not processed and (input.UserInputType == Enum.UserInputType.Keyboard or input.UserInputType == Enum.UserInputType.Gamepad1) then
			handle.menu()
		end
	end)
	return handle
end

return TitleMenu
