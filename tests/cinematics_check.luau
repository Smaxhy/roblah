--[[
	THE LIVE CITY'S CUTSCENES AND THE PLAYER'S CAMERA (client/Cinematics, client/PlayerCamera),
	PLAYED ON REAL ROBLOX INSTANCE TYPES with the services stood in for:
		lune run tests/cinematics_check
		lune run tests/cinematics_check plain     only: no plain block, ball or board in any of them (tests/block_census)
	A fake clock drives it: every frame runs the render steps in Roblox's order round a stand-in
	for Roblox's own camera (behind your character, taking its heading from where the camera
	looks: as Roblox's does), and task.delay, tweens and the effects' animations run on it. The
	character and the boss are the game's own (Hunter/R6Rig, Hunter/Monsters); the Gate is drawn
	by the real client/GateVfx. A dungeon room is a box the camera's rays hit.
	  1. every kind the server sends (gateEnter, a Red one, bossIntro, a colossal one, midBoss,
	     gateCleared, gateFailed, gateOpen, worldBoss, eventStart with and without a place), the
	     two this client plays (a rank up, the duel's count-in) and an unknown kind play to the
	     end: letterbox, a title card with the right words, the HUD hidden and the controls held,
	     the camera scripted and moving; between 2 and 6 seconds; nothing warns
	  2. afterwards: the camera is Roblox's again (Custom, on your Humanoid, the field of view it
	     had), facing what it was about; the HUD and the controls are back; the screen, the lens
	     and the cutscene's world pieces are gone
	  3. skipping: any key but the ones you walk with, a click, a tap, B or Start (not A, not typing in chat, not in the
	     first moment); the key that skipped doesn't also act
	  4. the setting: Off plays nothing; Fights only plays the Gates' beats and not the city's;
	     Short plays each one faster (still 2 s or more)
	  5. two at once: the second waits and plays straight after (the camera never handed back in
	     between); the same one twice plays once; a boss's intro cuts in; one that waited past
	     its boss's hold is dropped, one with time left is cut to fit
	  6. the city's spectacles: nothing inside a Gate, the banner alone mid-fight
	  7. a broken director or cue never leaves the player stuck; your character respawning ends
	     a cutscene about you
	  8. the rank: a rise (the life's, or the character's) waits for the city and plays once
	  9. the player's camera: zoom limits by place (wide in the city, measured in a room, drawn
	     in smoothly), over the shoulder when locked on (put on after Roblox's camera, taken off
	     before), the lock's assist (and letting go when the player turns), a big boss tilts and
	     draws back, out of walls, the dodge's kick, the shake setting
	 10. client/HunterLive takes { fx = "cine" } off its remote and plays it, hiding its HUD
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V = roblox.Vector3.new
local CF = roblox.CFrame
local Enum = roblox.Enum

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		failures += 1
	end
end

-- ── what @lune/roblox leaves out, done the way Roblox does it ──
roblox.implementMethod("Model", "GetPivot", function(self)
	local pp = self.PrimaryPart
	if pp then
		return pp.CFrame
	end
	local first = self:FindFirstChildWhichIsA("BasePart", true)
	return if first then first.CFrame else CF.new()
end)
roblox.implementMethod("Model", "PivotTo", function(self, cf)
	local delta = cf * self:GetPivot():Inverse()
	for _, d in self:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = delta * d.CFrame
			-- (offline a part's Position is a value of its own: kept with its CFrame here, so
			-- client code that reads it, the live HUD's, finds it)
			d.Position = d.CFrame.Position
		end
	end
end)
for _, cls in { "Workspace", "WorldModel" } do
	roblox.implementMethod(cls, "BulkMoveTo", function(_, parts, cfs)
		for i, p in parts do
			p.CFrame = cfs[i]
		end
	end)
end
roblox.implementMethod("ParticleEmitter", "Emit", function() end)
-- (the clock server and clients share: client/HunterLive reads who is in a fight by it)
roblox.implementMethod("Workspace", "GetServerTimeNow", function()
	return os.clock()
end)
for _, cls in { "Part", "MeshPart", "WedgePart", "TrussPart", "CornerWedgePart" } do
	pcall(function()
		roblox.implementProperty(cls, "Position", function(self)
			return self.CFrame.Position
		end, function(self, v)
			self.CFrame = CF.new(v) * self.CFrame.Rotation
		end)
	end)
end
local stubSignal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
for _, cls in { "TextButton", "ImageButton", "TextBox" } do
	for _, ev in { "Activated", "MouseButton1Click", "MouseEnter", "MouseLeave", "FocusLost", "Focused", "InputBegan", "InputEnded", "InputChanged", "MouseButton1Down", "MouseButton1Up", "SelectionGained", "SelectionLost" } do
		pcall(function()
			roblox.implementProperty(cls, ev, function()
				return stubSignal
			end)
		end)
	end
end
-- (events nobody fires here: the live HUD connects to a few)
for _, ev in { "Changed", "AncestryChanged", "ChildAdded", "ChildRemoved", "DescendantAdded", "DescendantRemoving", "Destroying", "AttributeChanged" } do
	pcall(function()
		roblox.implementProperty("Instance", ev, function()
			return stubSignal
		end)
	end)
end
for _, ev in { "Died", "Running", "StateChanged", "HealthChanged" } do
	pcall(function()
		roblox.implementProperty("Humanoid", ev, function()
			return stubSignal
		end)
	end)
end
for _, m in { "GetPropertyChangedSignal", "GetAttributeChangedSignal" } do
	roblox.implementMethod("Instance", m, function()
		return stubSignal
	end)
end
-- the character's animations: tracks that keep their speed (the slow motion is checked on them)
local tracks = {}
roblox.implementMethod("Animator", "LoadAnimation", function()
	local t = { Speed = 1, Looped = false, IsPlaying = false }
	function t:Play()
		self.IsPlaying = true
	end
	function t:Stop()
		self.IsPlaying = false
	end
	function t:AdjustSpeed(s)
		self.Speed = s
	end
	table.insert(tracks, t)
	return t
end)
roblox.implementMethod("Animator", "GetPlayingAnimationTracks", function()
	return tracks
end)

-- ── the clock ──
local now = 0
local delayed = {}
local function schedule(at, fn, ...)
	table.insert(delayed, { at = at, fn = fn, args = table.pack(...) })
end
local function runDue()
	for _ = 1, 10000 do
		table.sort(delayed, function(a, b)
			return a.at < b.at
		end)
		local d = delayed[1]
		if not d or d.at > now then
			return
		end
		table.remove(delayed, 1)
		local ok, err = pcall(d.fn, table.unpack(d.args, 1, d.args.n))
		if not ok then
			print("    (a delayed task failed: " .. tostring(err) .. ")")
		end
	end
end
local function Signal()
	local list = {}
	local s = {}
	function s:Connect(fn)
		table.insert(list, fn)
		return { Connected = true, Disconnect = function()
			local i = table.find(list, fn)
			if i then
				table.remove(list, i)
			end
		end }
	end
	function s:Fire(...)
		for _, fn in table.clone(list) do
			fn(...)
		end
	end
	function s:count()
		return #list
	end
	return s
end
local renderSig, heartSig = Signal(), Signal()
local binds: { [string]: any } = {}
local RunService = {
	RenderStepped = renderSig, Heartbeat = heartSig, PreSimulation = heartSig, PreRender = renderSig,
	BindToRenderStep = function(_, name, prio, fn)
		binds[name] = { prio = prio, fn = fn, name = name }
	end,
	UnbindFromRenderStep = function(_, name)
		binds[name] = nil
	end,
	IsStudio = function()
		return false
	end,
}
local inputBegan, inputChanged = Signal(), Signal()
local UIS = setmetatable({ InputBegan = inputBegan, InputChanged = inputChanged, InputEnded = Signal(), LastInputTypeChanged = Signal(), TouchEnabled = false, KeyboardEnabled = true, MouseEnabled = true, GamepadEnabled = false, MouseBehavior = Enum.MouseBehavior.Default }, {
	__index = function(_, k)
		if k == "GetMouseLocation" then
			return function()
				return roblox.Vector2.new(0, 0)
			end
		end
		return nil
	end,
})
local TweenService = { Create = function(_, obj, info, goal)
	return {
		Play = function()
			schedule(now + ((info and info.Time) or 0), function()
				for k, v in goal do
					pcall(function()
						obj[k] = v
					end)
				end
			end)
		end,
		Cancel = function() end,
		Completed = stubSignal,
	}
end }
local Debris = { AddItem = function(_, obj, t)
	schedule(now + (t or 10), function()
		pcall(function()
			obj:Destroy()
		end)
	end)
end }
-- (threads really wait: task.wait yields until the clock passes it; a loop that never ends,
-- like the live HUD's refresh, just runs a step each time it comes round)
local threadErrors = {}
local function resume(co, ...)
	if coroutine.status(co) ~= "suspended" then
		return
	end
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(threadErrors, tostring(err))
	end
end
local taskStub = {
	delay = function(t, fn, ...)
		local co = if type(fn) == "thread" then fn else coroutine.create(fn)
		schedule(now + (tonumber(t) or 0), resume, co, ...)
		return co
	end,
	spawn = function(fn, ...)
		local co = if type(fn) == "thread" then fn else coroutine.create(fn)
		resume(co, ...)
		return co
	end,
	defer = function(fn, ...)
		local co = if type(fn) == "thread" then fn else coroutine.create(fn)
		schedule(now, resume, co, ...)
		return co
	end,
	wait = function(t)
		if not coroutine.isyieldable() then
			return 0
		end
		local co = coroutine.running()
		schedule(now + math.max(1 / 60, tonumber(t) or 0), resume, co)
		return coroutine.yield()
	end,
}

-- ── the place ──
local dm = I.new("DataModel")
local workspace = dm:GetService("Workspace")
local cam = I.new("Camera")
cam.Parent = workspace
workspace.CurrentCamera = cam
cam.ViewportSize = roblox.Vector2.new(1280, 720)
local lighting = dm:GetService("Lighting")
-- (offline, Lighting has no values until they're set)
lighting.ClockTime = 14
lighting.Brightness = 2
lighting.FogEnd = 100000
lighting.FogStart = 0
local playerGui = I.new("Folder")
playerGui.Name = "PlayerGui"
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local player: any = { UserId = 1, Name = "Tester", DisplayName = "Tester", Character = nil, CameraMaxZoomDistance = 128, CameraMinZoomDistance = 0.5, CharacterAdded = Signal() }
function player:FindFirstChildOfClass(cls)
	return if cls == "PlayerGui" then playerGui else nil
end
function player:FindFirstChild()
	return nil
end
function player:WaitForChild()
	return playerGui
end
local rival: any = { UserId = 2, Name = "Rival", DisplayName = "Rival", Character = nil }
local others = {}
local Players = { LocalPlayer = player, GetPlayers = function()
	local list = { player }
	for _, o in others do
		table.insert(list, o)
	end
	return list
end, GetPlayerByUserId = function(_, id)
	return if id == 1 then player else nil
end, PlayerAdded = Signal() }
local rs = { WaitForChild = function(_, name)
	return if name == "LifeSim" then shared else nil
end, FindFirstChild = function(_, name)
	return if name == "LifeSim" then shared else nil
end }
local services = {
	Players = Players, ReplicatedStorage = rs, RunService = RunService, TweenService = TweenService,
	UserInputService = UIS, Lighting = lighting, Workspace = workspace, Debris = Debris,
	ProximityPromptService = { PromptShown = Signal(), PromptHidden = Signal(), PromptTriggered = Signal() },
	StarterGui = { GetCoreGuiEnabled = function()
		return true
	end, SetCoreGuiEnabled = function() end },
	-- (who carries a tag, as in Roblox: the names over the monsters are kept apart by one)
	CollectionService = { GetTagged = function(_, tag)
		local out = {}
		for _, d in dm:GetDescendants() do
			if d:HasTag(tag) then
				table.insert(out, d)
			end
		end
		return out
	end },
}
local warnings = {}
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = CF,
	Color3 = roblox.Color3, Enum = Enum, Font = roblox.Font, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	Random = roblox.Random or nil,
	TweenInfo = { new = function(t)
		return { Time = t }
	end },
	RaycastParams = { new = function()
		return {}
	end },
	task = taskStub,
	game = { GetService = function(_, name)
		return services[name] or dm:GetService(name)
	end },
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	debug = setmetatable({ profilebegin = function() end, profileend = function() end }, { __index = debug }),
}
local PLAIN = process.args[1] == "plain"
local hook: any = { workspace = workspace }
if PLAIN then
	-- (who made each part, for the census)
	Loader.globals.Instance = setmetatable({ new = function(cls, parent)
		local p = if parent then I.new(cls, parent) else I.new(cls)
		if hook.onSet then
			hook.onSet(p, "new")
		end
		return p
	end }, { __index = I })
end
local census: any = nil
local beat = 0
if not roblox.Random then
	-- (a seeded stand-in, Roblox's Random's shape)
	Loader.globals.Random = { new = function(seed)
		local s = (seed or 1) % 2147483647
		local function nxt()
			s = (s * 1103515245 + 12345) % 2147483648
			return s / 2147483648
		end
		return {
			NextInteger = function(_, a, b)
				return a + math.floor(nxt() * (b - a + 1))
			end,
			NextNumber = function(_, a, b)
				return (a or 0) + nxt() * ((b or 1) - (a or 0))
			end,
			NextUnitVector = function()
				local v = V(nxt() - 0.5, nxt() - 0.5, nxt() - 0.5)
				return if v.Magnitude > 1e-6 then v.Unit else V(0, 1, 0)
			end,
		}
	end }
end

local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Cinematics = Loader.require(client.Cinematics)
local PlayerCamera = Loader.require(client.PlayerCamera)
local CombatFx = Loader.require(client.CombatFx)
local GateVfx = Loader.require(client.GateVfx)
local Kit = Loader.require(client.UI.Kit)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Looks = Loader.require(shared.Hunter.Looks)
local Monsters = Loader.require(shared.Hunter.Monsters)
local aim = Cinematics.aim
local fxRoot = I.new("Folder")
fxRoot.Name = "HunterLiveFx"
fxRoot.Parent = workspace
CombatFx.init({ root = fxRoot, me = 1 })

-- your character, a rival, a boss
local function rig(name: string, at: any): Model
	local m = R6Rig.build(Looks.DEFAULT, { name = name, rank = 4 })
	m:PivotTo(CF.new(at))
	m.Parent = workspace
	m:SetAttribute("Rank", 4)
	-- (offline, a Humanoid has no Health until it's given one)
	local h = m:FindFirstChildOfClass("Humanoid")
	h.MaxHealth = 100
	h.Health = 100
	h.CameraOffset = V(0, 0, 0)
	h.WalkSpeed = 16
	h.AutoRotate = true
	return m
end
local me = rig("Tester", V(0, 3, 0))
player.Character = me
local myHum = me:FindFirstChildOfClass("Humanoid")
local animator = myHum:FindFirstChildOfClass("Animator") or I.new("Animator")
animator.Parent = myHum
local myTrack = animator:LoadAnimation(I.new("Animation"))
myTrack:Play()
local boss = Monsters.build("warlord")
boss:PivotTo(boss:GetPivot() + V(0, 0, -50))
boss:SetAttribute("Boss", true)
do
	local h = boss:FindFirstChildOfClass("Humanoid")
	if h then
		h.MaxHealth = 1200
		h.Health = 1200
	end
end
boss:SetAttribute("Kind", "warlord")
boss.Parent = workspace
local bossBox = Cinematics.bounds(boss)
local models = { [boss] = true }

-- the world's rays: a dungeon room (a box), or the open city (the street alone)
local place = "room"
local ROOM = { x = 34, zMin = -110, zMax = 24, y = 32 }
local function castRoom(from, dir)
	local best = nil
	local function plane(axis: string, lo: number, hi: number)
		local f, d = from[axis], dir[axis]
		local t = nil
		if d > 1e-6 then
			t = (hi - f) / d
		elseif d < -1e-6 then
			t = (lo - f) / d
		end
		if t and t >= 0 and t <= 1 then
			best = math.min(best or math.huge, t * dir.Magnitude)
		end
	end
	if place == "room" then
		plane("X", -ROOM.x, ROOM.x)
		plane("Z", ROOM.zMin, ROOM.zMax)
		plane("Y", 0, ROOM.y)
	else
		plane("Y", 0, 1e9)
	end
	return best
end

local hudHidden, hudCalls = false, 0
local controlsOn = true
local where, busy = "dungeon", false
local settings: any = { cutscenes = "full" }
local walking = true
Cinematics.configure({
	root = fxRoot,
	clock = function()
		return now
	end,
	settings = function()
		return settings
	end,
	hud = function()
		hudHidden = true
		hudCalls += 1
		return function()
			hudHidden = false
		end
	end,
	controls = function(on)
		controlsOn = on
	end,
	walking = function()
		return walking
	end,
	where = function()
		return where
	end,
	busy = function()
		return busy
	end,
	models = function()
		return models
	end,
	cast = castRoom,
})

-- ── the frame: the render steps in Roblox's order round a stand-in for its camera ──
local zoom = 12
local function robloxCamera()
	if cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local focus = root.CFrame.Position + V(0, 1.5, 0)
	local z = math.clamp(zoom, player.CameraMinZoomDistance, player.CameraMaxZoomDistance)
	local look = cam.CFrame.LookVector
	cam.CFrame = aim(focus - look * z, focus)
	cam.Focus = CF.new(focus)
end
local function frame(dt: number)
	now += dt
	runDue()
	local list = { { prio = Enum.RenderPriority.Camera.Value, fn = robloxCamera, name = "~roblox" } }
	for _, b in binds do
		table.insert(list, b)
	end
	table.sort(list, function(a, b)
		if a.prio ~= b.prio then
			return a.prio < b.prio
		end
		return a.name < b.name
	end)
	for _, b in list do
		b.fn(dt)
	end
	renderSig:Fire(dt)
	CombatFx.stepJobs(dt)
	GateVfx.stepAll(dt)
	beat += 1
	if census and beat % 2 == 0 and (Cinematics.showing() or Cinematics.returning()) then
		local c = Cinematics.current()
		census.look((if c then c.kind .. (if c.data and c.data.tier then " " .. c.data.tier else "") else "after it") .. " (" .. place .. ")", dt * 2)
	end
end
if PLAIN then
	census = require("./block_census")(hook, function(d)
		local p = d
		while p and p ~= workspace do
			if p.ClassName == "Model" and (p:FindFirstChildOfClass("Humanoid") or p:FindFirstChild("Torso")) then
				return true
			end
			p = p.Parent
		end
		return false
	end)
end
local DT = 1 / 30
local function run(seconds: number, each: ((number) -> ())?)
	local t = 0
	while t < seconds - 1e-6 do
		frame(DT)
		t += DT
		if each then
			each(t)
		end
	end
end
-- the camera as the player had it: Roblox's, behind them, looking down the room
local function resetCamera()
	Cinematics.forget() -- (every scene is new again: whole, not its short self)
	Cinematics.abort()
	Cinematics.forget()
	run(0.2)
	cam.CameraType = Enum.CameraType.Custom
	cam.CameraSubject = myHum
	cam.FieldOfView = 70
	cam.CFrame = aim(V(0, 8, 12), V(0, 4, -10))
	me:PivotTo(CF.new(V(0, 3, 0)))
	run(0.1)
end
local function flatDot(a, b)
	local fa, fb = V(a.X, 0, a.Z), V(b.X, 0, b.Z)
	if fa.Magnitude < 1e-3 or fb.Magnitude < 1e-3 then
		return 0
	end
	return fa.Unit:Dot(fb.Unit)
end
local function warnCount(): number
	local n = 0
	for _, w in warnings do
		if string.find(w, "Cinematics", 1, true) or string.find(w, "PlayerCamera", 1, true) then
			n += 1
		end
	end
	return n
end

-- play one through, watching
local function playThrough(data: any, label: string, opts: any?)
	resetCamera()
	local w0 = warnCount()
	local camBefore = cam.CFrame
	local ok, why = Cinematics.play(data)
	local pause = 0
	while why == "waiting" and not Cinematics.showing() and pause < 1.5 do
		frame(DT) -- (its body is still on its way to this client: a few short looks for it)
		pause += DT
	end
	local seen = { bars = 0, titles = {}, hud = false, frozen = false, scripted = false, moved = 0, length = 0, card = nil, kinds = {}, handedBack = false, eyes = {} }
	local lastEye = cam.CFrame.Position
	local t = 0
	while (Cinematics.showing() or Cinematics.returning()) and t < 14 do
		frame(DT)
		t += DT
		Cinematics.watchdog(DT)
		local u = Cinematics.ui()
		local c = Cinematics.current()
		if c then
			seen.screenOnly = c.screenOnly
			seen.flash = math.max(seen.flash or 0, (u.flash and u.flash.alpha) or 0)
			seen.kinds[c.kind] = true
			seen.length = math.max(seen.length, c.length)
			seen.bars = math.max(seen.bars, u.bars or 0)
			seen.hud = seen.hud or hudHidden
			seen.frozen = seen.frozen or not controlsOn
			seen.scripted = seen.scripted or cam.CameraType == Enum.CameraType.Scriptable
			seen.moved += (cam.CFrame.Position - lastEye).Magnitude
			lastEye = cam.CFrame.Position
			if u.card and u.card.title then
				seen.titles[string.upper(tostring(u.card.title))] = true
				seen.card = seen.card or u.card
			end
			if t > 0.5 and #seen.eyes < 6 and math.floor(t * 2) ~= math.floor((t - DT) * 2) then
				table.insert(seen.eyes, cam.CFrame.Position)
			end
		end
	end
	seen.ended = t
	run(1.2)
	seen.warns = warnCount() - w0
	seen.ok, seen.why = ok, why
	seen.camBefore = camBefore
	local _ = label, opts
	return seen
end
local function restored(): (boolean, string)
	local u = Cinematics.ui()
	local bad = {}
	if cam.CameraType ~= Enum.CameraType.Custom then
		table.insert(bad, "camera type " .. tostring(cam.CameraType))
	end
	if cam.CameraSubject ~= myHum then
		table.insert(bad, "subject")
	end
	if math.abs(cam.FieldOfView - 70) > 0.5 then
		table.insert(bad, "fov " .. tostring(cam.FieldOfView))
	end
	if hudHidden then
		table.insert(bad, "HUD hidden")
	end
	if not controlsOn then
		table.insert(bad, "controls held")
	end
	if (u.bars or 0) > 0.002 then
		table.insert(bad, "bars " .. tostring(u.bars))
	end
	if u.enabled then
		table.insert(bad, "screen still up")
	end
	if u.grade and u.grade.on then
		table.insert(bad, "grade on")
	end
	if u.dof and u.dof.on then
		table.insert(bad, "depth of field on")
	end
	if (u.blur or 0) > 0.01 then
		table.insert(bad, "blur")
	end
	if Cinematics.active() or Cinematics.returning() then
		table.insert(bad, "still playing")
	end
	return #bad == 0, table.concat(bad, ", ")
end

print("1-2. every kind plays, and everything comes back")
local BOSS_AT = { bossBox.center.X, bossBox.center.Y, bossBox.center.Z }
local KINDS = {
	{ "gateEnter", { fx = "cine", kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "The Sunken Hall", sub = "A flooded crypt", rank = 3 }, "THE SUNKEN HALL", "room" },
	{ "gateEnter (Red)", { fx = "cine", kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "The Crimson Ward", sub = "Snowfield", rank = 4, red = true }, "THE CRIMSON WARD", "room" },
	{ "gateEnter (High-Danger)", { fx = "cine", kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "The Sunken Hall", sub = "A flooded crypt", rank = 3, danger = true }, "THE SUNKEN HALL", "room" },
	{ "doorCloses", { fx = "cine", kind = "doorCloses", at = { 0, 8.5, 8 }, look = { 0, 6, -40 }, title = "THE DOOR CLOSES", sub = "The Hollow Below", rank = 3, hold = 3 }, "THE DOOR CLOSES", "room", { 0, 3, -40 } },
	{ "bossIntro", { fx = "cine", kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", sub = "High Orc Warlord", rank = 3, monster = "warlord", scale = 1, hold = 3.5 }, "KARGASH", "room", BOSS_AT },
	{ "bossIntro (colossal)", { fx = "cine", kind = "bossIntro", at = { 0, 12, -60 }, look = { 0, 3, 0 }, title = "The Deep One", sub = "Old as the Gate", rank = 5, scale = 3, hold = 4 }, "THE DEEP ONE", "room" },
	{ "midBoss", { fx = "cine", kind = "midBoss", at = BOSS_AT, look = { 0, 3, 0 }, title = "Gate Keeper", sub = "Iron Sentinel", rank = 3, hold = 2.5 }, "GATE KEEPER", "room", BOSS_AT },
	{ "gateCleared", { fx = "cine", kind = "gateCleared", at = { 0, 3, -40 }, title = "The Sunken Hall", rank = 3 }, "GATE CLEARED", "room" },
	{ "gateFailed", { fx = "cine", kind = "gateFailed", at = { 0, 3, -40 }, title = "The Sunken Hall", rank = 3 }, "RAID FAILED", "room" },
	{ "gateOpen", { fx = "cine", kind = "gateOpen", at = { 60, 0, -80 }, rank = 2, title = "A Gate in Hongdae" }, "A GATE IN HONGDAE", "city" },
	{ "worldBoss", { fx = "cine", kind = "worldBoss", at = { -90, 0, -140 }, title = "The Stone Colossus", sub = "It walks toward the river", rank = 6, hold = 4.5, scale = 2 }, "THE STONE COLOSSUS", "city", { -90, 3, -140 } },
	{ "crowning (the first step)", { fx = "cine", kind = "crowning", tier = 1, class = "Warden", subclass = "Oath", title = "Oathkeeper", sub = "The shield that doesn't move", element = "light", color = { r = 1, g = 0.8, b = 0.4 }, at = { 0, 3, 0 }, seconds = 3 }, "OATHKEEPER", "city" },
	{ "crowning (the last)", { fx = "cine", kind = "crowning", tier = 3, title = "The Long Night", element = "shadow", color = { r = 120, g = 80, b = 255 }, seconds = 5 }, "THE LONG NIGHT", "city" },
	{ "an unknown kind", { fx = "cine", kind = "somethingNew", at = { 20, 0, -30 }, title = "Strange Lights", sub = "Over the river" }, "STRANGE LIGHTS", "city" },
}
local lengths = {}
for _, k in KINDS do
	local name, data, title, kindPlace, faceAt = k[1], k[2], k[3], k[4], k[5]
	place = kindPlace
	where = if kindPlace == "room" then "dungeon" else "city"
	local s = playThrough(data, name)
	lengths[name] = s.length
	local titlesSeen = {}
	for tt in s.titles do
		table.insert(titlesSeen, tt)
	end
	check(s.ok and (s.why == "playing" or s.why == "waiting"), string.format("%s plays (%s)", name, tostring(s.why)))
	local gate = data.kind == "gateEnter"
	local boss = data.kind == "bossIntro" or data.kind == "midBoss"
	if gate or s.screenOnly then
		-- (words only: a Gate's way in, and a boss that isn't on this client)
		check(s.screenOnly and not s.scripted and not s.frozen and not s.hud, "  words on the screen only: the camera, the controls and the HUD stay the player's")
		if gate then
			check((s.flash or 0) > 0.95, string.format("  the screen is black as you arrive and fades in (%.2f)", s.flash or 0))
		end
	else
		check(s.bars > 0.05 and s.hud and s.frozen and s.scripted and s.moved > 3, string.format("  letterboxed (%.2f), HUD hidden, controls held, the camera scripted and moving (%.0f studs)", s.bars, s.moved))
	end
	check(s.titles[string.upper(title)], string.format("  the card reads %q", title), table.concat(titlesSeen, " / "))
	local cap = Cinematics.MAX[data.kind] or Cinematics.MAX.other
	-- (a boss's own scenes are the only long ones: its way in, its change, its fall)
	local most = ({ bossIntro = 7, midBoss = 4.2, lastBlow = 3.1 })[data.kind] or 3
	check(cap <= most or place == "city", string.format("  no longer than %.1f s in a Gate", most), cap)
	check(s.length >= 1 and s.length <= cap + 1e-3 and s.ended <= cap + 1.2, string.format("  %.2f s long (%.1f at most), all over in %.2f s", s.length, cap, s.ended))
	local okR, why = restored()
	check(okR, "  everything is back afterwards", why)
	check(s.warns == 0, "  nothing warned", s.warns)
	if faceAt then
		local root = me:FindFirstChild("HumanoidRootPart")
		local to = V(faceAt[1], faceAt[2], faceAt[3]) - root.CFrame.Position
		check(flatDot(cam.CFrame.LookVector, to) > 0.8, string.format("  the camera comes back facing what it was about (%.2f)", flatDot(cam.CFrame.LookVector, to)))
	end
end
-- the world pieces go (a little after)
run(16)
local left = {}
for _, c in fxRoot:GetChildren() do
	if string.sub(c.Name, 1, 10) == "Cinematic_" then
		table.insert(left, c.Name)
	end
end
check(#left == 0, "every cutscene's world pieces are gone afterwards", table.concat(left, ", "))

print("8. (with 1-2) the client's own: the duel's count-in, a rank up")
do
	place, where = "room", "city"
	local foe = rig("Rival", V(0, 3, -36))
	rival.Character = foe
	table.insert(others, rival)
	resetCamera()
	Cinematics.duelInfo({ id = 4, state = "count", them = { name = "Rival", rank = 5 } })
	Cinematics.duelCount({ fx = "duelCount", n = 3 })
	local played = Cinematics.current()
	local plates, vs = nil, 0
	local t = 0
	while Cinematics.active() and t < 3 do
		frame(DT)
		t += DT
		local u = Cinematics.ui()
		if u.card and u.card.right then
			plates = u.card
			vs = math.max(vs, u.card.vs or 0)
		end
	end
	check(played and played.kind == "duel", "the duel's count-in plays: the camera between the two Hunters")
	check(plates and plates.right and plates.right.name == "Rival" and plates.left and plates.left.name == "Tester" and vs > 0.9, "  both name plates and VS show")
	check(t >= 2 and t <= 3, string.format("  it's over before the fight starts (%.2f s; the count is 3)", t))
	Cinematics.duelCount({ fx = "duelCount", n = 2 })
	check(not Cinematics.active(), "  the rest of the count doesn't start it again")
	run(1)
	check((restored()), "  and everything is back", select(2, restored()))
	-- cut by the fight starting
	resetCamera()
	run(8.5)
	Cinematics.duelCount({ fx = "duelCount", n = 3 })
	run(1)
	local was = Cinematics.active()
	Cinematics.cut("duel")
	check(was and not Cinematics.active(), "  \"duelGo\" cuts it")
	run(1)
	check((restored()), "  and everything is back after the cut", select(2, restored()))
	table.clear(others)
	foe:Destroy()
end
do
	-- a rank up: the life's rank rose while you were living it; it plays as you step out
	place, where = "city", "city"
	resetCamera()
	walking = false
	Cinematics.seeRank(3, { reset = true })
	Cinematics.lifeChanged({ id = 7, form = { id = "hunter_c" } }, { id = 7, form = { id = "hunter_b" } })
	check(not Cinematics.active() and Cinematics.pendingRank() ~= nil, "a rank that rose while you weren't walking waits")
	walking = true
	local s = playThrough({ kind = "rankUp", rank = 4, from = 3 }, "rankUp")
	local _ = s
	resetCamera()
	Cinematics.seeRank(3, { reset = true })
	Cinematics.seeRank(4)
	-- (the light is client/MoveBeats.rise where it can draw; the plain pillar only where it can't)
	local rose, Beats = 0, Loader.require(client.MoveBeats)
	local rise = Beats.rise
	Beats.rise = function(...)
		local ok = rise(...)
		rose += if ok == true then 1 else 0
		return ok
	end
	local cur = Cinematics.current()
	check(cur and cur.kind == "rankUp" and cur.data.rank == 4, "a rise plays the rank up as soon as you're in the city")
	-- (or, in the place made for it, your rank's own stone wakes: client/RiseScene)
	local card, t, pillar, stone = nil, 0, false, false
	while Cinematics.active() and t < 7 do
		frame(DT)
		t += DT
		local u = Cinematics.ui()
		card = card or (u.card and u.card.style == "badge" and u.card)
		for _, d in fxRoot:GetDescendants() do
			if d.Name == "Pillar" and d.Size.X > 20 then
				pillar = true
			end
			-- (a lit letter is drawn as light: client/FxShipped)
			if d.Name == "Letter" and (d.Material == Enum.Material.Neon or d:GetAttribute("Worn")) then
				stone = true
			end
		end
	end
	check(card and card.title == "B-RANK HUNTER" and card.kicker == "RE-AWAKENING", "  light rises round you (a pillar) and the B-rank badge forms", card and (tostring(card.kicker) .. " " .. tostring(card.title)))
	Beats.rise = rise
	check(stone or pillar or rose > 0, "  your rank's stone wakes, or light rises round you where there is no stone", rose)
	print("    (" .. (if stone then "in the place made for it" else "where you stand") .. ")")
	check(t >= 2 and t <= 6, string.format("  %.2f s long", t))
	run(1)
	Cinematics.seeRank(4)
	Cinematics.lifeChanged({ id = 7, form = { id = "hunter_b" } }, { id = 7, form = { id = "hunter_b" } })
	check(not Cinematics.active() and Cinematics.pendingRank() == nil, "  and only once")
	Cinematics.lifeChanged({ id = 7, form = { id = "hunter_b" } }, { id = 8, form = { id = "hunter_a" } })
	check(not Cinematics.active(), "  a new life's rank isn't a rise")
	run(1)
	check((restored()), "  everything is back", select(2, restored()))
end

if PLAIN then
	for tier = 1, 3 do
		playThrough({ kind = "classUp", tier = tier, title = "Iron Wall", class = "tanker" }, "classUp")
		playThrough({ kind = "crowning", tier = tier, title = "The Long Night", element = "shadow", class = "mage", subclass = "Oath" }, "crowning")
	end
	playThrough({ kind = "eventStart", at = { 40, 0, -60 }, title = "Mana Storm" }, "eventStart")
	playThrough({ kind = "eventStart", title = "Mana Storm" }, "eventStart")
	local rows = census.rows()
	for _, r in rows do
		check(false, string.format("%-7s %-16s %s %s %s x%d, %.1f s   %s   [%s]", r.kind, r.name, r.size, r.material, r.color, r.n, r.seconds, r.who, table.concat(r.at, ", ")))
	end
	check(#rows == 0, "no plain block, ball, board or lit box in any of them", #rows .. " kinds")
	process.exit(if #rows > 0 then 1 else 0)
end
print("3. skipping")
do
	place, where = "room", "dungeon"
	local data = { kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3.5 }
	local function key(code, kindName, gp)
		inputBegan:Fire({ UserInputType = Enum.UserInputType[kindName or "Keyboard"], KeyCode = Enum.KeyCode[code or "Q"] }, gp == true)
	end
	resetCamera()
	Cinematics.play(data)
	frame(DT)
	key("Q")
	check(Cinematics.active(), "a key in the first moment doesn't skip (a held attack)")
	run(0.5)
	key("Q", "Keyboard", true)
	check(Cinematics.active(), "typing in chat doesn't skip")
	key("ButtonA", "Gamepad1")
	check(Cinematics.active(), "a controller's A doesn't skip")
	for _, k in { "W", "A", "S", "D", "Space", "LeftShift" } do
		key(k)
	end
	check(Cinematics.active(), "the keys you walk with don't skip")
	key("Q")
	check(not Cinematics.active() and Cinematics.blocking(), "any key skips it, and that key does nothing else for a moment")
	run(0.6)
	check(not Cinematics.blocking(), "  (then the controls are the player's again)")
	run(0.5)
	check((restored()), "  everything is back after a skip", select(2, restored()))
	for _, how in { { "ButtonB", "Gamepad1" }, { "ButtonStart", "Gamepad1" }, { "Unknown", "MouseButton1" }, { "Unknown", "Touch" } } do
		resetCamera()
		Cinematics.play(data)
		run(0.6)
		key(how[1], how[2])
		check(not Cinematics.active(), string.format("  %s skips", if how[2] == "Gamepad1" then how[1] else how[2]))
		run(1)
	end
	-- (a boss's turn and its last blow come while you strike)
	for _, kind in { "bossPhase", "lastBlow" } do
		resetCamera()
		Cinematics.play({ kind = kind, at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3.5 })
		run(0.6)
		local was = Cinematics.active()
		key("Unknown", "MouseButton1")
		key("Unknown", "Touch")
		key("Q")
		check(was and Cinematics.active(), "  " .. kind .. ": the blows you were dealing don't end it")
		key("Return")
		check(not Cinematics.active(), "  " .. kind .. ": Enter does")
		run(1)
	end
	check(inputBegan:count() == 0, "  the skip's listener goes when nothing plays")
end

print("4. the setting")
do
	place, where = "room", "dungeon"
	resetCamera()
	settings.cutscenes = "off"
	local ok, why = Cinematics.play({ kind = "bossIntro", at = BOSS_AT, title = "Kargash", rank = 3 })
	frame(DT)
	check(not ok and why == "off" and not Cinematics.active() and cam.CameraType == Enum.CameraType.Custom and not hudHidden, "Off: nothing plays, nothing is touched")
	ok = Cinematics.play({ kind = "rankUp", rank = 5 })
	check(not ok, "Off: not even a rank up")
	-- Short: a Gate and a boss are name cards only, the city's are banners; the camera is never taken
	settings.cutscenes = "short"
	where = "city"
	ok, why = Cinematics.play({ kind = "gateOpen", at = { 60, 0, -80 }, rank = 2, title = "A Gate in Hongdae" })
	frame(DT)
	check(not ok and why == "banner" and cam.CameraType == Enum.CameraType.Custom, "Short: a Gate opening in the city is a banner, the camera stays yours")
	run(4)
	where = "dungeon"
	for _, d in { { kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "A Gate", rank = 2 }, { kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3 } } do
		Cinematics.forget()
		ok = Cinematics.play(d)
		local scripted, held, t = false, false, 0
		while Cinematics.showing() and t < 6 do
			frame(DT)
			t += DT
			scripted = scripted or cam.CameraType ~= Enum.CameraType.Custom
			held = held or not controlsOn or hudHidden
		end
		check(ok and t > 0.5 and t <= 2.3 and not scripted and not held, string.format("Short: %s is its name card alone (%.2f s), camera and controls never taken", d.kind, t))
		run(1)
	end
	-- (an older save's "Fights only" reads as Short)
	settings.cutscenes = "fights"
	check(Cinematics.mode() == "short", "an older save's \"Fights only\" reads as Short")
	settings.cutscenes = "full"
	local full = Cinematics.plan({ kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "A Gate", rank = 2 }).length
	local fullBoss = Cinematics.plan({ kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3 }).length
	check(full <= 2.5 and fullBoss <= 3, string.format("Full: a Gate's way in is %.2f s (2.5 at most), a boss %.2f s (3 at most)", full, fullBoss))
	run(1)
end

print("5. two at once")
do
	place, where = "room", "dungeon"
	resetCamera()
	local hud0 = hudCalls
	local a = { kind = "doorCloses", at = { 0, 8.5, 8 }, look = { 0, 6, -40 }, title = "THE DOOR CLOSES", rank = 3, hold = 3 }
	local b = { kind = "gateCleared", title = "The Sunken Hall", rank = 3 }
	local ok1, w1 = Cinematics.play(a)
	local ok2, w2 = Cinematics.play(b)
	local ok3, w3 = Cinematics.play(a)
	check(ok1 and w1 == "playing" and ok2 and w2 == "queued", "the second waits its turn")
	check(not ok3 and w3 == "duplicate", "the same one twice plays once")
	local order, handedBack, t = {}, false, 0
	while (Cinematics.active() or Cinematics.returning()) and t < 14 do
		frame(DT)
		t += DT
		local c = Cinematics.current()
		if c and order[#order] ~= c.kind then
			table.insert(order, c.kind)
		end
		if #order == 1 and not Cinematics.active() then
			handedBack = true
		end
		if Cinematics.active() and cam.CameraType ~= Enum.CameraType.Scriptable then
			handedBack = true
		end
	end
	check(order[1] == "doorCloses" and order[2] == "gateCleared", "  it plays straight after", table.concat(order, ", "))
	check(not handedBack and hudCalls == hud0 + 1, "  the camera and the HUD aren't handed back in between")
	run(1)
	check((restored()), "  everything is back after both", select(2, restored()))
	-- a boss is introduced once
	resetCamera()
	local once = { kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3 }
	Cinematics.play(once)
	run(4.5)
	local okTwice, whyTwice = Cinematics.play(once)
	check(not okTwice and whyTwice == "duplicate" and not Cinematics.showing(), "a boss's intro never plays twice")
	-- a boss waking cuts in
	resetCamera()
	Cinematics.play(b)
	run(0.5)
	Cinematics.forget()
	local okB, wB = Cinematics.play({ kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3.5 })
	check(okB and wB == "playing" and Cinematics.current().kind == "bossIntro", "a boss waking cuts in on a lesser one")
	Cinematics.abort()
	run(0.5)
	-- a boss that isn't on this client yet (still streaming in): a few looks for it, then its
	-- name card alone; one that arrives in time gets the camera
	resetCamera()
	local far = { kind = "bossIntro", at = { 400, 6, -400 }, title = "Kargash's Twin", rank = 3, hold = 3 }
	local okF, whyF = Cinematics.play(far)
	local scripted, sawCard, t2 = false, false, 0
	while t2 < 5 do
		frame(DT)
		t2 += DT
		scripted = scripted or cam.CameraType ~= Enum.CameraType.Custom
		local u = Cinematics.ui()
		sawCard = sawCard or (u.card ~= nil and u.card.title == "Kargash's Twin")
	end
	check(okF and whyF == "waiting" and sawCard and not scripted and not Cinematics.showing(), "a boss that never streams in: its name card alone, the camera never leaves you")
	run(1)
	check((restored()), "  everything is back", select(2, restored()))
end

print("6. the city's spectacles")
do
	place = "city"
	resetCamera()
	where = "dungeon"
	local ok, why = Cinematics.play({ kind = "gateOpen", at = { 60, 0, -80 }, rank = 2 })
	check(not ok and why == "elsewhere", "inside a Gate, a Gate opening in the city plays nothing")
	where, busy = "city", true
	ok, why = Cinematics.play({ kind = "worldBoss", at = { -90, 0, -140 }, title = "The Stone Colossus", rank = 6 })
	frame(DT)
	local u = Cinematics.ui()
	check(not ok and why == "banner" and not Cinematics.active() and cam.CameraType == Enum.CameraType.Custom and not hudHidden and controlsOn, "mid-fight, a world boss doesn't take the camera")
	check(u.card and u.card.title == "The Stone Colossus" and u.card.style == "soft", "  its banner shows, up out of the way", u.card and u.card.style)
	busy = false
	run(4)
	check(not Cinematics.ui().enabled, "  and goes")
	-- living the life (not walking): the camera is the app's, nothing plays
	walking = false
	cam.CameraType = Enum.CameraType.Scriptable
	local okW, whyW = Cinematics.play({ kind = "gateOpen", at = { 60, 0, -80 }, rank = 2 })
	frame(DT)
	check(not okW and whyW == "not walking" and cam.CameraType == Enum.CameraType.Scriptable and not hudHidden, "not walking (living the life): nothing plays and the app's camera is left alone")
	walking = true
end

print("7. nothing leaves the player stuck")
do
	place, where = "room", "dungeon"
	resetCamera()
	local real = Cinematics.DIRECT.gateCleared
	Cinematics.DIRECT.gateCleared = function()
		error("a broken director")
	end
	local w0 = #warnings
	local ok = Cinematics.play({ kind = "gateCleared", title = "x", rank = 2 })
	frame(DT)
	Cinematics.DIRECT.gateCleared = real
	check(not ok and not Cinematics.active() and cam.CameraType == Enum.CameraType.Custom and not hudHidden and controlsOn and #warnings > w0, "a director that breaks plays nothing and takes nothing")
	-- a cue that breaks: the rest plays
	local realC = Cinematics.DIRECT.gateFailed
	Cinematics.DIRECT.gateFailed = function(d, S, P)
		realC(d, S, P)
		P:at(0.2, function()
			error("a broken cue")
		end)
	end
	local s = playThrough({ kind = "gateFailed", title = "A Gate", rank = 2 }, "broken cue")
	Cinematics.DIRECT.gateFailed = realC
	check(s.ok and s.titles["RAID FAILED"] and (restored()), "a cue that breaks: the rest plays and everything comes back")
	-- the character respawns mid-way
	where = "dungeon"
	resetCamera()
	Cinematics.play({ kind = "gateCleared", title = "A Gate", rank = 2 })
	run(0.5)
	local old = player.Character
	local fresh = rig("Tester", V(0, 3, 0))
	player.Character = fresh
	myHum = fresh:FindFirstChildOfClass("Humanoid")
	run(0.2)
	check(not Cinematics.active(), "your character respawning ends a cutscene about you")
	run(1)
	check(cam.CameraType == Enum.CameraType.Custom and cam.CameraSubject == myHum and not hudHidden and controlsOn, "  the camera goes to the new one")
	old:Destroy()
	me = fresh
	-- going into a Gate: the server may put a fresh character at the entry as it plays
	resetCamera()
	Cinematics.play({ kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "A Gate", rank = 2 })
	run(0.5)
	local placed = rig("Tester", V(0, 3, 0))
	local was = player.Character
	player.Character = placed
	myHum = placed:FindFirstChildOfClass("Humanoid")
	run(0.2)
	local still = Cinematics.showing()
	run(6)
	cam.CameraSubject = myHum -- (Roblox's own camera follows the new character)
	check(still and cam.CameraType == Enum.CameraType.Custom and (restored()), "  a Gate's entry plays on through a fresh character, and never takes the camera", select(2, restored()))
	was:Destroy()
	me = placed
	-- walking ends mid-way
	resetCamera()
	Cinematics.play({ kind = "doorCloses", at = { 0, 8.5, 8 }, look = { 0, 6, -40 }, title = "THE DOOR CLOSES", rank = 3, hold = 3 })
	Cinematics.play({ kind = "gateCleared", title = "A Gate", rank = 2 })
	run(0.6)
	Cinematics.abort()
	frame(DT)
	check(not Cinematics.active() and #Cinematics.queued() == 0 and (restored()), "abort (walking ended) puts everything back at once", select(2, restored()))
	-- a Gate entered as the walk begins: the camera is still the menus' (Scriptable)
	resetCamera()
	cam.CameraType = Enum.CameraType.Scriptable
	Cinematics.play({ kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "A Gate", rank = 2 })
	for _ = 1, 90 do
		frame(DT)
		Cinematics.watchdog(DT)
	end
	check(not Cinematics.showing() and cam.CameraType == Enum.CameraType.Custom and cam.CameraSubject == myHum, "entered from the menus' camera as the walk began: the walking player gets Roblox's camera, not a stuck one", cam.CameraType)

	print("7a. what a Gate does to you: you act in it (client/GateScenes)")
	do
		local function seen(m: any): number
			local n = 0
			for _, q in m:GetDescendants() do
				if q:IsA("BasePart") then
					local ok, x = pcall(function()
						return q.LocalTransparencyModifier
					end)
					n += if ok and x == 1 then 0 else 1
				end
			end
			return n
		end
		local function doubles(): number
			local n = 0
			for _, q in workspace:GetDescendants() do
				n += if q:IsA("Model") and q.Name == "Double" then 1 else 0
			end
			return n
		end
		for _, q in {
			{ "gateCleared", { kind = "gateCleared", title = "The Sunken Hall", rank = 3 } },
			{ "gateFailed", { kind = "gateFailed", title = "The Sunken Hall", rank = 3 } },
			{ "doorCloses", { kind = "doorCloses", at = { 0, 8.5, 8 }, look = { 0, 6, -40 }, title = "THE DOOR CLOSES", rank = 3, hold = 3 } },
		} do
			resetCamera()
			Cinematics.forget()
			local before = seen(player.Character)
			local at = player.Character.PrimaryPart.CFrame.Position
			local ok = Cinematics.play(q[2])
			run(0.4)
			local n, drawn = doubles(), seen(player.Character)
			check(ok and n == 1 and drawn == 0, "  " .. q[1] .. ": one double of you acts, and you aren't drawn beside it", string.format("%d doubles, %d parts of you", n, drawn))
			run(4)
			check(doubles() == 0 and seen(player.Character) == before and (player.Character.PrimaryPart.CFrame.Position - at).Magnitude < 0.01 and (restored()),
				"  " .. q[1] .. ": it's gone after, and you are as you were, where you were", select(2, restored()))
			resetCamera()
			Cinematics.play(q[2])
			run(0.5)
			Cinematics.abort()
			frame(DT)
			check(doubles() == 0 and seen(player.Character) == before, "  " .. q[1] .. ": also when it is cut short")
		end
	end

	print("7b. the watchdog")
	local function stuckFree(label: string)
		for _ = 1, 30 do
			frame(DT)
			Cinematics.watchdog(DT)
		end
		local okR, whyR = restored()
		check(okR and not Cinematics.showing(), "  " .. label .. ": the camera is Custom on your Humanoid, the HUD and the controls are back", whyR)
	end
	local boss = { kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3 }
	-- the frames stop being drawn (the render step is lost): the heartbeat alone ends it
	resetCamera()
	Cinematics.play(boss)
	run(0.4)
	check(Cinematics.active() and cam.CameraType == Enum.CameraType.Scriptable, "a boss's intro has the camera")
	local saves0 = Cinematics.guard().saves
	local held = 0
	while Cinematics.active() and held < 12 do
		now += 0.25
		held += 0.25
		Cinematics.watchdog(0.25)
	end
	check(held <= 4.6 and Cinematics.guard().saves == saves0 + 1, string.format("a cutscene whose frames stopped is ended by the watchdog (%.2f s after)", held))
	stuckFree("after it")
	-- a frame that throws
	resetCamera()
	local realSample = Cinematics.MOVES.dolly
	Cinematics.play(boss)
	run(0.3)
	local curNow = Cinematics.current()
	check(curNow ~= nil, "  (playing)")
	local realStep = Cinematics.step
	Cinematics.step = function()
		error("a broken frame")
	end
	run(0.2)
	Cinematics.step = realStep
	local _ = realSample
	stuckFree("a frame that throws")
	-- the dungeon ends under a boss's intro
	resetCamera()
	Cinematics.play(boss)
	run(0.4)
	where = "city"
	Cinematics.watchdog(DT)
	check(not Cinematics.active(), "the Gate ending under a boss's intro ends the intro")
	stuckFree("the Gate ended")
	where = "dungeon"
	-- you fall mid-intro
	resetCamera()
	Cinematics.play(boss)
	run(0.4)
	local hp = myHum.Health
	myHum.Health = 0
	Cinematics.watchdog(DT)
	check(not Cinematics.active() and cam.CameraType == Enum.CameraType.Custom, "falling under a boss's intro ends it and the camera is Custom")
	myHum.Health = hp
	stuckFree("you fell")
	-- something else left the camera scripted while you walk
	resetCamera()
	cam.CameraType = Enum.CameraType.Scriptable
	for _ = 1, 20 do
		Cinematics.watchdog(DT)
	end
	check(cam.CameraType == Enum.CameraType.Custom and cam.CameraSubject == myHum, "a camera left scripted while you walk is given back within a second")
	-- a boss's intro never holds the controls after it ends
	resetCamera()
	Cinematics.play(boss)
	local tEnd = 0
	while Cinematics.active() and tEnd < 8 do
		frame(DT)
		tEnd += DT
	end
	check(tEnd <= 3.05 and controlsOn and not hudHidden and not Cinematics.blocking(), string.format("a boss's intro ends by itself in %.2f s with the controls and the HUD back", tEnd))
	run(1)
	-- each kind says how it went (Studio's health block)
	local said = {}
	local realR = Cinematics._report
	check(type(realR) == "function", "the cutscenes report to the health block")
end

print("8b. a scene is for the first time, and never while you are being hurt")
do
	place, where = "room", "dungeon"
	-- play one, then the same again: the second is shorter, or its words alone
	local function twice(d: any)
		resetCamera()
		local first, taken1 = nil, false
		local out = {}
		for n = 1, 2 do
			run(70) -- (past "the same boss within the minute")
			local ok, why = Cinematics.play(d)
			local c = Cinematics.current()
			local taken = false
			local said = false
			local t = 0
			while t < 5 do
				frame(DT)
				t += DT
				taken = taken or cam.CameraType == Enum.CameraType.Scriptable
				local u = Cinematics.ui()
				said = said or u.card ~= nil
			end
			out[n] = { ok = ok, why = why, length = c and c.length or 0, taken = taken, said = said }
		end
		local _ = first or taken1
		return out[1], out[2]
	end
	for _, d in { { kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3 }, { kind = "midBoss", at = BOSS_AT, look = { 0, 3, 0 }, title = "Gate Keeper", rank = 3, hold = 2.2 }, { kind = "gateCleared", title = "A Gate", rank = 2 } } do
		local a, b = twice(d)
		check(a.taken and not b.taken and b.said, d.kind .. ": filmed the first time, its words alone the next (the camera stays yours)")
	end
	local a, b = twice({ kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "A Gate", rank = 2 })
	check(a.length < 3 and b.length < a.length and b.said, string.format("gateEnter: %.1f s the first time, %.1f after", a.length, b.length))
	where = "city"
	place = "city"
	a, b = twice({ kind = "gateOpen", at = { 60, 0, -80 }, rank = 2, title = "A Gate in Hongdae" })
	check(a.taken and not b.taken and b.said and b.why == "banner", "gateOpen: the first you see is filmed, the rest are a line at the top")
	a = twice({ kind = "eventStart", at = { 40, 0, -60 }, title = "Mana Storm" })
	check(not a.taken and a.said and a.why == "banner", "eventStart: a line at the top, never the camera")
	-- your own moments wait for the fight, or are words
	busy = true
	resetCamera()
	local ok, why = Cinematics.play({ kind = "classUp", tier = 1, title = "Iron Wall" })
	check(not ok and why == "banner", "in a fight, your class going up is words")
	run(4)
	Cinematics.seeRank(2, { reset = true })
	Cinematics.seeRank(3)
	check(not Cinematics.active() and Cinematics.pendingRank() ~= nil, "in a fight, your rank waits")
	busy = false
	Cinematics.tryPending()
	check(Cinematics.active(), "  and plays when it's over")
	-- hurt: the scene ends that frame and the camera is yours
	place, where = "room", "dungeon"
	for _, d in { { kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3 }, { kind = "gateCleared", title = "A Gate", rank = 2 }, { kind = "doorCloses", at = { 0, 8.5, 8 }, look = { 0, 6, -40 }, title = "THE DOOR CLOSES", rank = 3 }, { kind = "crowning", tier = 3, title = "The Long Night" } } do
		Cinematics.abort()
		resetCamera()
		Cinematics.play(d)
		run(0.8)
		local on = Cinematics.active()
		myHum.Health -= 5
		frame(DT)
		check(on and not Cinematics.active() and controlsOn and not hudHidden, d.kind .. ": a hit ends it at once")
		myHum.Health += 5
		run(1.2)
		check((restored()), "  and everything is back", select(2, restored()))
	end
	-- the last shot of a boss is your own camera's place: nothing jumps when it's yours
	resetCamera()
	Cinematics.play({ kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3 })
	local lastEye, far = nil, 0
	local boss = V(BOSS_AT[1], BOSS_AT[2], BOSS_AT[3])
	local nearest = 1e9
	while Cinematics.active() do
		lastEye = cam.CFrame.Position
		nearest = math.min(nearest, (lastEye - boss).Magnitude)
		frame(DT)
	end
	for _ = 1, 40 do
		far = math.max(far, (cam.CFrame.Position - lastEye).Magnitude)
		frame(DT)
	end
	check(far < 5, string.format("a boss's last shot ends where your camera is: it moves %.1f studs as it becomes yours", far))
	check(nearest > bossBox.size.X * 0.4, string.format("  and the camera is never in the boss (%.1f studs at its closest)", nearest))
	-- with the notice queue up (client/Notices), words alone go through it: yours a card in its turn,
	-- the city's to the news page, an event's not at all (client/LiveEvents says those)
	do
		local Notices = Loader.require(client.Notices)
		local send, draw = Notices.send, Notices.draw
		local got = {}
		Notices.draw = function() end
		Notices.send = function(n)
			table.insert(got, n)
			return "show"
		end
		place, where, busy = "city", "city", true
		resetCamera()
		Cinematics.play({ kind = "classUp", tier = 1, title = "Iron Wall" })
		Cinematics.play({ kind = "gateOpen", at = { 60, 0, -80 }, rank = 2, title = "A Gate in Hongdae" })
		Cinematics.play({ kind = "eventStart", at = { 40, 0, -60 }, title = "Mana Storm" })
		frame(DT)
		check(#got == 2 and got[1].level == "important" and got[2].level == "news" and Cinematics.ui().card == nil, "words alone go through the notice queue: yours a card, the city's the news page, an event's nothing twice", #got)
		Notices.send, Notices.draw = send, draw
		busy = false
	end
	-- scenes off: a crowning still says its name
	settings.cutscenes = "off"
	resetCamera()
	local okO = Cinematics.play({ kind = "crowning", tier = 2, title = "Oathkeeper" })
	run(0.5)
	local u = Cinematics.ui()
	check(not okO and u.card and u.card.title == "Oathkeeper" and cam.CameraType == Enum.CameraType.Custom, "scenes off: a crowning is its title card, the camera yours")
	settings.cutscenes = "full"
	run(4)
	Cinematics.abort()
end

print("9. the player's camera")
do
	resetCamera()
	PlayerCamera.start({
		root = fxRoot,
		clock = function()
			return now
		end,
		cast = castRoom,
		target = function()
			return nil
		end,
		inDungeon = function()
			return place == "room"
		end,
		blocked = function()
			return Cinematics.active()
		end,
		input = function()
			return "keys"
		end,
	})
	local target: any = nil
	local bossOn = false
	local giant: any = nil
	PlayerCamera.start({
		target = function()
			return target
		end,
		boss = function()
			return if bossOn then giant else nil
		end,
	})
	-- the city: wide
	place = "city"
	player.CameraMaxZoomDistance, player.CameraMinZoomDistance = 128, 0.5
	PlayerCamera.setActive(true)
	run(0.5)
	check(player.CameraMaxZoomDistance == PlayerCamera.CITY_MAX and player.CameraMinZoomDistance == PlayerCamera.MIN, string.format("the city: the camera pulls out to %g, no nearer than %g", player.CameraMaxZoomDistance, player.CameraMinZoomDistance))
	-- a tight room: measured, and drawn in smoothly
	place = "room"
	local saved = ROOM.x
	ROOM.x = 14
	zoom = 40
	frame(DT)
	frame(DT)
	local midway = player.CameraMaxZoomDistance
	run(3)
	local tight = player.CameraMaxZoomDistance
	check(midway > tight + 5 and tight <= 16 and tight >= PlayerCamera.ROOM_MIN - 2, string.format("a tight room: the limit is measured (%.1f) and the camera is drawn in, not snapped (%.1f a frame in)", tight, midway))
	ROOM.x = saved
	run(1)
	check(player.CameraMaxZoomDistance > tight + 4, string.format("  a wide one lets it out again (%.1f)", player.CameraMaxZoomDistance))
	zoom = 12
	-- locked on: over the shoulder, put on after Roblox's camera and taken off before
	place = "city"
	local dummy = rig("Dummy", V(-30, 3, -2))
	target = dummy
	-- (the player keeps turning the camera: the assist stays out of it)
	run(1, function()
		PlayerCamera.touched()
	end)
	local look0 = cam.CFrame.LookVector
	local roblox0 = nil
	-- (what Roblox's camera made this frame: the stand-in runs, then the shoulder goes on)
	binds["~probe"] = { prio = Enum.RenderPriority.Camera.Value, name = "~roblox~probe", fn = function()
		roblox0 = cam.CFrame
	end }
	PlayerCamera.touched()
	frame(DT)
	binds["~probe"] = nil
	local onTop = roblox0 and roblox0:PointToObjectSpace(cam.CFrame.Position)
	check(onTop and onTop.X > 1.2 and onTop.X < 2 and onTop.Y > 0.2, string.format("locked on: the camera sits over your right shoulder (%.2f right, %.2f up of Roblox's)", onTop and onTop.X or 0, onTop and onTop.Y or 0))
	PlayerCamera.pre()
	check(roblox0 and (cam.CFrame.Position - roblox0.Position).Magnitude < 1e-3, "  and it's taken off before Roblox's camera runs again (the player's own heading is untouched)")
	check(math.abs(flatDot(look0, V(-30, 0, -2) - V(0, 0, 0))) < 0.6, "  while you're turning the camera, the assist leaves it alone")
	run(2.5)
	local toward = flatDot(cam.CFrame.LookVector, V(-30, 0, -2) - me:FindFirstChild("HumanoidRootPart").CFrame.Position)
	check(toward > 0.9, string.format("  not turning it: it turns gently to keep the target in view (%.2f)", toward))
	target = nil
	dummy:Destroy()
	run(1)
	check(PlayerCamera.st.shoulder < 0.05, "  let go: the shoulder eases back")
	-- a big boss: the view tilts up and draws back
	cam.CFrame = aim(V(0, 8, 12), V(0, 4, -30))
	me:PivotTo(CF.new(V(0, 3, -34)))
	bossOn = true
	-- (a colossus: a tower of a thing, 34 studs tall)
	giant = I.new("Model")
	local body = I.new("Part")
	body.Size = V(8, 34, 8)
	body.CFrame = CF.new(0, 17, -54)
	body.Parent = giant
	giant.PrimaryPart = body
	giant:SetAttribute("Boss", true)
	giant.Parent = workspace
	local h = Cinematics.bounds(giant)
	run(3)
	local st = PlayerCamera.st
	check(st.tilt > 0.01 and st.pull > 0.5, string.format("near a big boss the view tilts up (%.1f deg) and draws back (%.1f studs)", math.deg(st.tilt), st.pull))
	bossOn = false
	run(3)
	check(st.tilt < 0.01 and st.pull < 0.2, "  away from it, it eases back")
	local _ = h
	-- out of walls: the draw back stops at a wall behind you
	place = "room"
	me:PivotTo(CF.new(V(0, 3, ROOM.zMax - 2)))
	cam.CFrame = aim(V(0, 8, ROOM.zMax + 4), V(0, 4, -20))
	bossOn = true
	run(3)
	check(cam.CFrame.Position.Z < ROOM.zMax, string.format("  with a wall behind you, it stays in front of it (z %.1f, the wall %g)", cam.CFrame.Position.Z, ROOM.zMax))
	bossOn = false
	me:PivotTo(CF.new(V(0, 3, 0)))
	run(2)
	-- a cutscene: the player's camera keeps out of it
	Cinematics.play({ kind = "gateCleared", title = "x", rank = 2 })
	run(0.5)
	check(PlayerCamera.st.wrote == nil, "while a cutscene plays, the player's camera adds nothing")
	Cinematics.abort()
	run(1)
	-- the dodge's kick, the shake setting
	local fov0 = cam.FieldOfView
	local maxFov = fov0
	PlayerCamera.kick("dodge")
	run(0.3, function()
		maxFov = math.max(maxFov, cam.FieldOfView)
	end)
	run(1)
	check(maxFov > fov0 + 2 and math.abs(cam.FieldOfView - fov0) < 0.3, string.format("a dodge widens the view for a moment (%.1f to %.1f) and it springs back", fov0, maxFov))
	Kit.shakeScale = 0
	local before = cam.CFrame
	CombatFx.shake(1)
	frame(DT)
	local still = (cam.CFrame.Position - before.Position).Magnitude < 1e-3
	Kit.shakeScale = nil
	check(still, "Camera shake Off: a big shake leaves the camera still")
	-- walking ends: the zoom limits are the player's again
	PlayerCamera.setActive(false)
	check(player.CameraMaxZoomDistance == 128 and player.CameraMinZoomDistance == 0.5 and binds.PlayerCameraOn == nil, "walking ends: the zoom limits are put back and the camera is Roblox's alone")
end

print("10. client/HunterLive plays the server's { fx = \"cine\" }")
do
	-- (the boss goes: the live HUD would lock on to it, and offline a part's Position can't be read)
	models[boss] = nil
	boss:Destroy()
	-- the live city's client, started as in the game (its remote, its HUD)
	local listeners = {}
	local remote = { OnClientEvent = { Connect = function(_, fn)
		table.insert(listeners, fn)
		return { Disconnect = function() end, Connected = true }
	end }, FireServer = function() end }
	local request = { InvokeServer = function(_, action)
		if action == "hwLive" then
			return { ok = true, incidents = {} }
		end
		return { ok = false }
	end }
	Loader.attach(shared, "Remotes", { WaitForChild = function(_, name)
		return if name == "Request" then request else remote
	end })
	local okLive, HunterLive = pcall(Loader.require, client.HunterLive)
	check(okLive, "client/HunterLive loads", HunterLive)
	local okStart, err = pcall(function()
		HunterLive.start({ backdrops = {} })
	end)
	check(okStart, "it starts", err)
	if okStart then
		-- (HunterLive configured Cinematics for itself: the test's own clock and world again)
		Cinematics.configure({ clock = function()
			return now
		end, cast = castRoom, settings = function()
			return settings
		end, controls = function(on)
			controlsOn = on
		end })
		me:SetAttribute("HunterLive", true)
		for _, fn in listeners do
			fn({ walk = true })
		end
		run(0.5)
		resetCamera()
		place = "room"
		local combatGui = playerGui:FindFirstChild("HunterCombatHud")
		local dockGui = playerGui:FindFirstChild("HunterLiveGui")
		local hudWas = combatGui and combatGui.Enabled
		for _, fn in listeners do
			fn({ fx = "cine", kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "The Sunken Hall", sub = "A flooded crypt", rank = 3 })
		end
		frame(DT)
		check(Cinematics.showing() and Cinematics.current().kind == "gateEnter", "the remote's { fx = \"cine\", kind = \"gateEnter\" } plays")
		check(combatGui and dockGui and combatGui.Enabled == hudWas and cam.CameraType == Enum.CameraType.Custom, "  the HUD stays and the camera is yours all through")
		local t = 0
		while (Cinematics.showing() or Cinematics.returning()) and t < 10 do
			frame(DT)
			t += DT
		end
		run(1)
		check(t <= 2.6 and combatGui and combatGui.Enabled == hudWas and dockGui.Enabled == true, string.format("  it is over in %.2f s", t))
		-- a boss wakes: the remote's intro takes the camera for 3 s at most, then the fight shows
		for _, fn in listeners do
			fn({ fx = "cine", kind = "bossIntro", at = BOSS_AT, look = { 0, 3, 0 }, title = "Kargash", rank = 3, hold = 3 })
		end
		t = 0
		local named = false
		while t < 5 do
			frame(DT)
			t += DT
			local u = Cinematics.ui()
			named = named or (u.card ~= nil and u.card.title == "Kargash")
		end
		check(named and not Cinematics.showing() and cam.CameraType == Enum.CameraType.Custom and combatGui.Enabled == hudWas, "  a boss's intro off the remote: its name shows, then the camera is yours and the fight's HUD shows")
		for _, fn in listeners do
			fn({ walk = false })
		end
		run(0.2)
	end
end

local cineWarns = {}
for _, w in warnings do
	if string.find(w, "Cinematics", 1, true) and not string.find(w, "broken", 1, true) then
		table.insert(cineWarns, w)
	end
end
check(#cineWarns == 0, "nothing else warned", table.concat(cineWarns, " | "))
print("")
local names = {}
for name in lengths do
	table.insert(names, name)
end
table.sort(names)
for _, n in names do
	print(string.format("        %-22s %.2f s", n, lengths[n]))
end
if failures > 0 then
	print(string.format("\ncinematics_check: %d failed", failures))
	process.exit(1)
end
print("\nThe cutscenes play, skip, queue and give everything back; the player's camera frames the fight.")
