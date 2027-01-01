--[[
	WHERE A BLOW GOES, AND WHAT CARRIES IT THERE (BitLeveling, client). Your own Hunter only.

	A Roblox character faces the way it walks, so a blow aimed at the foe under the mouse was drawn
	at whatever lay ahead of the feet, while the server landed it on the foe: the swing went one way
	and the hit another. Now every blow, from the frame it is pressed:

	  finds    the foe it is for: the locked one, else the nearest along your aim, else the nearest in reach
	  turns    the body onto it in about a twelfth of a second, and holds it there until it has landed
	  carries  the body in just far enough to reach it, arriving as it lands (never past it, never
	           off the ground); a rush goes a long way, a step a short one, and one shot recoils
	  plants   a heavy weapon slows your walk while it swings, so the feet don't slide under it
	  lifts    an air blow takes you up to a foe you have launched and hangs you there for it; the
	           slam drops you

		BlowSteer.blow(model, move, aim, o) -> { x, y, z }?   the point to send as the blow's aim
		                          move: a move of Hunter/ComboStrings; aim: { x, y, z }? the mouse's;
		                          o = { heavy, locked }
		BlowSteer.rush()          one of yours fell: for RUSH seconds the next blow carries you further,
		                          so you go from one foe into the next without a walk between
		BlowSteer.step(dt)        every frame
		BlowSteer.face(model, foe, seconds) -> Vector3?    a dodge: turned to the foe meanwhile
		BlowSteer.stop()          a dash, a stun: let go of everything at once
		BlowSteer.pick(model, look, reach, o) -> model?, Vector3?    the foe a blow would go for
]]
local BlowSteer = {}

BlowSteer.TURN = 26 -- how fast the body comes round (a rate: about 0.08 s to nearly there)
BlowSteer.FASTEST = 78 -- studs a second at the most
-- how much of your walk is left while a blow of each weight is on its way
BlowSteer.WALK = { light = 0.75, medium = 0.55, heavy = 0.4, crushing = 0.3 }

BlowSteer.RUSH = 1.6 -- (seconds after a kill)
BlowSteer.RUSH_BY = 7 -- (studs further, and never more than RUSH_MOST in all)
BlowSteer.RUSH_MOST = 13
BlowSteer.RUSHING = 95 -- (and quicker: it leaves the moment it is pressed)
local rushTill = -1
function BlowSteer.rush()
	rushTill = os.clock() + BlowSteer.RUSH
end
function BlowSteer._rushOver() -- (tests)
	rushTill = -1
end

local mods: { [string]: any } = {}
local function mod(name: string): any
	if mods[name] == nil then
		mods[name] = false
		pcall(function()
			mods[name] = require((script.Parent :: any):FindFirstChild(name) :: any)
		end)
	end
	return mods[name] or nil
end
local function shared(name: string): any
	if mods[name] == nil then
		mods[name] = false
		pcall(function()
			mods[name] = require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter:FindFirstChild(name) :: any)
		end)
	end
	return mods[name] or nil
end
-- (tests hand them over)
function BlowSteer.use(t: any)
	for k, v in t do
		mods[k] = v
	end
end

local now: any = nil -- the blow being steered
BlowSteer._now = function(): any
	return now
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function unit(v: Vector3, other: Vector3): Vector3
	local f = flat(v)
	return if f.Magnitude > 1e-3 then f.Unit else other
end

function BlowSteer.pick(model: any, look: Vector3, reach: number, o: any?): (any, Vector3?)
	local root = model:FindFirstChild("HumanoidRootPart")
	local MA = mod("MonsterAnim")
	if not root or not MA then
		return nil, nil
	end
	local best, at, cost = nil, nil, math.huge
	for m, r in MA.tracked or {} do
		local mr = r and r.root
		if mr and mr.Parent and not r.deathT and not r.disguised then
			local off = mr.Position - root.Position
			local size = tonumber((m :: any):GetAttribute("Size")) or 1
			local d, up = flat(off).Magnitude - size * 1.2, math.abs(off.Y)
			-- (a big body is met at its edge, as the server counts it: Hunter/FoeBody)
			local B = shared("FoeBody")
			if B then
				local bd, bu = B.off(B.seen(m, mr), root.Position)
				d, up = math.min(d, bd), math.min(up, bu)
			end
			if d < reach and up < 16 then
				local dot = if flat(off).Magnitude < 1.5 then 1 else look:Dot(flat(off).Unit)
				-- (along your aim first; one beside you only when nothing is ahead)
				local c = math.max(0, d) + (if dot > 0.35 then (1 - dot) * 9 else 60 + (1 - dot) * 12)
				if o and o.locked == m then
					c = -1
				end
				if (dot > 0.35 or d < reach * 0.6) and c < cost then
					best, at, cost = m, mr.Position, c
				end
			end
		end
	end
	return best, at
end

-- how far a foe's body reaches toward you from its middle: a step stops at its edge, not inside it
function BlowSteer.wide(model: any, foe: any): number
	if not foe then
		return 1
	end
	local size = tonumber(foe:GetAttribute("Size")) or 1
	local B, MA = shared("FoeBody"), mod("MonsterAnim")
	local r = MA and (MA.tracked or {})[foe]
	local mr, root = r and r.root, model:FindFirstChild("HumanoidRootPart")
	if B and mr and mr.Parent and root then
		local to = flat(root.Position - mr.Position)
		if to.Magnitude > 0.1 then
			size = math.max(size, B.across(B.seen(foe, mr), to.Unit))
		end
	end
	return size
end

local function release()
	local s = now
	now = nil
	if not s then
		return
	end
	pcall(function()
		if s.turned and s.hum.Parent then
			s.hum.AutoRotate = s.rotate
		end
		if s.slowTo and math.abs(s.hum.WalkSpeed - s.slowTo) < 0.05 then
			s.hum.WalkSpeed = s.walk -- (unless the server has set another since)
		end
	end)
	pcall(function()
		if s.force then
			s.force:Destroy()
		end
	end)
end
function BlowSteer.stop()
	release()
end

function BlowSteer.blow(model: any, move: any, aim: any, o: any?): { number }?
	release()
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	local G, WF = shared("WeaponGrips"), shared("WeaponFeel")
	if not root or not hum or not move or not G or not WF or root.Anchored or root:FindFirstChild("FlightFacing") then
		return nil
	end
	local family = model:GetAttribute("WeaponFamily")
	local g = G.of(family)
	local far = g.ranged ~= nil and not move.near and not move.slam
	local pos = root.Position
	local look = unit(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	if type(aim) == "table" then
		local off = Vector3.new(aim[1] - pos.X, 0, aim[3] - pos.Z)
		if off.Magnitude > 1.5 then
			look = off.Unit
		end
	end
	local reach = move.reach or (G.hitbox(family, o ~= nil and o.heavy) + (move.more or 0))
	local weight = WF.weightOf(family)
	local lead = move.lead or (if far then 0 elseif move.light then 3.4 + WF.of(family).step * 0.12 else 5)
	local rushing = not far and not move.air and lead > 0 and os.clock() < rushTill
	if rushing then
		lead = math.max(lead, math.min(lead + BlowSteer.RUSH_BY, BlowSteer.RUSH_MOST))
	end
	local foe, at = BlowSteer.pick(model, look, if far then 24 else reach + lead + 2.5, o)
	local dir, send = look, aim
	if foe and at and not far then
		dir = unit(at - pos, look)
		send = { at.X, at.Y, at.Z }
	elseif foe and at and (aim == nil or (o and o.locked)) then
		dir = unit(at - pos, look)
		send = { at.X, at.Y, at.Z }
	end
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	local s: any = {
		model = model, root = root, hum = hum, dir = dir, t = 0, hit = move.hit, last = move.last or move.hit, foe = foe, move = move,
		size = BlowSteer.wide(model, foe), lead = lead, gone = 0, rushing = rushing, stand = math.max(3, reach * 0.62), rotate = hum.AutoRotate ~= false, turned = false,
		carry = grounded and not far and foe ~= nil and lead > 0, hold = (move.last or move.hit) + 0.06,
	}
	-- (a rush with nothing to rush at still goes: half as far)
	if not foe and grounded and (move.does == "close" or move.does == "dash") then
		s.carry, s.lead = true, lead * 0.55
	end
	pcall(function()
		if s.rotate then
			hum.AutoRotate = false
			s.turned = true
		end
	end)
	if grounded and not move.air then
		pcall(function()
			s.walk = hum.WalkSpeed
			s.slowTo = s.walk * (BlowSteer.WALK[weight] or 0.6) * (if move.light then 1 else 0.6)
			hum.WalkSpeed = s.slowTo
		end)
	end
	if move.air then
		-- (up to where the foe hangs, and held there while the blow is made)
		pcall(function()
			local v = root.AssemblyLinearVelocity
			local up = 0
			if at then
				up = math.sqrt(2 * workspace.Gravity * math.clamp(at.Y - pos.Y + 0.4, 0, 12))
			end
			if grounded then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
				up = math.max(up, 40)
			end
			root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3, math.max(v.Y, up), v.Z * 0.3)
			s.rise = up / workspace.Gravity * 0.9
			s.hang = s.rise + move.total + 0.12
			local p = root:FindFirstChild("RootAttachment") or root:FindFirstChild("DodgeAttachment")
			if not p then
				p = Instance.new("Attachment")
				p.Name = "DodgeAttachment"
				p.Parent = root
			end
			local force = Instance.new("VectorForce")
			force.Name = "AirBlow"
			force.Attachment0 = p
			force.RelativeTo = Enum.ActuatorRelativeTo.World
			force.ApplyAtCenterOfMass = true
			force.Force = Vector3.zero
			force.Parent = root
			s.force = force
			s.hold = s.hang
		end)
	end
	now = s
	return send
end

-- A DODGE KEEPS ITS EYES ON THE FOE: for `seconds` the body is turned to it, whatever way the legs go
function BlowSteer.face(model: any, foe: any, seconds: number): Vector3?
	release()
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	local fr = foe and (foe:FindFirstChild("HumanoidRootPart") or foe.PrimaryPart)
	if not root or not hum or not fr or root.Anchored or root:FindFirstChild("FlightFacing") then
		return nil
	end
	local to = flat(fr.Position - root.Position)
	if to.Magnitude < 2 then
		return nil
	end
	local s: any = { model = model, root = root, hum = hum, dir = to.Unit, t = 0, hit = seconds, last = seconds, hold = seconds, foe = foe, move = {}, rotate = hum.AutoRotate ~= false, turned = false }
	pcall(function()
		if s.rotate then
			hum.AutoRotate = false
			s.turned = true
		end
	end)
	now = s
	return s.dir
end

function BlowSteer.step(dt: number)
	local s = now
	if not s then
		return
	end
	if not s.root.Parent or s.hum.Health <= 0 or s.root.Anchored then
		release()
		return
	end
	s.t += dt
	local ok = pcall(function()
		local root = s.root
		-- the foe moves: follow it until the blow is on its way
		local at = nil
		if s.foe and s.foe.Parent then
			local mr = s.foe:FindFirstChild("HumanoidRootPart") or s.foe.PrimaryPart
			at = mr and mr.Position
			if at and s.t < s.hit * 0.75 then
				s.dir = unit(at - root.Position, s.dir)
			end
		end
		if s.t < s.hold then
			local want = CFrame.new(root.Position) * CFrame.Angles(0, math.atan2(-s.dir.X, -s.dir.Z), 0)
			root.CFrame = root.CFrame:Lerp(want, 1 - math.exp(-dt * BlowSteer.TURN))
		end
		local v = root.AssemblyLinearVelocity
		if s.carry then
			local left = s.hit - s.t
			local go = s.lead - s.gone
			if at then
				go = math.min(go, flat(at - root.Position).Magnitude - s.stand - s.size)
			end
			if left <= 0.012 or go <= 0.15 then
				-- (there: stopped dead, the weight behind the blow and not under it)
				s.carry = false
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.1, v.Y, v.Z * 0.1)
			elseif s.rushing or s.t > (s.move.wind or s.hit * 0.45) * 0.55 then
				local speed = math.min(if s.rushing then BlowSteer.RUSHING else BlowSteer.FASTEST, go / math.max(left, dt))
				s.gone += speed * dt
				root.AssemblyLinearVelocity = Vector3.new(s.dir.X * speed, v.Y, s.dir.Z * speed)
			end
		elseif s.move.back and s.t >= s.hit and s.t < s.hit + 0.17 then
			local k = 1 - (s.t - s.hit) / 0.17
			root.AssemblyLinearVelocity = -s.dir * (s.move.back / 0.17) * 1.6 * k + Vector3.new(0, v.Y, 0)
		end
		if s.force then
			if s.move.slam and s.t > s.hit - 0.1 then
				s.force:Destroy()
				s.force = nil
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, -110, v.Z * 0.2)
			elseif s.t > s.rise then
				if not s.up then
					s.up = true
					root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3, math.min(v.Y, 2), v.Z * 0.3)
				end
				s.force.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity * 0.95, 0)
			end
		end
	end)
	if not ok or s.t >= s.hold then
		release()
	end
end

return BlowSteer
