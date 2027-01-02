--[[
	THE 3D BACKDROP, OFFLINE: runs a backdrop module (client/BackdropSkyline, or the City pack's
	client/BackdropCity) on real @lune/roblox instances with the services stood in for and a
	virtual clock, drives it through a "take" (a list of the calls App.luau makes: build, setArea,
	shot, mood, calm...), lets it run for a few seconds, and writes what it built and how the
	camera and the light stand: a backdrop-scene/1 JSON that tools/gui_render draws in 3D (alone,
	or behind a GUI dump from tools/ui/screens).

		lune run tools/backdrop/scene -- --list                         the takes (tools/backdrop/takes.luau)
		lune run tools/backdrop/scene -- --takes title,dusk --out DIR    write DIR/<take>.json
		  --module skyline|city    which backdrop (default skyline)
		  --device pc|phone        the quality and the screen (default pc)
		  --calls gui.json         replay the backdrop calls a GUI dump recorded (tools/ui/screens
		                           records them: dump.backdropCalls) as a take named after the dump
		  --stats                  print the part and instance counts of each take
		  --places a,b|all --pack Id   a game's 3D places instead (client/UI/Stage, as a card's
		                           diorama shows them: Stage.usePlaces(pack.places), Stage.buildSet,
		                           the diorama's camera), one take per place; --time day|night|dusk
		                           (default the place's own); --device banner for the card's shape
	Then: node tools/gui_render/shoot.js --scene DIR/<take>.json [--dump gui.json] --png out.png
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Loader = require("../../tests/loader")

local I = roblox.Instance
local Enum = roblox.Enum

-- (Lune's CFrame.lookAt hands back the matrix transposed, the yaw mirrored; its fromMatrix is
-- right, so lookAt is built on it here as Roblox does it)
local CF = setmetatable({}, { __index = roblox.CFrame })
function CF.lookAt(at: any, target: any, upHint: any?): any
	local look = target - at
	if look.Magnitude < 1e-9 then
		return roblox.CFrame.new(at)
	end
	look = look.Unit
	local right = look:Cross(upHint or roblox.Vector3.new(0, 1, 0))
	if right.Magnitude < 1e-6 then
		right = look:Cross(roblox.Vector3.new(0, 0, 1))
	end
	right = right.Unit
	return roblox.CFrame.fromMatrix(at, right, right:Cross(look), -look)
end

-- ── command line ────────────────────────────────────────────────────────────
local args = {}
do
	local i = 1
	local list = process.args
	while i <= #list do
		local a = list[i]
		if string.sub(a, 1, 2) == "--" then
			local key = string.sub(a, 3)
			local value = list[i + 1]
			if value == nil or string.sub(value, 1, 2) == "--" then
				args[key] = true
			else
				args[key] = value
				i += 1
			end
		end
		i += 1
	end
end
local MODULE = if type(args.module) == "string" then args.module else "skyline"
local DEVICE = if type(args.device) == "string" then args.device else "pc"
local SCREENS = { pc = { 1440, 900 }, phone = { 390, 844 }, wide = { 1920, 1080 }, tablet = { 1024, 768 }, banner = { 900, 300 } }
local SCREEN = SCREENS[DEVICE] or SCREENS.pc
local OUT = if type(args.out) == "string" then args.out else "tools/backdrop/out/" .. MODULE .. "/" .. DEVICE

local Takes = require("./takes")
if args.list then
	for _, name in Takes.order do
		print(string.format("%-16s %s", name, Takes[name].note or ""))
	end
	return
end

-- ── what @lune/roblox leaves out, done the way Roblox does it ───────────────
for _, cls in { "Workspace", "WorldModel" } do
	roblox.implementMethod(cls, "BulkMoveTo", function(_, parts, cfs)
		for i, p in parts do
			p.CFrame = cfs[i]
		end
	end)
end
roblox.implementMethod("ParticleEmitter", "Emit", function() end)
roblox.implementMethod("ParticleEmitter", "Clear", function() end)
for _, cls in { "Part", "MeshPart", "WedgePart", "TrussPart", "CornerWedgePart" } do
	pcall(function()
		roblox.implementProperty(cls, "Position", function(self)
			return self.CFrame.Position
		end, function(self, v)
			self.CFrame = CF.new(v) * self.CFrame.Rotation
		end)
	end)
end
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
		end
	end
end)
-- the sun and the moon (Roblox works them out from ClockTime and GeographicLatitude: the sun
-- rises in the east, +X, stands south, +Z, at noon in the north, and sets in the west)
local function sunDirection(clock: number, latitude: number): any
	local h = (clock - 12) / 24 * math.pi * 2
	local phi = math.rad(latitude)
	local up = math.cos(phi) * math.cos(h)
	local east = -math.sin(h)
	local north = -math.sin(phi) * math.cos(h)
	return roblox.Vector3.new(east, up, -north).Unit
end
roblox.implementMethod("Lighting", "GetSunDirection", function(self)
	return sunDirection(self.ClockTime, self.GeographicLatitude)
end)
roblox.implementMethod("Lighting", "GetMoonDirection", function(self)
	return sunDirection((self.ClockTime + 12) % 24, self.GeographicLatitude)
end)
pcall(function()
	roblox.implementProperty("Camera", "ViewportSize", function()
		return roblox.Vector2.new(SCREEN[1], SCREEN[2])
	end, function() end)
end)

local stubSignal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end, Wait = function() end }
for _, ev in { "Changed", "AncestryChanged", "ChildAdded", "ChildRemoved", "DescendantAdded", "DescendantRemoving", "Destroying", "AttributeChanged" } do
	pcall(function()
		roblox.implementProperty("Instance", ev, function()
			return stubSignal
		end)
	end)
end
for _, m in { "GetPropertyChangedSignal", "GetAttributeChangedSignal" } do
	roblox.implementMethod("Instance", m, function()
		return stubSignal
	end)
end

-- ── the clock and the services ──────────────────────────────────────────────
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
	function s:Wait() end
	return s
end

local EASE = {
	Linear = function(t)
		return t
	end,
	Sine = function(t)
		return 0.5 - math.cos(t * math.pi) / 2
	end,
	Quad = function(t)
		return if t < 0.5 then 2 * t * t else 1 - (-2 * t + 2) ^ 2 / 2
	end,
}
local function lerpValue(a: any, b: any, t: number): any
	local ta = typeof(a)
	if ta == "number" and type(b) == "number" then
		return a + (b - a) * t
	elseif ta == "Color3" then
		return a:Lerp(b, t)
	elseif ta == "Vector3" then
		return a:Lerp(b, t)
	elseif ta == "CFrame" then
		return a:Lerp(b, t)
	end
	return if t >= 1 then b else a
end

local function newEnv()
	local env: any = { now = 0, delayed = {}, binds = {}, errors = {}, tweens = {} }
	local function schedule(at, fn, ...)
		table.insert(env.delayed, { at = at, fn = fn, args = table.pack(...) })
	end
	local function resume(co, ...)
		if coroutine.status(co) ~= "suspended" then
			return
		end
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			table.insert(env.errors, tostring(err))
		end
	end
	function env.runDue()
		for _ = 1, 100000 do
			local best, bi = nil, nil
			for i, d in env.delayed do
				if d.at <= env.now and (best == nil or d.at < best.at) then
					best, bi = d, i
				end
			end
			if not best then
				return
			end
			table.remove(env.delayed, bi)
			local ok, err = pcall(best.fn, table.unpack(best.args, 1, best.args.n))
			if not ok then
				table.insert(env.errors, tostring(err))
			end
		end
	end
	env.task = {
		delay = function(t, fn, ...)
			local co = if type(fn) == "thread" then fn else coroutine.create(fn)
			schedule(env.now + (tonumber(t) or 0), resume, co, ...)
			return co
		end,
		spawn = function(fn, ...)
			local co = if type(fn) == "thread" then fn else coroutine.create(fn)
			resume(co, ...)
			return co
		end,
		defer = function(fn, ...)
			local co = if type(fn) == "thread" then fn else coroutine.create(fn)
			schedule(env.now, resume, co, ...)
			return co
		end,
		wait = function(t)
			if not coroutine.isyieldable() then
				return 0
			end
			local co = coroutine.running()
			schedule(env.now + math.max(1 / 60, tonumber(t) or 0), resume, co)
			return coroutine.yield()
		end,
		cancel = function() end,
	}
	local render, heart = Signal(), Signal()
	env.RunService = {
		RenderStepped = render,
		Heartbeat = heart,
		Stepped = Signal(),
		PreRender = render,
		BindToRenderStep = function(_, name, prio, fn)
			env.binds[name] = { prio = prio, fn = fn }
		end,
		UnbindFromRenderStep = function(_, name)
			env.binds[name] = nil
		end,
		IsStudio = function()
			return false
		end,
		IsClient = function()
			return true
		end,
		IsServer = function()
			return false
		end,
	}
	env.TweenService = { Create = function(_, obj, info, goal)
		local tw = { Completed = stubSignal }
		function tw:Play()
			local from = {}
			for k in goal do
				local ok, v = pcall(function()
					return obj[k]
				end)
				from[k] = if ok then v else nil
			end
			table.insert(env.tweens, { obj = obj, goal = goal, from = from, t0 = env.now, d = math.max(1e-3, (info and info.Time) or 0), ease = EASE[(info and info.EasingStyle and info.EasingStyle.Name) or "Quad"] or EASE.Quad })
		end
		function tw:Cancel() end
		function tw:Pause() end
		return tw
	end }
	function env.stepTweens()
		local keep = {}
		for _, tw in env.tweens do
			local k = math.clamp((env.now - tw.t0) / tw.d, 0, 1)
			local e = tw.ease(k)
			for key, v in tw.goal do
				pcall(function()
					tw.obj[key] = if tw.from[key] ~= nil then lerpValue(tw.from[key], v, e) else v
				end)
			end
			if k < 1 then
				table.insert(keep, tw)
			end
		end
		env.tweens = keep
	end
	local dm = I.new("DataModel")
	local workspace = dm:GetService("Workspace")
	local terrain = I.new("Terrain")
	terrain.Parent = workspace
	local cam = I.new("Camera")
	cam.Parent = workspace
	workspace.CurrentCamera = cam
	cam.FieldOfView = 70
	local lighting = dm:GetService("Lighting")
	-- (offline, Lighting has no values until they're set: Roblox's own defaults)
	lighting.ClockTime = 14
	lighting.Brightness = 2
	lighting.Ambient = roblox.Color3.fromRGB(70, 70, 70)
	lighting.OutdoorAmbient = roblox.Color3.fromRGB(128, 128, 128)
	lighting.ExposureCompensation = 0
	lighting.GeographicLatitude = 41.733
	lighting.FogStart = 0
	lighting.FogEnd = 100000
	lighting.FogColor = roblox.Color3.fromRGB(192, 192, 192)
	lighting.EnvironmentDiffuseScale = 0
	lighting.EnvironmentSpecularScale = 0
	env.dm, env.workspace, env.camera, env.lighting = dm, workspace, cam, lighting
	local touch = DEVICE == "phone" or DEVICE == "tablet"
	env.UIS = { TouchEnabled = touch, KeyboardEnabled = not touch, MouseEnabled = not touch, GamepadEnabled = false, InputBegan = Signal(), LastInputTypeChanged = Signal() }
	local playerGui = I.new("Folder")
	playerGui.Name = "PlayerGui"
	local player = { Name = "Tester", UserId = 1, DisplayName = "Tester" }
	function player:FindFirstChildOfClass(cls)
		return if cls == "PlayerGui" then playerGui else nil
	end
	function player:WaitForChild()
		return playerGui
	end
	env.services = {
		Workspace = workspace,
		Lighting = lighting,
		RunService = env.RunService,
		TweenService = env.TweenService,
		UserInputService = env.UIS,
		Players = { LocalPlayer = player },
		Debris = { AddItem = function(_, obj, t)
			schedule(env.now + (t or 10), function()
				pcall(function()
					obj:Destroy()
				end)
			end)
		end },
		ReplicatedStorage = nil, -- set below (the shared tree)
	}
	-- one frame of the client: the render steps in Roblox's order, the tweens, the waits
	function env.step(dt: number)
		env.now += dt
		env.runDue()
		env.stepTweens()
		render:Fire(dt)
		local list = {}
		for name, b in env.binds do
			table.insert(list, { name = name, prio = b.prio, fn = b.fn })
		end
		table.sort(list, function(a, b)
			return a.prio < b.prio
		end)
		for _, b in list do
			local ok, err = pcall(b.fn, dt)
			if not ok then
				table.insert(env.errors, "render step " .. b.name .. ": " .. tostring(err))
				env.binds[b.name] = nil
			end
		end
		heart:Fire(dt)
	end
	function env.run(seconds: number, fps: number?)
		local dt = 1 / (fps or 30)
		local n = math.max(1, math.floor(seconds / dt + 0.5))
		for _ = 1, n do
			env.step(dt)
		end
	end
	cam.CFrame = CF.new(0, 10, 0)
	pcall(function()
		(cam :: any).ViewportSize = roblox.Vector2.new(SCREEN[1], SCREEN[2])
	end)
	env.viewport = roblox.Vector2.new(SCREEN[1], SCREEN[2])
	return env
end

-- ── loading the module in a fresh client ────────────────────────────────────
-- Roblox's Random, seeded and repeatable (a small xorshift: the same seed, the same city)
local Rand = {}
Rand.__index = Rand
function Rand.new(seed: number?): any
	local s = math.floor(math.abs(seed or 1)) % 2147483647
	if s == 0 then
		s = 88172645
	end
	return setmetatable({ s = s }, Rand)
end
function Rand:_next(): number
	local x = self.s
	x = bit32.bxor(x, bit32.lshift(x, 13))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.lshift(x, 5))
	self.s = x
	return x / 4294967296
end
function Rand:NextNumber(a: number?, b: number?): number
	local lo, hi = a or 0, b or 1
	return lo + self:_next() * (hi - lo)
end
function Rand:NextInteger(a: number, b: number): number
	return a + math.floor(self:_next() * (b - a + 1))
end
function Rand:NextUnitVector(): any
	local z = self:NextNumber(-1, 1)
	local t = self:NextNumber(0, math.pi * 2)
	local r = math.sqrt(1 - z * z)
	return roblox.Vector3.new(r * math.cos(t), r * math.sin(t), z)
end
function Rand:Shuffle(t: { any })
	for i = #t, 2, -1 do
		local j = self:NextInteger(1, i)
		t[i], t[j] = t[j], t[i]
	end
end
function Rand:Clone(): any
	return setmetatable({ s = self.s }, Rand)
end

local MODULES = { skyline = "BackdropSkyline", city = "BackdropCity" }
local function loadBackdrop(env: any, path: { string }?): any
	Loader.clear()
	local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	local rs = { Name = "ReplicatedStorage" }
	function rs:WaitForChild(name)
		return if name == "LifeSim" then shared else nil
	end
	function rs:FindFirstChild(name)
		return if name == "LifeSim" then shared else nil
	end
	env.services.ReplicatedStorage = rs
	local game = { Workspace = env.workspace, Lighting = env.lighting }
	function game:GetService(name)
		local s = env.services[name]
		if s == nil and path then
			-- (a UI module asks for more than a backdrop does: a folder stands in)
			s = I.new("Folder")
			s.Name = tostring(name)
			env.services[name] = s
		end
		if s == nil then
			error("no service " .. tostring(name) .. " offline", 2)
		end
		return s
	end
	function game:FindService(name)
		return env.services[name]
	end
	Loader.globals = {
		game = game,
		workspace = env.workspace,
		Instance = I,
		UDim = roblox.UDim,
		UDim2 = roblox.UDim2,
		Vector2 = roblox.Vector2,
		Vector3 = roblox.Vector3,
		CFrame = CF,
		Color3 = roblox.Color3,
		Enum = Enum,
		Font = roblox.Font,
		NumberRange = roblox.NumberRange,
		NumberSequence = roblox.NumberSequence,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		ColorSequence = roblox.ColorSequence,
		ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		Rect = roblox.Rect,
		Random = Rand,
		BrickColor = roblox.BrickColor,
		PhysicalProperties = roblox.PhysicalProperties,
		TweenInfo = { new = function(t, style, dir)
			return { Time = t, EasingStyle = style, EasingDirection = dir }
		end },
		task = env.task,
		warn = function(...)
			table.insert(env.errors, "warn: " .. table.concat(table.pack(...) :: any, " "))
		end,
		tick = function()
			return env.now
		end,
		time = function()
			return env.now
		end,
		os = setmetatable({ clock = function()
			return env.now
		end }, { __index = os }),
		debug = setmetatable({ profilebegin = function() end, profileend = function() end }, { __index = debug }),
	}
	if path then
		-- (another client module: { "UI", "Stage" }; with the shared tree, for the pack)
		local node = client
		for _, name in path do
			node = node:FindFirstChild(name)
			assert(node, "no module client/" .. table.concat(path, "/"))
		end
		return Loader.require(node), shared
	end
	local node = client:FindFirstChild(MODULES[MODULE] or MODULE)
	assert(node, "no module client/" .. tostring(MODULES[MODULE] or MODULE))
	return Loader.require(node)
end

-- ── the dump ────────────────────────────────────────────────────────────────
local function r3(n: number): number
	return math.floor(n * 1000 + 0.5) / 1000
end
local function v3(v: any): { number }
	return { r3(v.X), r3(v.Y), r3(v.Z) }
end
local function c3(c: any): { number }
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end
local function cf12(cf: any): { number }
	local c = table.pack(cf:GetComponents())
	local out = {}
	for i = 1, 12 do
		out[i] = r3(c[i])
	end
	return out
end
local function seqFirst(s: any): number
	local ok, v = pcall(function()
		return s.Keypoints[1].Value
	end)
	return if ok and type(v) == "number" then v else 0
end
local function seqMid(s: any): number
	local ok, v = pcall(function()
		local k = s.Keypoints
		local total = 0
		for _, kp in k do
			total += kp.Value
		end
		return total / #k
	end)
	return if ok and type(v) == "number" then v else 0
end
local function colorSeq(s: any): { { number } }
	local out = {}
	pcall(function()
		for _, kp in s.Keypoints do
			table.insert(out, c3(kp.Value))
		end
	end)
	return out
end

local function hidden(d: any): boolean
	-- (a part or an emitter under a disabled or see-through holder doesn't show)
	return false
end

-- an attachment's frame in the world (Lune doesn't work WorldCFrame out)
local function attWorld(att: any): CFrame
	local host = att.Parent
	local base = if host and host:IsA("BasePart") then host.CFrame elseif host and host:IsA("Attachment") then attWorld(host) else CFrame.new()
	return base * att.CFrame
end

local function dumpScene(env: any, take: string, mod: any): (any, any)
	local parts, lights, emitters, texts = {}, {}, {}, {}
	local counts = { parts = 0, instances = 0, lights = 0, emitters = 0, guis = 0, meshparts = 0, byFolder = {} }
	local function folderOf(d: any): string
		local a = d.Parent
		local name = "?"
		while a and a ~= env.workspace do
			if a.Parent and (a.Parent.Name == "LifeSimSkyline" or a.Parent.Name == "LifeSimBackdrop") then
				name = a.Name
			end
			a = a.Parent
		end
		return name
	end
	for _, d in env.workspace:GetDescendants() do
		if d == env.camera or d:IsA("Terrain") then
			continue
		end
		counts.instances += 1
		if d:IsA("BasePart") then
			counts.parts += 1
			if d:IsA("MeshPart") then
				counts.meshparts += 1
			end
			local f = folderOf(d)
			counts.byFolder[f] = (counts.byFolder[f] or 0) + 1
			if d.Transparency < 0.99 then
				table.insert(parts, {
					name = d.Name,
					class = d.ClassName,
					shape = if d:IsA("Part") then d.Shape.Name else "Block",
					size = v3(d.Size),
					cframe = cf12(d.CFrame),
					color = c3(d.Color),
					material = d.Material.Name,
					transparency = r3(d.Transparency),
					reflectance = r3(d.Reflectance),
				})
			end
		elseif d:IsA("Beam") and (d.Texture == nil or tostring(d.Texture) == "") and d.Attachment0 and d.Attachment1 then
			-- (a beam as one straight stroke, a thin plate facing the camera: what Roblox draws of one far away)
			counts.beams = (counts.beams or 0) + 1
			local p0, p1 = attWorld(d.Attachment0).Position, attWorld(d.Attachment1).Position
			local wide, long = (d.Width0 + d.Width1) / 2, (p1 - p0).Magnitude
			if long > 0.01 and wide > 0.01 then
				local x = (p1 - p0).Unit
				local z = x:Cross((env.camera.CFrame.Position - p0):Cross(x)).Unit
				table.insert(parts, { name = "Beam", class = "Part", shape = "Block", size = { long * 1.03, wide, 0.02 }, cframe = cf12(roblox.CFrame.fromMatrix((p0 + p1) / 2, x, z:Cross(x), z)), color = colorSeq(d.Color)[1][1] and c3(d.Color.Keypoints[1].Value) or { 1, 1, 1 }, material = "Neon", transparency = r3(d.Transparency.Keypoints[1].Value), reflectance = 0 })
			end
		elseif d:IsA("Light") then
			counts.lights += 1
			local host = d.Parent
			local pos = if host and host:IsA("BasePart") then host.CFrame.Position elseif host and host:IsA("Attachment") then attWorld(host).Position else nil
			if pos and d.Enabled then
				table.insert(lights, { kind = d.ClassName, pos = v3(pos), color = c3(d.Color), range = r3(d.Range), brightness = r3(d.Brightness) })
			end
		elseif d:IsA("ParticleEmitter") then
			counts.emitters += 1
			local host = d.Parent
			local pos, box = nil, { 0, 0, 0 }
			local up = { 0, 1, 0 }
			if host and host:IsA("BasePart") then
				pos = host.CFrame.Position
				box = v3(host.Size)
				up = v3(host.CFrame.UpVector)
			elseif host and host:IsA("Attachment") then
				local w = attWorld(host)
				pos = w.Position
				up = v3(w.UpVector)
			end
			if pos and d.Enabled and d.Rate > 0 then
				table.insert(emitters, {
					pos = v3(pos), box = box, up = up,
					texture = tostring(d.Texture), colors = colorSeq(d.Color), rate = r3(d.Rate),
					life = { r3(d.Lifetime.Min), r3(d.Lifetime.Max) }, speed = { r3(d.Speed.Min), r3(d.Speed.Max) },
					size = r3(seqMid(d.Size)), size0 = r3(seqFirst(d.Size)), transparency = r3(seqMid(d.Transparency)),
					squash = r3(seqMid(d.Squash)), light = r3(d.LightEmission), dir = d.EmissionDirection.Name,
					spread = { r3(d.SpreadAngle.X), r3(d.SpreadAngle.Y) }, accel = v3(d.Acceleration),
					shape = d.Shape.Name,
				})
			end
		elseif d:IsA("SurfaceGui") then
			counts.guis += 1
			local host = d.Parent
			if host and host:IsA("BasePart") then
				for _, label in d:GetDescendants() do
					if label:IsA("TextLabel") and label.Text ~= "" and label.Visible then
						local pos, sz = label.Position, label.Size
						table.insert(texts, {
							cframe = cf12(host.CFrame), size = v3(host.Size), face = d.Face.Name, text = label.Text, color = c3(label.TextColor3),
							bg = if label.BackgroundTransparency < 1 then c3(label.BackgroundColor3) else nil,
							box = { pos.X.Scale, pos.Y.Scale, sz.X.Scale, sz.Y.Scale },
							transparency = r3(label.TextTransparency),
						})
					end
				end
			end
		end
	end
	-- the camera-relative layers (rain round the eye) live under the camera too
	for _, d in env.camera:GetDescendants() do
		counts.instances += 1
	end
	local L = env.lighting
	local function effect(cls: string): any
		local found = {}
		for _, c in L:GetChildren() do
			if c:IsA(cls) and c.Enabled ~= false then
				table.insert(found, c)
			end
		end
		return found
	end
	local grade = { tint = { 255, 255, 255 }, brightness = 0, contrast = 0, saturation = 0 }
	for _, g in effect("ColorCorrectionEffect") do
		local t = c3(g.TintColor)
		grade.tint = { math.floor(grade.tint[1] * t[1] / 255), math.floor(grade.tint[2] * t[2] / 255), math.floor(grade.tint[3] * t[3] / 255) }
		grade.brightness += g.Brightness
		grade.contrast += g.Contrast
		grade.saturation += g.Saturation
	end
	local bloom = nil
	for _, b in effect("BloomEffect") do
		bloom = { intensity = r3(b.Intensity), size = r3(b.Size), threshold = r3(b.Threshold) }
	end
	local dof = nil
	for _, b in effect("DepthOfFieldEffect") do
		dof = { far = r3(b.FarIntensity), near = r3(b.NearIntensity), focus = r3(b.FocusDistance), radius = r3(b.InFocusRadius) }
	end
	local sunrays = nil
	for _, b in effect("SunRaysEffect") do
		sunrays = { intensity = r3(b.Intensity), spread = r3(b.Spread) }
	end
	local atmo = L:FindFirstChildOfClass("Atmosphere")
	local sky = L:FindFirstChildOfClass("Sky")
	local clouds = env.workspace.Terrain and env.workspace.Terrain:FindFirstChildOfClass("Clouds")
	local stats = nil
	if mod and type(mod.stats) == "function" then
		local ok, s = pcall(mod.stats)
		stats = if ok then s else nil
	end
	local doc = {
		format = "backdrop-scene/1",
		module = MODULE,
		device = DEVICE,
		take = take,
		screen = SCREEN,
		time = r3(env.now),
		camera = { cframe = cf12(env.camera.CFrame), fov = r3(env.camera.FieldOfView) },
		lighting = {
			clock = r3(L.ClockTime),
			brightness = r3(L.Brightness),
			ambient = c3(L.Ambient),
			outdoor = c3(L.OutdoorAmbient),
			exposure = r3(L.ExposureCompensation),
			latitude = r3(L.GeographicLatitude),
			sun = v3(L:GetSunDirection()),
			moon = v3(L:GetMoonDirection()),
			fog = { start = r3(L.FogStart), finish = r3(L.FogEnd), color = c3(L.FogColor) },
			atmosphere = if atmo then { density = r3(atmo.Density), offset = r3(atmo.Offset), color = c3(atmo.Color), decay = c3(atmo.Decay), glare = r3(atmo.Glare), haze = r3(atmo.Haze) } else nil,
			grade = grade,
			bloom = bloom,
			dof = dof,
			sunrays = sunrays,
			sky = if sky then { stars = sky.StarCount, bodies = sky.CelestialBodiesShown } else nil,
			clouds = if clouds and clouds.Enabled then { cover = r3(clouds.Cover), density = r3(clouds.Density), color = c3(clouds.Color) } else nil,
		},
		parts = parts,
		lights = lights,
		emitters = emitters,
		texts = texts,
		counts = counts,
		stats = stats,
		errors = env.errors,
	}
	return doc, counts
end

-- ── a take ──────────────────────────────────────────────────────────────────
local function runTake(name: string, steps: { any }): any
	local env = newEnv()
	local mod = loadBackdrop(env)
	for _, s in steps do
		local op = s[1]
		local ok, err = pcall(function()
			if op == "wait" then
				env.run(s[2] or 1)
			elseif op == "build" then
				env.task.spawn(function()
					mod.build(s[2])
				end)
				env.run(s[3] or 2)
			elseif op == "call" then
				local fn = mod[s[2]]
				if type(fn) == "function" then
					fn(table.unpack(s, 3))
				end
			else
				local fn = mod[op]
				if type(fn) == "function" then
					fn(table.unpack(s, 2))
				end
			end
		end)
		if not ok then
			table.insert(env.errors, string.format("step %s: %s", tostring(op), tostring(err)))
		end
	end
	return env, mod
end

-- ── a place (--places): built the way a card's diorama builds it ─────────────
local function runPlace(setId: string): (any, any)
	local env = newEnv()
	local Stage, shared = loadBackdrop(env, { "UI", "Stage" })
	if type(args.pack) == "string" then
		Loader.require(shared.Config).pack = args.pack
	end
	local pack = Loader.require(shared.Pack)
	Stage.usePlaces(pack.places)
	local world = I.new("Model")
	world.Name = "Place"
	world.Parent = env.workspace
	local time = if type(args.time) == "string" then args.time else nil
	local ok, meta, light = pcall(Stage.buildSet, world, setId, time, nil, setId .. ":0")
	if not ok then
		table.insert(env.errors, "build " .. setId .. ": " .. tostring(meta))
		return env, nil
	end
	-- the ViewportFrame's light, as the scene's: its ambient, and a sun along its direction
	local L = env.lighting
	local function rgb(t: any, d: any): any
		return if type(t) == "table" then roblox.Color3.fromRGB(t[1], t[2], t[3]) else d
	end
	L.Ambient = rgb(light and light.ambient, roblox.Color3.fromRGB(150, 150, 160))
	L.OutdoorAmbient = L.Ambient
	L.Brightness = 2
	local night = (meta and meta.time == "night") or time == "night"
	L.ClockTime = if night then 22 else 14
	local cam = env.camera
	cam.FieldOfView = 34
	cam.CFrame = CF.lookAt(roblox.Vector3.new(1.5, 5.4, 19), roblox.Vector3.new(0, 3.6, 0))
	env.run(0.5)
	return env, nil
end

-- ── which takes ─────────────────────────────────────────────────────────────
local jobs = {}
if type(args.places) == "string" then
	local names = {}
	if args.places == "all" then
		local env = newEnv()
		local Stage, shared = loadBackdrop(env, { "UI", "Stage" })
		if type(args.pack) == "string" then
			Loader.require(shared.Config).pack = args.pack
		end
		Stage.usePlaces(Loader.require(shared.Pack).places)
		names = Stage.setIds()
	else
		for name in string.gmatch(args.places, "[^,%s]+") do
			table.insert(names, name)
		end
	end
	for _, name in names do
		table.insert(jobs, { name = name, place = true })
	end
end
if type(args.calls) == "string" then
	for file in string.gmatch(args.calls, "[^,]+") do
		local doc = serde.decode("json", fs.readFile(file))
		local steps = Takes.fromCalls(doc.backdropCalls or {}, doc.state)
		local base = string.match(file, "([^/]+)%.json$") or "calls"
		table.insert(jobs, { name = base, steps = steps })
	end
end
if type(args.takes) == "string" then
	for name in string.gmatch(args.takes, "[^,%s]+") do
		if name == "all" then
			for _, n in Takes.order do
				table.insert(jobs, { name = n, steps = Takes[n].steps })
			end
		elseif Takes[name] then
			table.insert(jobs, { name = name, steps = Takes[name].steps })
		else
			print("no take " .. name .. " (--list)")
		end
	end
end
if #jobs == 0 then
	print("nothing to do: --takes a,b | --calls gui.json | --places a,b --pack Id | --list")
	process.exit(1)
end

fs.writeDir(OUT)
local bad = 0
for _, job in jobs do
	local t0 = os.clock()
	local env, mod
	if job.place then
		env, mod = runPlace(job.name)
	else
		env, mod = runTake(job.name, job.steps)
	end
	local doc, counts = dumpScene(env, job.name, mod)
	fs.writeFile(OUT .. "/" .. job.name .. ".json", serde.encode("json", doc, false))
	local real = 0
	for _, e in env.errors do
		if string.sub(e, 1, 6) ~= "warn: " then
			real += 1
		end
	end
	if real > 0 then
		bad += 1
	end
	local folders = {}
	for f, n in counts.byFolder do
		table.insert(folders, f .. " " .. n)
	end
	table.sort(folders)
	print(string.format("  %-14s %5d parts (%d shown)  %5d instances  %3d lights  %3d emitters  %.1fs%s", job.name, counts.parts, #doc.parts, counts.instances, counts.lights, counts.emitters, os.clock() - t0, if real > 0 then "  ERRORS" else ""))
	if args.stats then
		print("                 " .. table.concat(folders, ", "))
	end
	for _, e in env.errors do
		print("        " .. string.sub(e, 1, 400))
	end
end
print(string.format("%d take(s) -> %s/", #jobs, OUT))
if bad > 0 then
	process.exit(1)
end
