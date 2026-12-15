--[[
	THE FIGHT'S CONTROLS (BitLeveling): one action table, three ways in (docs/GUI_RESEARCH.md,
	decisions 18 to 22). Touch has its own buttons on the HUD (client/UI/CombatHud.luau); this
	module is the keyboard, the mouse and the controller, and it says which input the player is
	using so the HUD can show the right binds.

	  Action       Keyboard and mouse                              Controller
	  attack       left click                                      RB
	  heavy        right click (a click, not a drag), or hold left RT
	  dodge        Left Shift                                      B
	  block        F (held)                                        LB (held)
	  potion       X                                               D-pad up
	  lock         Tab, or middle click                            R3
	  moves        Q E R T, and G                                  LT + X Y B RB, and LT + RT
	  help, skills H, K
	  the bag      B (what you carry and own)
	  the long game J (a controller: the View button)
	Jumping, moving and the camera are Roblox's own, on every input: Space still jumps, and a
	right click held and dragged still turns the camera.

		CombatInput.start({
			active = function() -> boolean,        only while walking the city or in a dungeon
			onAction = function(action, data),     "attack" "heavy" "dodge" "block" { on } "potion"
			                                       "lock" "skill" { slot } "help" "loadout" "progress"
			onInput = function(kind),              "keys" | "pad" | "touch", when it changes
			promptOpen = function() -> boolean,    E belongs to a ProximityPrompt while one shows
			onSwallowed = function(input),         a left click the GUI took (to find a layer eating clicks)
		})
		CombatInput.kind() -> "keys" | "pad" | "touch"
		CombatInput.step(dt)                       every frame (a held left click becomes a heavy blow)
]]

local UserInputService = game:GetService("UserInputService")

local CombatInput = {}

local HOLD = 0.4 -- how long a held attack takes to become the heavy one
local CLICK = 0.3 -- a right click is a click if it's shorter than this and barely moves
local kind = "keys"
local opts: any = nil
local leftHeld: number? = nil
local rightDown: any = nil
local padLayer = false
local guardUp = false -- the guard was raised from here (so letting go lowers it, and only then)

-- (by the key's name: the same key is always the same word)
local KEY_SLOT = { Q = "Q", E = "E", R = "R", T = "T", G = "G" }
-- with LT held, these are the moves
local PAD_SLOT = { ButtonX = "Q", ButtonY = "E", ButtonB = "R", ButtonR1 = "T", ButtonR2 = "G" }

local function isPad(t: Enum.UserInputType): boolean
	return string.sub(t.Name, 1, 7) == "Gamepad"
end

-- which input the player is using now: Roblox's own answer when it has one (PreferredInput),
-- otherwise the last thing touched
local function detect(last: Enum.UserInputType?): string
	local ok, preferred = pcall(function()
		return (UserInputService :: any).PreferredInput
	end)
	if ok and typeof(preferred) == "EnumItem" then
		local name = preferred.Name
		if name == "Touch" then
			return "touch"
		elseif name == "Gamepad" then
			return "pad"
		elseif name == "KeyboardAndMouse" then
			return "keys"
		end
	end
	local t = last
	if not t then
		local okL, got = pcall(function()
			return UserInputService:GetLastInputType()
		end)
		t = if okL then got else nil
	end
	if t then
		if t == Enum.UserInputType.Touch then
			return "touch"
		elseif isPad(t) then
			return "pad"
		elseif t == Enum.UserInputType.Keyboard or string.sub(t.Name, 1, 5) == "Mouse" then
			return "keys"
		end
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "touch"
	end
	return "keys"
end

local function setKind(k: string)
	if k ~= kind then
		kind = k
		if opts and opts.onInput then
			opts.onInput(k)
		end
	end
end

function CombatInput.kind(): string
	return kind
end

local function act(action: string, data: any?)
	if opts and opts.onAction then
		opts.onAction(action, data)
	end
end

local function began(input: any, processed: boolean?)
	if not opts then
		return
	end
	if processed then
		-- (a left click the GUI took: the walk tells Studio's health block what took it, when
		-- it covers the screen, since that would eat every blow)
		if opts.onSwallowed and input.UserInputType == Enum.UserInputType.MouseButton1 and opts.active() then
			pcall(opts.onSwallowed, input)
		end
		return
	end
	if not opts.active() then
		return
	end
	local key, t = input.KeyCode, input.UserInputType
	local name = if typeof(key) == "EnumItem" then key.Name else ""
	-- the controller
	if key == Enum.KeyCode.ButtonL2 then
		padLayer = true
	elseif padLayer and PAD_SLOT[name] then
		act("skill", { slot = PAD_SLOT[name] })
	elseif key == Enum.KeyCode.ButtonR1 then
		act("attack")
	elseif key == Enum.KeyCode.ButtonR2 then
		act("heavy")
	elseif key == Enum.KeyCode.ButtonB then
		act("dodge")
	elseif key == Enum.KeyCode.ButtonL1 then
		guardUp = true
		act("block", { on = true })
	elseif key == Enum.KeyCode.DPadUp then
		act("potion")
	elseif key == Enum.KeyCode.ButtonR3 then
		act("lock")
	-- the mouse
	elseif t == Enum.UserInputType.MouseButton1 then
        leftHeld=nil
		act("attack")
	elseif t == Enum.UserInputType.MouseButton2 then
		local pos = input.Position
		rightDown = { t = os.clock(), x = if pos then pos.X else 0, y = if pos then pos.Y else 0 }
	elseif t == Enum.UserInputType.MouseButton3 then
		act("lock")
	-- the keyboard
	elseif t == Enum.UserInputType.Keyboard and KEY_SLOT[name] then
		-- (E also collects a crystal or opens a cache: while a prompt is up, E is the prompt's)
		if key == Enum.KeyCode.E and opts.promptOpen and opts.promptOpen() then
			return
		end
		act("skill", { slot = KEY_SLOT[name] })
    elseif key==Enum.KeyCode.LeftControl or key==Enum.KeyCode.ButtonL3 then
        act("sprint",{on=true})
	elseif key == Enum.KeyCode.LeftShift then
		act("dodge")
	elseif key == Enum.KeyCode.F then
		guardUp = true
		act("block", { on = true })
	elseif key == Enum.KeyCode.X then
		act("potion")
	elseif key == Enum.KeyCode.Tab then
		act("lock")
	elseif key == Enum.KeyCode.H then
		act("help")
	elseif key == Enum.KeyCode.K then
		act("loadout")
	elseif key == Enum.KeyCode.B then
		-- what you carry and own (the BAG)
		act("bag")
	elseif key == Enum.KeyCode.J or key == Enum.KeyCode.ButtonSelect then
		-- the long game: level, the constellation, mastery, titles (client/UI/ProgressionPanel)
		act("progress")
	end
end

local function ended(input: any)
	if not opts then
		return
	end
	local key, t = input.KeyCode, input.UserInputType
	if key==Enum.KeyCode.LeftControl or key==Enum.KeyCode.ButtonL3 then
        act("sprint",{on=false})
    elseif key == Enum.KeyCode.ButtonL2 then
		padLayer = false
	elseif key == Enum.KeyCode.F or key == Enum.KeyCode.ButtonL1 then
		-- (a guard that went up always comes down, walking or not)
		if guardUp then
			guardUp = false
			act("block", { on = false })
		end
	elseif t == Enum.UserInputType.MouseButton1 then
		leftHeld = nil
	elseif t == Enum.UserInputType.MouseButton2 then
		local down = rightDown
		rightDown = nil
		if down and opts.active() then
			local pos = input.Position
			local dx = (if pos then pos.X else 0) - down.x
			local dy = (if pos then pos.Y else 0) - down.y
			-- a click, not a drag: the drag is the camera's
			if os.clock() - down.t < CLICK and dx * dx + dy * dy < 36 then
				act("heavy")
			end
		end
	end
end

function CombatInput.step(dt: number)
	if leftHeld then
		leftHeld += dt
		if leftHeld >= HOLD then
			leftHeld = nil
			if opts and opts.active() then
				act("heavy")
			end
		end
	end
end

function CombatInput.start(o: any)
	opts = o
	kind = detect(nil)
	-- (every signal is asked for by name: a test's stand-in service may not have them all)
	local function on(name: string, fn: any)
		local ok, signal = pcall(function()
			return (UserInputService :: any)[name]
		end)
		if ok and signal then
			pcall(function()
				signal:Connect(fn)
			end)
		end
	end
	on("LastInputTypeChanged", function(t)
		setKind(detect(t))
	end)
	pcall(function()
		(UserInputService :: any):GetPropertyChangedSignal("PreferredInput"):Connect(function()
			setKind(detect(nil))
		end)
	end)
	on("InputEnded", ended)
	-- (connected last: the fight's own key handler)
	on("InputBegan", began)
end

return CombatInput
