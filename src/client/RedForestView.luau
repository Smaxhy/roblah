--[[
	THE RED GATE'S FOREST ON THIS SCREEN (client; server/HunterLive/RedForest says what happens).
	The light itself is client/WorldLight's (Hunter/WorldMoods.redForest). Here:
	  warmth    a slim bar under the boss's bar, only while you are losing it (the character's
	            Warmth attribute, 0 to 100); frost creeps in from the edges of the screen with it
	  snow      falling round the camera, thick and driven in a blizzard
	  cues      { fx = "redForest", cue, at, dir? }: what you hear and see of what is out there.
	            howl, roar, horn, snap, steps (tracks in the snow), hush (every sound stops),
	            tree, light, douse, beacon, arrows, blizzard, turn, open, dawn
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local View = {}
local ICE = Color3.fromRGB(196, 230, 255) -- art: the forest itself
local st: any = { on = false }

local function level(): string
	local ok, l = pcall(function()
		return (require(script.Parent:FindFirstChild("Graphics") :: any) :: any).applied
	end)
	return if ok and type(l) == "string" then l else "high"
end
local function make(kind: string, props: any, parent: Instance?): any
	local i: any = Instance.new(kind)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local function build(gui: any)
	if st.ui and st.ui.Parent then
		return
	end
	local ui = make("Frame", { Name = "RedForest", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, gui)
	st.ui = ui
	st.edges = {}
	for i, e in { { UDim2.fromScale(0, 0), UDim2.fromScale(0.2, 1), 0 }, { UDim2.fromScale(0.8, 0), UDim2.fromScale(0.2, 1), 180 }, { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.24), 90 }, { UDim2.fromScale(0, 0.76), UDim2.fromScale(1, 0.24), 270 } } do
		local f = make("Frame", { Name = "Frost" .. i, Position = e[1], Size = e[2], BackgroundColor3 = ICE, BorderSizePixel = 0, BackgroundTransparency = 1, ZIndex = 2 }, ui)
		make("UIGradient", { Rotation = e[3], Transparency = NumberSequence.new(0, 1) }, f)
		st.edges[i] = f
	end
	-- (the interface's own colours and type, when it is there)
	local Theme: any = nil
	pcall(function()
		Theme = require((script.Parent :: any).UI.Theme)
	end)
	local bar = make("Frame", { Name = "Warmth", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(200, 22), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, ui)
	local word = make("TextLabel", { Name = "Word", Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Text = "WARMTH", TextSize = 12, TextColor3 = ICE, TextStrokeTransparency = 0.6, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, bar)
	if Theme and Theme.fonts and Theme.fonts.uiMedium then
		word.FontFace = Theme.fonts.uiMedium
	else
		word.Font = Enum.Font.GothamBold
	end
	local back = make("Frame", { Name = "Track", Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = if Theme then Theme.colors.shade else Color3.new(), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 3 }, bar)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, back)
	local fill = make("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = if Theme then Theme.tint.orange else ICE, BorderSizePixel = 0, ZIndex = 4 }, back)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	st.bar, st.word, st.fill = bar, word, fill
	pcall(function()
		st.card = (require((script.Parent :: any).WorkBoards) :: any).cardUp
	end)
	st.cold, st.warm = if Theme then Theme.tint.blue else ICE, fill.BackgroundColor3
end

local function snow(on: boolean, storm: boolean?)
	if not on then
		if st.cloud then
			st.cloud:Destroy()
			st.cloud = nil
		end
		return
	end
	if not st.cloud then
		local p = make("Part", { Name = "SnowCloud", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 1, Size = Vector3.new(110, 1, 110) })
		local e = make("ParticleEmitter", {
			Name = "Snow", Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(236, 244, 255)), -- art: the forest itself
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.25), NumberSequenceKeypoint.new(0.85, 0.35), NumberSequenceKeypoint.new(1, 1) }),
			EmissionDirection = Enum.NormalId.Bottom, Lifetime = NumberRange.new(3, 5), SpreadAngle = Vector2.new(20, 20), LightInfluence = 0.3, LightEmission = 0.4,
		}, p)
		st.flakes = e
		p.Parent = Workspace.CurrentCamera or Workspace
		st.cloud = p
	end
	local k = ({ low = 0.3, medium = 0.65 })[level()] or 1
	st.flakes.Rate = (if storm then 260 else 70) * k
	st.flakes.Speed = if storm then NumberRange.new(30, 46) else NumberRange.new(7, 11)
	st.flakes.Size = NumberSequence.new(if storm then 0.42 else 0.3)
	st.flakes.Acceleration = if storm then Vector3.new(46, 0, 18) else Vector3.new(2, 0, 0)
end

-- tracks in the snow: they lead to whoever made them
local function tracks(at: Vector3, dir: Vector3)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
	local side = Vector3.new(flat.Z, 0, -flat.X)
	for i = 0, 8 do
		local p = at - flat * 24 + flat * (i * 6) + side * (if i % 2 == 0 then 1.1 else -1.1)
		local hit = nil
		pcall(function()
			hit = Workspace:Raycast(p + Vector3.new(0, 14, 0), Vector3.new(0, -40, 0))
		end)
		if hit then
			local f = make("Part", { Name = "Track", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Size = Vector3.new(1.3, 0.08, 2.4), Color = Color3.fromRGB(104, 124, 164), Material = Enum.Material.SmoothPlastic, Transparency = 0.35 }) -- art: the forest itself
			make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, f) -- (a print in the snow is round, not a tile)
			f.CFrame = CFrame.lookAt(hit.Position + Vector3.new(0, 0.05, 0), hit.Position + Vector3.new(0, 0.05, 0) + flat)
			f.Parent = Workspace.CurrentCamera or Workspace
			TweenService:Create(f, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 14), { Transparency = 1 }):Play()
			task.delay(21, function()
				f:Destroy()
			end)
		end
	end
end

local SOUND: { [string]: any } = {
	howl = { { "monster.beast.aggro", 0.9, 0.7 }, { "golem.roar", 0.4, 1.7 } },
	roar = { { "boss.roar", 1, 0.85 } },
	horn = { { "bell.ring", 0.9, 0.42 } },
	snap = { { "wood.smack", 0.9, 1 } },
	tree = { { "wood.smack", 1, 0.55 }, { "gate.break", 0.35, 1.3 } },
	light = { { "fire.whoosh", 0.8, 1 } },
	beacon = { { "fire.whoosh", 1, 0.7 }, { "bell.ring", 0.7, 0.6 } },
	arrows = { { "bow.release", 0.8, 1 }, { "blade.swish", 0.6, 1.2 } },
	leap = { { "blade.swish", 0.5, 0.7 } },
	land = { { "cine.roar", 0.4, 0.8 } },
	blizzard = { { "wind.big", 1, 0.9 } },
	turn = { { "gate.red", 1, 0.9 } },
	open = { { "gate.break", 1, 0.8 } },
	dawn = { { "wind.burst", 0.7, 1 } },
}
function View.cue(d: any, sound: any)
	local at = if type(d.at) == "table" then Vector3.new(d.at[1], d.at[2], d.at[3]) else nil
	for _, s in SOUND[d.cue] or {} do
		if sound(s[1], at, s[2], s[3]) then
			break
		end
	end
	local Fx: any = nil
	pcall(function()
		Fx = require((script.Parent :: any).CombatFx)
	end)
	if d.cue == "steps" and at then
		tracks(at, if type(d.dir) == "table" then Vector3.new(d.dir[1], 0, d.dir[3]) else Vector3.zAxis)
	elseif d.cue == "hush" then
		st.hush = os.clock() + 5
	elseif d.cue == "turn" and st.ui then
		-- (one breath of red over the screen, and it is gone)
		local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(190, 26, 30), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 1 }, st.ui) -- art: the forest itself
		TweenService:Create(f, TweenInfo.new(1.4), { BackgroundTransparency = 1 }):Play()
		task.delay(1.5, function()
			f:Destroy()
		end)
	elseif Fx and at and d.cue == "open" then
		pcall(Fx.debris, at, 14, Color3.fromRGB(96, 100, 114), 22, 2.4) -- art: the forest itself
		pcall(Fx.groundRing, at - Vector3.new(0, 7, 0), ICE, 26, { dust = true })
	elseif Fx and at and (d.cue == "tree" or d.cue == "land") then
		pcall(Fx.groundRing, at + Vector3.new(0, 0.3, 0), Color3.fromRGB(230, 240, 252), 12, { dust = true }) -- art: the forest itself
	end
end

local function place()
	local cam = Workspace.CurrentCamera
	local size = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	if st.size == size then
		return
	end
	st.size = size
	local y = 134
	pcall(function()
		local r = (require((script.Parent :: any).HudSlots) :: any).reserved(size.X, size.Y, true)
		y = r.bar.y + r.bar.h + 6
	end)
	st.bar.Position = UDim2.new(0.5, 0, 0, y)
	st.bar.Size = UDim2.fromOffset(if size.X < 700 then 150 else 200, 22)
end

-- the dungeon's own view (nil once you are out): is it this forest, and is there a storm
function View.dungeon(gui: any, d: any)
	local on = type(d) == "table" and d.theme == "redforest" and d.light ~= nil
	if on then
		build(gui)
	end
	st.on = on
	if st.ui then
		st.ui.Visible = on
	end
	local storm = on and type(d.forest) == "table" and (d.forest.storm or d.forest.last) and true or false
	if on ~= st.was or storm ~= st.storm then
		st.was, st.storm = on, storm
		snow(on and d.light ~= "dawn", storm)
	end
	-- (its own sky goes along with the camera, until the morning comes)
	local night = on and d.light ~= "dawn" and d.light ~= "turn"
	if night and not st.sky then
		local ok, model, parts = pcall(function()
			local RS = game:GetService("ReplicatedStorage")
			return (require(RS:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("RedSky")) :: any).build(Workspace.CurrentCamera or Workspace, Vector3.zero)
		end)
		if ok then
			st.sky, st.skyParts, st.skyAt = model, parts, nil
		end
	elseif not night and st.sky then
		st.sky:Destroy()
		st.sky, st.skyParts = nil, nil
	end
	if on and not st.step then
		st.step = RunService.Heartbeat:Connect(function(dt)
			if not st.on then
				st.step:Disconnect()
				st.step = nil
				return
			end
			local cam = Workspace.CurrentCamera
			if st.cloud and cam then
				st.cloud.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 26, 0) + (if st.storm then Vector3.new(-26, 0, -10) else Vector3.zero))
			end
			if st.sky and cam then
				local eye = Vector3.new(cam.CFrame.Position.X, 0, cam.CFrame.Position.Z)
				if not st.skyAt or (st.skyAt - eye).Magnitude > 3 then
					st.skyAt = eye
					local base = CFrame.new(eye + Vector3.new(0, -90, 0))
					for _, q in st.skyParts do
						q[1].CFrame = base * q[2]
					end
				end
			end
			place()
			local ch = Players.LocalPlayer and Players.LocalPlayer.Character
			local w = ch and tonumber(ch:GetAttribute("Warmth")) or 100
			st.shown = (st.shown or 100) + (w - (st.shown or 100)) * math.min(1, dt * 6)
			local s = st.shown
			-- (it waits for the card with the rules, which stands there, unless the cold is close)
			st.bar.Visible = s < 97 and not (s >= 30 and st.card and st.card())
			st.fill.Size = UDim2.fromScale(math.clamp(s / 100, 0, 1), 1)
			st.fill.BackgroundColor3 = st.cold:Lerp(st.warm, math.clamp((s - 15) / 45, 0, 1))
			st.word.Text = if s < 3 then "FREEZING: FIND A FIRE" elseif s < 30 then "WARMTH: FIND A FIRE" else "WARMTH"
			local cold = math.clamp((45 - s) / 45, 0, 1)
			for _, f in st.edges do
				f.BackgroundTransparency = 1 - cold * 0.42
			end
		end)
	end
end

return View
