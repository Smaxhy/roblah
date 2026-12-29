--[[
	A CONTACT SHEET OF THE LIVE CITY'S CUTSCENES (client/Cinematics): four keyframes of each.
		lune run tools/vfx/cine_sheet.luau            -> tools/vfx/shots/cine_dump.json
		python3 tools/vfx/render_cine.py              -> tools/vfx/shots/cine_sheet.png
	Plays every cutscene through the real client code on @lune/roblox instances (a dungeon room
	built from parts with your R6 character and a High Orc Warlord in it; a street with
	buildings, a real Gate (client/GateVfx) and a Colossus), on a hand-moved clock, the way
	tests/cinematics_check does (the environment below is that test's), and at four moments of
	each dumps what the camera sees: its CFrame and field of view, every part in the world, and
	the screen (the letterbox, the title card, a flash, the grade, the vignette, the blur).
	render_cine.py draws each moment from that camera, with the screen over it.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local V = roblox.Vector3.new
local CF = roblox.CFrame
local Enum = roblox.Enum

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
	for _, ev in { "Activated", "MouseButton1Click", "MouseEnter", "MouseLeave", "FocusLost", "Focused" } do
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
	RenderStepped = renderSig, Heartbeat = heartSig,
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
	ProximityPromptService = { PromptShown = Signal(), PromptHidden = Signal() },
	StarterGui = { GetCoreGuiEnabled = function()
		return true
	end, SetCoreGuiEnabled = function() end },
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
local CombatFx = Loader.require(client.CombatFx)
local GateVfx = Loader.require(client.GateVfx)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Looks = Loader.require(shared.Hunter.Looks)
local Monsters = Loader.require(shared.Hunter.Monsters)
local aim = Cinematics.aim
local fxRoot = I.new("Folder")
fxRoot.Name = "HunterLiveFx"
fxRoot.Parent = workspace
CombatFx.init({ root = fxRoot, me = 1 })

local function rig(name: string, at: any, look: any?, outfit: string?): Model
	local m = R6Rig.build(if outfit then Looks.applyPreset(Looks.DEFAULT, outfit) else Looks.DEFAULT, { name = name, rank = 4 })
	m:PivotTo(if look then aim(at, look) else CF.new(at))
	m:SetAttribute("Rank", 4)
	local h = m:FindFirstChildOfClass("Humanoid")
	h.MaxHealth, h.Health = 100, 100
	h.CameraOffset = V(0, 0, 0)
	m.Parent = workspace
	return m
end
local function block(parent: Instance, size: any, at: any, color: any, material: any?): BasePart
	local p = I.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = CF.new(at)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = 0
	p.Parent = parent
	return p
end
local C3 = roblox.Color3.fromRGB

-- ── the two places ──
local ROOM = { x = 34, zMin = -110, zMax = 24, y = 32 }
local room = I.new("Folder")
room.Name = "Room"
do
	local stone, dark = C3(66, 70, 84), C3(40, 42, 52)
	block(room, V(ROOM.x * 2, 1, ROOM.zMax - ROOM.zMin), V(0, -0.5, (ROOM.zMax + ROOM.zMin) / 2), C3(52, 56, 68), Enum.Material.Slate)
	block(room, V(1, ROOM.y, ROOM.zMax - ROOM.zMin), V(-ROOM.x - 0.5, ROOM.y / 2, (ROOM.zMax + ROOM.zMin) / 2), stone, Enum.Material.Slate)
	block(room, V(1, ROOM.y, ROOM.zMax - ROOM.zMin), V(ROOM.x + 0.5, ROOM.y / 2, (ROOM.zMax + ROOM.zMin) / 2), stone, Enum.Material.Slate)
	block(room, V(ROOM.x * 2, ROOM.y, 1), V(0, ROOM.y / 2, ROOM.zMin - 0.5), dark, Enum.Material.Slate)
	block(room, V(ROOM.x * 2, ROOM.y, 1), V(0, ROOM.y / 2, ROOM.zMax + 0.5), dark, Enum.Material.Slate)
	for _, z in { -20, -55, -90 } do
		for _, x in { -22, 22 } do
			block(room, V(4, ROOM.y, 4), V(x, ROOM.y / 2, z), C3(80, 84, 98), Enum.Material.Slate)
			local torch = block(room, V(0.8, 1.2, 0.8), V(x + (if x < 0 then 2.4 else -2.4), 9, z), C3(120, 200, 255), Enum.Material.Neon)
			local _ = torch
		end
	end
	-- runes on the floor where the boss stands
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local p = block(room, V(0.5, 0.06, 5), V(math.cos(a) * 14, 0.05, -50 + math.sin(a) * 14), C3(90, 150, 255), Enum.Material.Neon)
		p.CFrame = aim(p.CFrame.Position, p.CFrame.Position + V(-math.sin(a), 0, math.cos(a)))
		p.Transparency = 0.4
	end
end
local street = I.new("Folder")
street.Name = "Street"
do
	block(street, V(600, 1, 600), V(0, -0.5, -100), C3(44, 46, 54), Enum.Material.Asphalt)
	for i = -6, 6 do
		block(street, V(0.6, 0.05, 8), V(0, 0.03, -100 + i * 24), C3(220, 210, 160), Enum.Material.SmoothPlastic)
	end
	local rng = 7
	local function rnd()
		rng = (rng * 1103515245 + 12345) % 2147483648
		return rng / 2147483648
	end
	for i = -5, 5 do
		for _, side in { -1, 1 } do
			local h = 30 + rnd() * 70
			local w = 24 + rnd() * 10
			local x = side * (40 + w / 2 + rnd() * 6)
			local z = -100 + i * 40
			block(street, V(w, h, 30), V(x, h / 2, z), C3(70 + rnd() * 30, 74 + rnd() * 30, 90 + rnd() * 30), Enum.Material.Concrete)
			-- lit windows
			for k = 1, 4 do
				local wy = 6 + k * (h / 6)
				local win = block(street, V(0.2, 2.5, w * 0.7), V(x - side * (w / 2 + 0.1), wy, z), C3(255, 214, 140), Enum.Material.Neon)
				win.Transparency = 0.35
			end
		end
	end
	for i = -4, 4 do
		for _, side in { -1, 1 } do
			block(street, V(0.6, 14, 0.6), V(side * 30, 7, -100 + i * 40 + 12), C3(40, 40, 46), Enum.Material.Metal)
			block(street, V(1.4, 0.6, 1.4), V(side * 30, 14, -100 + i * 40 + 12), C3(255, 236, 190), Enum.Material.Neon)
		end
	end
end

-- the characters and monsters
local me = rig("Tester", V(0, 3, 0), V(0, 3, -10))
player.Character = me
local myHum = me:FindFirstChildOfClass("Humanoid")
local boss = Monsters.build("warlord")
boss:PivotTo(boss:GetPivot() + V(0, 0, -50))
boss:SetAttribute("Boss", true)
boss:SetAttribute("Kind", "warlord")
local bossBox = Cinematics.bounds(boss)
local colossus = Monsters.build("colossus")
colossus:PivotTo(colossus:GetPivot() * CF.Angles(0, math.pi, 0) + V(-20, 0, -190))
colossus:SetAttribute("Kind", "colossus")
local colBox = Cinematics.bounds(colossus)
local rivalRig = rig("Rival", V(0, 3, -34), V(0, 3, 0), "assassin_a")
rival.Character = rivalRig
rivalRig.Parent = nil
-- a Gate in the street (the city's own build: client/HunterLive.buildGate)
local gatePos = V(14, 0, -90)
local gateSize = 8 + 2 * 3
local gateCenter = CF.new(gatePos + V(0, gateSize / 2 + 1.5, 0)) * CF.Angles(0, 1.1, 0)
local gate = nil
local gateModel = I.new("Folder")
gateModel.Name = "StreetGate"
local function placeIs(which: string)
	room.Parent = if which == "room" or which == "hall" then workspace else nil
	street.Parent = if which == "city" then workspace else nil
	boss.Parent = if which == "room" then workspace else nil
	colossus.Parent = if which == "colossus" then workspace else nil
	gateModel.Parent = if which == "city" or which == "colossus" then workspace else nil
	if which == "colossus" then
		street.Parent = workspace
	end
end

local models = { [boss] = true, [colossus] = true }
local place = "room"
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
Cinematics.configure({
	root = fxRoot,
	clock = function()
		return now
	end,
	settings = function()
		return { cutscenes = "full" }
	end,
	hud = function()
		return function() end
	end,
	walking = function()
		return true
	end,
	where = function()
		return if place == "room" then "dungeon" else "city"
	end,
	busy = function()
		return false
	end,
	models = function()
		return models
	end,
	gateNear = function(at)
		if gate and (gatePos - at).Magnitude < 70 then
			return { core = gate.core, size = gateSize, vfx = gate, center = gateCenter, red = false }
		end
		return nil
	end,
	cast = castRoom,
})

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
	local look = cam.CFrame.LookVector
	cam.CFrame = aim(focus - look * zoom, focus)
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
end
local DT = 1 / 30
local function run(seconds: number)
	local t = 0
	while t < seconds - 1e-6 do
		frame(DT)
		t += DT
	end
end

-- ── what's on screen ──
local function c3(c: any): { number }
	return { c.R, c.G, c.B }
end
local function dump(label: string, t: number, length: number): any
	local parts = {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.97 and d.Name ~= "HumanoidRootPart" then
			local shape = if d:IsA("Part") then d.Shape.Name else "Block"
			table.insert(parts, { cf = { d.CFrame:GetComponents() }, size = { d.Size.X, d.Size.Y, d.Size.Z }, color = c3(d.Color), t = d.Transparency, mat = d.Material.Name, shape = shape })
		end
	end
	local u = Cinematics.ui()
	local card = nil
	if u.card then
		card = {}
		for k, v in u.card do
			if typeof(v) == "Color3" then
				card[k] = c3(v)
			elseif type(v) ~= "table" then
				card[k] = v
			else
				card[k] = { name = v.name, rank = v.rank, k = v.k }
			end
		end
	end
	return {
		label = label, t = t, length = length, place = place,
		cam = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView,
		parts = parts,
		ui = {
			bars = u.bars or 0, vignette = u.vignette or 0, card = card, skip = u.skip or 0,
			flash = u.flash and { color = c3(u.flash.color), alpha = u.flash.alpha } or nil,
			grade = u.grade and u.grade.on and { sat = u.grade.sat, con = u.grade.con, bri = u.grade.bri, tint = c3(u.grade.tint) } or nil,
			blur = u.blur or 0, dof = u.dof and u.dof.on and { focus = u.dof.focus, far = u.dof.far } or nil,
		},
	}
end

local function resetCamera(where: string)
	Cinematics.abort()
	run(0.3)
	place = if where == "colossus" then "city" elseif where == "hall" then "room" else where
	placeIs(where)
	me:PivotTo(aim(V(0, 3, 0), V(0, 3, -10)))
	cam.CameraType = Enum.CameraType.Custom
	cam.CameraSubject = myHum
	cam.FieldOfView = 70
	cam.CFrame = aim(V(2, 8, 12), V(0, 4, -10))
	run(0.1)
end

-- each: { label, where, data | starter, fractions }
local B = { bossBox.center.X, bossBox.center.Y, bossBox.center.Z }
local SHOTS = {
	{ "gateEnter", "room", { kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "The Sunken Hall", sub = "A flooded crypt under Hongdae", rank = 3 }, { 0.06, 0.4, 0.62, 0.95 } },
	{ "gateEnter (Red Gate)", "room", { kind = "gateEnter", at = { 0, 3, 0 }, look = { 0, 3, -40 }, title = "The Crimson Ward", sub = "A snowfield that shouldn't be there", rank = 4, red = true }, { 0.3, 0.72, 0.8, 0.9 } },
	{ "bossIntro", "room", { kind = "bossIntro", at = B, look = { 0, 3, 0 }, title = "Kargash", sub = "High Orc Warlord", rank = 3, hold = 3.5 }, { 0.15, 0.45, 0.66, 0.95 } },
	{ "midBoss", "room", { kind = "midBoss", at = B, look = { 0, 3, 0 }, title = "Gate Keeper", sub = "Iron Sentinel", rank = 3, hold = 2.5 }, { 0.08, 0.3, 0.55, 0.95 } },
	{ "gateCleared", "room", { kind = "gateCleared", title = "The Sunken Hall", rank = 3 }, { 0.15, 0.32, 0.6, 0.92 } },
	{ "gateFailed", "room", { kind = "gateFailed", title = "The Sunken Hall", rank = 3 }, { 0.1, 0.4, 0.7, 0.92 } },
	{ "gateOpen", "city", { kind = "gateOpen", at = { gatePos.X, 0, gatePos.Z }, rank = 2, title = "A Gate in Hongdae" }, { 0.06, 0.2, 0.45, 0.8 } },
	{ "worldBoss", "colossus", { kind = "worldBoss", at = { colBox.center.X, 0, colBox.center.Z }, title = "The Stone Colossus", sub = "It walks toward the river", rank = 6, hold = 4.5 }, { 0.05, 0.25, 0.6, 0.9 } },
	{ "eventStart", "city", { kind = "eventStart", at = { 10, 0, -120 }, title = "Mana Storm", sub = "Crystals are falling over the plaza" }, { 0.12, 0.4, 0.65, 0.9 } },
	{ "rankUp", "city", { kind = "rankUp", rank = 4, from = 3 }, { 0.15, 0.42, 0.6, 0.9 } },
	{ "duel", "hall", "duel", { 0.12, 0.38, 0.62, 0.92 } },
	{ "an unknown kind", "city", { kind = "streetTremor", at = { -20, 0, -60 }, title = "Strange Lights", sub = "Over the river", rank = 2 }, { 0.1, 0.4, 0.7, 0.95 } },
}
local out = { shots = {} }
for _, s in SHOTS do
	local label, where, data, fractions = s[1], s[2], s[3], s[4]
	resetCamera(where)
	if where == "city" or where == "colossus" then
		if not gate then
			gate = GateVfx.new(gateModel, gateCenter, gateSize / 2, { rank = 2 })
			gate:open(0.1)
		end
		run(0.3)
	end
	if data == "duel" then
		rivalRig.Parent = workspace
		table.insert(others, rival)
		Cinematics.duelInfo({ id = 1, state = "count", them = { name = "Seo Jiho", rank = 5 } })
		Cinematics.duelCount({ n = 3 })
	elseif data.kind == "rankUp" then
		Cinematics.seeRank(3, { reset = true })
		Cinematics.seeRank(4)
	else
		Cinematics.play(data)
	end
	local c = Cinematics.current()
	local length = c and c.length or 0
	local t = 0
	for _, f in fractions do
		local at = f * length
		while t < at - 1e-6 do
			frame(DT)
			t += DT
		end
		table.insert(out.shots, dump(label, t, length))
	end
	print(string.format("%-22s %.2f s  %d parts in the last frame", label, length, #out.shots[#out.shots].parts))
	if data == "duel" then
		rivalRig.Parent = nil
		table.clear(others)
	end
end
Cinematics.abort()
fs.writeDir("tools/vfx/shots")
fs.writeFile("tools/vfx/shots/cine_dump.json", serde.encode("json", out))
print("tools/vfx/shots/cine_dump.json")
