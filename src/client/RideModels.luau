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
	local push = root and root:FindFirstChildOfClass("LinearVelocity")
	if push and push.Name ~= "Leap" then
		return true -- (flying: client/Movement. In the Shattered Sky a beast leaps with you on its back: client/SkyLeap)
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
		r.ch:SetAttribute("RideComes", nil)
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

-- each foot as it comes down: its sound, and dust off the ground at a run (the nearest few only)
local dusty = {}
local function stepped(r: any, foot: string, hard: number)
	local cam = Workspace.CurrentCamera
	local j = r.joints["Paw" .. (if string.sub(foot, 1, 1) == "R" then "R" else "L") .. string.sub(foot, 2, 2)]
	local far = if cam then (r.root.Position - cam.CFrame.Position).Magnitude else 0
	if far > 90 then
		return
	end
	local part = j and j.Part1
	local at = if part then V(part.Position.X, r.root.Position.Y - r.root.Size.Y / 2 - r.legs - (r.lifted or r.seat.lift or 0), part.Position.Z) else r.root.Position - V(0, 3, 0)
	local floor = Enum.Material.Grass
	pcall(function()
		floor = r.hum.FloorMaterial
	end)
	if floor == Enum.Material.Air then
		return
	end
	local big = string.find(r.design, "bear", 1, true) ~= nil
	pcall(function()
		local W = require((script.Parent :: any):WaitForChild("WorldSfx")) :: any
		W.step(floor, at, { run = hard > 0.6, weight = if big then 2.8 else 1.9, volume = (if r.mine then 0.9 else 0.6) * (0.55 + 0.45 * hard), far = 80 })
	end)
	if hard > 0.6 and far < 70 then
		local now = os.clock()
		local out = r.ch:GetAttribute("Gallop") == true -- (all out, it throws up far more)
		if now - (dusty[r.ch] or 0) > (if out then 0.08 else 0.13) then
			dusty[r.ch] = now
			pcall(function()
				(require((script.Parent :: any):WaitForChild("CombatFx")) :: any).dust(at, (if out then 0.95 else 0.55) + 0.45 * hard, (if big then 4 else 3) + (if out then 2 else 0))
			end)
		end
	end
end
setmetatable(dusty, { __mode = "k" })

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

-- comes: just called: it runs in from behind them (RUN_IN) and they are up on its back as it passes under them
RideModels.RUN_IN = { from = 17, time = 0.42 } -- studs behind, seconds
local function mount(r: any)
	r.coming = nil
	if not r.ch.Parent then
		return
	end
	if r.mine and r.liftBy and not r.lifted then
		r.lifted, r.stood = r.liftBy, r.hum.HipHeight
		r.hum.HipHeight += r.liftBy
	end
	r.ch:SetAttribute("RideComes", nil)
	r.ch:SetAttribute("Riding", r.design)
end
local function on(ch: Model, design: string, mine: boolean, comes: boolean?): Ride?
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
	local r: Ride = { ch = ch, model = model, design = design, root = root, hum = hum, seat = seat, joints = joints, up = Kit.design(design).rootY, place = place, turn = 0, roll = 0, cycle = 0, mvg = 0, yaw = 0, look = root.CFrame.LookVector, t = math.random() * 9 }
	r.mine = mine
	r.liftBy = if lift > 0 then lift else nil
	r.legs = up - root.Size.Y / 2
	r.weld, r.sits = weld, weld.C0
	live[ch] = r
	if comes and seat.kind == "hooves" then
		r.coming = 0
		weld.C0 = CFrame.new(0, 0, RideModels.RUN_IN.from) * weld.C0
		ch:SetAttribute("RideComes", true)
	else
		mount(r)
	end
	return r
end

-- its rider has jumped off it at a run: it goes on ahead by itself a moment, and is gone in its own dust
local loose: { any } = {}
RideModels.loose = loose
RideModels.RUN_ON = { from = 20, time = 0.6 }
local function letRun(r: any, v: Vector3)
	live[r.ch] = nil
	local own = r.model.PrimaryPart
	pcall(function()
		r.weld:Destroy()
	end)
	own.Anchored = true
	-- (level, nose the way it runs)
	r.goes, r.left = v, RideModels.RUN_ON.time
	r.nose = CFrame.lookAt(Vector3.zero, v.Unit)
	r.at = CFrame.new(r.root.CFrame.Position) * r.nose
	own.CFrame = r.at * r.sits
	if r.ch.Parent then
		r.ch:SetAttribute("Riding", nil)
		if r.lifted then
			r.hum.HipHeight = r.stood
		end
	end
	r.lifted = nil
	table.insert(loose, r)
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

-- a beast on four legs: client/BeastGait (its feet on the ground, its back bending, its neck reaching)
local Gait: any = nil
local function gait(): any
	if Gait == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any):WaitForChild("BeastGait")) :: any
		end)
		Gait = if ok then m else false
	end
	return Gait
end
-- what kind of tail each has (client/TailMotion.KINDS)
local TAILS = {
	mount_wolf = "wolf", mount_moonwolf = "wolf", mount_bear = "stub", mount_warbear = "stub", mount_sabre = "stub",
	mount_stag = "deer", mount_hart = "deer", mount_royal_stag = "deer", mount_dawnhart = "deer",
	mount_tiger = "cat", mount_panther = "cat", mount_shade = "cat", mount_ram = "stub",
}
local function beast(r: Ride, dt: number, speed: number, _ahead: number, turn: number)
	local G = gait()
	if not G then
		return
	end
	if r.sk == nil then
		r.sk = G.of(Kit.design(r.design), if Kit.groups then Kit.groups(r.design) else nil, TAILS[r.design]) or false
		r.st = G.new(#r.ch.Name % 7 + 0.37 * (string.byte(r.ch.Name, 1) or 0) % 5)
		r.set = function(name: string, cf: CFrame)
			local j = r.joints[name]
			if j then
				j.Transform = cf
			end
		end
	end
	if not r.sk then
		return
	end
	local st = r.st
	local from = st.cycle
	st.give = r.give or 0
	local body = G.step(r.sk, st, dt, { speed = speed, turn = turn, push = r.push, climb = r.climb, up = (r.upFor or 0) > 0.06, heavy = r.seat.heavy }, r.set)
	-- (what sits on its back goes with it: that same movement, about the rider's own root)
	local at = r.place * CFrame.new(r.sk.body)
	r.saddle = at * body * at:Inverse()
	r.post = st.post
	set(r, "Whirl1", rz((r.t * 0.8) % (math.pi * 2)))
	if r.stepped and st.w > 0.4 and st.air < 0.3 then
		G.strikes(st, from, st.cycle, function(foot, hard)
			r.stepped(r, foot, hard)
		end)
	end
end

-- how far the back under a rider has moved this frame, about the rider's own root, and how far it stands
-- up out of the saddle (client/PlayerAnim); nil: it isn't on a beast
function RideModels.frontOf(ch: Model): any -- who they sit behind
	local id = ch:GetAttribute("Behind")
	local p = id ~= nil and Players:GetPlayerByUserId(id)
	return p and p.Character
end
function RideModels.saddleOf(ch: Model): (CFrame?, number?)
	-- (behind a friend: that beast's back, seen from where they sit on it)
	if ch:GetAttribute("Behind") ~= nil then
		local rch = RideModels.frontOf(ch)
		local b = rch and live[rch]
		if not (b and b.saddle) then
			return nil, nil
		end
		local at = CFrame.new(0, Rides.BEHIND.up, Rides.BEHIND.back)
		return at:Inverse() * b.saddle * at, (b.post or 0) * 0.4
	end
	local r = live[ch]
	if r and r.saddle then
		return r.saddle, r.post
	end
	return nil, nil
end

local MOVE = { wheels = wheeled, rotor = heli, hooves = beast }

-- the ones running on by themselves
function RideModels.stepLoose(dt: number)
	for i = #loose, 1, -1 do
		local r = loose[i]
		r.left -= dt
		local own = r.model.Parent and r.model.PrimaryPart
		if r.left <= 0 or not own then
			table.remove(loose, i)
			if own then
				RideModels.puffAt(own.CFrame.Position, r.seat.dust)
			end
			pcall(Kit.strip, r.model)
			pcall(r.model.Destroy, r.model)
		else
			r.t += dt
			r.at = CFrame.new(r.at.Position + r.goes * dt) * r.nose
			own.CFrame = r.at * r.sits
			r.upFor, r.climb, r.push = 0, 0, 0
			beast(r, dt, r.goes.Magnitude, 0, 0)
		end
	end
end
function RideModels.puffAt(at: Vector3, color: Color3?)
	pcall(function()
		(require((script.Parent :: any):WaitForChild("CombatFx")) :: any).dust(at, 1.6, 9, color or Color3.fromRGB(200, 200, 205)) -- art: road dust
	end)
end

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
	r.push = (r.push or 0) + (math.clamp(((r.was or ahead) - ahead) / math.max(dt, 1e-3), -160, 160) - (r.push or 0)) * (1 - math.exp(-dt * 12))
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
			r.give = math.clamp(r.upFor * 1.3, 0.55, 1.25)
			if r.landed then
				r.landed(r)
			end
		end
		r.upFor = 0
	end
	r.air = (r.air or 0) + ((if up and (r.upFor or 0) > 0.06 then 1 else 0) - (r.air or 0)) * (1 - math.exp(-dt * 12))
	r.give = (r.give or 0) * math.exp(-dt * 7)
	-- (on its way: it runs that much faster than they do, and slides in under them)
	if r.coming then
		local In = RideModels.RUN_IN
		r.coming += dt
		local k = math.clamp(r.coming / In.time, 0, 1)
		r.weld.C0 = CFrame.new(0, 0, In.from * (1 - k) ^ 1.6) * r.sits
		speed += In.from / In.time * (1 - k * 0.6)
		if k >= 1 then
			r.weld.C0 = r.sits
			mount(r)
		end
	end
	local fn = MOVE[r.seat.kind or "wheels"]
	fn(r, dt, speed, ahead, r.yaw)
end

-- ── who rides what, a few times a second ─────────────────────────────────────
local swung: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local watched: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local behind: { [Model]: string } = setmetatable({}, { __mode = "k" }) :: any
local called: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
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
		-- (one called just now runs in; one that was already ridden when it came into sight is simply there)
		ch:GetAttributeChangedSignal("Mounted"):Connect(function()
			called[ch] = os.clock()
		end)
	end
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local r = live[ch]
	-- (who sits behind a friend has no beast of their own here: only how they sit)
	local id = ch:GetAttribute("Behind")
	if id ~= nil or behind[ch] then
		local rch = RideModels.frontOf(ch)
		local seat = if rch then rch:GetAttribute("Riding") or rch:GetAttribute("Mounted") else nil
		if behind[ch] ~= seat or ch:GetAttribute("Riding") ~= seat then
			behind[ch] = seat
			if not r then
				ch:SetAttribute("Riding", seat)
			end
		end
	end
	local design = if root and (root.Position - cam).Magnitude < RideModels.FAR then RideModels.designOf(ch) else nil
	if design then
		local now = Workspace:GetServerTimeNow()
		if RideModels.onFoot(ch, player, now) or (os.clock() - (swung[ch] or -9) < RideModels.AFTER and not ch:GetAttribute("Mounted")) then
			design = nil
		end
	end
	if r and r.design ~= design then
		local v = r.root.AssemblyLinearVelocity
		v = V(v.X, 0, v.Z)
		if design == nil and r.seat.kind == "hooves" and not r.coming and v.Magnitude > RideModels.RUN_ON.from and r.hum.Health > 0 and ch:GetAttribute("Dungeon") == nil then
			letRun(r, v)
		else
			puff(r.root, r.seat.dust or Color3.fromRGB(200, 200, 205)) -- art: road dust
			off(r)
		end
		r = nil :: any
	end
	if design and not r then
		local made = on(ch, design, player == Players.LocalPlayer, os.clock() - (called[ch] or -9) < 0.6)
		if made then
			puff(made.root, made.seat.dust or Color3.fromRGB(200, 200, 205)) -- art: road dust
			if made.seat.kind == "hooves" then
				voice(made, true)
				made.stepped = stepped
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
	local function frame(dt: number)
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
		RideModels.stepLoose(dt)
	end
	-- (the beast first, then whoever is on it, in one and the same frame: a rider a frame behind shook in the saddle)
	local Anim: any = nil
	pcall(function()
		Anim = require((script.Parent :: any):WaitForChild("PlayerAnim", 10))
	end)
	if Anim then
		Anim.saddleOf, Anim.first = RideModels.saddleOf, frame
		Anim.useRides(Rides)
	end
	RunService.RenderStepped:Connect(function(dt)
		if not (Anim and Anim.running) then
			frame(dt)
		end
	end)
end

-- (a window that shows them may be up before `start` ran: client/UI/StableUI)
function RideModels.ready()
	Rides, Kit = Rides or shared_("Rides"), Kit or shared_("MonsterKit")
end
-- its own meshes, on a model that stands in a picture
function RideModels.wearIn(model: Model)
	pcall(Kit.dress, model)
end

-- (the tests')
function RideModels.use(rides: any, kit: any)
	Rides, Kit = rides, kit
end
RideModels.on, RideModels.off, RideModels.letRun = on, off, letRun

return RideModels
