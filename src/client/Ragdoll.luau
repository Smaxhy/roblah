--!nocheck
--[[
	WHO IS DOWN, AS YOU SEE THEM (BitLeveling, client). The server says that somebody is down and where they
	lie (server/HunterLive/Downed: the attributes below); how they fall there is worked out here, for every
	body near, with Hunter/Limp: they go limp the way the blow threw them, lie still, and get up again.

	Attributes on a body:
		Down       true while it lies
		DownAt     when it went down (the server's clock)
		DownFrom   where its root stood then (it lies where its root is now)
		DownPush   the blow: which way, and how hard (studs a second)
		RiseAt     when it began to get up

	The two that pose bodies ask here first, every frame, and leave a body alone that this one has:
		Ragdoll.hold(model, root, joints, base, dt) -> boolean
			joints: { [R6 joint's name] = Motor6D }; base: their C0 as built (client/PlayerAnim: the pose goes on
			the C0), or nil (client/StreetMotion: it goes on the Transform)

	CHEAP: only MOST of them are thrown at the same time, the nearest ones; whoever is further off, came down before
	you were near, or is one too many simply sinks onto their back. After Limp.STILL seconds nothing moves.
]]
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Limp: any = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Limp"))

local Ragdoll = {}
Ragdoll.MOST = { low = 6, medium = 9, high = 12 }
Ragdoll.FAR = 90 -- studs from the camera: past it they only sink down
Ragdoll.SINK = 0.4 -- seconds, for those

local JOINT = { Torso = "RootJoint", Head = "Neck", R = "Right Shoulder", L = "Left Shoulder", RL = "Right Hip", LL = "Left Hip" }
local has: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
local lain: { [any]: any } = {} -- [a player's id] = how their last body lay: the new one gets up from there
Ragdoll.has = has

local function clock(): number
	return Workspace:GetServerTimeNow()
end
local function level(): string
	local ok, l = pcall(function()
		return (require((script.Parent :: any).Graphics) :: any).applied
	end)
	return if ok and Ragdoll.MOST[l] then l else "high"
end
function Ragdoll.count(): number
	local n = 0
	for model, h in has do
		if h.body and h.body.moving and model.Parent then
			n += 1
		end
	end
	return n
end

local function eye(): Vector3?
	local cam = Workspace.CurrentCamera
	return cam and cam.CFrame.Position
end
local function idOf(model: Model): any
	local ok, p = pcall(function()
		return game:GetService("Players"):GetPlayerFromCharacter(model)
	end)
	return model:GetAttribute("DownWho") or (ok and p and p.UserId) or nil
end

-- (a turn an Animator or a street walk put on it; the tests' joints have none until somebody sets it)
local function turnOf(j: any): CFrame
	local ok, v = pcall(function()
		return j.Transform
	end)
	return if ok and v then v else CFrame.new()
end
-- where each piece is, from the root (as whoever posed it last left it)
local function now(root: BasePart, joints: any): any
	local out = {}
	local torso = joints.RootJoint
	local function rel(j: any): CFrame
		return j.C0 * turnOf(j) * j.C1:Inverse()
	end
	out.Torso = rel(torso)
	for name, joint in JOINT do
		if name ~= "Torso" then
			local j = joints[joint]
			out[name] = out.Torso * (if j then rel(j) else Limp.REST[name])
		end
	end
	return out
end

local function write(h: any, joints: any, base: any?, pose: any)
	local back = pose.Torso:Inverse()
	for name, joint in JOINT do
		local j = joints[joint]
		if j then
			local rel = if name == "Torso" then pose.Torso else back * pose[name]
			if base then
				j.C0 = rel * j.C1 * turnOf(j):Inverse()
			else
				j.Transform = j.C0:Inverse() * rel * j.C1
			end
		end
	end
end

-- THE WEAPON STAYS IN THE HAND, and lies down with it: its flat side on the floor
local function wristsOf(model: Model): { any }
	local out = {}
	for _, side in { "Right", "Left" } do
		local w = model:FindFirstChild("WeaponWrist" .. side)
		local j = w and w:FindFirstChild(side .. " Wrist")
		if j and j:IsA("Motor6D") and j.Enabled ~= false and j.Part0 then
			local axis, flat = w:GetAttribute("GripAxis"), w:GetAttribute("GripFlat")
			table.insert(out, {
				joint = j, base = j.C0, limb = if side == "Right" then "R" else "L",
				axis = if typeof(axis) == "Vector3" and axis.Magnitude > 0.1 then axis.Unit else Vector3.new(0, 0, -1),
				flat = if typeof(flat) == "Vector3" and flat.Magnitude > 0.1 then flat.Unit else Vector3.new(1, 0, 0),
			})
		end
	end
	return out
end
local function lay(h: any, pose: any, k: number)
	for _, w in h.wrists do
		local j = w.joint
		if not j.Parent then
			continue
		end
		if k <= 0 then
			j.C0 = w.base
			continue
		end
		local arm = pose[w.limb]
		local held = arm * w.base * j.C1:Inverse()
		-- its line along the floor (the way it points already, as far as that goes), its flat side up
		local way = held:VectorToWorldSpace(w.axis)
		way = Vector3.new(way.X, 0, way.Z)
		way = if way.Magnitude > 0.1 then way.Unit else Vector3.new(arm.LookVector.X, 0, arm.LookVector.Z + 0.01).Unit
		local up = Vector3.new(0, 1, 0)
		if held:VectorToWorldSpace(w.flat).Y < 0 then
			up = Vector3.new(0, -1, 0)
		end
		local flat = (w.flat - w.axis * w.flat:Dot(w.axis))
		flat = if flat.Magnitude > 0.05 then flat.Unit else w.axis:Cross(Vector3.new(0.3, 1, 0.2)).Unit
		local from = CFrame.fromMatrix(Vector3.zero, w.axis, flat, w.axis:Cross(flat))
		local to = CFrame.fromMatrix(Vector3.zero, way, up, way:Cross(up))
		local at = held.Position
		local want = CFrame.new(at.X, -Limp.HIGH + 0.22, at.Z) * (to * from:Inverse())
		j.C0 = arm:Inverse() * held:Lerp(want, k) * j.C1
	end
end

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

local function begin(model: Model, root: BasePart, joints: any): any
	local at = model:GetAttribute("DownAt")
	local age = if type(at) == "number" then clock() - at else 0
	local h: any = { at = at, t = 0, pose = now(root, joints), wrists = wristsOf(model), who = idOf(model), seed = (root.CFrame.Position.X * 0.37) % 1 }
	local from = model:GetAttribute("DownFrom")
	local cam = eye()
	local near = cam == nil or (cam - root.CFrame.Position).Magnitude < Ragdoll.FAR
	if typeof(from) == "Vector3" and age < 1.2 and near and Ragdoll.count() < Ragdoll.MOST[level()] then
		local push = model:GetAttribute("DownPush")
		local cf = root.CFrame
		local world = Limp.to(h.pose, cf.Rotation + from)
		h.body = Limp.new(world, {
			push = if typeof(push) == "Vector3" then push else Vector3.zero, goal = cf.Position, ray = Limp.ray, floor = cf.Position.Y - Limp.HIGH,
		})
	else
		h.sink = if age > 1.2 then 0 else Ragdoll.SINK
		h.flat = Limp.flat(h.seed)
	end
	return h
end

-- the pose of one that lies, from its root
local function lying(h: any, root: BasePart, dt: number): any
	h.t += dt
	if h.body then
		if h.body.moving then
			Limp.step(h.body, dt)
			h.pose = Limp.to(Limp.pose(h.body), root.CFrame:Inverse())
			h.world = root.CFrame
		elseif h.world and h.world ~= root.CFrame then
			-- (carried along: a floor that moves takes them with it)
			h.world = root.CFrame
		end
		lay(h, h.pose, smooth((h.t - 0.25) / 0.45))
		return h.pose
	end
	local k = if h.sink <= 0 then 1 else smooth(h.t / h.sink)
	if k >= 1 then
		h.pose = h.flat
	else
		local out = Limp.between(h.pose, h.flat, k) -- (the limbs stay in their sockets on the way down)
		Limp.lift(out, -Limp.HIGH)
		lay(h, out, k)
		return out
	end
	lay(h, h.pose, 1)
	return h.pose
end

-- WHOEVER HELPS THEM UP kneels beside them (a player: an NPC Hunter has its own pose for it, client/NpcPoses)
local knees: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
local function kneel(model: Model, root: BasePart, joints: any, base: any?, dt: number): boolean
	local g = knees[model]
	local on = model:GetAttribute("Doing") == "help"
	local at = root.CFrame.Position
	if not g then
		if not on then
			return false
		end
		g = { from = now(root, joints), k = 0, t = 0, at = at, pace = 0 }
		knees[model] = g
	end
	-- (nobody walks about on one knee)
	g.pace += (math.min(30, (at - g.at).Magnitude / math.max(dt, 1 / 240)) - g.pace) * math.min(1, dt * 12)
	g.at = at
	on = on and g.pace < 3
	g.t += dt
	g.k = math.clamp(g.k + (if on then dt / 0.28 else -dt / 0.2), 0, 1)
	if g.k <= 0 then
		knees[model] = nil
		return false
	end
	write(nil, joints, base, Limp.lift(Limp.between(g.from, Limp.help(g.t), smooth(g.k)), -Limp.HIGH))
	return true
end

function Ragdoll.hold(model: Model, root: BasePart, joints: any, base: any?, dt: number): boolean
	local h = has[model]
	if base and not h and (knees[model] or model:GetAttribute("Doing") == "help") and not model:GetAttribute("Down") then
		return kneel(model, root, joints, base, dt)
	end
	knees[model] = nil
	local down = model:GetAttribute("Down") == true
	local rise = model:GetAttribute("RiseAt")
	if not down and not h and not rise then
		return false
	end
	if down then
		if not h or h.rising or h.at ~= model:GetAttribute("DownAt") then
			h = begin(model, root, joints)
			has[model] = h
		end
		write(h, joints, base, lying(h, root, dt))
		if h.who then
			lain[h.who] = h.pose
		end
		return true
	end
	-- up again: from how it lay (a player's new body: from how the old one did)
	if not (h and h.rising) then
		local age = if type(rise) == "number" then clock() - rise else 99
		if age > Limp.RISE or age < -5 then
			-- (long up, or no word of when: as it was)
			if h then
				lay(h, h.pose, 0)
				has[model] = nil
			end
			return false
		end
		local who = idOf(model)
		h = h or { wrists = wristsOf(model), pose = who and lain[who] or Limp.flat(0) }
		if who then
			lain[who] = nil
		end
		h.rising, h.from, h.t, h.body = true, h.pose, math.max(0, age), nil
		has[model] = h
	end
	h.t += dt
	local k = h.t / Limp.RISE
	if k >= 1 then
		lay(h, h.pose, 0)
		has[model] = nil
		h.done = true
		if not base then
			for _, joint in JOINT do
				if joints[joint] then
					joints[joint].Transform = CFrame.new()
				end
			end
		end
		return false
	end
	h.pose = Limp.rise(h.from, k)
	write(h, joints, base, h.pose)
	lay(h, h.pose, 1 - smooth(k / 0.5))
	return true
end

-- is this one lying or getting up (the camera, the name over the head, who may be aimed at)
function Ragdoll.is(model: Model?): boolean
	return model ~= nil and has[model] ~= nil
end
function Ragdoll.clear()
	table.clear(has)
	table.clear(lain)
end

return Ragdoll
