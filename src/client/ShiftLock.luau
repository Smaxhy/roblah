--[[
	THE GAME'S OWN SHIFT LOCK (BitLeveling, client). Roblox's shift lock is tied to the Shift key,
	which this game uses for the dash, and its key can't be changed. So Roblox's is switched off
	(Player.DevEnableMouseLock = false) and this one does the same job on a key the player picks
	(Controls > Shift lock, Left Alt at first):

	  on a computer   the mouse is locked to the middle of the screen and turns the camera; the
	                  Hunter faces where the camera looks; the camera sits over the right shoulder
	                  (client/PlayerCamera slides it there and keeps it out of walls)
	  on a phone      a small SHIFT LOCK button on the right does the same: the Hunter faces where the
	                  camera looks and the camera sits over the shoulder

	It lets go by itself while a cutscene plays, a menu covers the screen, the Roblox menu is open
	or a text box is being typed in, and comes back after. A lock-on (Tab) decides where the Hunter
	faces while it holds a target.

		ShiftLock.start({ menuOpen = function() -> boolean })
		ShiftLock.toggle() / ShiftLock.set(on) / ShiftLock.isOn()
		ShiftLock.setEnabled(on)          the Controls option: off means the key does nothing
		ShiftLock.step(dt, camera, character, blocked, hasTarget) -> shoulder (studs wanted)
		ShiftLock.release()               walking ended: everything back as it was
		ShiftLock.onChange = function(on) the HUD's hint
]]

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local ShiftLock = {}

ShiftLock.SHOULDER = 1.75 -- studs to the right of the Hunter
ShiftLock.SHOULDER_TOUCH = 1.1

local st = { on = false, enabled = true, holding = false, turned = false, started = false, button = nil :: any, gui = nil :: any }
ShiftLock.st = st
local opts: any = {}

local function touchOnly(): boolean
	local ok, yes = pcall(function()
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end)
	return ok and yes == true
end

local function paintButton()
	local b = st.button
	if not b then
		return
	end
	b.BackgroundColor3 = if st.on then Theme.colors.accent else Theme.tint.panel
	b.TextColor3 = if st.on then Theme.colors.onAccent else Theme.tint.sub
	b.Text = "SHIFT\nLOCK" -- (the fight has a LOCK of its own, on a target; this one is blue while it's on)
end

function ShiftLock.isOn(): boolean
	return st.on and st.enabled
end
function ShiftLock.set(on: boolean)
	on = on == true and st.enabled
	if on == st.on then
		return
	end
	st.on = on
	paintButton()
	if ShiftLock.onChange then
		pcall(ShiftLock.onChange, on)
	end
end
function ShiftLock.toggle()
	ShiftLock.set(not st.on)
end
function ShiftLock.setEnabled(on: boolean)
	st.enabled = on ~= false
	if not st.enabled then
		ShiftLock.set(false)
	end
	if st.button then
		st.button.Visible = st.enabled and st.walking == true
	end
end

-- the mouse and the Hunter's own turning, back as Roblox has them
local function letGo(character: Model?)
	if st.holding then
		st.holding = false
		pcall(function()
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end)
	end
	if st.turned then
		st.turned = false
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function()
				hum.AutoRotate = true
			end)
		end
	end
end

-- every frame, after Roblox's camera (client/PlayerCamera calls it): how far the camera should
-- sit to the right
function ShiftLock.step(dt: number, camera: Camera?, character: Model?, blocked: boolean?, hasTarget: boolean?): number
	st.walking = true
	-- (not over a scene's picture: it stood in the middle of the last blow)
	-- (nor over what a Gate gave you, or the plate while you're down: opts.away)
	local away = blocked == true
	if not away and st.button and opts.away then
		local ok, yes = pcall(opts.away)
		away = ok and yes == true
	end
	local show = st.enabled and not away
	if st.button and st.button.Visible ~= show then
		st.button.Visible = show
	end
	if not (st.on and st.enabled) then
		letGo(character)
		return 0
	end
	local busy = blocked == true
	if not busy and opts.menuOpen then
		local ok, open = pcall(opts.menuOpen)
		busy = ok and open == true
	end
	if not busy then
		pcall(function()
			busy = UserInputService:GetFocusedTextBox() ~= nil
		end)
	end
	if busy or not camera or not character then
		letGo(character)
		return 0
	end
	local touch = touchOnly()
	if not touch then
		-- (set each frame: Roblox's camera puts the mouse back to free on its own update)
		st.holding = true
		pcall(function()
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end)
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and root:FindFirstChild("FlightFacing") then
		st.turned=false
	elseif hum and root and not hasTarget then
		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.05 then
			st.turned = true
			pcall(function()
				hum.AutoRotate = false
				local want = CFrame.new(root.Position) * CFrame.Angles(0, math.atan2(-flat.X, -flat.Z), 0)
				root.CFrame = root.CFrame:Lerp(want, math.min(1, dt * 22))
			end)
		end
	elseif st.turned and hasTarget then
		-- (the lock-on turns the Hunter now: client/HunterLive)
		st.turned = false
	end
	return if touch then ShiftLock.SHOULDER_TOUCH else ShiftLock.SHOULDER
end

function ShiftLock.release()
	st.walking = false
	local p = Players.LocalPlayer
	letGo(p and p.Character)
	if st.button then
		st.button.Visible = false
	end
end

function ShiftLock.start(o: any?)
	for k, v in o or {} do
		opts[k] = v
	end
	if st.started then
		return
	end
	st.started = true
	local player = Players.LocalPlayer
	-- (Roblox's own shift lock off: its key is Shift, which is the dash here)
	pcall(function()
		player.DevEnableMouseLock = false
	end)
	-- the phone's button
	pcall(function()
		if not touchOnly() then
			return
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "ShiftLockGui"
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 42
		local b = Instance.new("TextButton")
		b.Name = "ShiftLockButton"
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -12, 0.36, -46)
		b.Size = UDim2.fromOffset(58, 44)
		b.BackgroundTransparency = 0.06
		b.AutoButtonColor = true
		b.Font = Enum.Font.GothamBold
		b.TextSize = 12
		b.Visible = false
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = b
		b.Parent = gui
		b.Activated:Connect(ShiftLock.toggle)
		st.button, st.gui = b, gui
		paintButton()
		gui.Parent = player:WaitForChild("PlayerGui")
	end)
end

return ShiftLock
