--[[
	THE ENGINE'S STAND-IN (tools/ingame): what Roblox does under the game's code and the UI rig
	(tools/ui/rig, over tests/harness) leaves out, so that the real server and the real client can play
	a fight here, on a virtual clock:

	  bodies    a Humanoid walks where it is told, turns, falls, jumps, is thrown, stops at walls and floors
	            (LinearVelocity and VectorForce too); every weld and Motor6D carries its parts
	  rays      Workspace:Raycast and the overlap queries, against the real parts
	  remotes   RemoteEvent:FireServer reaches the server
	  tags      CollectionService from an index (asking every instance took a tenth of a second a frame)
	  meshes    EditableMesh keeps what is built into it, and its MeshPart remembers which (World.meshes)
	  sound     every Sound that plays is written down (World.sounds)
	  effects   every ParticleEmitter:Emit is written down (World.emits)
	  what changed   World.refresh() -> every part, light, beam... in Workspace, read again only when
	            something was written to it (World.parts, World.others)

		local World = require("./world")          before the rig boots
		local h = World.boot(opts)                 Rig.boot, with all of this in it
		World.onPicture = fn                       called every step, once the frame would be drawn
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Rig = require("../ui/rig")

local World: any = {}
World.Rig = Rig
World.HZ = 48 -- steps a second (two for each picture of a 24 pictures a second film)
local G = Rig.given
G.FRAME = 1 / World.HZ

local CF, V3, Enum = roblox.CFrame, roblox.Vector3, roblox.Enum
local ZERO = V3.new(0, 0, 0)
local IDENT = CF.new()
local GRAVITY = 196.2

local h: any = nil
local keyOf: any = nil -- the harness's own: a real instance -> its number
local realOf: any, proxyOf: any, wrap: any, Methods: any = nil, nil, nil, nil
local ws: any = nil -- the real Workspace

-- what the harness is changed in as it loads ───────────────────────────────────────────────────
local function more(from: string, to: string)
	table.insert(Rig.more, { from, to })
end
more("local FRAME = 1 / 60", "local FRAME = __rig.FRAME")
-- a frame's render steps go by their priority; the picture is taken when they are done; bodies move after
more("			s.BindToRenderStep = function(_, bindName, _prio, fn)\n				s.bound[bindName] = fn\n			end", "			s.prio = {}\n			s.BindToRenderStep = function(_, bindName, prio, fn)\n				s.bound[bindName] = fn\n				s.prio[bindName] = tonumber(prio) or 0\n			end")
more("		for _, fn in runService.bound do\n", "		for _, fn in __rig.inOrder(runService) do\n")
more("		runService.PreAnimation:Fire(FRAME)\n", "		flushDeferred()\n		__rig.picture(FRAME)\n		runService.PreAnimation:Fire(FRAME)\n")
more("		runService.PostSimulation:Fire(FRAME)\n", "		__rig.physics(FRAME)\n		runService.PostSimulation:Fire(FRAME)\n")
-- ReplicatedStorage.LifeSim, asked for by its name alone (the grips, the strings, the last blow do)
more("	if key == \"LocalPlayer\" and cls == \"Players\" then\n", "	if key == \"LifeSim\" and cls == \"ReplicatedStorage\" then return __rig.shared end\n	if key == \"LocalPlayer\" and cls == \"Players\" then\n")
-- a question to the server doesn't stop the clock
more("	now += 0.13\n", "")
-- every write goes past us
more("	real[key] = value\n	fireChanged(p, key)\n	if treeWatched", "	__rig.set(p, real, key, value)\n	fireChanged(p, key)\n	if treeWatched")
more("		real.CFrame = real.CFrame.Rotation + value\n", "		__rig.set(p, real, 'CFrame', real.CFrame.Rotation + value)\n		fireChanged(p, 'CFrame')\n")
more("		local ok = pcall(function()\n			real[key] = nil\n		end)\n		if not ok then\n			cleared", "		local ok = pcall(function()\n			real[key] = nil\n		end)\n		__rig.set(p, real, key, nil)\n		if not ok then\n			cleared")
more("	local v = real[key]\n	if type(v) == \"function\" then\n		-- a method", "	local v = __rig.get(p, real, key)\n	if type(v) == \"function\" then\n		-- a method")
more("	if key == \"AssemblyLinearVelocity\" or key == \"AssemblyAngularVelocity\" then\n", "	do local x = __rig.first(p, real, key) if x ~= nil then return x end end\n	if key == \"AssemblyLinearVelocity\" or key == \"AssemblyAngularVelocity\" then\n")
-- what is destroyed
more("	-- (as Roblox does: the parent hears of it once it is gone)\n	local parent = nil\n", "	__rig.gone(real)\n	local parent = nil\n")
-- the tags' index
more("			local out = {}\n			for _, d in dm:GetDescendants() do\n				if d:HasTag(tag) then\n					table.insert(out, wrap(d))\n				end\n			end\n			return out\n", "			return __rig.tagged(tag)\n")
more("	local function one(d)\n		for _, tag in d:GetTags() do\n", "	local function one(d)\n		for _, tag in d:GetTags() do\n			__rig.tag(d, tag)\n")
more("	real:AddTag(tag)\n	if tagAdded[tag]", "	real:AddTag(tag)\n	__rig.tag(real, tag)\n	if tagAdded[tag]")
-- more events, and our own methods
more('	Humanoid = { "Died", "HealthChanged", "Running", "StateChanged" },', '	Humanoid = { "Died", "HealthChanged", "Running", "StateChanged", "MoveToFinished", "Jumping", "FreeFalling", "Seated", "Climbing", "Touched" },\n	Animator = { "AnimationPlayed" },')
more("local meta = {}\nmeta.__index = function(p, key)", "__rig.methods(Methods, { keyOf = keyOf, realOf = realOf, proxyOf = proxyOf, signalsOf = signalsOf, Signal = Signal, marshal = marshal, wrap = function(r) return wrap(r) end, now = function() return now end, task = task, device = function() return device end, player = function() return localPlayer end, errors = errors, camera = function() return workspaceCamera end })\nlocal meta = {}\nmeta.__index = function(p, key)")

-- where the time goes (PROFILE=1: World.report()): a line for each loop, for one step of the clock: milliseconds here,
-- what it asks of the engine (reads and calls; writes; writes of what was there already), the most of those in one go, and the name of most.
-- The milliseconds are the harness's own, far more than in Roblox: the counts are what to go by.
local prof: { [string]: any } = {}
local onto: any = nil
local profSteps, comparing = 0, false
G.timed = function(_, key: string, f: any, ...: any)
	local e = prof[key]
	if not e then
		e = { 0, 0, 0, 0, {}, 0 }
		prof[key] = e
	end
	local was = onto
	onto = e
	local t = os.clock()
	local before = e[2] + e[3]
	local a = table.pack(f(...))
	e[1] += os.clock() - t
	e[6] = math.max(e[6], e[2] + e[3] - before)
	onto = was
	return table.unpack(a, 1, a.n)
end
if process.env.PROFILE then
	G.op = function(key: string)
		if onto and not comparing then
			onto[2] += 1
			onto[5][key] = (onto[5][key] or 0) + 1
		end
	end
	G.opSet = function(p: any, key: string, value: any)
		if onto and not comparing then
			onto[3] += 1
			comparing = true
			local ok, same = pcall(function()
				return p[key] == value
			end)
			comparing = false
			if ok and same then
				onto[4] += 1
				key = "same " .. key
			end
			onto[5]["=" .. key] = (onto[5]["=" .. key] or 0) + 1
		end
	end
	more("meta.__index = function(p, key)\n", "meta.__index = function(p, key)\n	__rig.op(key)\n")
	more("meta.__newindex = function(p, key, value)\n", "meta.__newindex = function(p, key, value)\n	__rig.opSet(p, key, value)\n")
	more("			local ok, err = pcall(fn, FRAME)\n", "			local ok, err = pcall(__rig.timed, nil, 'bound ' .. debug.info(fn, 's') .. ':' .. debug.info(fn, 'l'), fn, FRAME)\n")
	more("			local co = coroutine.create(conn.fn)\n			resume(co, ...)", "			local co = coroutine.create(conn.fn)\n			__rig.timed(co, 'signal ' .. debug.info(conn.fn, 's') .. ':' .. debug.info(conn.fn, 'l'), resume, co, ...)")
	more("		for _, item in q do\n			resume(item.co", "		for _, item in q do\n			__rig.timed(nil, 'deferred', resume, item.co")
	more("		if s.isWait then\n			resume(s.co, now - s.start)", "		if s.isWait then\n			__rig.timed(nil, 'wait ' .. (string.match(debug.traceback(s.co), 'src[^\\n]*') or '?'), resume, s.co, now - s.start)")
end
function World.report(n: number?)
	local list = {}
	for k, v in prof do
		table.insert(list, { k, v })
	end
	table.sort(list, function(a, b)
		return a[2][2] + a[2][3] > b[2][2] + b[2][3]
	end)
	local steps = math.max(1, profSteps)
	print(string.format("PROFILE, for one of %d steps\n      ms   reads  writes    same  (most at once)", steps))
	for i = 1, math.min(n or 25, #list) do
		local e, most = list[i][2], {}
		for k, c in e[5] do
			table.insert(most, { k, c })
		end
		table.sort(most, function(a, b)
			return a[2] > b[2]
		end)
		local words = {}
		for j = 1, math.min(7, #most) do
			words[j] = string.format("%s %.1f", most[j][1], most[j][2] / steps)
		end
		print(string.format("%8.3f %7.1f %7.1f %7.1f %8d  %s  (%s)", e[1] / steps * 1000, e[2] / steps, e[3] / steps, e[4] / steps, e[6], list[i][1], table.concat(words, ", ")))
	end
	World.reportAfresh()
end
function World.reportAfresh()
	table.clear(prof)
	profSteps = 0
end

G.inOrder = function(rs: any)
	local names = {}
	for n in rs.bound do
		table.insert(names, n)
	end
	table.sort(names, function(a, b)
		local x, y = rs.prio[a] or 0, rs.prio[b] or 0
		return if x ~= y then x < y else a < b
	end)
	local out = {}
	for i, n in names do
		out[i] = rs.bound[n]
	end
	return out
end

-- ── what Lune has no answer for ──────────────────────────────────────────────────────────────
-- (a property Lune doesn't know, or has no default for: Roblox's own default; what is written is kept)
local DEFAULT: { [string]: any } = {
	CameraMaxZoomDistance = 128, CameraMinZoomDistance = 0.5, CameraMode = Enum.CameraMode.Classic, DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Zoom,
	CameraOffset = ZERO, WalkSpeed = 16, JumpPower = 50, JumpHeight = 7.2, UseJumpPower = true, HipHeight = 0, AutoRotate = true, PlatformStand = false, Sit = false, Jump = false,
	LocalTransparencyModifier = 0, MoveDirection = ZERO, FloorMaterial = Enum.Material.Plastic, CanCollide = true, CanQuery = true, CanTouch = true, Massless = false,
	RootPriority = 0, Reflectance = 0, CollisionGroup = "Default", CollisionGroupId = 0, Anchored = false, CastShadow = true, Locked = false,
	Enabled = true, Active = true, Transform = IDENT, IsPlaying = false, IsPaused = false, TimePosition = 0, PlaybackLoudness = 0, Looped = false, PlaybackSpeed = 1,
	NearPlaneZ = -0.1, DiagonalFieldOfView = 100, HeadLocked = true, RespawnTime = 5, Gravity = GRAVITY, StreamingEnabled = false, SeatPart = nil,
	DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer, HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged, NameDisplayDistance = 100, HealthDisplayDistance = 100, DisplayName = "",
	MaxSlopeAngle = 89, RequiresNeck = true, BreakJointsOnDeath = true, EvaluateStateMachine = true, WorldPivot = IDENT, PivotOffset = IDENT, LevelOfDetail = Enum.ModelLevelOfDetail.Automatic,
	TimeScale = 1, LockedToPart = false, Brightness = 1, LightEmission = 0, LightInfluence = 1, ZOffset = 0, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMaxDistance = 10000, RollOffMinDistance = 10,
	Adornee = nil, AlwaysOnTop = false, MaxDistance = math.huge, StudsOffset = ZERO, StudsOffsetWorldSpace = ZERO, ExtentsOffset = ZERO, ExtentsOffsetWorldSpace = ZERO, SizeOffset = roblox.Vector2.new(0, 0), ClipsDescendants = false,
	MouseIconEnabled = true, MouseBehavior = Enum.MouseBehavior.Default, MouseDeltaSensitivity = 1, Heat = 9, SparkleColor = roblox.Color3.new(0.6, 0.1, 1),
}
local extra: { [any]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any
World.extra = extra
World.unknown = {} :: { [string]: number }
local function put(p: any, key: string, value: any)
	local e = extra[p]
	if not e then
		e = {}
		extra[p] = e
	end
	e[key] = value
end
local NONE = {} -- (kept as nothing)

-- parts whose shape, place or look was written to since the last World.refresh()
local touched: { [number]: any } = {}
local OF_PART = { CFrame = true, Size = true, Color = true, BrickColor = true, Transparency = true, Material = true, LocalTransparencyModifier = true, Reflectance = true, Anchored = true, CanCollide = true, CanQuery = true, Shape = true, CastShadow = true, Color3uint8 = true }
local JOINT = { Motor6D = true, Weld = true, WeldConstraint = true, Motor = true, Snap = true, ManualWeld = true }
local THING = { ParticleEmitter = true, Beam = true, Trail = true, PointLight = true, SpotLight = true, SurfaceLight = true, Smoke = true, Fire = true, Sparkles = true, BillboardGui = true, SurfaceGui = true, Highlight = true, Decal = true, Texture = true, Sound = true }
local FORCE = { LinearVelocity = true, VectorForce = true, AlignOrientation = true, AlignPosition = true, BodyVelocity = true, BodyGyro = true, AngularVelocity = true }

local parts: { [number]: any } = {} -- key -> record (World.refresh)
local others: { [string]: { [number]: any } } = {} -- class -> key -> { real, key, v }
for c in THING do
	others[c] = {}
end
World.parts, World.others = parts, others
World.fresh = {} :: { [number]: any } -- (read again since the last picture)
local joints: { [number]: any } = {}
local graphDirty = true
local hums: { [number]: any } = {} -- a humanoid's key -> its body
local forces: { [number]: any } = {}
local vel: { [number]: any } = {} -- a part's key -> its velocity (the assembly's, kept on its root)
local spin: { [number]: any } = {}
local rootOf: { [number]: number } = {} -- a part's key -> its assembly's root (only welded ones)
World.hums = hums

local function inWorld(real: any): boolean
	local ok, yes = pcall(function()
		return real:IsDescendantOf(ws)
	end)
	return ok and yes
end

-- (only what stands in the world: a thing being made is read once, when it goes in)
local function touch(k: number, real: any)
	if parts[k] then
		touched[k] = real
	end
end
local enterOne: (any) -> ()
local leaveOne: (any) -> ()
local function walk(real: any, fn: (any) -> ())
	fn(real)
	for _, d in real:GetDescendants() do
		fn(d)
	end
end
G.gone = function(real: any)
	if ws and inWorld(real) then
		walk(real, leaveOne)
	end
end

local ANGLE = { Orientation = true, Rotation = true }
local function eulerOf(cf: any): any
	local x, y, z = cf:ToEulerAnglesYXZ()
	return V3.new(math.deg(x), math.deg(y), math.deg(z))
end
local function fromEuler(v: any): any
	return CF.fromEulerAnglesYXZ(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
end
local function worldOf(att: any): any
	-- (an Attachment's place in the world; one in a Bone or another Attachment too)
	local up = att.Parent
	local at = att.CFrame
	while up and (up.ClassName == "Attachment" or up.ClassName == "Bone") do
		at = up.CFrame * at
		up = up.Parent
	end
	if up and up:IsA("BasePart") then
		return up.CFrame * at
	end
	return at
end
World.worldOf = worldOf

G.set = function(p: any, real: any, key: string, value: any)
	local cls = real.ClassName
	if value ~= nil then
		if key == "AssemblyLinearVelocity" or key == "Velocity" then
			local k = keyOf(real)
			vel[rootOf[k] or k] = value
			return
		elseif key == "AssemblyAngularVelocity" or key == "RotVelocity" then
			spin[keyOf(real)] = value
			return
		elseif ANGLE[key] and real:IsA("BasePart") then
			real.CFrame = CF.new(real.CFrame.Position) * fromEuler(value)
			touch(keyOf(real), real)
			return
		elseif cls == "Attachment" or cls == "Bone" then
			if key == "Position" then
				real.CFrame = real.CFrame.Rotation + value
				return
			elseif ANGLE[key] then
				real.CFrame = CF.new(real.CFrame.Position) * fromEuler(value)
				return
			elseif key == "WorldPosition" or key == "WorldCFrame" then
				local up = real.Parent
				local base = if up and up:IsA("BasePart") then up.CFrame else IDENT
				if key == "WorldPosition" then
					real.CFrame = real.CFrame.Rotation + base:PointToObjectSpace(value)
				else
					real.CFrame = base:ToObjectSpace(value)
				end
				return
			end
		elseif key == "WorldPivot" and cls == "Model" then
			put(p, "pivot", value)
			return
		elseif key == "Jump" and cls == "Humanoid" then
			local b = hums[keyOf(real)]
			if b and value == true then
				b.jump = true
			end
			return
		end
		local ok, why = pcall(function()
			real[key] = value
		end)
		if not ok then
			if string.find(tostring(why), "destroyed", 1, true) then
				return
			end
			put(p, key, value)
			local what = cls .. "." .. key
			World.unknown[what] = (World.unknown[what] or 0) + 1
		end
	elseif extra[p] and extra[p][key] ~= nil then
		extra[p][key] = NONE
	end
	if key == "Parent" then
		if value ~= nil and ws and inWorld(real) then
			walk(real, enterOne)
		elseif ws then
			-- (out of the world: it may have been in it)
			walk(real, leaveOne)
		end
		return
	end
	if OF_PART[key] and real:IsA("BasePart") then
		local k = keyOf(real)
		touch(k, real)
		if key ~= "CFrame" and parts[k] then
			parts[k].look = nil
		end
		if key == "CFrame" then
			local r = parts[k]
			if r then
				r.put = true -- (by the game, not by a weld)
			end
		end
	elseif JOINT[cls] then
		local k = keyOf(real)
		local j = joints[k]
		if j then
			if key == "Transform" then
				j.tr = value
				j.moved = true
			elseif key == "C0" or key == "C1" then
				j[if key == "C0" then "c0" else "c1"] = if key == "C0" then value else value:Inverse()
				j.moved = true
			else
				enterOne(real)
			end
		elseif (key == "Part0" or key == "Part1") and ws and inWorld(real) then
			enterOne(real)
		end
		if key == "Transform" then
			put(p, "Transform", value)
		end
	elseif THING[cls] then
		local t = others[cls][keyOf(real)]
		if t then
			t.v += 1
		end
	elseif cls == "SpecialMesh" then
		local up = real.Parent
		if up and up:IsA("BasePart") then
			touch(keyOf(up), up)
			local r = parts[keyOf(up)]
			if r then
				r.look = nil
			end
		end
	end
end

-- (asked before anything else)
G.first = function(p: any, real: any, key: string): any
	if key == "AssemblyLinearVelocity" or key == "Velocity" then
		local k = keyOf(real)
		return vel[rootOf[k] or k] or ZERO
	elseif key == "AssemblyAngularVelocity" or key == "RotVelocity" then
		return spin[keyOf(real)] or ZERO
	end
	return nil
end
G.get = function(p: any, real: any, key: string): any
	local e = extra[p]
	if e then
		local x = e[key]
		if x ~= nil then
			if x == NONE then
				return nil
			end
			return x
		end
	end
	if key == "WorldPosition" or key == "WorldCFrame" or key == "TransformedWorldCFrame" then
		local at = worldOf(real)
		return if key == "WorldPosition" then at.Position else at
	elseif key == "AssemblyMass" or key == "Mass" then
		return if key == "Mass" then real.Size.X * real.Size.Y * real.Size.Z * 0.7 else 14
	elseif key == "AssemblyCenterOfMass" or key == "CenterOfMass" then
		return if key == "CenterOfMass" then ZERO else real.CFrame.Position
	elseif key == "AssemblyRootPart" then
		local k = rootOf[keyOf(real)]
		local r = k and parts[k]
		return if r then r.real else real
	elseif ANGLE[key] and real:IsA("BasePart") then
		return eulerOf(real.CFrame)
	elseif key == "Position" and (real.ClassName == "Attachment" or real.ClassName == "Bone") then
		return real.CFrame.Position
	elseif key == "MeshSize" then
		local em = World.meshes[real:GetAttribute("IngameMesh")]
		return if em then em.size else real.Size
	elseif key == "WorldPivot" then
		return Methods.GetPivot(p)
	end
	local ok, v = pcall(function()
		return real[key]
	end)
	if ok and v ~= nil then
		return v
	elseif ok then
		return nil
	end
	local why = tostring(v)
	if string.find(why, "missing default", 1, true) or string.find(why, "destroyed", 1, true) or DEFAULT[key] ~= nil or key == "SeatPart" or key == "Adornee" then
		local d = DEFAULT[key]
		if d == nil and not string.find(why, "destroyed", 1, true) then
			local what = real.ClassName .. "." .. key .. " (no default)"
			World.unknown[what] = (World.unknown[what] or 0) + 1
		end
		return d
	end
	error(why, 3)
end

-- ── tags ────────────────────────────────────────────────────────────────────────────────────
local tags: { [string]: { [number]: any } } = {}
G.tag = function(real: any, tag: string)
	local t = tags[tag]
	if not t then
		t = {}
		tags[tag] = t
	end
	t[keyOf(real)] = real
end
G.tagged = function(tag: string): { any }
	local out = {}
	local t = tags[tag]
	if t then
		for k, real in t do
			local ok, there = pcall(function()
				if not real:HasTag(tag) then
					return false
				end
				local a = real
				while a.Parent do
					a = a.Parent
				end
				return a.ClassName == "DataModel"
			end)
			if not ok then
				t[k] = nil
			elseif there then
				table.insert(out, wrap(real))
			end
		end
	end
	return out
end

-- ── what stands in Workspace ──────────────────────────────────────────────────────────────────
local CELL = 24
local grid: { [number]: { [number]: any } } = {} -- a cell -> the parts in it that stop something
local wide: { [number]: any } = {} -- (those too big for cells)
local function cellKey(x: number, z: number): number
	return (x + 32768) * 65536 + (z + 32768)
end
local function ungrid(r: any)
	if r.cells then
		for _, c in r.cells do
			local g = grid[c]
			if g then
				g[r.key] = nil
			end
		end
		r.cells = nil
	end
	wide[r.key] = nil
end
local function engrid(r: any)
	ungrid(r)
	if not (r.collide or r.query) or r.mover then
		return
	end
	-- (its box on the world's axes)
	local c = r.cf
	local hx = (math.abs(c[4]) * r.sx + math.abs(c[5]) * r.sy + math.abs(c[6]) * r.sz) / 2
	local hz = (math.abs(c[10]) * r.sx + math.abs(c[11]) * r.sy + math.abs(c[12]) * r.sz) / 2
	local x0, x1 = math.floor((c[1] - hx) / CELL), math.floor((c[1] + hx) / CELL)
	local z0, z1 = math.floor((c[3] - hz) / CELL), math.floor((c[3] + hz) / CELL)
	if (x1 - x0 + 1) * (z1 - z0 + 1) > 60 then
		wide[r.key] = r
		return
	end
	local cells = {}
	for x = x0, x1 do
		for z = z0, z1 do
			local k = cellKey(x, z)
			local g = grid[k]
			if not g then
				g = {}
				grid[k] = g
			end
			g[r.key] = r
			table.insert(cells, k)
		end
	end
	r.cells = cells
end

local function read(real: any, key: string, or_: any): any
	if not real then
		return or_
	end
	local p = proxyOf[real]
	local e = p and extra[p]
	if e and e[key] ~= nil then
		return e[key]
	end
	local ok, v = pcall(function()
		return real[key]
	end)
	if ok and v ~= nil then
		return v
	end
	return or_
end
World.read = read

local movers: { [number]: any } = {} -- (parts of bodies: what a ray may hit besides the place)
local function readPart(k: number, real: any)
	local r = parts[k]
	if not r then
		r = { key = k, real = real, cls = real.ClassName }
		parts[k] = r
	end
	r.cf = { real.CFrame:GetComponents() }
	local s = real.Size
	r.sx, r.sy, r.sz = s.X, s.Y, s.Z
	r.anchored = read(real, "Anchored", false)
	r.collide = read(real, "CanCollide", true)
	r.query = read(real, "CanQuery", true)
	r.wedge = r.cls == "WedgePart"
	r.round = nil
	if r.cls == "Part" then
		local shape = real.Shape
		r.round = if shape == Enum.PartType.Ball then "ball" elseif shape == Enum.PartType.Cylinder then "cylinder" else nil
	end
	World.fresh[k] = r
	local mover = rootOf[k] ~= nil and not r.anchored
	if mover ~= r.mover then
		r.mover = mover
		movers[k] = if mover then r else nil
	end
	engrid(r)
	return r
end

local newJoints: { [number]: any } = {}
enterOne = function(real: any)
	local cls = real.ClassName
	local k = keyOf(real)
	if real:IsA("BasePart") then
		touched[k] = real
	elseif JOINT[cls] then
		newJoints[k] = real
		graphDirty = true
	elseif THING[cls] then
		if not others[cls][k] then
			others[cls][k] = { real = real, key = k, v = 0 }
			if cls == "Sound" and read(real, "Playing", false) == true then
				Methods.Play(wrap(real))
			end
		end
	elseif FORCE[cls] then
		forces[k] = { real = real, cls = cls }
	elseif cls == "Humanoid" then
		if not hums[k] then
			hums[k] = { real = real, key = k, hum = wrap(real), at = World.now() }
		end
	elseif cls == "SpecialMesh" then
		local up = real.Parent
		if up and up:IsA("BasePart") then
			touched[keyOf(up)] = up
			local r = parts[keyOf(up)]
			if r then
				r.look = nil
			end
		end
	end
end
World.left = {} :: { any } -- (the parts that went since the last picture)
leaveOne = function(real: any)
	local ok, k = pcall(keyOf, real)
	if not ok then
		return
	end
	touched[k] = nil
	local r = parts[k]
	if r then
		ungrid(r)
		parts[k] = nil
		World.fresh[k] = nil
		movers[k] = nil
		vel[k], spin[k] = nil, nil
		if r.sent then
			table.insert(World.left, r.sent)
		end
		if rootOf[k] then
			graphDirty = true
		end
		return
	end
	if joints[k] or newJoints[k] then
		joints[k], newJoints[k] = nil, nil
		graphDirty = true
		return
	end
	forces[k], hums[k] = nil, nil
	local cls = real.ClassName
	if THING[cls] and others[cls][k] then
		others[cls][k] = nil
		if cls == "Sound" then
			World.silence(k)
		end
	elseif cls == "SpecialMesh" and real.Parent and real.Parent:IsA("BasePart") then
		touch(keyOf(real.Parent), real.Parent)
	end
end

-- (a part taken out by a way we don't see: gone all the same)
local function whereIs(real: any): any
	local ok, cf = pcall(function()
		return real.CFrame
	end)
	return if ok then cf else nil
end
local function forget(k: number)
	local r = parts[k]
	if r then
		ungrid(r)
		parts[k], World.fresh[k], movers[k], touched[k] = nil, nil, nil, nil
		if r.sent then
			table.insert(World.left, r.sent)
		end
		graphDirty = graphDirty or rootOf[k] ~= nil
	end
end

-- ── welds and joints: assemblies ──────────────────────────────────────────────────────────────
local bodies: { any } = {} -- { root = record key, order = { { j, from, to, turned } } }
local loose: { [number]: any } = {} -- (single parts nothing holds: they fall)
local function readJoint(k: number, real: any)
	local a, b = real.Part0, real.Part1
	if not a or not b then
		joints[k] = nil
		return
	end
	local ka, kb = keyOf(a), keyOf(b)
	local j: any = joints[k] or {}
	j.a, j.b, j.ra, j.rb, j.cls, j.real = ka, kb, a, b, real.ClassName, real
	if real.ClassName == "WeldConstraint" then
		j.rel = a.CFrame:Inverse() * b.CFrame
	else
		j.c0 = read(real, "C0", IDENT)
		j.c1 = read(real, "C1", IDENT):Inverse()
		j.tr = read(real, "Transform", IDENT)
	end
	j.on = read(real, "Enabled", true) ~= false and read(real, "Active", true) ~= false
	joints[k] = j
end
local function regraph()
	graphDirty = false
	for k, real in newJoints do
		local ok = pcall(readJoint, k, real)
		if not ok then
			joints[k] = nil
		end
	end
	table.clear(newJoints)
	local adj: { [number]: { any } } = {}
	local function link(from: number, j: any)
		local l = adj[from]
		if not l then
			l = {}
			adj[from] = l
		end
		table.insert(l, j)
	end
	local child: { [number]: boolean } = {}
	for _, j in joints do
		if j.on and parts[j.a] and parts[j.b] then
			link(j.a, j)
			link(j.b, j)
			if j.cls ~= "WeldConstraint" then
				child[j.b] = true
			end
		end
	end
	local was = rootOf
	rootOf = {}
	table.clear(bodies)
	local done: { [number]: boolean } = {}
	local function grow(root: number, starts: { number })
		local body: any = { root = root, order = {}, held = parts[root].anchored }
		local q, at = table.clone(starts), 1
		for _, s in starts do
			done[s] = true
			rootOf[s] = root
		end
		while at <= #q do
			local k = q[at]
			at += 1
			for _, j in adj[k] or {} do
				local other = if j.a == k then j.b else j.a
				if not done[other] then
					done[other] = true
					rootOf[other] = root
					table.insert(body.order, { j = j, from = k, to = other, turned = j.b == k })
					table.insert(q, other)
				end
			end
		end
		table.insert(bodies, body)
		body.fresh = true
	end
	-- (what stands fast first: it carries what is welded to it)
	for k in adj do
		if not done[k] and parts[k].anchored then
			grow(k, { k })
		end
	end
	-- (then a Humanoid's root, then whatever is nobody's child)
	for _, b in hums do
		local m = b.real.Parent
		local root = m and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart)
		local k = root and keyOf(root)
		if k and adj[k] and not done[k] then
			grow(k, { k })
		end
	end
	for k in adj do
		if not done[k] and not child[k] then
			grow(k, { k })
		end
	end
	for k in adj do
		if not done[k] then
			grow(k, { k })
		end
	end
	-- (a body that is newly held together moves as its root did)
	for k in rootOf do
		local r = parts[k]
		local mover = not r.anchored
		if r.mover ~= mover then
			r.mover = mover
			movers[k] = if mover then r else nil
			engrid(r)
		end
	end
	for k in was do
		if not rootOf[k] and parts[k] and parts[k].mover then
			touched[k] = parts[k].real
		end
	end
end

-- every welded part where its parent carries it
local function settle()
	if graphDirty then
		-- (a body made in this very step: its parts are read before the joints between them, or none of them holds
		-- and it stands stiff until something else is welded)
		World.refresh()
	end
	for _, body in bodies do
		local rr = parts[body.root]
		if not rr then
			graphDirty = true
			continue
		end
		local rootCf = whereIs(rr.real)
		if not rootCf then
			forget(body.root)
			continue
		end
		local moved = body.fresh or rootCf ~= body.at
		body.fresh = false
		body.at = rootCf
		local cf: { [number]: any } = { [body.root] = rootCf }
		local went: { [number]: boolean } = { [body.root] = moved }
		for _, o in body.order do
			local j, from, to = o.j, o.from, o.to
			local r = parts[to]
			if not r then
				graphDirty = true
				continue
			end
			local here = whereIs(r.real)
			if not here then
				forget(to)
				continue
			end
			if r.anchored then
				cf[to] = here
				continue
			end
			local base = cf[from]
			if not base then
				base = parts[from] and parts[from].real.CFrame
				if not base then
					continue
				end
				cf[from] = base
			end
			if j.rel and r.put then
				-- (set by hand while it is welded: it keeps its new place)
				j.rel = if o.turned then r.real.CFrame:Inverse() * base else base:Inverse() * r.real.CFrame
			end
			if not (went[from] or j.moved or r.put) then
				continue
			end
			r.put = nil
			local at
			if j.rel then
				at = if o.turned then base * j.rel:Inverse() else base * j.rel
			elseif o.turned then
				at = base * (j.c0 * j.tr * j.c1):Inverse()
			else
				at = base * j.c0 * j.tr * j.c1
			end
			cf[to] = at
			went[to] = true
			r.real.CFrame = at
			touched[to] = r.real
		end
		for _, o in body.order do
			o.j.moved = nil
		end
		rr.put = nil
	end
end
World.settle = settle

-- everything that was written to, read again
World.stamp = 0
function World.refresh()
	World.stamp += 1
	if graphDirty and next(parts) == nil then
		-- (the first time: the parts before the welds between them)
		for k, real in touched do
			pcall(readPart, k, real)
		end
	end
	for k, real in touched do
		local ok = pcall(readPart, k, real)
		if not ok then
			forget(k)
		end
	end
	table.clear(touched)
	if graphDirty then
		regraph()
	end
end

-- ── rays ────────────────────────────────────────────────────────────────────────────────────
-- (a ball is round and so is a drum, axis 5: as boxes their corners stood where nothing is, and a globe on a stand threw
-- the lens into the back of a head)
local function roundHit(r: any, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number): (number?, number, number)
	local c = r.cf
	local px, py, pz = ox - c[1], oy - c[2], oz - c[3]
	local lo, hi, axis, sign = 0, 1, 0, 1
	if r.round == "cylinder" then
		-- (it stands along its own first axis: the two lids, then the round of it)
		local o, d = px * c[4] + py * c[7] + pz * c[10], dx * c[4] + dy * c[7] + dz * c[10]
		if math.abs(d) < 1e-9 then
			if math.abs(o) > r.sx / 2 then
				return nil, 0, 0
			end
		else
			local a, b, s = (-r.sx / 2 - o) / d, (r.sx / 2 - o) / d, -1
			if a > b then
				a, b, s = b, a, 1
			end
			if a > lo then
				lo, axis, sign = a, 1, s
			end
			hi = math.min(hi, b)
		end
		px, py, pz = px - c[4] * o, py - c[7] * o, pz - c[10] * o
		dx, dy, dz = dx - c[4] * d, dy - c[7] * d, dz - c[10] * d
	end
	local rad = (if r.round == "ball" then math.min(r.sx, r.sy, r.sz) else math.min(r.sy, r.sz)) / 2
	local A, B, C = dx * dx + dy * dy + dz * dz, px * dx + py * dy + pz * dz, px * px + py * py + pz * pz - rad * rad
	if A < 1e-12 then
		if C > 0 then
			return nil, 0, 0
		end
	else
		local D = B * B - A * C
		if D < 0 then
			return nil, 0, 0
		end
		local root = math.sqrt(D)
		if (-B - root) / A > lo then
			lo, axis = (-B - root) / A, 5
		end
		hi = math.min(hi, (-B + root) / A)
	end
	if lo > hi or axis == 0 then
		return nil, 0, 0
	end
	return lo, axis, sign
end
-- one box against a ray -> how far along it (0..1), which face
local function boxHit(r: any, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number): (number?, number, number)
	if r.round then
		return roundHit(r, ox, oy, oz, dx, dy, dz)
	end
	local c = r.cf
	local px, py, pz = ox - c[1], oy - c[2], oz - c[3]
	local lo, hi, axis, sign = 0, 1, 0, 1
	-- (each of its three axes in turn)
	for i = 0, 2 do
		local ax, ay, az = c[4 + i], c[7 + i], c[10 + i]
		local o = px * ax + py * ay + pz * az
		local d = dx * ax + dy * ay + dz * az
		local half = (if i == 0 then r.sx elseif i == 1 then r.sy else r.sz) / 2
		if math.abs(d) < 1e-9 then
			if math.abs(o) > half then
				return nil, 0, 0
			end
		else
			local a, b = (-half - o) / d, (half - o) / d
			local s = -1
			if a > b then
				a, b, s = b, a, 1
			end
			if a > lo then
				lo, axis, sign = a, i + 1, s
			end
			if b < hi then
				hi = b
			end
			if lo > hi then
				return nil, 0, 0
			end
		end
	end
	-- (a wedge is the half of its box under the slope from its low front edge to its high back one: axis 4)
	if r.wedge then
		local o = (px * c[5] + py * c[8] + pz * c[11]) * r.sz - (px * c[6] + py * c[9] + pz * c[12]) * r.sy
		local d = (dx * c[5] + dy * c[8] + dz * c[11]) * r.sz - (dx * c[6] + dy * c[9] + dz * c[12]) * r.sy
		if math.abs(d) < 1e-9 then
			if o > 0 then
				return nil, 0, 0
			end
		elseif d < 0 then
			if -o / d > lo then
				lo, axis, sign = -o / d, 4, 1
			end
		else
			hi = math.min(hi, -o / d)
		end
		if lo > hi then
			return nil, 0, 0
		end
	end
	if axis == 0 then
		return nil, 0, 0 -- (it starts inside: Roblox doesn't say so either)
	end
	return lo, axis, sign
end
World.boxHit = boxHit
-- (which of an Exclude or Include list this one falls under)
local function allowed(r: any, params: any): boolean
	if not params then
		return true
	end
	if params.RespectCanCollide and not r.collide then
		return false
	end
	local list = params.FilterDescendantsInstances
	if not list or #list == 0 then
		return tostring(params.FilterType) ~= "Include" and not string.find(tostring(params.FilterType), "Include", 1, true)
	end
	local under = false
	for _, f in list do
		local fr = realOf[f] or f
		if fr then
			local ok, yes = pcall(function()
				return r.real == fr or r.real:IsDescendantOf(fr)
			end)
			if ok and yes then
				under = true
				break
			end
		end
	end
	return under == (string.find(tostring(params.FilterType), "Include", 1, true) ~= nil)
end
local stampRay = 0
function World.cast(o: any, d: any, params: any, placeOnly: boolean?): (any, number, any)
	local ox, oy, oz, dx, dy, dz = o.X, o.Y, o.Z, d.X, d.Y, d.Z
	local hits = {}
	stampRay += 1
	local function try(r: any)
		if r.ray == stampRay then
			return
		end
		r.ray = stampRay
		-- (the post under a big body, server/HunterLive/Footing, is that body's own foot: it can't stand on it)
		if placeOnly and r.real.Name == "Footing" then
			return
		end
		if not (r.query or (params and params.RespectCanCollide and r.collide)) then
			return
		end
		local t, axis, sign = boxHit(r, ox, oy, oz, dx, dy, dz)
		if t then
			table.insert(hits, { r = r, t = t, axis = axis, sign = sign })
		end
	end
	for _, r in wide do
		try(r)
	end
	-- (the cells under it, one after the other)
	local x, z = math.floor(ox / CELL), math.floor(oz / CELL)
	local x1, z1 = math.floor((ox + dx) / CELL), math.floor((oz + dz) / CELL)
	local sx, sz = if dx > 0 then 1 else -1, if dz > 0 then 1 else -1
	local tx = if math.abs(dx) < 1e-9 then math.huge else ((x + (if dx > 0 then 1 else 0)) * CELL - ox) / dx
	local tz = if math.abs(dz) < 1e-9 then math.huge else ((z + (if dz > 0 then 1 else 0)) * CELL - oz) / dz
	local ex, ez = if math.abs(dx) < 1e-9 then math.huge else CELL / math.abs(dx), if math.abs(dz) < 1e-9 then math.huge else CELL / math.abs(dz)
	for _ = 1, 400 do
		local g = grid[cellKey(x, z)]
		if g then
			for _, r in g do
				try(r)
			end
		end
		if x == x1 and z == z1 or math.min(tx, tz) > 1 then
			break
		end
		if tx < tz then
			tx += ex
			x += sx
		else
			tz += ez
			z += sz
		end
	end
	if not placeOnly then
		for _, r in movers do
			try(r)
		end
	end
	table.sort(hits, function(a, b)
		return a.t < b.t
	end)
	for _, hit in hits do
		if allowed(hit.r, params) then
			local c = hit.r.cf
			if hit.axis == 4 then
				local w = hit.r
				return w, hit.t, (V3.new(c[5], c[8], c[11]) * w.sz - V3.new(c[6], c[9], c[12]) * w.sy).Unit
			end
			if hit.axis == 5 then
				local w = hit.r
				local off = o + d * hit.t - V3.new(c[1], c[2], c[3])
				if w.round == "cylinder" then
					local long = V3.new(c[4], c[7], c[10])
					off -= long * off:Dot(long)
				end
				return w, hit.t, off.Unit
			end
			local i = hit.axis - 1
			return hit.r, hit.t, V3.new(c[4 + i], c[7 + i], c[10 + i]) * hit.sign
		end
	end
	return nil, 1, nil
end
local function raycast(o: any, d: any, params: any): any
	local r, t, n = World.cast(o, d, params)
	if not r then
		return nil
	end
	return { Instance = wrap(r.real), Position = o + d * t, Normal = n, Distance = d.Magnitude * t, Material = r.real.Material }
end
local function near(at: any, radius: number, params: any, box: any?): { any }
	local out, seen = {}, {}
	local most = (params and params.MaxParts and params.MaxParts > 0) and params.MaxParts or math.huge
	local function try(r: any)
		if seen[r.key] or not r.query or #out >= most then
			return
		end
		seen[r.key] = true
		local c = r.cf
		local px, py, pz = at.X - c[1], at.Y - c[2], at.Z - c[3]
		local gap = 0
		for i = 0, 2 do
			local along = math.abs(px * c[4 + i] + py * c[7 + i] + pz * c[10 + i]) - (if i == 0 then r.sx elseif i == 1 then r.sy else r.sz) / 2
			gap += math.max(0, along) ^ 2
		end
		if gap <= radius * radius and (not box or box(r)) and allowed(r, params) then
			table.insert(out, wrap(r.real))
		end
	end
	for x = math.floor((at.X - radius) / CELL), math.floor((at.X + radius) / CELL) do
		for z = math.floor((at.Z - radius) / CELL), math.floor((at.Z + radius) / CELL) do
			for _, r in grid[cellKey(x, z)] or {} do
				try(r)
			end
		end
	end
	for _, r in wide do
		try(r)
	end
	for _, r in movers do
		try(r)
	end
	return out
end

-- ── bodies ──────────────────────────────────────────────────────────────────────────────────
local AIR = Enum.Material.Air
local function flat(v: any): any
	return V3.new(v.X, 0, v.Z)
end
local function sig(p: any, name: string, ...: any)
	local s = World.api.signalsOf[p] and World.api.signalsOf[p][name]
	if s then
		s:Fire(...)
	end
end
local STATE = Enum.HumanoidStateType
local function state(b: any, to: any)
	if b.state ~= to then
		local was = b.state
		b.state = to
		sig(b.hum, "StateChanged", was or STATE.Running, to)
	end
end
-- the keys' own walk (World.keys: set by the scene): which way the local player's body goes
World.wish = ZERO

local function bodyOf(b: any): (any, any)
	local m = b.real.Parent
	if not m then
		return nil, nil
	end
	local root = b.root
	if not root or root.Parent == nil then
		root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
		b.root = root
		if root then
			b.rk = keyOf(root)
			b.legs, b.seek = 0, 200
			b.model = m
			b.wide = math.max(0.8, math.min(root.Size.X, root.Size.Z) / 2 + 0.2)
		end
	end
	-- (a body is put together piece by piece: its legs may come after its root)
	if root and b.legs == 0 and b.seek > 0 then
		b.seek -= 1
		local leg = m:FindFirstChild("Left Leg")
		b.legs = if leg and leg:IsA("BasePart") and m:FindFirstChild("Torso") then leg.Size.Y else 0
	end
	return m, root
end
local castParams = { FilterType = Enum.RaycastFilterType.Exclude, FilterDescendantsInstances = {}, RespectCanCollide = true }
-- (nothing of the place stands on this way)
function World.free(from: any, way: any): boolean
	return World.cast(from, way, castParams, true) == nil
end
local function floorUnder(at: any, deep: number): (number?, any)
	-- (the place only: nobody stands on somebody)
	local r, t = World.cast(at, V3.new(0, -deep, 0), castParams, true)
	if r then
		return at.Y - deep * t, r.real.Material
	end
	return nil, nil
end
local function stepBody(b: any, dt: number)
	local m, root = bodyOf(b)
	if not m or not root then
		return
	end
	local k = b.rk
	local rec = parts[k]
	if rec and rec.anchored or read(root, "Anchored", false) then
		vel[k] = nil
		return
	end
	local v = vel[k] or ZERO
	local cf = root.CFrame
	local pos = cf.Position
	local dead = (read(b.real, "Health", 100) or 100) <= 0
	if dead and not b.died then
		b.died = true
		sig(b.hum, "Died") -- (Roblox says so once: a Hunter at 0 Health stood on its feet, and nobody came to help)
	elseif not dead then
		b.died = nil
	end
	local speed = read(b.real, "WalkSpeed", 16)
	local limp = read(b.real, "PlatformStand", false) == true
	-- which way it wants to go
	local want = ZERO
	if b.hum == World.me() then
		want = World.wish
	elseif b.goal then
		local to = flat(b.goal - pos)
		if to.Magnitude < 1 or World.now() - b.goalAt > 8 then
			local there = to.Magnitude < 1
			b.goal = nil
			sig(b.hum, "MoveToFinished", there)
		else
			want = to.Unit
		end
	elseif b.go then
		want = b.go
	end
	if dead or limp then
		want = ZERO
	end
	put(b.hum, "MoveDirection", want)
	-- the floor
	local stand = root.Size.Y / 2 + (read(b.real, "HipHeight", 0) or 0) + b.legs
	local lift = math.min(stand, 3)
	local floor, mat = floorUnder(pos - V3.new(0, stand - lift, 0), lift + 4)
	-- (up on a beast in one step: its legs are longer now, and the look down began under the floor: it fell through)
	if not floor and stand > lift then
		floor, mat = floorUnder(pos, stand + 4)
	end
	local gap = if floor then pos.Y - stand - floor else math.huge
	local up = v.Y
	local grounded = gap < 0.35 and up < 8
	-- what pushes it: a dash's mover, a force
	local held, level, pushY = nil, false, 0
	local drag = false
	for fk, f in forces do
		local fr = f.real
		if fr.Parent == root or (fr.Parent and fr.Parent.Parent == root) then
			local on = read(fr, "Enabled", true) ~= false
			if on and f.cls == "LinearVelocity" then
				local mode = tostring(read(fr, "VelocityConstraintMode", "Vector"))
				if string.find(mode, "Plane") then
					local pv = read(fr, "PlaneVelocity", nil)
					if pv then
						held = V3.new(pv.X, 0, pv.Y)
					end
				elseif string.find(mode, "Line") then
					local d = read(fr, "LineDirection", V3.new(0, 1, 0))
					held = d * (read(fr, "LineVelocity", 0) or 0)
				else
					local vv = read(fr, "VectorVelocity", nil)
					if vv then
						held, level = vv, true
					end
				end
			elseif on and f.cls == "VectorForce" then
				local fo = read(fr, "Force", ZERO)
				pushY += fo.Y / 14
				drag = true
			elseif on and f.cls == "BodyVelocity" then
				held, level = read(fr, "Velocity", ZERO), true
			end
		end
		local _ = fk
	end
	-- (thrown: a body goes on as it flew until the floor and its own legs stop it)
	local side = flat(v)
	local goal = want * speed
	if held then
		side = flat(held)
		if level then
			up = held.Y
		end
	elseif grounded and not limp then
		local gone = side - goal
		local grip = if side.Magnitude > speed + 14 then 9 else 14
		if dead then
			grip = 6
			goal = ZERO
		end
		side = goal + gone * math.exp(-dt * grip)
	elseif not limp then
		side = side + (goal - side) * (1 - math.exp(-dt * (if want.Magnitude > 0 then 3 else 0.6)))
	end
	if not level then
		up += (pushY - GRAVITY) * dt
	end
	if b.jump and grounded and not dead then
		up = read(b.real, "JumpPower", 50)
		grounded = false
		state(b, STATE.Jumping)
		sig(b.hum, "Jumping", true)
	end
	b.jump = nil
	-- (walls: stopped a body's width before them, and along them)
	local go = side * dt
	for _ = 1, 2 do
		local far = go.Magnitude
		if far < 1e-4 then
			break
		end
		local dir = go.Unit
		local reach = far + b.wide
		local best, normal = nil, nil
		for _, y in { 0, -math.min(stand - 1.2, root.Size.Y / 2 + 0.6) } do
			local r, t, n = World.cast(pos + V3.new(0, y, 0), dir * reach, castParams, true)
			if r and n and math.abs(n.Y) < 0.6 and (not best or t < best) then
				best, normal = t, n
			end
		end
		if not best then
			break
		end
		local free = math.max(0, best * reach - b.wide)
		local rest = go - dir * free
		local n = flat(normal).Unit
		go = dir * free + (rest - n * math.min(0, rest:Dot(n)))
		if (rest - n * math.min(0, rest:Dot(n))).Magnitude < 1e-3 then
			break
		end
		side = side - n * math.min(0, side:Dot(n))
	end
	pos += go
	-- up and down
	local y = pos.Y + up * dt
	if floor and not level then
		local ground = floor + stand
		if grounded and up <= 0 then
			-- (its legs hold it at its height)
			y = pos.Y + (ground - pos.Y) * (1 - math.exp(-dt * 22))
			up = 0
		elseif y <= ground and up <= 0 then
			y = ground
			up = 0
			if b.falling then
				sig(b.hum, "FreeFalling", false)
			end
			state(b, STATE.Landed)
			grounded = true
		end
	elseif floor and y < floor + stand then
		y = floor + stand
	end
	b.falling = not grounded
	if grounded then
		state(b, STATE.Running)
	elseif b.state ~= STATE.Jumping or up < 0 then
		state(b, STATE.Freefall)
	end
	put(b.hum, "FloorMaterial", if grounded and mat then mat else AIR)
	put(b.hum, "state", if grounded then STATE.Running else STATE.Freefall)
	pos = V3.new(pos.X, y, pos.Z)
	-- (it turns to where it goes)
	local rot = cf.Rotation
	local turn = read(b.real, "AutoRotate", true) ~= false and want.Magnitude > 0.05 and not dead and not limp
	local face = nil
	for _, f in forces do
		if f.cls == "AlignOrientation" and f.real.Parent == root and read(f.real, "Enabled", true) ~= false then
			face = read(f.real, "CFrame", nil)
		end
	end
	if face then
		rot = rot:Lerp(face.Rotation, 1 - math.exp(-dt * 12))
	elseif turn then
		local look = cf.LookVector
		local a0, a1 = math.atan2(-look.X, -look.Z), math.atan2(-want.X, -want.Z)
		local d = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
		rot = CF.Angles(0, a0 + d * (1 - math.exp(-dt * 16)), 0)
	elseif not dead and not limp then
		-- (upright)
		local look = flat(cf.LookVector)
		if look.Magnitude > 0.05 and math.abs(cf.UpVector.Y) < 0.9999 then
			rot = CF.Angles(0, math.atan2(-look.X, -look.Z), 0)
		end
	end
	local to = CF.new(pos) * rot
	if to ~= cf then
		root.CFrame = to
		touched[k] = root
	end
	vel[k] = V3.new(side.X, up, side.Z)
	b.pos = pos
	local pace = side.Magnitude
	if grounded and math.abs(pace - (b.told or 0)) > 0.5 then
		b.told = pace
		sig(b.hum, "Running", pace)
	end
end
-- nobody stands in somebody
local function apart(dt: number)
	local list = {}
	for _, b in hums do
		if b.pos and b.root and (read(b.real, "Health", 100) or 0) > 0 then
			table.insert(list, b)
		end
	end
	for i = 1, #list do
		for q = i + 1, #list do
			local a, b = list[i], list[q]
			local off = flat(b.pos - a.pos)
			local room = (a.wide + b.wide) * 0.92
			local d = off.Magnitude
			if d < room and d > 1e-3 and math.abs(a.pos.Y - b.pos.Y) < 5 then
				local by = off.Unit * (room - d) * math.min(1, dt * 10)
				local ma, mb = a.wide ^ 3, b.wide ^ 3
				for _, x in { { a, -mb / (ma + mb) }, { b, ma / (ma + mb) } } do
					local who = x[1]
					local r = parts[who.rk]
					if r and not r.anchored then
						who.root.CFrame = who.root.CFrame + by * x[2]
						who.pos += by * x[2]
						touched[who.rk] = who.root
					end
				end
			end
		end
	end
end
-- a loose piece (a chip, a thrown weapon): it flies, falls and lies still
local function stepLoose(dt: number)
	for k, r in loose do
		if parts[k] ~= r or r.anchored or rootOf[k] and rootOf[k] ~= k then
			loose[k] = nil
			continue
		end
		if r.still then
			if not vel[k] or vel[k].Magnitude < 0.1 then
				continue
			end
			r.still = nil
		end
		local v = vel[k] or ZERO
		local w = spin[k] or ZERO
		v = V3.new(v.X, v.Y - GRAVITY * dt, v.Z)
		local cf = whereIs(r.real)
		if not cf then
			loose[k] = nil
			forget(k)
			continue
		end
		local pos = cf.Position + v * dt
		if r.collide then
			local half = math.min(r.sx, r.sy, r.sz) / 2
			local floor = floorUnder(cf.Position + V3.new(0, 0.5, 0), math.abs(v.Y * dt) + half + 0.6)
			if floor and pos.Y - half <= floor and v.Y <= 0 then
				pos = V3.new(pos.X, floor + half, pos.Z)
				v = V3.new(v.X * 0.7, -v.Y * 0.28, v.Z * 0.7)
				w *= 0.6
				if v.Magnitude < 4 then
					v, w = ZERO, ZERO
					r.still = true
				end
			end
		elseif pos.Y < -5000 then
			v = ZERO
			r.still = true
		end
		vel[k], spin[k] = v, w
		local rot = cf.Rotation
		if w.Magnitude > 0.01 then
			rot = CF.fromAxisAngle(w.Unit, w.Magnitude * dt) * rot
		end
		r.real.CFrame = CF.new(pos) * rot
		touched[k] = r.real
	end
end

World.live = false -- (bodies move once the scene says so: a place is built much faster without)
G.physics = function(dt: number)
	if not World.live then
		return
	end
	local c0 = os.clock()
	World.refresh()
	local c1 = os.clock()
	for _, b in hums do
		stepBody(b, dt)
	end
	apart(dt)
	stepLoose(dt)
	local c2 = os.clock()
	settle()
	World.refresh()
	if process.env.SLOW and os.clock() - (World.lastStep or c0) > 0.5 then
		print(string.format("  a slow step: the game %.2f, reading %.2f, bodies %.2f, welds %.2f", c0 - (World.lastStep or c0), c1 - c0, c2 - c1, os.clock() - c2))
	end
	World.lastStep = os.clock()
end
-- (a part nothing holds, new in the world)
function World.findLoose()
	for k, r in parts do
		if not r.anchored and not rootOf[k] and not loose[k] then
			local up = r.real.Parent
			local ok, hum = pcall(function()
				return up:FindFirstChildOfClass("Humanoid")
			end)
			if not (ok and hum) then
				loose[k] = r
			end
		end
	end
	for _, body in bodies do
		local r = parts[body.root]
		if r and not r.anchored and not loose[body.root] then
			local up = r.real.Parent
			local ok, hum = pcall(function()
				return up:FindFirstChildOfClass("Humanoid")
			end)
			if not (ok and hum) then
				loose[body.root] = r
			end
		end
	end
end

World.onPicture = nil :: any
G.picture = function(dt: number)
	profSteps += 1
	if World.live then
		World.land()
		settle()
		World.refresh()
	end
	if World.onPicture then
		World.onPicture(dt)
	end
end

-- ── the methods ─────────────────────────────────────────────────────────────────────────────
World.meshes = {} :: { any } -- every shape an EditableMesh was given
World.emits = {} :: { any }
World.sounds = {} :: { any }
local playing: { [number]: any } = {} -- a Sound's key -> what it was written down as
World.playing = playing
function World.silence(k: number)
	local s = playing[k]
	if s then
		s.stop = World.now()
		playing[k] = nil
	end
end

local function partsUnder(real: any): { any }
	local out = {}
	if real:IsA("BasePart") then
		table.insert(out, real)
	end
	for _, d in real:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end
local function boxOf(real: any): (any, any)
	local lo, hi = nil, nil
	for _, d in partsUnder(real) do
		local c = { d.CFrame:GetComponents() }
		local s = d.Size
		local hx = (math.abs(c[4]) * s.X + math.abs(c[5]) * s.Y + math.abs(c[6]) * s.Z) / 2
		local hy = (math.abs(c[7]) * s.X + math.abs(c[8]) * s.Y + math.abs(c[9]) * s.Z) / 2
		local hz = (math.abs(c[10]) * s.X + math.abs(c[11]) * s.Y + math.abs(c[12]) * s.Z) / 2
		lo = if lo then V3.new(math.min(lo.X, c[1] - hx), math.min(lo.Y, c[2] - hy), math.min(lo.Z, c[3] - hz)) else V3.new(c[1] - hx, c[2] - hy, c[3] - hz)
		hi = if hi then V3.new(math.max(hi.X, c[1] + hx), math.max(hi.Y, c[2] + hy), math.max(hi.Z, c[3] + hz)) else V3.new(c[1] + hx, c[2] + hy, c[3] + hz)
	end
	return lo or ZERO, hi or ZERO
end

G.methods = function(M: any, api: any)
	Methods = M
	World.api = api
	keyOf, realOf, proxyOf, wrap = api.keyOf, api.realOf, api.proxyOf, api.wrap
	World.keyOf, World.realOf, World.wrap = keyOf, realOf, wrap
	World.now = api.now
	local function un(p: any): any
		return realOf[p] or p
	end

	-- places
	function M.GetPivot(p)
		local real = un(p)
		if real:IsA("BasePart") then
			return real.CFrame * (read(real, "PivotOffset", IDENT) or IDENT)
		end
		local ok, primary = pcall(function()
			return real.PrimaryPart
		end)
		if ok and primary then
			return primary.CFrame
		end
		local e = extra[p]
		if e and e.pivot then
			return e.pivot
		end
		if real.ClassName == "Camera" then
			return real.CFrame
		end
		local lo, hi = boxOf(real)
		return CF.new((lo + hi) / 2)
	end
	function M.PivotTo(p, cf)
		local real = un(p)
		local delta = cf * M.GetPivot(p):Inverse()
		for _, d in partsUnder(real) do
			d.CFrame = delta * d.CFrame
			touch(keyOf(d), d)
			local r = parts[keyOf(d)]
			if r and real.ClassName ~= "Model" then
				r.put = true
			end
		end
		if real:IsA("Model") then
			put(p, "pivot", cf)
		end
	end
	function M.ClearAllChildren(p)
		for _, c in un(p):GetChildren() do
			M.Destroy(wrap(c))
		end
	end
	M.SetPrimaryPartCFrame = M.PivotTo
	function M.TranslateBy(p, by)
		M.PivotTo(p, M.GetPivot(p) + by)
	end
	function M.GetBoundingBox(p)
		local lo, hi = boxOf(un(p))
		return CF.new((lo + hi) / 2), hi - lo
	end
	function M.GetExtentsSize(p)
		local lo, hi = boxOf(un(p))
		return hi - lo
	end
	function M.GetScale(p)
		return extra[p] and extra[p].scale or 1
	end
	function M.ScaleTo(p, to)
		local real = un(p)
		local by = to / M.GetScale(p)
		put(p, "scale", to)
		if math.abs(by - 1) < 1e-6 then
			return
		end
		local pivot = M.GetPivot(p)
		local function near_(cf: any): any
			return cf.Rotation + cf.Position * by
		end
		for _, d in real:GetDescendants() do
			if d:IsA("BasePart") then
				d.Size *= by
				d.CFrame = pivot * near_(pivot:ToObjectSpace(d.CFrame))
				touch(keyOf(d), d)
			elseif d.ClassName == "Attachment" or d.ClassName == "Bone" then
				d.CFrame = near_(d.CFrame)
			elseif d:IsA("JointInstance") then
				-- (made and scaled in the same step: still on the waiting list, and it stays on it. A body lost its joints here)
				d.C0, d.C1 = near_(d.C0), near_(d.C1)
				newJoints[keyOf(d)] = if joints[keyOf(d)] or newJoints[keyOf(d)] then d else nil
				graphDirty = true
			elseif d.ClassName == "WeldConstraint" then
				newJoints[keyOf(d)] = if joints[keyOf(d)] or newJoints[keyOf(d)] then d else nil
				graphDirty = true
			elseif d.ClassName == "SpecialMesh" then
				if d.MeshType == Enum.MeshType.FileMesh then
					d.Scale *= by
				end
				d.Offset *= by
			end
		end
	end
	-- a Humanoid's
	local function bodyFor(p: any): any
		return hums[keyOf(un(p))]
	end
	local harnessMove = M.MoveTo
	function M.MoveTo(p, to, ...)
		local real = un(p)
		if real.ClassName == "Humanoid" then
			local b = bodyFor(p)
			if b then
				b.goal, b.goalAt, b.go = to, api.now(), nil
			end
		elseif real:IsA("Model") then
			M.PivotTo(p, CF.new(to) * M.GetPivot(p).Rotation)
			return
		end
		return harnessMove(p, to, ...)
	end
	function M.Move(p, dir, _relative)
		local b = bodyFor(p)
		if b then
			b.go = if dir.Magnitude > 0.01 then flat(dir) else nil
			b.goal = nil
		end
	end
	function M.ChangeState(p, to)
		local b = bodyFor(p)
		if b then
			if to == STATE.Jumping then
				b.jump = true
			end
			b.state = to
		end
	end
	function M.GetState(p)
		local b = bodyFor(p)
		return b and b.state or STATE.Running
	end
	function M.SetStateEnabled(p, which, on)
		put(p, "off" .. tostring(which), on == false)
	end
	function M.GetStateEnabled(p, which)
		return not (extra[p] and extra[p]["off" .. tostring(which)])
	end
	function M.LoadAnimation()
		local quiet = { Connect = function()
			return { Disconnect = function() end, Connected = true }
		end, Once = function()
			return { Disconnect = function() end }
		end, Wait = function() end }
		return { Play = function() end, Stop = function() end, AdjustSpeed = function() end, AdjustWeight = function() end, Destroy = function() end, IsPlaying = false, Length = 1, Looped = false, Priority = Enum.AnimationPriority.Core, KeyframeReached = quiet, Stopped = quiet, Ended = quiet, GetMarkerReachedSignal = function()
			return quiet
		end }
	end
	-- a part's
	function M.SetNetworkOwner() end
	function M.SetNetworkOwnershipAuto() end
	function M.GetNetworkOwner()
		return nil
	end
	function M.CanSetNetworkOwnership()
		return true
	end
	function M.GetMass(p)
		local s = un(p).Size
		return s.X * s.Y * s.Z * 0.7
	end
	function M.ApplyImpulse(p, by)
		local real = un(p)
		local k = keyOf(real)
		k = rootOf[k] or k
		vel[k] = (vel[k] or ZERO) + by / 14
	end
	M.ApplyImpulseAtPosition = M.ApplyImpulse
	function M.ApplyAngularImpulse() end
	function M.GetVelocityAtPosition(p)
		return G.first(p, un(p), "AssemblyLinearVelocity")
	end
	function M.GetConnectedParts(p)
		local out, k = {}, keyOf(un(p))
		for o, root in rootOf do
			if root == (rootOf[k] or k) and parts[o] then
				table.insert(out, wrap(parts[o].real))
			end
		end
		return out
	end
	function M.GetJoints()
		return {}
	end
	-- who is near
	function M.GetPartBoundsInRadius(_, at, radius, params)
		return near(at, radius, params)
	end
	function M.GetPartBoundsInBox(_, cf, size, params)
		return near(cf.Position, size.Magnitude / 2, params, function(r)
			local rel = cf:PointToObjectSpace(V3.new(r.cf[1], r.cf[2], r.cf[3]))
			local most = math.max(r.sx, r.sy, r.sz) / 2
			return math.abs(rel.X) < size.X / 2 + most and math.abs(rel.Y) < size.Y / 2 + most and math.abs(rel.Z) < size.Z / 2 + most
		end)
	end
	function M.GetPartsInPart(_, part, params)
		local real = un(part)
		return M.GetPartBoundsInBox(nil, real.CFrame, real.Size, params)
	end
	function M.Blockcast(_, cf, _size, dir, params)
		return raycast(cf.Position, dir, params)
	end
	function M.Spherecast(_, at, _radius, dir, params)
		return raycast(at, dir, params)
	end
	function M.GetRealPhysicsFPS()
		return 60
	end
	-- the camera's sums
	local function view(p: any): (any, number, number, number, number)
		local cam = un(p)
		local d = api.device()
		local tall = 2 * math.tan(math.rad(read(cam, "FieldOfView", 70)) / 2)
		return cam.CFrame, d.width, d.height, tall, tall * d.width / d.height
	end
	function M.WorldToViewportPoint(p, at)
		local cf, w, hh, tall, broad = view(p)
		local r = cf:PointToObjectSpace(at)
		local depth = -r.Z
		local x, y = w / 2 + r.X / (math.max(1e-3, math.abs(depth)) * broad) * w, hh / 2 - r.Y / (math.max(1e-3, math.abs(depth)) * tall) * hh
		return V3.new(x, y, depth), depth > 0 and x >= 0 and x <= w and y >= 0 and y <= hh
	end
	function M.WorldToScreenPoint(p, at)
		local v, on = M.WorldToViewportPoint(p, at)
		return V3.new(v.X, v.Y - api.device().inset, v.Z), on
	end
	function M.ViewportPointToRay(p, x, y, depth)
		local cf, w, hh, tall, broad = view(p)
		local dir = cf:VectorToWorldSpace(V3.new((x / w - 0.5) * broad, (0.5 - y / hh) * tall, -1)).Unit
		return { Origin = cf.Position + dir * (depth or 0), Direction = dir, Unit = { Origin = cf.Position, Direction = dir } }
	end
	function M.ScreenPointToRay(p, x, y, depth)
		return M.ViewportPointToRay(p, x, y + api.device().inset, depth)
	end
	function M.GetPartsObscuringTarget()
		return {}
	end
	function M.GetRenderCFrame(p)
		return un(p).CFrame
	end
	-- the server hears a press a moment later
	-- (what the server says, one line each: EVENTS=1, for whoever writes a scene)
	World.said = nil :: { any }?
	local plainSay = M.FireClient
	World.casts = 0 -- (moves and dodges of yours the server let through)
	function M.FireClient(p, player, payload)
		if type(payload) == "table" and (payload.fx == "ability" or payload.fx == "dodge") and payload.player == player.UserId then
			World.casts += 1
		end
		if World.said and type(payload) == "table" then
			table.insert(World.said, { api.now(), payload })
		end
		return plainSay(p, player, payload)
	end
	function M.FireServer(p, ...)
		local args = table.pack(...)
		for i = 1, args.n do
			args[i] = api.marshal(args[i], "args")
		end
		api.task.delay(World.LAG, function()
			local s = api.signalsOf[p] and api.signalsOf[p].OnServerEvent
			if s then
				s:Fire(api.player(), table.unpack(args, 1, args.n))
			end
		end)
	end
	-- a burst of particles
	function M.Emit(p, n)
		local real = un(p)
		local ok, there = pcall(inWorld, real)
		if World.live and ok and there then
			table.insert(World.emits, { key = keyOf(real), real = real, n = n or read(real, "Rate", 20), v = others.ParticleEmitter[keyOf(real)] and others.ParticleEmitter[keyOf(real)].v or 0, at = World.emitterAt(real) })
		end
	end
	function M.Clear() end
	-- sounds
	function M.Play(p)
		local real = un(p)
		if World.live then
			World.heard(p, real)
		end
		put(p, "IsPlaying", true)
		put(p, "Playing", true)
	end
	function M.Stop(p)
		local ok, k = pcall(keyOf, un(p))
		if ok then
			World.silence(k)
			put(p, "IsPlaying", false)
			put(p, "Playing", false)
		end
	end
	M.Pause = M.Stop
	M.Resume = M.Play
	function M.PlayLocalSound(_, s)
		if s then
			M.Play(s)
		end
	end
	function M.WriteVoxels(_, region, _res, mats, occ)
		land.write(region, mats, occ)
	end
	function M.FillRegion(_, region, _res, mat)
		if mat == Enum.Material.Air then
			land.clear(region)
		end
	end
	-- meshes: what is built stays readable. From the moment a scene sets World.scene (scenes/arch_press): MESH_TIME=0.3 each
	-- takes so long, as on a slow computer; MESH_FULL=8 for 8 seconds there's no memory left for one (Roblox gives nil
	-- then); MESH_FULL=never there never is
	local env = require("@lune/process").env
	local takes, full = tonumber(env.MESH_TIME), env.MESH_FULL
	function M.CreateEditableMesh()
		if full and World.scene and (full == "never" or World.now() - World.scene < (tonumber(full) :: number)) then
			return nil
		end
		return World.editable()
	end
	function M.CreateDataModelContentAsync(_, content)
		return content
	end
	function M.CreateMeshPartAsync(_, content)
		api.task.wait(if World.scene then takes else nil)
		local em = type(content) == "table" and content.em
		assert(em, "only a mesh built here can be a MeshPart here")
		local real = roblox.Instance.new("MeshPart")
		local id = World.keep(em)
		real:SetAttribute("IngameMesh", id)
		local size = World.meshes[id].size
		real.Size = V3.new(math.max(0.001, size.X), math.max(0.001, size.Y), math.max(0.001, size.Z))
		return wrap(real)
	end
	function M.PreloadAsync() end
	function M.GetTotalMemoryUsageMb()
		return 900
	end
end
-- a Sound that starts: which, where, how loud; World.listen() follows it while it plays
local function level(real: any): number
	local v = read(real, "Volume", 0.5)
	local g = real.SoundGroup
	for _ = 1, 6 do
		if not g then
			break
		end
		v *= read(g, "Volume", 1)
		g = g.Parent
		if g and g.ClassName ~= "SoundGroup" then
			g = nil
		end
	end
	return v
end
local function placeOf(real: any): any
	local up = real.Parent
	if up and up.ClassName == "Attachment" then
		return worldOf(up).Position
	elseif up and up:IsA("BasePart") then
		return up.CFrame.Position
	end
	return nil -- (heard everywhere)
end
World.LONG = 3 -- (what tests/harness says of every Sound: TimeLength)
-- the module that asked for it (not the ones every sound goes through)
local THROUGH = { WorldSfx = true, Sfx = true, world = true, loader = true, rig = true, stage_env = true }
function World.whose(): string?
	for line in string.gmatch(debug.traceback(), "[^\n]+") do
		local name = string.match(line, "([%w_]+)%.luau") or string.match(line, "([%w_]+)[\"%]]*:%d+") or string.match(line, "([%w_]+)[\"%]]* function")
		if name and not THROUGH[name] then
			return name
		end
	end
	return nil
end
function World.heard(p: any, real: any)
	local k = keyOf(real)
	World.silence(k)
	local at = placeOf(real)
	local song = real.SoundGroup ~= nil and real.SoundGroup.Name == "LifeSimMusic"
	-- (nothing is loaded here: every sound is LONG by the clock, a song as long as it is in the library)
	if not song then
		put(p, "TimeLength", World.LONG)
	end
	local s = {
		song = song, by = World.whose(), t = World.now(), id = tostring(read(real, "SoundId", "")), name = real.Name, speed = read(real, "PlaybackSpeed", 1), looped = read(real, "Looped", false) == true,
		min = read(real, "RollOffMinDistance", 10), max = read(real, "RollOffMaxDistance", 10000), from = read(real, "TimePosition", 0),
		vol = { { World.now(), level(real) } }, at = if at then { { World.now(), at.X, at.Y, at.Z } } else nil, group = if real.SoundGroup then real.SoundGroup.Name else nil,
	}
	table.insert(World.sounds, s)
	playing[k] = s
	s.real, s.p = real, p
	if not s.looped and not song then
		World.api.task.delay(3 / math.max(0.1, s.speed), function()
			if playing[k] == s and not (s.from > 0) then
				playing[k] = nil
				put(p, "IsPlaying", false)
				put(p, "Playing", false)
				sig(p, "Ended", s.id)
			end
		end)
	end
end
local listened = 0
function World.listen()
	local now = World.now()
	local step = math.clamp(now - listened, 0, 0.1)
	listened = now
	for k, s in playing do
		local ok = pcall(function()
			-- (what is set in the breath it starts in: entered at a place of its own, played once)
			if now - s.t < 0.05 and not s.song then
				s.from, s.looped = read(s.real, "TimePosition", 0), read(s.real, "Looped", false) == true
			elseif s.song then
				put(s.p, "TimePosition", read(s.real, "TimePosition", 0) + step * s.speed)
			end
			local v = level(s.real)
			local last = s.vol[#s.vol]
			if math.abs(v - last[2]) > 0.004 + last[2] * 0.03 then
				-- (it stood still until now: no slow slide from the last word to this one)
				if now - last[1] > step * 1.5 then
					table.insert(s.vol, { now - step, last[2] })
				end
				table.insert(s.vol, { now, v })
			end
			if s.at then
				local at = placeOf(s.real)
				local was = s.at[#s.at]
				if at and (math.abs(at.X - was[2]) + math.abs(at.Y - was[3]) + math.abs(at.Z - was[4]) > 1.5) then
					table.insert(s.at, { now, at.X, at.Y, at.Z })
				end
			end
			local sp = read(s.real, "PlaybackSpeed", 1)
			if math.abs(sp - s.speed) > 0.02 then
				s.speeds = s.speeds or { { s.t, s.speed } }
				if now - s.speeds[#s.speeds][1] > step * 1.5 then
					table.insert(s.speeds, { now - step, s.speed })
				end
				s.speed = sp
				table.insert(s.speeds, { now, sp })
			end
		end)
		if not ok then
			World.silence(k)
		end
	end
end
World.LAG = 0.03 -- (seconds a press takes to the server)

-- where an emitter's particles come from: its part's box or its attachment
function World.emitterAt(real: any): any
	local up = real.Parent
	if not up then
		return nil
	end
	if up.ClassName == "Attachment" then
		return { cf = worldOf(up), size = ZERO }
	elseif up:IsA("BasePart") then
		return { cf = up.CFrame, size = up.Size }
	end
	return nil
end

-- a mesh being built: its vertices, colors, normals and faces
World.changed = {} :: { [number]: boolean } -- (the meshes whose corners were moved since the last picture)
function World.editable(): any
	local em: any = { V = {}, N = {}, C = {}, T = {}, TN = {}, TC = {}, UV = {} }
	local function ids(list: any)
		return function(_, v)
			table.insert(list, v)
			return #list
		end
	end
	em.AddVertex, em.AddNormal, em.AddUV = ids(em.V), ids(em.N), ids(em.UV)
	function em.AddColor(_, c, a)
		table.insert(em.C, { c.R, c.G, c.B, a or 1 })
		return #em.C
	end
	function em.AddTriangle(_, a, b, c)
		table.insert(em.T, { a, b, c })
		return #em.T
	end
	function em.SetFaceNormals(_, f, n)
		em.TN[f] = n
	end
	function em.SetFaceColors(_, f, c)
		em.TC[f] = c
	end
	function em.SetFaceUVs() end
	function em.SetPosition(_, i, v)
		em.V[i] = v
		if em.id then
			World.changed[em.id] = true
		end
	end
	function em.GetPosition(_, i)
		return em.V[i]
	end
	function em.SetColor(_, i, c)
		em.C[i] = { c.R, c.G, c.B, em.C[i] and em.C[i][4] or 1 }
	end
	function em.SetNormal(_, i, n)
		em.N[i] = n
	end
	function em.AddBone(_, b)
		em.bones = em.bones or {}
		table.insert(em.bones, b)
		return #em.bones
	end
	function em.SetVertexBones() end
	function em.SetVertexBoneWeights() end
	function em.Destroy() end
	function em.GetVertices()
		local out = {}
		for i = 1, #em.V do
			out[i] = i
		end
		return out
	end
	return em
end
-- (kept once, however many MeshParts are made from it)
function World.keep(em: any): number
	if em.id then
		return em.id
	end
	local size, mid
	if em.codec then
		-- (one of the packed kits': Hunter/KitCodec. It fills the unit box, or is at its size in studs)
		local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
		local K, m = World.Codec, em.codec
		local s = m.scale or { 1, 1, 1 }
		for i = 0, m.nv - 1 do
			local x, y, z = K.position(m, i)
			lo[1], lo[2], lo[3] = math.min(lo[1], x * s[1]), math.min(lo[2], y * s[2]), math.min(lo[3], z * s[3])
			hi[1], hi[2], hi[3] = math.max(hi[1], x * s[1]), math.max(hi[2], y * s[2]), math.max(hi[3], z * s[3])
		end
		size, mid = V3.new(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3]), V3.new((lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2)
	else
		local lo, hi = V3.new(math.huge, math.huge, math.huge), V3.new(-math.huge, -math.huge, -math.huge)
		for _, v in em.V do
			lo, hi = lo:Min(v), hi:Max(v)
		end
		if #em.V == 0 then
			lo, hi = ZERO, ZERO
		end
		size, mid = hi - lo, (lo + hi) / 2
	end
	local rec = { size = size, mid = mid, em = em }
	table.insert(World.meshes, rec)
	em.id = #World.meshes
	return em.id
end

-- ── the ground written as terrain (WriteVoxels: cells of four studs) ─────────────────────────
-- each column's height and its water are kept; the pictures get them as meshes, 256 studs a piece
local LAND = 4
local TONE = { -- (Roblox's own color of each)
	Sand = { 143, 126, 95 }, Sandstone = { 137, 90, 71 }, Slate = { 63, 127, 107 }, Rock = { 102, 108, 111 }, Basalt = { 30, 30, 37 }, Grass = { 106, 127, 63 }, LeafyGrass = { 115, 132, 74 },
	Ground = { 102, 92, 59 }, CrackedLava = { 232, 156, 74 }, Mud = { 58, 46, 36 }, Limestone = { 206, 173, 148 }, Snow = { 195, 199, 218 }, Ice = { 129, 194, 224 }, Glacier = { 101, 176, 234 },
	Concrete = { 127, 102, 63 }, Asphalt = { 115, 123, 107 }, Pavement = { 148, 148, 140 }, Brick = { 138, 86, 62 }, Cobblestone = { 132, 123, 90 }, Salt = { 198, 189, 181 }, WoodPlanks = { 139, 109, 79 },
}
local land = { cells = {} :: { [number]: any }, dirty = false, parts = {} :: { any }, sea = {} :: { any }, wrote = 0 }
local function cellKey(x: number, z: number): number
	return (x + 8192) * 16384 + (z + 8192)
end
function land.write(region: any, mats: any, occ: any)
	local lo = region.lo
	local x0, z0 = math.floor(lo.X / LAND + 0.5), math.floor(lo.Z / LAND + 0.5)
	for i = 1, #mats do
		for l = 1, #mats[1][1] do
			local top, sea, name = 0, nil, nil
			for j = 1, #mats[1] do
				local o = occ[i][j][l]
				if o > 0 then
					local m = mats[i][j][l].Name
					if m == "Water" then
						sea = lo.Y + (j - 1 + o) * LAND
					elseif m ~= "Air" then
						top, name = (j - 1 + o) * LAND, m
					end
				end
			end
			land.cells[cellKey(x0 + i - 1, z0 + l - 1)] = if name or sea then { x = x0 + i - 1, z = z0 + l - 1, y = lo.Y + top, sea = sea, m = name or "Sand" } else nil
		end
	end
	land.dirty, land.wrote = true, World.now()
end
function land.clear(region: any)
	for k, c in land.cells do
		local x, z = c.x * LAND, c.z * LAND
		if x >= region.lo.X - 0.1 and x < region.hi.X - 0.1 and z >= region.lo.Z - 0.1 and z < region.hi.Z - 0.1 then
			land.cells[k] = nil
			land.dirty = true
		end
	end
end
local function sheet(verts: any, tris: any, tones: any, name: string, mat: any): any
	local em = World.editable()
	em.V, em.T = verts, tris
	if tones then
		em.C = tones
		for f, t in tris do
			em.TC[f] = t
		end
	end
	local id = World.keep(em)
	local mesh = World.meshes[id]
	local real = World.h.roblox.Instance.new("MeshPart")
	real.Name = name
	real:SetAttribute("IngameMesh", id)
	real.Anchored, real.CanCollide, real.CanQuery, real.CanTouch, real.CastShadow = true, false, false, false, false
	real.Material = mat
	real.Size = V3.new(math.max(0.001, mesh.size.X), math.max(0.001, mesh.size.Y), math.max(0.001, mesh.size.Z))
	local part = World.wrap(real)
	part.CFrame = World.h.roblox.CFrame.new(mesh.mid)
	part.Parent = World.wrap(World.h.dm:GetService("Workspace"))
	return part
end
-- before a picture: what was written is made, once nobody writes any more; the water looks as the place says
function World.land()
	if land.dirty and World.now() > land.wrote + 0.05 then
		land.dirty = false
		for _, list in { land.parts, land.sea } do
			for _, p in list do
				p:Destroy()
			end
			table.clear(list)
		end
		local STEP, WIDE = 2, 64 -- (cells between corners, cells a piece)
		local blocks = {}
		for _, c in land.cells do
			local bx, bz = math.floor(c.x / WIDE), math.floor(c.z / WIDE)
			blocks[cellKey(bx, bz)] = { bx * WIDE, bz * WIDE }
		end
		local function corner(x: number, z: number): (any, number?)
			-- (the middle of the four cells round it)
			local y, n, sea, name = 0, 0, nil, nil
			for dx = -1, 0 do
				for dz = -1, 0 do
					local c = land.cells[cellKey(x + dx, z + dz)]
					if c then
						y += c.y
						n += 1
						sea, name = sea or c.sea, c.m
					end
				end
			end
			return if n > 0 then { V3.new(x * LAND, y / n, z * LAND), TONE[name :: any] or TONE.Rock, name } else nil, sea
		end
		for _, b in blocks do
			local V, T, C, SV, ST = {}, {}, {}, {}, {}
			local at, sat, count = {}, {}, {}
			local n = WIDE / STEP
			for i = 0, n do
				for k = 0, n do
					local c, sea = corner(b[1] + i * STEP, b[2] + k * STEP)
					if c then
						table.insert(V, c[1])
						table.insert(C, { c[2][1] / 255, c[2][2] / 255, c[2][3] / 255, 1 })
						at[i * 100 + k] = #V
						count[c[3]] = (count[c[3]] or 0) + 1
						if sea then
							table.insert(SV, V3.new(c[1].X, sea, c[1].Z))
							sat[i * 100 + k] = #SV
						end
					end
				end
			end
			for i = 0, n - 1 do
				for k = 0, n - 1 do
					for g, to in { { at, T }, { sat, ST } } do
						local p, q, r, s = to[1][i * 100 + k], to[1][i * 100 + k + 1], to[1][(i + 1) * 100 + k], to[1][(i + 1) * 100 + k + 1]
						if p and q and r and s then
							table.insert(to[2], { p, q, r })
							table.insert(to[2], { r, q, s })
						end
					end
				end
			end
			local most, much = "Sand", 0
			for m, k in count do
				if k > much then
					most, much = m, k
				end
			end
			if #T > 0 then
				table.insert(land.parts, sheet(V, T, C, "GroundLand", (Enum.Material :: any)[most]))
			end
			if #ST > 0 then
				table.insert(land.sea, sheet(SV, ST, nil, "GroundWater", Enum.Material.Water))
			end
		end
		print(string.format("  the ground: %d pieces, %d with water", #land.parts, #land.sea))
	end
	if #land.sea > 0 then
		local t = World.h.dm:GetService("Workspace"):FindFirstChildOfClass("Terrain")
		local color, clear, size = read(t, "WaterColor", nil), read(t, "WaterTransparency", 0.3), read(t, "WaterWaveSize", 0.15)
		for _, p in land.sea do
			if color then
				p.Color = color
			end
			p.Transparency = math.clamp(clear, 0, 0.97)
			-- (its waves: as high as the piece is thick)
			p.Size = V3.new(p.Size.X, math.max(0.02, size * 8), p.Size.Z)
		end
	end
end

-- ── the camera Roblox itself moves (its own scripts aren't in the place) ─────────────────────
-- behind your Hunter, turned by the mouse, out to the wheel's distance, never through a wall
World.cam = { yaw = 0, pitch = -14, zoom = 14, now = 14, turn = 0, tilt = 0 }
function World.me(): any
	local me = World.api.player()
	local ok, hum = pcall(function()
		return me.Character:FindFirstChildOfClass("Humanoid")
	end)
	return if ok then hum else nil
end
local function camera(dt: number)
	local cam = World.api.camera()
	if not cam or not World.live then
		return
	end
	if read(cam, "CameraType", Enum.CameraType.Custom) ~= Enum.CameraType.Custom then
		return
	end
	local me = World.me()
	local root = me and realOf[me].Parent and realOf[me].Parent:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local c = World.cam
	-- (whoever turned it since the last frame turned it: the lock's own help does)
	local look = cam.CFrame.LookVector
	local yaw, pitch = math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1))
	if c.set then
		yaw, pitch = math.rad(c.yaw), math.rad(c.pitch)
		c.set = nil
	end
	yaw += c.turn * dt
	pitch = math.clamp(pitch + c.tilt * dt, math.rad(-78), math.rad(70))
	c.turn, c.tilt = 0, 0
	c.at = { yaw, pitch } -- (as the hand turned it: before the game's own lean is put on)
	local pl = World.api.player()
	local most = G.get(pl, realOf[pl], "CameraMaxZoomDistance") or 128
	local want = math.min(c.zoom, most)
	c.now = (c.now or want) + (want - (c.now or want)) * math.min(1, dt * 8)
	local off = read(realOf[me], "CameraOffset", ZERO)
	local focus = root.CFrame.Position + V3.new(0, 1.5, 0) + off
	-- (its feet's small steps up and down don't shake it)
	-- (put down somewhere else, it is there at once, as Roblox's is)
	if math.abs(focus.Y - (c.focusY or focus.Y)) > 25 then
		c.focusY = nil
	end
	c.focusY = (c.focusY or focus.Y) + (focus.Y - (c.focusY or focus.Y)) * (1 - math.exp(-dt * 18))
	focus = V3.new(focus.X, c.focusY, focus.Z)
	local rot = CF.Angles(0, yaw, 0) * CF.Angles(pitch, 0, 0)
	local back = -rot.LookVector * c.now
	local r, t = World.cast(focus, back + back.Unit * 0.8, castParams, true)
	-- (as Roblox's own: a thing with room behind it for the lens pulls it in only if it will stay in the way. Whoever
	-- runs past a pillar keeps the picture they had: a fight past a globe on a stand was a picture of black hair)
	if r then
		local far = focus + back
		local other = World.cast(far, focus - far, castParams, true)
		local v = vel[keyOf(root)]
		if other == r and v and (v.X * v.X + v.Z * v.Z) > 9 then
			for i = 1, 5 do
				if not World.cast(focus + V3.new(v.X, 0, v.Z) * (i * 0.25), back, castParams, true) then
					r = nil
					break
				end
			end
		end
	end
	-- (what this client doesn't show is no wall for it either)
	if r and 1 - (1 - read(r.real, "Transparency", 0)) * (1 - read(r.real, "LocalTransparencyModifier", 0)) < 0.5 then
		local free = math.max(1, (back.Magnitude + 0.8) * t - 0.8)
		if free < c.now then
			if process.env.CAMERA and free < c.now - 3 then
				print(string.format("  the camera at %.2f: %.1f instead of %.1f, by %s", World.now(), free, c.now, r.real:GetFullName()))
			end
			back = back.Unit * free
			c.now = math.max(free, c.now - 60 * dt)
		end
	end
	cam.CFrame = CF.new(focus + back) * rot
	pcall(function()
		cam.Focus = CF.new(focus)
	end)
end

-- ── boot ────────────────────────────────────────────────────────────────────────────────────
function World.boot(opts: any?): any
	opts = opts or {}
	h = Rig.boot(opts.device or "pc1280", { pack = "BitLeveling", seed = opts.seed or 7, civilians = opts.civilians or 0, monsters = true, verbose = opts.verbose })
	World.h = h
	ws = h.dm:GetService("Workspace")
	local g = h.Loader.globals
	-- (what stands for an Instance here is a table: the game asks type() to tell its own tables from those)
	g.type = function(v: any): string
		local t = type(v)
		return if t == "table" and realOf[v] then "userdata" else t
	end
	g.RaycastParams = { new = function()
		return { FilterType = Enum.RaycastFilterType.Exclude, FilterDescendantsInstances = {}, IgnoreWater = false, RespectCanCollide = false, CollisionGroup = "Default", AddToFilter = function(self, x)
			for _, i in if type(x) == "table" and not realOf[x] then x else { x } do
				table.insert(self.FilterDescendantsInstances, i)
			end
		end }
	end }
	g.OverlapParams = { new = function()
		return { FilterType = Enum.RaycastFilterType.Exclude, FilterDescendantsInstances = {}, MaxParts = 0, RespectCanCollide = false, CollisionGroup = "Default", BruteForceAllSlow = false }
	end }
	g.TestRaycast = raycast
	g.Region3 = { new = function(lo, hi)
		return { lo = lo, hi = hi, Size = hi - lo, CFrame = roblox.CFrame.new((lo + hi) / 2) }
	end }
	g.Content = { fromObject = function(em)
		return { em = em }
	end, fromUri = roblox.Content.fromUri, fromAssetId = function(id)
		return roblox.Content.fromUri("rbxassetid://" .. tostring(id))
	end, none = roblox.Content.none }
	-- (what the city is made of was put there while the server started: it is all new to us)
	walk(ws, enterOne)
	-- the packed kits' meshes are kept as they are, instead of a call for every vertex
	local hunter = h.sharedRoot.Hunter
	World.Codec = h.require(hunter.KitCodec)
	local KFD = h.require(hunter.KitFromData)
	KFD.fill = function(em, mesh, entry)
		em.codec, em.entry = mesh, entry
		return mesh.nt
	end
	-- (a thing lent to Debris goes when its time is up)
	h.service("Debris").AddItem = function(_, item, life)
		h.vtask.delay(tonumber(life) or 10, function()
			pcall(function()
				item:Destroy()
			end)
		end)
	end
	-- the keys and the mouse
	local U = h.service("UserInputService")
	World.down = {}
	World.mouse = roblox.Vector2.new(h.device.width / 2, h.device.height * 0.46)
	function U.IsKeyDown(_, code)
		return World.down[code.Name] == true
	end
	function U.IsMouseButtonPressed(_, b)
		return World.down[b.Name] == true
	end
	function U.GetKeysPressed()
		return {}
	end
	function U.GetMouseLocation()
		return World.mouse
	end
	function U.GetMouseDelta()
		return roblox.Vector2.new(0, 0)
	end
	function U.GetConnectedGamepads()
		return {}
	end
	function U.GetGamepadState()
		return {}
	end
	function U.GetStringForKeyCode(_, code)
		return code.Name
	end
	U.MouseBehavior, U.MouseIconEnabled, U.MouseDeltaSensitivity = Enum.MouseBehavior.Default, true, 1
	U.GetPropertyChangedSignal = function()
		return h.Harness.Signal.new()
	end
	U.GetLastInputType = function()
		return if h.device.touch then Enum.UserInputType.Touch else Enum.UserInputType.Keyboard
	end
	h.net.delay = 0.05
	h.service("RunService"):BindToRenderStep("IngameCamera", Enum.RenderPriority.Camera.Value, camera)
	return h
end

return World
