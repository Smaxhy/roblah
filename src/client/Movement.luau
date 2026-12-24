--[[
	MOVEMENT past walking (the client side of server/HunterLive/Upgrades), and the UPGRADE prompt.

	  - FLIGHT over the walked city: the server sets the character's CanFly (Hunter Level 250 or
	    the SS+ class upgrade, never inside a Gate) and FlySpeed. V (or the FLY button on a phone)
	    takes off and lands; the move keys or the stick steer, the camera's tilt climbs and dives,
	    Space climbs and Y sinks. Leaving the city or entering a Gate lands you at once.
	  - A SUMMONER'S MOUNT: a move with `mount` sets the character's Mounted attribute for its
	    duration; every client draws a plain placeholder beast under that rider (the server gives
	    the speed). The rider sits higher while it lasts.
	  - THE UPGRADED FORM: Z (FORM on a phone) asks the server (hwForm) for an upgraded Hunter's
	    awakened mode; while the character's UpForm attribute is set, a faint shell is drawn
	    round it (a stand-in for the art pass's aura)
	  - THE UPGRADE PROMPT: hidden until the server says the ladder is ready ({ ladder = view }
	    on Remotes.HunterLive, or hwLadder), then a pill at the top of the screen; it, and the U key
	    at any time, open UI/LadderPanel. A class upgrade ({ upgraded = ... }) shows a banner, and
	    the "classUp" effect a plain ring where it happened.

	Dashes and dodges going further with the upgrades is client/HunterLive's dash (DashMul).
	Visuals here are simple stand-ins; the look belongs to the art pass.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Movement = {}

local SkyEdge: any = require(script.Parent:WaitForChild("SkyEdge") :: ModuleScript)
local CEILING = 700 -- (studs above where you took off: over the highest peak round the city, not into space)
local ELEMENT_TINT = {
	fire = Color3.fromRGB(255, 150, 80),
	frost = Color3.fromRGB(160, 230, 255),
	lightning = Color3.fromRGB(240, 235, 120),
	venom = Color3.fromRGB(150, 230, 110),
	holy = Color3.fromRGB(255, 230, 150),
	life = Color3.fromRGB(150, 240, 170),
	void = Color3.fromRGB(180, 130, 255),
	water = Color3.fromRGB(110, 190, 255),
	wind = Color3.fromRGB(150, 245, 200),
	earth = Color3.fromRGB(210, 170, 110),
	sound = Color3.fromRGB(240, 200, 255),
	mana = Color3.fromRGB(120, 180, 255),
	physical = Color3.fromRGB(220, 225, 235),
}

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

local function v3(t: any): Vector3?
	if typeof(t) == "Vector3" then
		return t
	end
	if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then
		return Vector3.new(t[1], t[2], t[3])
	end
	return nil
end

-- ── the mount: a plain blocky beast welded under the rider ─────────────────────
local RAISE = 2.4 -- (the rider's HipHeight while mounted)
local function buildMount(ch: Model, kind: string): Model?
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local model = make("Model", { Name = "Mount" })
	local coat = if string.find(kind, "stag") then Color3.fromRGB(226, 222, 210) else Color3.fromRGB(120, 110, 100)
	local trim = Color3.fromRGB(196, 168, 98)
	local function piece(name: string, size: Vector3, offset: CFrame, color: Color3)
		local p = make("Part", {
			Name = name,
			Size = size,
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			Anchored = false,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Massless = true,
			CastShadow = true,
			CFrame = root.CFrame * offset,
		}, model)
		make("WeldConstraint", { Part0 = root, Part1 = p }, p)
		return p
	end
	-- (offsets from the root, which sits RAISE higher while mounted)
	piece("Body", Vector3.new(2.2, 1.8, 4.6), CFrame.new(0, -2.7, 0.2), coat)
	piece("Neck", Vector3.new(1.1, 2.0, 1.1), CFrame.new(0, -1.5, -2.1) * CFrame.Angles(math.rad(-25), 0, 0), coat)
	piece("Head", Vector3.new(1.1, 1.0, 1.8), CFrame.new(0, -0.6, -2.9), coat)
	piece("Saddle", Vector3.new(2.3, 0.3, 1.6), CFrame.new(0, -1.75, 0.3), trim)
	for _, x in { -0.75, 0.75 } do
		for _, z in { -1.6, 1.9 } do
			piece("Leg", Vector3.new(0.5, 2.0, 0.5), CFrame.new(x, -4.55, z), coat)
		end
	end
	if string.find(kind, "stag") then
		for _, side in { -1, 1 } do
			piece("Antler", Vector3.new(0.18, 1.6, 0.18), CFrame.new(side * 0.45, 0.4, -2.8) * CFrame.Angles(0, 0, math.rad(side * -28)), trim)
			piece("Tine", Vector3.new(0.14, 0.8, 0.14), CFrame.new(side * 0.85, 0.7, -2.55) * CFrame.Angles(math.rad(-30), 0, math.rad(side * -55)), trim)
		end
	end
	model.Parent = ch
	return model
end

-- Pure flight controls. A manual climb overrides aim pitch and never reverses
-- when the player backs up. Only the forward stick component follows the camera.
function Movement.intent(move,look,lift,speed)
    local V=Vector3.new
    local flat=V(move.X,0,move.Z)
    local face=V(look.X,0,look.Z)
    local input=math.min(1,flat.Magnitude)
    if input>.001 then flat=flat.Unit*input end
    if lift~=0 then
        local target=flat+V(0,lift*.89,0)
        return target*(speed/math.max(1,target.Magnitude))
    end
    if input<.025 or face.Magnitude<.001 then return flat*speed end
    local forward=math.max(0,flat:Dot(face.Unit))
    local vertical=math.clamp((math.abs(look.Y)-.09)/.91,0,1)
    vertical*=math.sign(look.Y)
    local target=flat+face.Unit*(forward*(math.sqrt(math.max(0,1-vertical*vertical))-1))+V(0,forward*vertical,0)
    return target*speed
end
function Movement.descent(distance,speed)
    return -math.min(math.clamp(speed*.81,28,82),math.max(3,(distance-3)*3.8))
end

function Movement.start(opts: any?)
	local o = opts or {}
	local player = Players.LocalPlayer
	local Shared = ReplicatedStorage:WaitForChild("LifeSim")
	local Remotes = Shared:WaitForChild("Remotes")
	local Request = Remotes:WaitForChild("Request") :: RemoteFunction
	local Event = Remotes:WaitForChild("HunterLive", 30) :: RemoteEvent?
	if not Event then
		return -- not a BitLeveling server
	end
	-- (client/Net: a time limit, and asked again when the server was busy with another question)
	local call = (require(script.Parent:WaitForChild("Net")) :: any).caller(Request)

	local gui = make("ScreenGui", { Name = "MovementGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 39, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	local function toast(text: string, color: Color3?)
		-- (one notice stack for the whole game: UI/Alerts. This label is only the fallback.)
		local sent = pcall(function()
			local A = require(script.Parent:WaitForChild("UI"):WaitForChild("Alerts")) :: any
			A.push(text, { level = A.level(color), key = "move|" .. text })
		end)
		if sent then
			return
		end
		local old = gui:FindFirstChild("MoveToast")
		if old then
			old:Destroy()
		end
		local l = make("TextLabel", {
			Name = "MoveToast",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 104),
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Theme.colors.panel,
			BackgroundTransparency = 0.15,
			Text = text,
			TextColor3 = color or Theme.colors.text,
			FontFace = Theme.fonts.display,
			TextSize = 14,
			ZIndex = 5,
		}, gui)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, l)
		make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, l)
		make("UISizeConstraint", { MaxSize = Vector2.new(560, 120) }, l)
		task.delay(4, function()
			if l.Parent then
				l:Destroy()
			end
		end)
	end

	-- ── the UPGRADE prompt ──
	local ladder: any = nil
	local pill = make("TextButton", {
		Name = "UpgradePrompt",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 62),
		Size = UDim2.fromOffset(0, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.colors.panel,
		AutoButtonColor = true,
		Text = "UPGRADE",
		TextColor3 = Theme.colors.text,
		FontFace = Theme.fonts.display,
		TextSize = 14,
		Visible = false,
		ZIndex = 4,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, pill)
	make("UIStroke", { Color = Theme.colors.accent, Thickness = 1.2, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
	make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, pill)
	-- (inside a Gate, a trial's too, it is put away: it sat over the boss's and the target's bar)
	local function inGate(): boolean
		local ch = player.Character
		return ch ~= nil and ch:GetAttribute("Dungeon") ~= nil
	end
	local function paintPill()
		local ready = type(ladder) == "table" and ladder.ready == true
		Movement.ready = ready -- (UI/FirstTips: the first class trial, said once)
		pill.Visible = ready and not inGate()
		if ready then
			-- (a phone's row of pills is short: client/HudSlots)
			local short = false
			pcall(function()
				short = (require(script.Parent:WaitForChild("HudSlots")) :: any).compact()
			end)
			pill.Text = (if short then "UP " else "UPGRADE ") .. tostring(ladder.nextMark or "")
			pill.TextSize = if short then 13 else 14
		end
	end
	Movement.paintPill = paintPill
	task.spawn(function()
		while gui.Parent do
			task.wait(0.4)
			if pill.Visible ~= (type(ladder) == "table" and ladder.ready == true and not inGate()) then
				paintPill()
			end
		end
	end)
	local Panel: any = nil
	local function openPanel(host: Instance?)
		if not Panel then
			local ok, mod = pcall(function()
				return require(script.Parent:WaitForChild("UI"):WaitForChild("LadderPanel"))
			end)
			if not ok then
				warn("[BitLeveling] the class upgrade panel failed: " .. tostring(mod))
				return
			end
			Panel = mod
		end
		if Panel.isOpen() then
			Panel.close()
			return
		end
		-- (on the walk's own screen, beside the skill tree and the moves: client/UI/PageTabs)
		Panel.open(host or gui.Parent:FindFirstChild("HunterLiveGui") or gui, {
			call = call,
			toast = toast,
			onClose = function()
				local res = call("hwLadder")
				if res and res.ladder then
					ladder = res.ladder
					paintPill()
				end
			end,
			-- (the trial is a card in your life: straight there, not left standing in the city)
			onTree = function()
				local live = require(script.Parent:WaitForChild("HunterLive")) :: any
				if live.openTree then
					live.openTree()
				end
			end,
			onTrial = function()
				local live = require(script.Parent:WaitForChild("HunterLive")) :: any
				if live.goLife then
					live.goLife()
				end
			end,
		})
	end
	pill.Activated:Connect(function()
		openPanel() -- (not the press itself: it isn't a screen to open on)
	end)

	-- ── flight ──
	local flying: any = nil
	function Movement.isFlying(): boolean
		return flying ~= nil and flying ~= false
	end
	local up, down = false, false
	local flyButton = make("TextButton", {
		Name = "FlyButton",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.36, 0),
		Size = UDim2.fromOffset(66, 40),
		BackgroundColor3 = Theme.colors.panel,
		BackgroundTransparency = 0.06,
		AutoButtonColor = true,
		Text = "FLY",
		TextColor3 = Theme.colors.text,
		FontFace = Theme.fonts.display,
		TextSize = 14,
		Visible = false,
		ZIndex = 4,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, flyButton)
	local touchLift,held={},{}
    UserInputService.InputEnded:Connect(function(input) held[input]=nil end)
    UserInputService.WindowFocusReleased:Connect(function()
        table.clear(held)
        up,down=false,false
    end)
    for name,pos in {Climb={-12,-47},Dive={-12,47},Boost={-85,-47},Brake={-85,47}} do
        local b=flyButton:Clone()
        b.Name=name
        b.Text=string.upper(name)
        b.Position=UDim2.new(1,pos[1],.36,pos[2])
        b.Parent=gui
        touchLift[name]=b
        b.InputBegan:Connect(function(input)
            if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
                held[input]=name
            end
        end)
    end
    local function canFly(ch: Model?): boolean
		return ch ~= nil and ch:GetAttribute("HunterLive") == true and ch:GetAttribute("CanFly") == true and ch:GetAttribute("InGate") ~= true and ch:GetAttribute("Dungeon")==nil and not ch:GetAttribute("Arena")
	end
	local function land()
		local f = flying
		if not f then
			return
		end
		flying = nil
        table.clear(held)
        if f.stop then pcall(f.stop) end
        up,down=false,false
		for _, inst in f.parts do
			pcall(function()
				inst:Destroy()
			end)
		end
		pcall(function()
			if f.hum.Parent then
				f.hum.AutoRotate = true
			end
		end)
		flyButton.Text = "FLY"
	end
	local function takeOff()
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not ch or not hum or not root or root.Anchored or hum.SeatPart or hum.Health <= 0 or not canFly(ch) then
			return
		end
		land()
		local parts = {}
		local att = make("Attachment", { Name = "FlyAttachment" }, root)
		table.insert(parts, att)
		local lv = make("LinearVelocity", {
			Name = "Flight",
			Attachment0 = att,
			RelativeTo = Enum.ActuatorRelativeTo.World,
			VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
			VectorVelocity = Vector3.new(0, 12, 0),
			MaxForce = 1e7,
		}, root)
		table.insert(parts, lv)
		local ao = make("AlignOrientation", {
			Name = "FlightFacing",
			Attachment0 = att,
			Mode = Enum.OrientationAlignmentMode.OneAttachment,
			MaxTorque = 1e7,
			Responsiveness = 28,
			CFrame = root.CFrame.Rotation,
		}, root)
		table.insert(parts, ao)
				flying = { hum = hum, root = root, lv = lv, ao = ao, parts = parts, base = root.Position.Y, launch=.26, clearance=math.max(3,hum.HipHeight+root.Size.Y*.5) }
		local tint=ELEMENT_TINT[tostring(ch:GetAttribute("Element") or "")] or Color3.fromRGB(149,224,255)
        require(script.Parent.Slipstream)(flying,ch,gui,tint)
        hum.AutoRotate = false
		flyButton.Text = "LAND"
	end
	local function inScene()
        return Workspace.CurrentCamera and Workspace.CurrentCamera.CameraType==Enum.CameraType.Scriptable
    end
    local function toggleFly()
        if inScene() then return end
		if flying then
            flying.landing=not flying.landing
            flying.launch=0
            flyButton.Text=if flying.landing then "CANCEL" else "LAND"
		else
			local ch = player.Character
			if canFly(ch) then
				takeOff()
			elseif ch and ch:GetAttribute("HunterLive") == true then
				toast(if ch:GetAttribute("Arena") then "Land before an arena fight." elseif ch:GetAttribute("InGate") == true or ch:GetAttribute("Dungeon")~=nil then "You can't fly inside a Gate." else "Flight comes at Hunter Level 250, or with the SS+ upgrade.")
			end
		end
	end
	flyButton.Activated:Connect(toggleFly)

	RunService.RenderStepped:Connect(function(dt)
		local ch = player.Character
		local touch = UserInputService.TouchEnabled
		flyButton.Visible = touch and canFly(ch) and not inScene()
        for _,b in touchLift do b.Visible=flyButton.Visible and flying~=nil end
		local f = flying
		if not f then
			return
		end
		if not ch or not canFly(ch) or f.root.Parent~=ch or f.hum.Parent~=ch or f.hum.Health <= 0 or f.hum.SeatPart or not f.lv.Parent or not f.ao.Parent then
			land()
			return
		end
		if f.root.Anchored or inScene() then
            table.clear(held)
            up,down=false,false
            f.lv.VectorVelocity=Vector3.zero
            f.power,f.surge=0,false
            f.ao.Enabled=false
            for _,obj in f.parts do if obj:IsA("Trail") then obj.Enabled=false end end
            if f.meter then f.meter.Visible=false end
            return
        end
        f.hum.AutoRotate=false
        if f.meter then f.meter.Visible=true end
        f.ao.Enabled=true
        local speed = math.clamp(tonumber(ch:GetAttribute("FlySpeed")) or 46, 10, 120)
		local move = f.hum.MoveDirection
		local cam = Workspace.CurrentCamera
		local look = if cam then cam.CFrame.LookVector else Vector3.new(0, 0, -1)
		local active={}
        for _,action in held do active[action]=true end
        for action,b in touchLift do b.BackgroundTransparency=if active[action] then .45 else .06 end
        local lift=(if up or active.Climb then 1 else 0)-(if down or active.Dive then 1 else 0)
        if f.landing and (lift>0 or active.Brake) then
            f.landing=false
            flyButton.Text="LAND"
        end
        f.braking=active.Brake
        f.boost=active.Boost
        local vel=Movement.intent(move,look,lift,speed)
        f.launch=math.max(0,f.launch-dt)
        if f.landing then
            local distance=f.probe()
            if distance and distance<=f.clearance+.75 then
                f.touchdown=true
                land()
                return
            end
            if f.root.Position.Y < Workspace.FallenPartsDestroyHeight+40 then
                f.landing=false
                flyButton.Text="LAND"
                vel=Vector3.new(0,speed,0)
            else
                vel=move*(speed*.25)+Vector3.new(0,Movement.descent((distance or 200)-f.clearance+3,speed),0)
            end
        elseif f.braking then
            vel=Vector3.zero
        elseif f.launch>0 and lift==0 then
            vel=Vector3.new(vel.X,math.max(vel.Y,22),vel.Z)
        end
        if f.root.Position.Y > f.base + CEILING and vel.Y > 0 then
			vel = Vector3.new(vel.X, 0, vel.Z)
		end
		local v=f.glide(dt,vel,speed)
        if f.root.Position.Y>f.base+CEILING then v=Vector3.new(v.X,math.min(v.Y,0),v.Z) end
        -- (out over the mountains or the open sea: turned back gently, never a wall: client/SkyEdge)
        v=SkyEdge.turn(f.root.Position,v,speed)
        f.lv.VectorVelocity=v
        local power=math.clamp(v.Magnitude/speed,0,1)
        for _,obj in f.parts do
            if obj:IsA("Trail") then obj.Enabled=power>.25 obj.Lifetime=.1+.32*power end
        end
		local flat = Vector3.new(look.X, 0, look.Z)
		if move.Magnitude > 0.05 then
			flat = Vector3.new(move.X, 0, move.Z)
		end
		if flat.Magnitude > 0.05 then
			local turn=f.root.CFrame.RightVector:Dot(flat.Unit)
            local pitch=math.atan2(v.Y,math.max(18,Vector3.new(v.X,0,v.Z).Magnitude))
            local bank=(f.bank or 0)*math.exp(-dt*8)+math.clamp(-turn*1.22,-.86,.86)*power*(1-math.exp(-dt*8))
            f.bank=bank
            f.ao.CFrame=CFrame.lookAt(Vector3.zero,flat.Unit)*CFrame.Angles(pitch*.65-power*(if f.landing then .12 elseif f.surge then 1.03 else .75),0,bank)
		end
	end)

	-- ── the upgraded form (an upgraded Hunter's awakened mode: Z, or FORM on a phone) ──
	local formBusy = false
	local function goForm()
		local ch = player.Character
		if formBusy or not ch or ch:GetAttribute("HunterLive") ~= true then
			return
		end
		formBusy = true
		local res = call("hwForm")
		formBusy = false
		if res then
			toast(res.toast or res.error or "", if res.ok then Color3.fromRGB(255, 214, 120) else nil)
		end
	end
	local formButton = make("TextButton", {
		Name = "FormButton",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -85, 0.36, 0),
		Size = UDim2.fromOffset(66, 40),
		BackgroundColor3 = Theme.colors.panel,
		BackgroundTransparency = 0.06,
		AutoButtonColor = true,
		Text = "FORM",
		TextColor3 = Theme.colors.text,
		FontFace = Theme.fonts.display,
		TextSize = 14,
		Visible = false,
		ZIndex = 4,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, formButton)
	Movement.form = goForm -- (a controller's LT + D-pad up: client/CombatInput)
	formButton.Activated:Connect(goForm)
	RunService.Heartbeat:Connect(function()
		local ch = player.Character
		local touch = UserInputService.TouchEnabled
		formButton.Visible = touch and ch ~= nil and ch:GetAttribute("HunterLive") == true and (tonumber(ch:GetAttribute("UpTier")) or 0) > 0
	end)

	-- ── the keys ──
	local function midFight(): boolean
		local ch = Players.LocalPlayer.Character
		return ch ~= nil and (tonumber(ch:GetAttribute("CombatUntil")) or 0) > workspace:GetServerTimeNow()
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local key = input.KeyCode
		-- (the player's own keys: Settings > Controls; V, Z and U at first)
		local name = if typeof(key) == "EnumItem" then key.Name else ""
		local Binds = nil
		pcall(function()
			Binds = require(script.Parent:FindFirstChild("Binds") :: any)
		end)
		if Binds and Binds.capturing then return end
        local function is(id: string, default: string): boolean
			return name == (if Binds then Binds.keyName(id) else default)
		end
		if is("fly", "V") or key == Enum.KeyCode.DPadLeft then
			toggleFly()
		elseif is("form", "Z") then
			task.spawn(goForm)
		elseif is("upgrade", "U") then
			-- (never out of the middle of a fight: client/CombatInput keeps the rest of the panels shut)
			if not midFight() then
				openPanel()
			end
		elseif key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonA then
			up = true
		elseif key == Enum.KeyCode.Y or key == Enum.KeyCode.DPadDown then
			down = true
        elseif flying and key==Enum.KeyCode.N then
            held[input]="Brake"
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local key = input.KeyCode
		if key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonA then
			up = false
		elseif key == Enum.KeyCode.Y or key == Enum.KeyCode.DPadDown then
			down = false
		end
	end)

	-- ── mounts (everyone's, drawn here) ──
	local mounts: { [Model]: Model } = {}
	local function seeMount(ch: Model)
		local kind = ch:GetAttribute("Mounted")
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local had = mounts[ch]
		if kind and not had then
			local m = buildMount(ch, tostring(kind))
			if m then
				mounts[ch] = m
				if ch == player.Character and hum then
					hum.HipHeight += RAISE
				end
			end
		elseif not kind and had then
			mounts[ch] = nil
			pcall(function()
				had:Destroy()
			end)
			if ch == player.Character and hum then
				hum.HipHeight = math.max(0, hum.HipHeight - RAISE)
			end
		end
	end
	-- (the upgraded form's stand-in look: a faint shell round the body while UpForm is set)
	local function seeForm(ch: Model)
		local t = tonumber(ch:GetAttribute("UpForm"))
		-- (a Monarch's own form, where it has one: client/ReignFx)
		if (require(script.Parent.ReignFx) :: any).form(ch, t) then
			return
		end
		local old = ch:FindFirstChild("UpFormShell")
		if not t and old then
			old:Destroy()
		elseif t and not old then
			local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root then
				return
			end
			local tint = ELEMENT_TINT[tostring(ch:GetAttribute("Element") or "")] or Color3.fromRGB(120, 170, 255)
			local shell = make("Part", {
				Name = "UpFormShell",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(6.2, 3.4 + t * 0.4, 3.4 + t * 0.4),
				CFrame = root.CFrame * CFrame.Angles(0, 0, math.rad(90)),
				Color = tint,
				Material = Enum.Material.ForceField,
				Transparency = 0.2,
				Anchored = false,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				Massless = true,
				CastShadow = false,
			})
			make("WeldConstraint", { Part0 = root, Part1 = shell }, shell)
			make("PointLight", { Color = tint, Brightness = 0.6, Range = 8 + t * 2 }, shell)
			shell.Parent = ch
		end
	end
	local function watchCharacter(ch: Model)
		seeMount(ch)
		seeForm(ch)
		ch:GetAttributeChangedSignal("Mounted"):Connect(function()
			seeMount(ch)
		end)
		ch:GetAttributeChangedSignal("UpForm"):Connect(function()
			seeForm(ch)
		end)
		ch.AncestryChanged:Connect(function()
			if not ch.Parent then
				mounts[ch] = nil
			end
		end)
	end
	local function watchPlayer(p: Player)
		if p.Character then
			task.spawn(watchCharacter, p.Character)
		end
		p.CharacterAdded:Connect(function(ch)
			if p == player then
				land()
			end
			watchCharacter(ch)
		end)
	end
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end
	Players.PlayerAdded:Connect(watchPlayer)

	-- ── what the server says ──
	local function ring(at: Vector3, color: Color3, size: number)
		local p = make("Part", {
			Name = "ClassUpRing",
			Shape = Enum.PartType.Cylinder,
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.SmoothPlastic,
			Color = color,
			Transparency = 0.45,
			Size = Vector3.new(0.3, 4, 4),
			CFrame = CFrame.new(at - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		}, Workspace)
		TweenService:Create(p, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, size, size), Transparency = 1 }):Play()
		Debris:AddItem(p, 1.2)
	end
	Event.OnClientEvent:Connect(function(d)
		if type(d) ~= "table" then
			return
		end
		if type(d.ladder) == "table" then
			ladder = d.ladder
			paintPill()
		end
		if type(d.upgraded) == "table" then
			-- (one of the four moments that may take the middle of the screen: client/Notices)
			pcall(function()
				local ui = script.Parent:WaitForChild("UI")
				require(ui:WaitForChild("Moments")).play(gui, {
					kind = "class", kicker = "Class upgrade " .. tostring(d.upgraded.mark or ""), title = tostring(d.upgraded.title or ""), sub = d.upgraded.line, color = Theme.colors.accentHi, hold = 3, zIndex = 120, sound = "rankUp",
					badge = function(px)
						return (require(ui:WaitForChild("Emblem")) :: any).make("tab.ranks", px, Theme.colors.accentHi)
					end,
				})
			end)
			if Panel and Panel.isOpen() then
				Panel.close()
			end
		end
		if d.fx=="crownChange" then
            local at=v3(d.at)
            local cam=Workspace.CurrentCamera
            if not at or not cam or (cam.CFrame.Position-at).Magnitude>170 then return end
            local tint=ELEMENT_TINT[d.element] or Color3.fromRGB(255,203,100)
            local audio=require(script.Parent.WorldSfx)
            audio.play("wind.suck",at,{volume=.52,pitch=1.25})
            ring(at,tint,19)
            for i=1,12 do
                local angle=CFrame.Angles(0,i*math.pi/6,0)
                local from=CFrame.new(at)*angle*CFrame.new(0,-2,6)
                local dest=CFrame.new(at)*angle*CFrame.new(0,3.2,1.6)*CFrame.Angles(0,0,math.pi/4)
                local p=make("Part",{Name="CrownShard",Size=Vector3.new(.3,2,.3),CanTouch=false,CanQuery=false,CanCollide=false,CastShadow=false,Anchored=true,CFrame=from,Material=Enum.Material.Neon,Color=if i%2==0 then tint else Color3.fromRGB(255,234,162),Shape=Enum.PartType.CornerWedge},Workspace)
                do (require(script.Parent.FxShipped) :: any).dress(p) end
                TweenService:Create(p,TweenInfo.new(.46,Enum.EasingStyle.Quart),{CFrame=dest,Size=Vector3.new(.58,.58,.16)}):Play()
                task.delay(.63,function()
                    TweenService:Create(p,TweenInfo.new(.45),{CFrame=dest+Vector3.new(0,2,0),Transparency=1}):Play()
                end)
                Debris:AddItem(p,1.2)
            end
            task.delay(.41,function()
                local cue=if d.path=="wildheart" then "beast.growl" elseif d.path=="emberwright" then "wind.big" elseif d.path=="beastcaller" then "shield.bang" else "holy.chime"
                audio.play(cue,at,{volume=.68,pitch=.92})
                ring(at,tint,31)
            end)
        end
        if d.fx == "upForm" then
			local at = v3(d.at)
			if at then
				ring(at, ELEMENT_TINT[tostring(d.element or "")] or Color3.fromRGB(150, 200, 255), 16 + 6 * (tonumber(d.tier) or 1))
			end
		end
		if d.fx == "classUp" then
			local at = v3(d.at)
			if at then
				local tint = ELEMENT_TINT[tostring(d.element or "")] or Color3.fromRGB(150, 200, 255)
				-- yours: a short scene of it (client/Cinematics "classUp"; Settings > Cutscenes, a skip and
				-- a fight all apply); anybody else's, or with scenes off: the same rise where they stand
				local filmed = false
				if d.player == player.UserId then
					pcall(function()
						local Cine = require(script.Parent.Cinematics) :: any
						if Cine.mode() ~= "off" then
							filmed = Cine.play({ kind = "classUp", tier = d.tier, element = d.element, color = tint, title = d.sub, sub = "Your class has grown." }) == true
						end
					end)
				end
				if not filmed then
					local okR, drew = pcall(function()
						return (require(script.Parent.MoveBeats) :: any).rise(at - Vector3.new(0, 2.9, 0), { color = tint, element = d.element, tier = 3 + (tonumber(d.tier) or 1), wait = 0.5 })
					end)
					if not okR or not drew then
						ring(at, tint, 22 + 10 * (tonumber(d.tier) or 1))
						task.delay(0.25, ring, at, Color3.new(1, 1, 1):Lerp(tint, 0.5), 14 + 8 * (tonumber(d.tier) or 1))
					end
				end
			end
		end
	end)

	-- (the first look, once the life has started; then now and then, as the record changes off
	-- the remote: the life screens chart the sky too)
	task.spawn(function()
		task.wait(o.firstWait or 8)
		while gui.Parent do
			local res = call("hwLadder")
			if res and res.ladder then
				ladder = res.ladder
				paintPill()
			end
			task.wait(60)
		end
	end)
	Movement.openPanel = openPanel
	Movement.toggleFly = toggleFly
	return Movement
end

return Movement
