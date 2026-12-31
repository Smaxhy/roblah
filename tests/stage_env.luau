--[[
	A STAGE ENVIRONMENT, OFFLINE: the client's 3D code (client/OpeningCutscene, client/TitleStage,
	client/BackdropSkyline, client/Cinematics) on real @lune/roblox instances with the services stood
	in for and a virtual clock. It is tools/backdrop/scene.luau's own environment, made shareable.

		local Stage = require("./stage_env")
		local env = Stage.new({ device = "pc" | "phone" })
		local mod = env.load("OpeningCutscene")         a client module (env.shared: the shared tree)
		env.task.spawn(fn)                               code that yields
		env.run(seconds, fps?) / env.step(dt)            time passes: frames, delays, tweens, Debris
		env.errors / env.warnings                        what went wrong
		env.press(button) / env.key(keycode)             a click; a key or a pad's button
]]

local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local CF: any = require("./cframe")

local I = roblox.Instance
local Enum = roblox.Enum
local DEVICE = "pc"
local SCREENS = { pc = { 1366, 768 }, laptop = { 1366, 768 }, phone = { 844, 390 }, tall = { 390, 844 }, tablet = { 1024, 768 }, wide = { 1920, 1080 } }
local SCREEN = SCREENS.pc

-- ── what @lune/roblox leaves out, done the way Roblox does it ───────────────
for _, cls in { "Workspace", "WorldModel" } do
	roblox.implementMethod(cls, "BulkMoveTo", function(_, parts, cfs)
		for i, p in parts do
			p.CFrame = cfs[i]
		end
	end)
end
-- (tests/ear hears and sees through these: one method can be stood in for once only)
local ears: any = {}
roblox.implementMethod("ParticleEmitter", "Emit", function(e, n)
	if ears.burst then
		ears.burst(e, n)
	end
end)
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
-- (a part has them too, when nobody moved its pivot)
roblox.implementMethod("BasePart", "GetPivot", function(self)
	return self.CFrame
end)
roblox.implementMethod("BasePart", "PivotTo", function(self, cf)
	self.CFrame = cf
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
for _, ev in { "Changed", "AncestryChanged", "ChildAdded", "ChildRemoved", "DescendantRemoving", "Destroying", "AttributeChanged" } do
	pcall(function()
		roblox.implementProperty("Instance", ev, function()
			return stubSignal
		end)
	end)
end
-- (who waits for new parts of a body; StageEnv.came(part) tells them of one, as Roblox does by itself)
local waits: { [any]: { of: any, fn: (any) -> () } } = {}
pcall(function()
	roblox.implementProperty("Instance", "DescendantAdded", function(self)
		return { Connect = function(_, fn: (any) -> ())
			local key = {}
			waits[key] = { of = self, fn = fn }
			return { Connected = true, Disconnect = function()
				waits[key] = nil
			end }
		end, Wait = function() end }
	end)
end)
local function came(part: any)
	for _, w in table.clone(waits) do
		if part:IsDescendantOf(w.of) then
			w.fn(part)
		end
	end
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
	function s:Count(): number
		return #list
	end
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

-- buttons' events, kept by a tag on the instance (lune hands back a new userdata every lookup)
local handlers: { [string]: any } = {}
local nextTag = 0
for _, cls in { "TextButton", "ImageButton" } do
	for _, ev in { "Activated", "MouseEnter", "MouseLeave", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up", "SelectionGained", "SelectionLost", "InputBegan", "InputEnded" } do
		pcall(function()
			roblox.implementProperty(cls, ev, function(self)
				return { Connect = function(_, fn)
					local tag = self:GetAttribute("_h")
					if not tag then
						nextTag += 1
						tag = "h" .. nextTag
						self:SetAttribute("_h", tag)
					end
					handlers[tag] = handlers[tag] or {}
					table.insert(handlers[tag], { event = ev, fn = fn })
					return { Connected = true, Disconnect = function() end }
				end }
			end)
		end)
	end
end

local function newEnv()
	local env: any = { now = 0, delayed = {}, binds = {}, errors = {}, tweens = {} }
	-- (a check of what is left in memory: Roblox lets go of a destroyed button's own events, this list doesn't)
	function env.forgetButtons()
		table.clear(handlers)
	end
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
			-- (as Roblox's own: it gives back how long it really was)
			local co, since = coroutine.running(), env.now
			schedule(since + math.max(1 / 60, tonumber(t) or 0), resume, co)
			coroutine.yield()
			return env.now - since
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
		local tw = { Completed = Signal() }
		function tw:Play()
			local from = {}
			for k in goal do
				local ok, v = pcall(function()
					return obj[k]
				end)
				from[k] = if ok then v else nil
			end
			table.insert(env.tweens, { obj = obj, goal = goal, from = from, t0 = env.now, d = math.max(1e-3, (info and info.Time) or 0), done = tw.Completed, ease = EASE[(info and info.EasingStyle and info.EasingStyle.Name) or "Quad"] or EASE.Quad })
		end
		function tw:Cancel() end
		function tw:Pause() end
		return tw
	end }
	function env.stepTweens()
		local keep, over = {}, {}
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
			else
				table.insert(over, tw.done)
			end
		end
		env.tweens = keep
		for _, sig in over do
			sig:Fire(Enum.PlaybackState.Completed)
		end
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
	env.came = came
	env.UIS = { TouchEnabled = touch, KeyboardEnabled = not touch, MouseEnabled = not touch, GamepadEnabled = false, InputBegan = Signal(), LastInputTypeChanged = Signal() }
	local playerGui = I.new("Folder")
	playerGui.Name = "PlayerGui"
	local attributes: { [string]: any } = {}
	env.attributes = attributes
	env.playerGui = playerGui
	local player = { Name = "Tester", UserId = 1, DisplayName = "Tester" }
	function player:GetAttribute(name)
		return attributes[name]
	end
	function player:SetAttribute(name, v)
		attributes[name] = v
	end
	function player:GetAttributeChangedSignal()
		return Signal()
	end
	player.PlayerGui = playerGui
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

local Stage = {}

function Stage.new(opts: any?): any
	opts = opts or {}
	DEVICE = opts.device or "pc"
	SCREEN = opts.screen or SCREENS[DEVICE] or SCREENS.pc
	local env = newEnv()
	env.warnings = {}
	Loader.clear()
	local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	env.shared, env.client = shared, client
	local rs: any = { Name = "ReplicatedStorage" }
	function rs:WaitForChild(name)
		return if name == "LifeSim" then shared else nil
	end
	function rs:FindFirstChild(name)
		return if name == "LifeSim" then shared else nil
	end
	env.services.ReplicatedStorage = rs
	env.services.ContentProvider = { PreloadAsync = function() end }
	env.services.GuiService = { SelectedObject = nil, GetGuiInset = function()
		return roblox.Vector2.new(0, 58), roblox.Vector2.zero
	end, MenuIsOpen = false }
	local game: any = { Workspace = env.workspace, Lighting = env.lighting, IsLoaded = function()
		return true
	end }
	function game:GetService(name)
		local s = env.services[name]
		if s == nil then
			s = I.new("Folder")
			s.Name = tostring(name)
			env.services[name] = s
		end
		return s
	end
	function game:FindService(name)
		return env.services[name]
	end
	Loader.globals = {
		game = game, workspace = env.workspace, Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
		CFrame = CF, Color3 = roblox.Color3, Enum = Enum, Font = roblox.Font, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		Rect = roblox.Rect, Random = Rand, BrickColor = roblox.BrickColor, PhysicalProperties = roblox.PhysicalProperties, Ray = roblox.Ray,
		TweenInfo = { new = function(t, style, dir)
			return { Time = t, EasingStyle = style, EasingDirection = dir }
		end },
		task = env.task,
		warn = function(...)
			local words = {}
			for i, v in table.pack(...) do
				if i ~= "n" then
					table.insert(words, tostring(v))
				end
			end
			local said = table.concat(words, " ")
			-- (Hunter/MonsterKit's one line when EditableMesh isn't there: offline it never is)
			if string.find(said, "[BitLeveling] kit: the monsters stay plain blocks:", 1, true) == 1 then
				return
			end
			table.insert(env.warnings, said)
		end,
		print = if opts.loud then print else function() end,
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
	-- (a monster's welds are read as it's built: Actors.monster puts its root far off at once)
	local function readWelds()
		local Monsters = Loader.require(shared.Hunter.Monsters)
		local build = Monsters.build
		if not Monsters._settled then
			Monsters._settled = true
			Monsters.build = function(...)
				local model = build(...)
				if model then
					Stage.settleModel(model)
				end
				return model
			end
		end
	end
	function env.load(...): any
		pcall(readWelds)
		local node = client
		for _, name in { ... } do
			node = node:FindFirstChild(name)
			assert(node, "no client module " .. tostring(name))
		end
		local m = Loader.require(node)
		-- (EAR=1: what every scene sounds like is written down as it ends: tests/ear)
		if (...) == "Cinematics" and select("#", ...) == 1 and process.env.EAR and not env.heardBy then
			env.heardBy = true
			;(require("./ear") :: any).over(env, m, process.env.EAR == "long")
		end
		return m
	end
	function env.hunter(name: string): any
		return Loader.require(shared.Hunter[name])
	end
	function env.press(btn: any, event: string?): number
		local n = 0
		for _, h in handlers[btn:GetAttribute("_h") or ""] or {} do
			if h.event == (event or "Activated") then
				env.task.spawn(h.fn)
				n += 1
			end
		end
		return n
	end
	function env.key(code: any, kind: any?)
		env.UIS.InputBegan:Fire({ KeyCode = code, UserInputType = kind or Enum.UserInputType.Keyboard, Position = roblox.Vector3.zero, UserInputState = Enum.UserInputState.Begin }, false)
	end
	-- every actor's limbs put where its joints say (before a picture, or a measure)
	env.monsterRigs = {}
	function env.settle(list: any?)
		if list then
			for _, a in list do
				if a.model.Parent then
					Stage.settleModel(a.model, a.rig)
				end
			end
			return
		end
		for _, m in env.workspace:GetDescendants() do
			if m:IsA("Model") and m:GetAttribute("Actor") then
				Stage.settleModel(m)
			end
		end
	end
	env.UIS.InputEnded, env.UIS.InputChanged = Signal(), Signal()
	return env
end

-- ── what the physics solver does in Roblox: limbs follow their joints from the anchored root ──
-- (each rig's parts are numbered; what's welded keeps its place on what it's welded to)
function Stage.settleModel(model: any, rigged: any?)
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local parts, byKey = {}, {}
	local nextKey = model:GetAttribute("_keys") or 0
	local fresh = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local k = d:GetAttribute("_k")
			if not k then
				nextKey += 1
				k = nextKey
				d:SetAttribute("_k", k)
				fresh[k] = true
			end
			table.insert(parts, d)
			byKey[k] = d
		end
	end
	model:SetAttribute("_keys", nextKey)
	local motorOf, links = {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			if d.Enabled and d.Part0 and d.Part1 then
				local k = d.Part1:GetAttribute("_k")
				if k then
					motorOf[k] = d
				end
			end
		elseif (d:IsA("WeldConstraint") or d:IsA("Weld")) and d.Part0 and d.Part1 then
			local a, b = d.Part0:GetAttribute("_k"), d.Part1:GetAttribute("_k")
			if a and b then
				links[a] = links[a] or {}
				links[b] = links[b] or {}
				-- (a weld keeps the place it was made with: read off the parts the first time only, as
				-- a root moved by itself since would stretch it a little more at every settling)
				local rel = d:GetAttribute("_rel")
				if not rel then
					rel = d.Part0.CFrame:Inverse() * d.Part1.CFrame
					d:SetAttribute("_rel", rel)
				end
				table.insert(links[a], { b, rel })
				table.insert(links[b], { a, rel:Inverse() })
			end
		end
	end
	local done, order = {}, {}
	local rootK = root:GetAttribute("_k")
	-- (joints first, from the root out)
	done[rootK] = root.CFrame
	table.insert(order, rootK)
	local moved = true
	while moved do
		moved = false
		for k, m in motorOf do
			if not done[k] then
				local from = m.Part0:GetAttribute("_k")
				if done[from] then
					local tf = CF.new()
					if rigged and rigged.joints then
						local j = rigged.joints[(string.gsub(m.Name, "Joint$", ""))]
						local ok, v = pcall(function()
							return j.Transform
						end)
						if ok and v then
							tf = v
						end
					end
					done[k] = done[from] * m.C0 * tf * m.C1:Inverse()
					table.insert(order, k)
					moved = true
				end
			end
		end
		local i = 1
		while i <= #order do
			local a = order[i]
			for _, l in links[a] or {} do
				local b = l[1]
				if not done[b] and not motorOf[b] then
					done[b] = done[a] * l[2]
					table.insert(order, b)
					moved = true
				end
			end
			i += 1
		end
	end
	for k, cf in done do
		if k ~= rootK then
			byKey[k].CFrame = cf
		end
	end
end
do
	-- (a BindableEvent's Event: one bus an instance)
	local buses = {}
	local function bus(self)
		local k = self:GetAttribute("_bus")
		if not k then
			k = #buses + 1
			self:SetAttribute("_bus", k)
			buses[k] = {}
		end
		return buses[k]
	end
	pcall(roblox.implementProperty, "BindableEvent", "Event", function(self)
		local b = bus(self)
		return { Connect = function(_, fn)
			table.insert(b, fn)
			return { Disconnect = function()
				local i = table.find(b, fn)
				if i then
					table.remove(b, i)
				end
			end }
		end }
	end)
	pcall(roblox.implementMethod, "BindableEvent", "Fire", function(self, ...)
		for _, fn in bus(self) do
			fn(...)
		end
	end)
end
pcall(function()
	-- (the place a weld keeps grows with it: settleModel)
	local function rel(w, k)
		local r = w:GetAttribute("_rel")
		if r then
			w:SetAttribute("_rel", CF.new(r.Position * k) * r.Rotation)
		end
	end
	roblox.implementMethod("Model", "ScaleTo", function(self, to)
		-- (Roblox's is absolute: asked twice for half its size it is still half, not a quarter)
		local k = to / (self:GetAttribute("StageScale") or 1)
		self:SetAttribute("StageScale", to)
		local pivot = self.PrimaryPart and self.PrimaryPart.CFrame.Position or roblox.Vector3.zero
		for _, d in self:GetDescendants() do
			if d:IsA("BasePart") then
				local at = d.CFrame
				d.Size = d.Size * k
				d.CFrame = CF.new(pivot + (at.Position - pivot) * k) * at.Rotation
			elseif d:IsA("JointInstance") then
				d.C0 = CF.new(d.C0.Position * k) * d.C0.Rotation
				d.C1 = CF.new(d.C1.Position * k) * d.C1.Rotation
				rel(d, k)
			elseif d:IsA("WeldConstraint") then
				rel(d, k)
			elseif d:IsA("Attachment") then
				d.CFrame = CF.new(d.CFrame.Position * k) * d.CFrame.Rotation
			elseif d:IsA("SpecialMesh") then
				d.Offset = d.Offset * k
				if d.MeshType == Enum.MeshType.FileMesh then
					d.Scale = d.Scale * k
				end
			end
		end
	end)
end)

Stage.roblox = roblox
Stage.ears = ears
Stage.Loader = Loader
Stage.CF = CF
return Stage
