--[[
	THE LEAP (BitLeveling, client): over the Shattered Sky a beast jumps from stone to stone. Press jump on a stone, or
	where a road begins, and it leaps to the next one the way you look or push: always far enough, never past it. Keep
	jump pressed and it goes on, stone after stone. A blue ring lies on the stone you would land on.

	The body is this player's own, so this player's own device moves it. On foot you jump like everywhere.

		Leap.step(now, dt)      each picture
		Leap.jump(now) -> bool  the jump key, button or thumb
		Leap.path(from, to, t) -> place     pure: where the body is after a part (0..1) of the leap
		Leap.time(from, to) -> seconds
		Leap.state = { aim?, air?, hops }
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Hunter:WaitForChild("SkyLand")) :: any
local Rules = require(Hunter:WaitForChild("SkyRules")) :: any

local V = Vector3.new
local L = Rules.LEAP
local Leap: any = { state = { hops = 0 } }
local st = Leap.state

function Leap.time(from: Vector3, to: Vector3): number
	local d = (V(to.X, 0, to.Z) - V(from.X, 0, from.Z)).Magnitude
	return math.clamp(d / 80 * L.time, 0.45, 1.6)
end
function Leap.path(from: Vector3, to: Vector3, t: number): Vector3
	local d = (V(to.X, 0, to.Z) - V(from.X, 0, from.Z)).Magnitude
	local p = from:Lerp(to, t)
	-- (over the line between them; higher for a longer one; and never lower than where it lands)
	return p + V(0, 4 * t * (1 - t) * (9 + d * 0.1), 0)
end

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any)
	pcall(function()
		client("WorldSfx").play(name, at, o)
	end)
end
local function body(): (any, any, any)
	local ch = Players.LocalPlayer.Character
	return ch, ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
end
-- how high a root is over what its feet stand on
local function over(ch: any, root: any, hum: any): number
	local leg = ch:FindFirstChild("Right Leg")
	return hum.HipHeight + root.Size.Y / 2 + (if leg then leg.Size.Y else 0)
end
local function pushed(root: any, hum: any): Vector3
	local m = hum.MoveDirection
	if m.Magnitude > 0.15 then
		return m
	end
	local cam = Workspace.CurrentCamera
	return if cam then cam.CFrame.LookVector else root.CFrame.LookVector
end

-- ── the ring over where it would go ───────────────────────────────────────────
local ring: any = nil
local function mark(at: Vector3?, isle: boolean?, now: number)
	if not at then
		if ring then
			ring.Parent = nil
		end
		return
	end
	if not ring or not ring.Parent and ring:GetAttribute("Gone") then
		pcall(function()
			local Look = require(Hunter:WaitForChild("SkyLook")) :: any
			local World = client("SkyWorld")
			ring = World.sign(Look.ring(Color3.fromRGB(96, 178, 255), 8.4)) -- art: the blue of every sign of ours
		end)
	end
	if ring then
		local s = if isle then 1.25 else 1
		ring.CFrame = CFrame.new(at + V(0, 0.55 + math.sin(now * 3) * 0.18, 0)) * CFrame.Angles(0, now * 0.9, 0)
		ring.Size = (ring:GetAttribute("Full") or ring.Size) * V(s, 1, s)
		ring.Parent = Workspace
	end
end

-- ── in the air ────────────────────────────────────────────────────────────────
local function stop(a: any)
	for _, x in { a.push, a.turn, a.att } do
		if x then
			x:Destroy()
		end
	end
	if a.hum and a.hum.Parent then
		a.hum.AutoRotate = true
	end
	st.air = nil
end
local function off(ch: any, root: any, hum: any, hop: any, now: number)
	local up = over(ch, root, hum)
	local to = Land.ORIGIN + hop.at + V(0, up, 0)
	local from = root.Position
	local flat = V(to.X - from.X, 0, to.Z - from.Z).Unit
	local a: any = { ch = ch, root = root, hum = hum, from = from, to = to, at = now, time = Leap.time(from, to), dir = flat, hop = hop }
	pcall(function()
		local att = Instance.new("Attachment")
		att.Name = "LeapAttachment"
		att.Parent = root
		local lv = Instance.new("LinearVelocity")
		lv.Name = "Leap"
		lv.Attachment0 = att
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.MaxForce = 1e7
		lv.VectorVelocity = (Leap.path(from, to, 0.06) - from) / (0.06 * a.time)
		lv.Parent = root
		a.att, a.push = att, lv
		local ao = Instance.new("AlignOrientation")
		ao.Name = "LeapTurn"
		ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
		ao.Attachment0 = att
		ao.CFrame = CFrame.lookAt(Vector3.zero, flat)
		ao.MaxTorque, ao.Responsiveness = 1e6, 40
		ao.Parent = root
		a.turn = ao
	end)
	hum.AutoRotate = false
	pcall(function()
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end)
	st.air = a
	st.hops += 1
	sound("move.whoosh", root, { volume = 0.9, pitch = 0.85 })
	pcall(function()
		client("CombatFx").dust(from - V(0, up - 0.5, 0), 2.2, 6)
	end)
end
local function land(a: any)
	local root, hum = a.root, a.hum
	stop(a)
	local go = a.dir * (if hum.MoveDirection.Magnitude > 0.15 then math.min(42, hum.WalkSpeed) else 6)
	root.AssemblyLinearVelocity = V(go.X, -4, go.Z)
	st.at, st.last = os.clock(), a.hop
	sound("blunt.hit", root, { volume = 0.55, pitch = 0.8 })
	pcall(function()
		local Fx = client("CombatFx")
		local foot = Land.ORIGIN + a.hop.at
		Fx.dust(foot + V(0, 0.6, 0), 2.6, 9)
		Fx.groundRing(foot + V(0, 0.3, 0), Color3.fromRGB(150, 206, 255), 15) -- art: the ring of a landing
	end)
end

local told = -99
function Leap.jump(now: number): boolean
	local ch, root, hum = body()
	if not root or not hum or not Land.over(root.Position) then
		return false
	end
	if st.air then
		-- (asked again on the way: it goes on as soon as it is down)
		if now - st.air.at > st.air.time * 0.35 then
			st.air.more = true
		end
		return true
	end
	if ch:GetAttribute("OnWhale") ~= nil then
		-- (they let go of the whale: the server sets them down)
		if now - (st.asked or -9) > 1 then
			st.asked = now
			local call = (client("SkyWorld") or {}).call
			if call then
				task.spawn(pcall, call, "hwSky", { off = true })
			end
		end
		return true
	end
	if ch:GetAttribute("Mounted") == nil then
		if st.aim and not ch:GetAttribute("CanFly") and now - told > 25 then
			told = now
			pcall(function()
				client("CityHud").banner("Too far on foot", "Call your beast with V")
			end)
		end
		return false
	end
	if ch:GetAttribute("Behind") ~= nil or ch:GetAttribute("OnWhale") ~= nil or root.Anchored or not st.aim or now - (st.at or -9) < 0.05 then
		return false
	end
	off(ch, root, hum, st.aim, now)
	st.aim = nil
	return true
end

function Leap.step(now: number, dt: number)
	local ch, root, hum = body()
	local a = st.air
	if a then
		if root ~= a.root or not a.root.Parent or a.hum.Health <= 0 or a.root.Anchored or ch:GetAttribute("Mounted") == nil then
			stop(a)
			return
		end
		local t = (now - a.at) / a.time
		local want = Leap.path(a.from, a.to, math.clamp(t, 0, 1))
		if (a.root.Position - want).Magnitude > 45 then
			stop(a) -- (somebody put them somewhere else)
			return
		end
		mark(Land.ORIGIN + a.hop.at, a.hop.isle ~= nil, now)
		if t >= 1 then
			land(a)
			if a.more then
				local hop = Land.hop(a.hop.at, pushed(a.root, a.hum), L)
				if hop then
					off(ch, a.root, a.hum, hop, now)
				end
			end
			return
		end
		-- (to where it should be a moment from now: whatever pushed it is made good again)
		local ahead = math.max(dt, 1 / 60) * 1.5
		local v = (Leap.path(a.from, a.to, math.min(1, t + ahead / a.time)) - a.root.Position) / ahead
		if v.Magnitude > 260 then
			v = v.Unit * 260
		end
		if a.push then
			a.push.VectorVelocity = v
		else
			a.root.AssemblyLinearVelocity = v
		end
		return
	end
	if not root or not hum or not Land.over(root.Position) then
		st.aim = nil
		mark(nil, nil, now)
		return
	end
	if now >= (st.lookAt or 0) then
		st.lookAt = now + 0.06
		local x, y, z = Land.of(root.Position)
		st.aim = Land.hop(V(x, y - over(ch, root, hum), z), pushed(root, hum), L)
	end
	local rides = ch:GetAttribute("Mounted") ~= nil and not root.Anchored
	mark(if st.aim and rides then Land.ORIGIN + st.aim.at else nil, st.aim and st.aim.isle ~= nil, now)
end
function Leap.stop()
	if st.air then
		stop(st.air)
	end
	st.aim = nil
	if ring then
		ring:Destroy()
		ring = nil
	end
end
local con: any = nil
function Leap.start()
	if con then
		return
	end
	con = game:GetService("UserInputService").JumpRequest:Connect(function()
		Leap.jump(os.clock())
	end)
end

return Leap
