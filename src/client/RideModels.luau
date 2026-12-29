--!optimize 2
--[[
	WHAT A HUNTER RIDES, DRAWN (BitLeveling). Hunter/Rides decides (the Mount key, H) and the server
	gives the speed; this shows it, for every player this client can see:
		the character's RideId (a "ride" gear: gw_ride_bike ... gw_ride_heli) or
		the character's Mounted (a summoner's beast, for as long as the move lasts; or a class's own
		beast, Hunter/Rides.CLASS, until they get off)
	becomes a model of its own (Hunter/MonsterKit's designs ride_* and mount_*, modelled in
	tools/blender/mk_fam_rides.py; plain blocks shaped like it where meshes are off), held to the
	rider's root, and turned here: wheels roll by the ground they cover, the bars and front wheels
	steer, a bike leans into a bend, rotors spin, a beast walks and gallops. The rider sits in it:
	client/PlayerAnim reads the character's own attribute Riding (set here, on this client only) and
	Hunter/Rides.SEAT.

	It is put away by itself where it has no place: in a Gate, in a home, in a fight (and for a moment
	after a blow), in the air, on the ground dead. The speed is the server's and does not change here.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RideModels = {}

RideModels.FAR = 260 -- studs: nobody's ride is drawn beyond
RideModels.MOVES = 130 -- its joints turn within
RideModels.AFTER = 1.4 -- seconds after a blow before it comes back
-- how many wear their meshes at once on each graphics level, the nearest first (your own is one of
-- them); the others are the few shapes that make them out from afar (Hunter/MonsterSolids)
RideModels.WEAR = { low = 2, medium = 6, high = 14 }
RideModels.started, RideModels.told = false, false

local V, sin, cos = Vector3.new, math.sin, math.cos

local hunter = nil :: any
local function shared_(name: string): any
	if not hunter then
		local ok, h = pcall(function()
			return (ReplicatedStorage:WaitForChild("LifeSim") :: any).Hunter
		end)
		hunter = if ok then h else nil
	end
	local ok, m = pcall(function()
		return require(hunter:FindFirstChild(name))
	end)
	return if ok then m else nil
end
local Rides: any, Kit: any = nil, nil

-- the design a character's ride wears, or nil when it is on foot
function RideModels.designOf(ch: Instance): string?
	local beast = ch:GetAttribute("Mounted")
	if type(beast) == "string" then
		return Rides.BEASTS[beast] or Rides.BEASTS.stag
	end
	local id = ch:GetAttribute("RideId")
	return if type(id) == "string" then Rides.MODELS[id] else nil
end

-- is this a moment to be on foot?
function RideModels.onFoot(ch: Model, player: Player?, now: number): boolean
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or ch:GetAttribute("Dungeon") ~= nil or ch:GetAttribute("AtHome") or ch:GetAttribute("InGate") or ch:GetAttribute("Arena") then
		return true
	end
	if player and player:GetAttribute("PlaceInside") ~= nil then
		return true
	end
	if ch:GetAttribute("Guarding") or ch:GetAttribute("UpForm") or hum.Sit then
		return true
	end
	local root = ch.PrimaryPart or ch:FindFirstChild("HumanoidRootPart")
	if root and root:FindFirstChildOfClass("LinearVelocity") then
		return true -- (flying: client/Movement)
	end
	if ch:GetAttribute("Mounted") then
		return false -- (a beast carries its rider into a fight)
	end
	return (tonumber(ch:GetAttribute("CombatUntil")) or 0) > now
end

type Ride = { ch: Model, model: Model, design: string, root: BasePart, seat: any, joints: { [string]: Motor6D }, [string]: any }
local live: { [Model]: Ride } = {}
RideModels.live = live

local function off(r: Ride)
	live[r.ch] = nil
	pcall(function()
		Kit.strip(r.model)
	end)
	pcall(r.model.Destroy, r.model)
	if r.ch.Parent then
		r.ch:SetAttribute("Riding", nil)
		if r.lifted then
			local hum = r.ch:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.HipHeight = r.stood
			end
		end
	end
end

-- a puff where it comes from and where it goes
local function puff(root: BasePart, color: Color3)
	pcall(function()
		local at = Instance.new("Attachment")
		at.Position = V(0, -2, 0)
		at.Parent = root
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.4))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.4, 2.2), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.35, 0.6)
		e.Speed = NumberRange.new(4, 9)
		e.SpreadAngle = Vector2.new(80, 80)
		e.Rate = 0
		e.Parent = at
		-- (told in the frame it was made it would show nothing)
		;(require(script.Parent:WaitForChild("FxWatch")) :: any).emit(e, 12)
		task.delay(0.8, function()
			at:Destroy()
		end)
	end)
end

-- what a beast sounds like: as it comes (a cat, a bear or a wolf growls; a stag only stamps), and as it lands
local function voice(r: any, came: boolean)
	pcall(function()
		local W = require((script.Parent :: any):WaitForChild("WorldSfx")) :: any
		local at = r.root.Position - V(0, 2, 0)
		local big = r.design == "mount_bear" or r.design == "mount_warbear"
		if came and not (string.find(r.design, "hart", 1, true) or string.find(r.design, "stag", 1, true)) then
			W.play("beast.growl", at, { volume = 0.55, pitch = if big then 0.75 elseif string.find(r.design, "wolf", 1, true) then 1.05 else 0.92, far = 70 })
		end
		W.step(if came then "Grass" else r.hum.FloorMaterial, at, { run = true, weight = if big then 2.8 else 2, volume = if came then 0.7 else 1, far = 80 })
	end)
end

function RideModels.build(design: string, cf: CFrame?): Model?
	if not (Kit and Kit.has(design)) then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Ride"
	local ok, root = pcall(Kit.body, model, design, 1, cf)
	if not ok then
		model:Destroy()
		return nil
	end
	root.CanCollide, root.CanTouch, root.CanQuery, root.Massless = false, false, false, true
	return model
end

local function on(ch: Model, design: string, mine: boolean): Ride?
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return nil
	end
	local seat = Rides.SEAT[design] or Rides.SEAT.ride_bike
	-- (the ground under a rider who stands: its root is HipHeight, a leg and half itself above it)
	local leg = ch:FindFirstChild("Right Leg") :: BasePart?
	local up = hum.HipHeight + root.Size.Y / 2 + (if leg then leg.Size.Y else 0)
	local lift = seat.lift or 0
	local place = CFrame.new(-(seat.x or 0), (seat.hover or 0) - up - lift, -(seat.z or 0))
	local model = RideModels.build(design, root.CFrame * place)
	if not model then
		return nil
	end
	local own = model.PrimaryPart :: BasePart
	local weld = Instance.new("Weld")
	weld.Name = "RideWeld"
	weld.Part0, weld.Part1 = root, own
	weld.C0 = root.CFrame:ToObjectSpace(own.CFrame)
	weld.Parent = own
	local joints, count = {}, 0
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			joints[(string.gsub(d.Name, "Joint$", ""))] = d
			count += 1
		end
	end
	local folder = Workspace:FindFirstChild("RideModels")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "RideModels"
		folder.Parent = Workspace
	end
	model.Parent = folder
	local r: Ride = { ch = ch, model = model, design = design, root = root, hum = hum, seat = seat, joints = joints, up = Kit.design(design).rootY, turn = 0, roll = 0, cycle = 0, mvg = 0, yaw = 0, look = root.CFrame.LookVector, t = math.random() * 9 }
	if mine and lift > 0 then
		r.lifted, r.stood = lift, hum.HipHeight
		hum.HipHeight += lift
	end
	r.mine = mine
	live[ch] = r
	ch:SetAttribute("Riding", design)
	return r
end

-- the nearest in their meshes, the rest as they are from afar
function RideModels.wear(at: Vector3, level: string)
	local all = {}
	for _, r in live do
		if r.model.Parent and r.root.Parent then
			table.insert(all, { r = r, d = (r.root.Position - at).Magnitude })
		end
	end
	table.sort(all, function(a, b)
		return a.d < b.d
	end)
	for i, x in all do
		local want = i <= (RideModels.WEAR[level] or RideModels.WEAR.high) and x.d < RideModels.MOVES
		if want ~= (x.r.worn == true) then
			x.r.worn = want
			pcall(if want then Kit.dress else Kit.far or Kit.strip, x.r.model)
		end
	end
end

-- ── how each moves ───────────────────────────────────────────────────────────
local function set(r: Ride, name: string, cf: CFrame)
	local j = r.joints[name]
	if j then
		j.Transform = cf
	end
end
local function rx(a: number): CFrame
	return CFrame.Angles(a, 0, 0)
end
local function ry(a: number): CFrame
	return CFrame.Angles(0, a, 0)
end
local function rz(a: number): CFrame
	return CFrame.Angles(0, 0, a)
end
-- a turn of a joint about the ground right under it
local function onGround(r: Ride, cf: CFrame): CFrame
	local j = r.joints.Body
	local h = if j then j.C0.Position.Y + r.up else 1.5
	return CFrame.new(0, -h, 0) * cf * CFrame.new(0, h, 0)
end

local WHEELS = { "WheelF", "WheelB", "WheelFR", "WheelFL", "WheelBR", "WheelBL" }

local function wheeled(r: Ride, dt: number, speed: number, ahead: number, turn: number)
	r.turn = (r.turn - ahead / (r.seat.wheel or 1) * dt) % (math.pi * 2)
	for _, n in WHEELS do
		set(r, n, rx(r.turn))
	end
	local steer = math.clamp(turn * 0.16, -0.5, 0.5)
	set(r, "Bars", ry(steer))
	set(r, "SteerR", ry(steer))
	set(r, "SteerL", ry(steer))
	set(r, "Wheel", rz(steer * 2.2))
	set(r, "Crank", rx(r.turn * 0.5))
	local k = math.min(1, speed / 24)
	local shake = sin(r.t * 23) * 0.012 * k
	if r.seat.lean then
		set(r, "Body", onGround(r, rz(math.clamp(turn * speed * 0.004, -0.24, 0.24))) * CFrame.new(0, shake, 0))
	else
		-- (a car's body rolls out of the bend and dips as it brakes)
		set(r, "Body", CFrame.new(0, shake, 0) * rz(math.clamp(-turn * speed * 0.0012, -0.05, 0.05)) * rx(math.clamp(r.push * 0.004, -0.04, 0.04)))
	end
	for _, s in { "SwayR", "SwayL" } do
		set(r, s, ry(sin(r.t * (6 + 9 * k)) * (0.12 + 0.25 * k)))
	end
	set(r, "Look", ry(sin(r.t * 0.6) * 0.7))
end

local function heli(r: Ride, dt: number, speed: number, _ahead: number, turn: number)
	r.turn = (r.turn + dt * 26) % (math.pi * 2)
	set(r, "Rotor", ry(r.turn))
	set(r, "RotorT", rx(r.turn * 1.4))
	local k = math.min(1, speed / 30)
	set(r, "Body", CFrame.new(0, sin(r.t * 1.7) * 0.10, 0) * rx(-0.10 * k) * rz(math.clamp(turn * 0.03, -0.12, 0.12)))
	set(r, "Look", ry(sin(r.t * 0.7) * 0.6))
end

-- a beast on four hooves: a walk in four beats, a gallop in bounds
local function beast(r: Ride, dt: number, speed: number, _ahead: number, turn: number)
	local s = r.seat.stride or 7
	r.cycle = (r.cycle + speed / s * dt) % 1
	local c = r.cycle * math.pi * 2
	local w = r.mvg
	local g = math.clamp((speed - 14) / 12, 0, 1) -- (how much of a gallop)
	local swing = (0.42 + 0.30 * g) * w
	for _, leg in { { "R1", 0, 0 }, { "L1", math.pi, 0.5 }, { "R2", math.pi * 1.5, math.pi + 0.3 }, { "L2", math.pi * 0.5, math.pi + 0.8 } } do
		local ph = c + leg[2] * (1 - g) + leg[3] * g
		set(r, "Leg" .. leg[1], rx(sin(ph) * swing))
		-- (the shin folds as the leg comes forward)
		local fold = math.max(0, cos(ph)) * (0.7 + 0.5 * g) * w
		set(r, "Shin" .. leg[1], rx(if string.sub(leg[1], 2) == "1" then -fold else fold * 0.7))
	end
	local br = sin(r.t * 1.4) * (1 - w)
	local bound = sin(c + 0.6) * g * w * (1 - (r.seat.heavy or 0))
	-- a leap: up with the forelegs tucked and the hind legs stretched out behind, down with the forelegs
	-- reaching for the ground; and the give of its legs as it lands
	local air = r.air or 0
	local give = r.give or 0
	if air > 0.01 then
		local rise = math.clamp((r.climb or 0) / 55, -1, 1)
		local upK, downK = math.max(0, rise), math.max(0, -rise)
		local fore, foreShin = 0.35 + 0.45 * upK + 0.35 * downK, -(0.55 + 0.75 * upK) * (1 - downK * 0.85)
		local hind, hindShin = -0.35 - 0.55 * upK + 0.75 * downK, 0.25 + 0.5 * downK
		for _, side in { "R", "L" } do
			local off_ = if side == "R" then 0.10 else -0.06
			for n, a in { fore + off_, hind - off_ } do
				local j = r.joints["Leg" .. side .. n]
				if j then
					j.Transform = j.Transform:Lerp(rx(a), air)
				end
				local s2 = r.joints["Shin" .. side .. n]
				if s2 then
					s2.Transform = s2.Transform:Lerp(rx(if n == 1 then foreShin else hindShin), air)
				end
			end
		end
		bound *= 1 - air
	end
	local pitch = air * math.clamp((r.climb or 0) / 55, -0.8, 1) * 0.16
	set(r, "Body", CFrame.new(0, (0.10 * math.abs(sin(c)) * (1 - g) * (1 - air) + 0.28 * bound) * w + br * 0.02 - give * 0.34, 0) * rx(bound * 0.07 + pitch - give * 0.05) * rz(math.clamp(turn * 0.03, -0.10, 0.10)))
	set(r, "Neck", rx(-0.10 * w - bound * 0.16 + br * 0.03) * ry(math.clamp(turn * 0.12, -0.35, 0.35)))
	set(r, "Head", rx(0.08 * w + bound * 0.10 + sin(r.t * 0.7) * 0.05) * ry(sin(r.t * 0.43) * 0.18 * (1 - w)))
	set(r, "Tail", ry(sin(r.t * 2.2) * 0.25) * rx(-0.25 * w))
	set(r, "Whirl1", rz((r.t * 0.8) % (math.pi * 2)))
end

local MOVE = { wheels = wheeled, rotor = heli, hooves = beast }

function RideModels.step(r: Ride, dt: number)
	r.t += dt
	local v = r.root.AssemblyLinearVelocity
	local flat = V(v.X, 0, v.Z)
	local speed = flat.Magnitude
	local look = r.root.CFrame.LookVector
	local ahead = flat:Dot(look)
	-- (how fast it turns, smoothed: to the left is +)
	local cross = r.look.Z * look.X - r.look.X * look.Z
	local yaw = math.asin(math.clamp(cross, -1, 1)) / math.max(dt, 1e-3)
	r.look = look
	r.yaw += (math.clamp(yaw, -6, 6) - r.yaw) * (1 - math.exp(-dt * 7))
	r.push = ((r.was or ahead) - ahead) / math.max(dt, 1e-3)
	r.was = ahead
	r.mvg += ((if speed > 1 then 1 else 0) - r.mvg) * (1 - math.exp(-dt * 8))
	-- (off the ground? your own body knows; of everybody else only how fast they rise or fall)
	r.climb = v.Y
	local okF, floor = pcall(function(): any
		return if r.mine and r.hum then r.hum.FloorMaterial else nil
	end)
	floor = if okF then floor else nil
	local up = if floor ~= nil then floor == Enum.Material.Air else math.abs(v.Y) > 14 + speed * 0.6
	if up then
		r.upFor = (r.upFor or 0) + dt
	elseif (r.upFor or 0) > 0 then
		if r.upFor > 0.3 and r.seat.kind == "hooves" then
			r.give = math.clamp(r.upFor * 1.2, 0.5, 1)
			if r.landed then
				r.landed(r)
			end
		end
		r.upFor = 0
	end
	r.air = (r.air or 0) + ((if up and (r.upFor or 0) > 0.06 then 1 else 0) - (r.air or 0)) * (1 - math.exp(-dt * 12))
	r.give = (r.give or 0) * math.exp(-dt * 7)
	local fn = MOVE[r.seat.kind or "wheels"]
	fn(r, dt, speed, ahead, r.yaw)
end

-- ── who rides what, a few times a second ─────────────────────────────────────
local swung: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local watched: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function look(player: Player, cam: Vector3)
	local ch = player.Character
	if not ch or not ch.Parent then
		return
	end
	if not watched[ch] then
		watched[ch] = true
		ch:GetAttributeChangedSignal("Attacking"):Connect(function()
			swung[ch] = os.clock()
		end)
	end
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local r = live[ch]
	local design = if root and (root.Position - cam).Magnitude < RideModels.FAR then RideModels.designOf(ch) else nil
	if design then
		local now = Workspace:GetServerTimeNow()
		if RideModels.onFoot(ch, player, now) or (os.clock() - (swung[ch] or -9) < RideModels.AFTER and not ch:GetAttribute("Mounted")) then
			design = nil
		end
	end
	if r and r.design ~= design then
		puff(r.root, r.seat.dust or Color3.fromRGB(200, 200, 205)) -- art: road dust
		off(r)
		r = nil :: any
	end
	if design and not r then
		local made = on(ch, design, player == Players.LocalPlayer)
		if made then
			puff(made.root, made.seat.dust or Color3.fromRGB(200, 200, 205)) -- art: road dust
			if made.seat.kind == "hooves" then
				voice(made, true)
				made.landed = function(r2: any)
					puff(r2.root, Color3.fromRGB(196, 190, 180)) -- art: road dust
					voice(r2, false)
				end
			end
		end
	end
end

function RideModels.start()
	if RideModels.started then
		return
	end
	RideModels.started = true
	Rides, Kit = shared_("Rides"), shared_("MonsterKit")
	local okG, Graphics = pcall(function()
		return require((script.Parent :: any):WaitForChild("Graphics", 10)) :: any
	end)
	Graphics = if okG then Graphics else nil
	if not (Rides and Kit) then
		return
	end
	-- (the one standing in a garage: Hunter/Rides.park)
	pcall(function()
		local CollectionService = game:GetService("CollectionService")
		local function parked(m: Instance)
			task.defer(pcall, Kit.dress, m)
		end
		CollectionService:GetInstanceAddedSignal("ParkedRide"):Connect(parked)
		CollectionService:GetInstanceRemovedSignal("ParkedRide"):Connect(function(m)
			pcall(Kit.strip, m)
		end)
		for _, m in CollectionService:GetTagged("ParkedRide") do
			parked(m)
		end
	end)
	local due = 0
	RunService.RenderStepped:Connect(function(dt)
		local cam = Workspace.CurrentCamera
		local at = if cam then cam.CFrame.Position else Vector3.zero
		due -= dt
		if due <= 0 then
			due = 0.15
			for _, p in Players:GetPlayers() do
				local ok, why = pcall(look, p, at)
				if not ok and not RideModels.told then
					RideModels.told = true
					warn("[BitLeveling] a ride could not be shown: " .. tostring(why))
				end
			end
			RideModels.wear(at, if Graphics then Graphics.applied else "high")
		end
		for ch, r in live do
			if not ch.Parent or not r.root.Parent or not r.model.Parent then
				off(r)
			elseif (r.root.Position - at).Magnitude < RideModels.MOVES then
				RideModels.step(r, dt)
			end
		end
	end)
end

-- (the tests')
function RideModels.use(rides: any, kit: any)
	Rides, Kit = rides, kit
end
RideModels.on, RideModels.off = on, off

return RideModels
