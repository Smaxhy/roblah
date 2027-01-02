--[[
	THE FIGHT'S CONTROLS (BitLeveling): one action table, three ways in (docs/GUI_RESEARCH.md,
	decisions 18 to 22). Touch has its own buttons on the HUD (client/UI/CombatHud.luau); this
	module is the keyboard, the mouse and the controller, and it says which input the player is
	using so the HUD can show the right binds.

	  Action       Keyboard and mouse                              Controller
	  attack       left click                                      RB
	  heavy        right click (a click, not a drag; at once with the mouse locked)   RT
	  dash         Left Shift                                      B
	  dodge roll   C                                               LT + A
	  awakened form (client/Movement's own key)                    LT + D-pad up
	  ride         (Settings > Controls)                           LT + D-pad left
	  my life      N (out of the city, back to your life)          LT + D-pad right
	  sprint       Left Ctrl (held, or a toggle)                   L3
	  shift lock   Left Alt
	  block        F (held)                                        LB (held)
	  potion       X                                               D-pad up
	  lock         Tab, or middle click                            R3
	  moves        Q E R T, and G                                  LT + X Y B RB, and LT + RT
	  help, skills H, K
	  the bag      B (what you carry and own)
	  strings      the menu (what your weapon's clicks can do)       LT + D-pad down
	  the long game J (a controller: the View button)
	The keyboard's keys are the player's own (Hunter/Controls, client/Binds: Settings > Controls);
	the ones above are what a new player starts with.
	Jumping, moving and the camera are Roblox's own, on every input: Space still jumps, and a
	right click held and dragged still turns the camera.

		CombatInput.start({
			active = function() -> boolean,        only while walking the city or in a dungeon
			onAction = function(action, data),     "attack" "heavy" "dash" "dodge" "block" { on } "potion"
			                                       "sprint" { on } or { toggle } "shiftlock" "lock"
			                                       "skill" { slot } "help" "loadout" "progress" "bag"
			                                       (fly, form and upgrade: client/Movement)
			onInput = function(kind),              "keys" | "pad" | "touch", when it changes
			promptOpen = function() -> boolean,    E belongs to a ProximityPrompt while one shows
			picking = function() -> boolean,       three cards are up (UI/PowerPick): 1, 2, 3 or the
			onPick = function(i) -> boolean,       controller's cross take one, before anything else
			stringOpen = function() -> boolean,    in the middle of a string: a right click strikes before it is
			                                       let go, and no key opens a panel
			onSwallowed = function(input),         a left click the GUI took (to find a layer eating clicks)
		})
		CombatInput.kind() -> "keys" | "pad" | "touch"
		CombatInput.step(dt)                       every frame (a held left click becomes a heavy blow)
]]

local UserInputService = game:GetService("UserInputService")

local CombatInput = {}

local HOLD = 0.4 -- how long a held attack takes to become the heavy one
local CLICK = 0.35 -- a right click is a click if it's shorter than this and barely moves
local QUICK = 0.2 -- (a click this short may carry some of the hand's swing along)
local BEAT = 0.12 -- in a string the heavy doesn't wait for the button to come up: held this long and still is enough
local DRAG = 12 -- (pixels the mouse may move in it: past that you are turning the camera)
local kind = "keys"
local opts: any = nil
local leftHeld: number? = nil
local rightDown: any = nil
local padLayer = false
local guardUp = false -- the guard was raised from here (so letting go lowers it, and only then)

-- (the player's own keys: client/Binds, changed in Settings > Controls)
local bindsMod: any = nil
function CombatInput.useBinds(mod: any)
	bindsMod = mod
end
local function binds(): any
	if not bindsMod then
		bindsMod = require((script.Parent :: any).Binds)
	end
	return bindsMod
end
local sprintHeld = false
-- with LT held, these are the moves
local SKILL_ID = { Q = "skillQ", E = "skillE", R = "skillR", T = "skillT", G = "skillG" }
local PAD_SLOT = { ButtonX = "Q", ButtonY = "E", ButtonB = "R", ButtonR1 = "T", ButtonR2 = "G" }
-- ...and what else a controller has no button left for
local PAD_ACT = { ButtonA = "dodge", DPadUp = "form", DPadLeft = "mount", DPadDown = "strings", DPadRight = "life", ButtonL3 = "raise", ButtonR3 = "heir" }

-- which of three cards a key means (a Gate's powers: UI/PowerPick)
local PICK = { One = 1, Two = 2, Three = 3, KeypadOne = 1, KeypadTwo = 2, KeypadThree = 3, DPadLeft = 1, DPadUp = 2, DPadRight = 3 }
local pickedAt = -10
-- (client/Movement asks: the controller's cross also flies)
function CombatInput.picks(): boolean
	return os.clock() - pickedAt < 0.15 or (opts ~= nil and opts.picking ~= nil and opts.picking() == true)
end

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

-- what each bound action does when its key goes down
local KEY_ACTION: { [string]: (any, string) -> () } = {}
local function skill(slot: string)
	return function(Binds: any, keyName: string)
		-- (the interact key on a skill's key: while a prompt is up, the press is the prompt's)
		if keyName == Binds.keyName("interact") and opts.promptOpen and opts.promptOpen() then
			return
		end
		act("skill", { slot = slot })
	end
end
KEY_ACTION.skillQ, KEY_ACTION.skillE, KEY_ACTION.skillR, KEY_ACTION.skillT, KEY_ACTION.skillG = skill("Q"), skill("E"), skill("R"), skill("T"), skill("G")
function KEY_ACTION.sprint(Binds: any)
	-- (held: runs while the key is down; toggle: one press starts it, the next stops it)
	if Binds.opt("sprintMode") == "toggle" then
		act("sprint", { toggle = true })
	else
		sprintHeld = true
		act("sprint", { on = true })
	end
end
function KEY_ACTION.dash()
	act("dash")
end
function KEY_ACTION.dodge()
	act("dodge")
end
function KEY_ACTION.block()
	guardUp = true
	act("block", { on = true })
end
-- (fly, the awakened form and the class upgrade listen for their own keys: client/Movement)
for _, id in { "potion", "lock", "help", "menu", "map", "loadout", "bag", "progress", "shiftlock", "mount", "strings", "life", "raise", "host", "barrow" } do
	KEY_ACTION[id] = function()
		act(id, if id == "life" or id == "help" then { key = true } else nil)
	end
end

-- (an heir's: a tap uses it, held it goes on to the next. Its key coming up is told too)
function KEY_ACTION.heir()
	act("heir", { on = true })
end

-- what fights, and what opens a panel over the fight
local FIGHT_KEYS = { dash = true, dodge = true, block = true, lock = true, potion = true, form = true, raise = true, host = true, heir = true, skillQ = true, skillE = true, skillR = true, skillT = true, skillG = true }
local PANEL_KEYS = { strings = true, barrow = true, loadout = true, progress = true, bag = true, map = true, help = true }
CombatInput.PANEL_KEYS = PANEL_KEYS
local function mouseLocked(): boolean
	local ok, yes = pcall(function()
		return UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
	end)
	return ok and yes == true
end
local function movedBy(input: any)
	if rightDown and input.UserInputType == Enum.UserInputType.MouseMovement and input.Delta then
		rightDown.moved += math.abs(input.Delta.X) + math.abs(input.Delta.Y)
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
	local midString = opts.stringOpen ~= nil and opts.stringOpen() == true
	local name = if typeof(key) == "EnumItem" then key.Name else ""
	if PICK[name] and not padLayer and opts.onPick and opts.onPick(PICK[name]) then
		pickedAt = os.clock()
		return
	end
	-- the controller
	if key == Enum.KeyCode.ButtonL2 then
		padLayer = true
	elseif padLayer and PAD_SLOT[name] then
		act("skill", { slot = PAD_SLOT[name] })
	elseif padLayer and PAD_ACT[name] then
		act(PAD_ACT[name], if PAD_ACT[name] == "heir" then { on = true } else nil)
	elseif key == Enum.KeyCode.ButtonR1 then
		act("attack")
	elseif key == Enum.KeyCode.ButtonR2 then
		act("heavy")
	elseif key == Enum.KeyCode.ButtonB then
		act("dash")
	elseif key == Enum.KeyCode.ButtonL1 then
		guardUp = true
		act("block", { on = true })
	elseif key == Enum.KeyCode.DPadUp then
		act("potion")
	elseif key == Enum.KeyCode.DPadRight then
		act("menu")
	elseif key == Enum.KeyCode.ButtonR3 then
		act("lock")
	-- the mouse
	elseif t == Enum.UserInputType.MouseButton1 then
        leftHeld=nil
		act("attack")
	elseif t == Enum.UserInputType.MouseButton2 then
		-- (with the mouse locked the camera turns without a button, so the press is always a blow)
		if mouseLocked() then
			rightDown = nil
			act("heavy")
		else
			rightDown = { t = os.clock(), moved = 0 }
		end
	elseif t == Enum.UserInputType.MouseButton3 then
		act("lock")
	-- the keyboard: whatever the player bound to this key (client/Binds; Controls in the menu)
	elseif key == Enum.KeyCode.ButtonL3 then
		act("sprint", { on = true })
	elseif key == Enum.KeyCode.ButtonSelect then
		act("progress")
	elseif t == Enum.UserInputType.Keyboard then
		local Binds = binds()
		if Binds.capturing then
			return -- (a key is being picked in Settings > Controls)
		end
		local ids = Binds.actions(name)
		-- (a key that fights as well as opens something only fights while a fight is on; and in the
		-- middle of a string nothing opens at all, but for the menu itself)
		local fights = false
		for _, id in ids do
			fights = fights or FIGHT_KEYS[id] == true
		end
		for _, id in ids do
			if PANEL_KEYS[id] and (midString or fights) then
				continue
			end
			if KEY_ACTION[id] then
				KEY_ACTION[id](Binds, name)
			end
		end
	end
end

local function ended(input: any)
	if not opts then
		return
	end
	local key, t = input.KeyCode, input.UserInputType
	local Binds = binds()
	-- (a held move is loosed by letting its key go: server/HunterLive/Plays)
	local padName = if typeof(key) == "EnumItem" then key.Name else ""
	if padLayer and PAD_SLOT[padName] then
		act("skillUp", { slot = PAD_SLOT[padName] })
	else
		for slot, id in SKILL_ID do
			if Binds.isKey(id, input) then
				act("skillUp", { slot = slot })
			end
		end
	end
	if key == Enum.KeyCode.ButtonR3 or Binds.isKey("heir", input) then
		act("heir", { on = false })
	end
	if key == Enum.KeyCode.ButtonL3 or (sprintHeld and Binds.isKey("sprint", input)) then
		sprintHeld = false
		act("sprint", { on = false })
	end
	if key == Enum.KeyCode.ButtonL2 then
		padLayer = false
	elseif key == Enum.KeyCode.ButtonL1 or Binds.isKey("block", input) then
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
			-- a click, not a drag: the drag is the camera's. (While the button is down Roblox holds the
			-- mouse in its place, so what it moved is added up as it goes: InputChanged)
			local held = os.clock() - down.t
			if held < CLICK and down.moved < (if held < QUICK then DRAG * 3 else DRAG) then
				act("heavy")
			end
		end
	end
end

-- every hand off every key: the window lost its focus (Alt+Tab with the guard up), or Roblox's own menu
-- opened. The keys' own "let go" never comes then, and the guard or the run stayed on
function CombatInput.letGo()
	leftHeld, rightDown, padLayer = nil, nil, false
	if guardUp then
		guardUp = false
		act("block", { on = false })
	end
	if sprintHeld then
		sprintHeld = false
		act("sprint", { on = false })
	end
	for slot in SKILL_ID do
		act("skillUp", { slot = slot })
	end
end
-- a new body with the keys still down (up again, or through a Gate's door): it runs and guards as they do
function CombatInput.again()
	if sprintHeld then
		act("sprint", { on = true })
	end
	if guardUp then
		act("block", { on = true })
	end
end

function CombatInput.step(dt: number)
	if rightDown and rightDown.moved < DRAG and os.clock() - rightDown.t >= BEAT and opts and opts.active() and opts.stringOpen and opts.stringOpen() == true then
		rightDown = nil
		act("heavy")
	end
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
	on("WindowFocusReleased", CombatInput.letGo)
	pcall(function()
		game:GetService("GuiService").MenuOpened:Connect(CombatInput.letGo)
	end)
	on("InputChanged", movedBy)
	-- (connected last: the fight's own key handler)
	on("InputBegan", began)
end

return CombatInput
