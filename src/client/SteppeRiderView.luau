--[[
	THE ONE IN THE WATER (BitLeveling, client): the Hollow Rider's reflection on the Salt Mirror, and what his moves do
	to the lake. server/HunterLive/SteppeRider says what comes; Hunter/SteppeRules.RIDER has the numbers.

	Before the fight nobody is on the lake, only this one, riding rings under it, and hoof marks open on empty water.
	In the fight it hangs under him like any reflection, until a move comes: then it does the move first. From half
	his Health on it can stand on the water itself, and rides.

		View.step(now, dt, eye)     each picture, while you are on the steppe
		View.fx(d)                  the server's word (client/SteppeWorld.fx: { fx = "steppe", rider = d })
		View.hold(at, dir, pace)    a scene leads it (client/SteppeScene); nil lets go
		View.away()                 all of it gone
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Shared:WaitForChild("SteppeLand")) :: any
local R = (require(Shared:WaitForChild("SteppeRules")) :: any).RIDER

local View: any = { state = {} }
View.FAR = 1000 -- studs from the eye: further off there is nobody in the water
View.RING, View.PACE = 118, 44 -- how it rides while nobody is there
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rgb = Color3.fromRGB
local LIGHT, SALT = rgb(130, 196, 255), rgb(240, 247, 255) -- art: light under water, and salt
local lake = Land.LAKE
local mid = Land.at(lake.x, lake.z, 0.5)

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
local function fx(name: string, ...: any)
	local args = { ... }
	pcall(function()
		client("CombatFx")[name](table.unpack(args))
	end)
end
local function v3(t: any): Vector3?
	return if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then V(t[1], t[2], t[3]) else nil
end
local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end

local w: any = nil -- the one in the water: { model, root, rig, base, at, dir, up }
local boss: any = nil -- the one on top
local act: any = nil -- the move it does now
local held: any = nil
local two = false
local things: { any } = {} -- what stands out of the lake for a moment: { part, cf, t0, up, hold, down, deep }

local function folder(): any
	local f = View.state.folder
	if not f or not f.Parent then
		f = Instance.new("Folder")
		f.Name = "SteppeWater"
		f.Parent = Workspace
		View.state.folder = f
	end
	return f
end
-- his body, once more (nil where there is no body for him, or no water to see into)
function View.build(): any
	local Kit = require(Shared:WaitForChild("MonsterKit")) :: any
	local Anim, Dresser = client("MonsterAnim"), client("KitDresser")
	if not (Kit.has(R.kind) and Anim) then
		return nil
	end
	local Monsters = require(Shared:WaitForChild("Monsters")) :: any
	local def = Monsters.DEFS[R.kind]
	local d = Kit.design(R.kind)
	local s = (def.size or 1.9) * R.scale
	local model = Instance.new("Model")
	model.Name = "InTheWater"
	local root = Kit.body(model, R.kind, s, F(mid), true)
	root.Anchored = true
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		end
	end
	model:SetAttribute("Gait", def.gait)
	model:SetAttribute("Family", def.family)
	model:SetAttribute("Behaviour", def.beh)
	model:SetAttribute("Attack", def.atk)
	model:SetAttribute("Size", s)
	model:SetAttribute("Attacking", 0)
	model:SetAttribute("Quiet", true)
	model.Parent = folder()
	local rig = Anim.rig(model)
	if Dresser and Dresser.want then
		pcall(Dresser.want, model, "model")
	end
	return { model = model, root = root, rig = rig, base = F(0, d.rootY * s, d.rootZ * s), at = mid, dir = V(0, 0, -1), up = false, k = 0, s = s, t = 0 }
end
local function put(q: any)
	local yaw = math.atan2(-q.dir.X, -q.dir.Z)
	-- (on its head under the water; or, once it rides too, up on it. `k` 0 to 1: how far it has climbed out)
	local turn = A(0, yaw, 0) * A(0, 0, math.pi * (1 - q.k))
	local deep = -0.7 * (1 - q.k)
	q.root.CFrame = F(q.at + V(0, deep, 0)) * turn * q.base
end
-- a hoof mark: a ring that opens on the water
local function mark(at: Vector3, big: number?)
	fx("groundRing", V(at.X, mid.Y, at.Z), LIGHT, big or 5, { glow = false })
end
View.mark = mark

function View.hold(at: Vector3?, dir: Vector3?, pace: number?)
	held = if at then { at = at, dir = dir or V(0, 0, -1), pace = pace or 0 } else nil
end
function View.body(): any
	return w
end
local function findBoss(): any
	if boss and boss.Parent and boss.PrimaryPart then
		return boss
	end
	boss = nil
	pcall(function()
		local live = Workspace:FindFirstChild("BitLevelingLive")
		local npcs = live and live:FindFirstChild("LiveNPCs")
		for _, m in if npcs then npcs:GetChildren() else {} do
			if m:GetAttribute("Boss") and m:GetAttribute("BossName") == R.name and m.PrimaryPart then
				boss = m
				break
			end
		end
	end)
	return boss
end

-- ── what comes up out of the lake ─────────────────────────────────────────────
-- a shape stands up at cf and goes down again: up, hold, down (seconds); deep: how far under it waits
local function rise(kind: string, cf: CFrame, deep: number, up: number, hold: number, down: number, wait: number?, s: number?)
	local W = client("SteppeWorld")
	local from = W and W.shape and W.shape(kind)
	if not from then
		return
	end
	local p = from:Clone()
	local k = s or 1
	p.Size = from.Size * k
	p.CastShadow = false
	local at = cf * F((from:GetAttribute("Mid") or Vector3.zero) * k)
	p.CFrame = at - V(0, deep, 0)
	p.Parent = folder()
	table.insert(things, { part = p, cf = at, t0 = os.clock() + (wait or 0), up = up, hold = hold, down = down, deep = deep })
end
local function fallFrom(at: Vector3, after: number)
	local W = client("SteppeWorld")
	local from = W and W.shape and W.shape("skyshard")
	if not from then
		return
	end
	local p = from:Clone()
	p.CastShadow = false
	local lean = A(math.rad(7), math.random() * 6.28, 0)
	local cf = F(at - V(0, 3, 0)) * lean * F(from:GetAttribute("Mid") or Vector3.zero)
	p.CFrame = cf + V(0, 260, 0)
	p.Parent = folder()
	table.insert(things, { part = p, cf = cf, t0 = os.clock() + after - 0.55, fall = 0.55, hold = 0.9, down = 0.7, deep = 26, up = 0 })
end
local function stepThings(now: number)
	for i = #things, 1, -1 do
		local q = things[i]
		local t = now - q.t0
		if not q.part.Parent then
			table.remove(things, i)
		elseif t < 0 then
			continue
		elseif q.fall then
			if t < q.fall then
				local k = t / q.fall
				q.part.CFrame = q.cf + V(0, 260 * (1 - k * k), 0)
			elseif t < q.fall + q.hold then
				q.part.CFrame = q.cf
			else
				local k = (t - q.fall - q.hold) / q.down
				if k >= 1 then
					q.part:Destroy()
					table.remove(things, i)
				else
					q.part.CFrame = q.cf - V(0, q.deep * k * k, 0)
				end
			end
		else
			local y
			if t < q.up then
				local k = t / q.up
				-- (it shoots up, and a little too far)
				y = -q.deep * (1 - k) ^ 3 + 1.6 * math.sin(k * math.pi)
			elseif t < q.up + q.hold then
				y = 0
			else
				local k = (t - q.up - q.hold) / q.down
				if k >= 1 then
					q.part:Destroy()
					table.remove(things, i)
					continue
				end
				y = -q.deep * k * k
			end
			q.part.CFrame = q.cf + V(0, y, 0)
		end
	end
end
local function later(t: number, f: () -> ())
	task.delay(math.max(0, t), function()
		if View.state.on then
			pcall(f)
		end
	end)
end

function View.fx(d: any)
	if type(d) ~= "table" then
		return
	end
	View.state.on = true
	local now = os.clock()
	local at = v3(d.at) or v3(d.from)
	if d.come then
		two, act = false, nil
		sound("wind.suck", at, { volume = 1.2 })
	elseif d.gone then
		two, act, boss = false, nil, nil
		if at then
			mark(at, 40)
			sound(if d.won then "frost.shatter" else "water.splash", at, { volume = 1.3 })
		end
	elseif d.two then
		two = true
		sound("boss.growl", at or mid, { volume = 1.2 })
	elseif d.open then
		if at then
			sound("shield.bang", at, { volume = 1.4 })
			fx("flash", at + V(0, 6, 0), LIGHT, 12)
			fx("shards", at + V(0, 5, 0), 16, SALT, 26)
		end
		if w then
			act = nil
		end
	elseif d.move == "lance" or d.move == "other" then
		local dir = v3(d.dir)
		if not (at and dir) then
			return
		end
		local after, length = tonumber(d.after) or 1.4, tonumber(d.length) or 100
		act = { kind = d.move, from = V(at.X, mid.Y, at.Z), dir = flat(dir).Unit, length = length, t0 = now, after = after, run = tonumber(d.run) or 150, last = 0 }
		sound("steps.march", at, { volume = 0.9, pitch = 1.5 })
		local go = act
		later(after, function()
			-- (he, or it, goes: spray along the whole line)
			sound("move.whoosh", go.from, { volume = 1.5, pitch = 0.75 })
			sound("water.splash", go.from + go.dir * (length * 0.4), { volume = 1.2 })
			for i = 0, 7 do
				later(i / 8 * length / go.run, function()
					local p = go.from + go.dir * (length * (i + 0.5) / 8)
					fx("dust", p, 3.4, 7, SALT)
					mark(p, 13)
				end)
			end
		end)
	elseif d.move == "ring" and at then
		local after = tonumber(d.after) or 1.6
		act = { kind = "stomp", t0 = now, after = after }
		sound("frost.cracks", at, { volume = 1 })
		rise("crown", F(at.X, mid.Y, at.Z) * A(0, math.random() * 6, 0), 19, 0.22, 0.75, 0.8, after - 0.08)
		later(after - 0.05, function()
			sound("frost.shatter", at, { volume = 1.5, pitch = 0.85 })
			sound("ab.boom", at, { volume = 1 })
			for i = 0, 11 do
				local a = i / 12 * math.pi * 2
				fx("dust", V(at.X + math.cos(a) * 50, mid.Y, at.Z + math.sin(a) * 50), 4.5, 5, SALT)
			end
		end)
	elseif d.move == "shards" and at then
		local after, n = tonumber(d.after) or 1.6, tonumber(d.n) or 4
		act = { kind = "stomp", t0 = now, after = math.min(after, 1.7) }
		local a0 = tonumber(d.a) or 0
		for i = 0, n - 1 do
			local a = a0 + i * 2 * math.pi / n
			-- (the slice lies along -Z: turned to look the way (sin a, cos a))
			rise("slice", CFrame.lookAt(V(at.X, mid.Y, at.Z), V(at.X + math.sin(a), mid.Y, at.Z + math.cos(a))), 17, 0.2, 0.5, 0.6, after - 0.08)
		end
		later(after - 0.05, function()
			sound("frost.shatter", at, { volume = 1.5 })
			sound("frost.cracks", at, { volume = 1.2 })
		end)
	elseif d.move == "fall" and at then
		local after = tonumber(d.after) or 1.3
		fallFrom(at, after)
		later(after, function()
			sound("frost.shatter", at, { volume = 1.2, pitch = 1.1 })
			fx("shards", at + V(0, 2, 0), 9, LIGHT, 16)
			mark(at, 22)
		end)
	end
end

-- where it is now, and which way it looks: a scene's word, its own move, under him, or on its rounds
local function where(now: number, q: any): (Vector3, Vector3, number, boolean)
	if held then
		return held.at, held.dir, held.pace, false
	end
	local b = findBoss()
	if act then
		local t = now - act.t0
		if act.kind == "stomp" then
			if t > act.after + 0.3 then
				act = nil
			elseif q.did ~= act.t0 then
				q.did = act.t0
				q.model:SetAttribute("Attacking", (q.model:GetAttribute("Attacking") or 0) + 1)
			end
		elseif act.kind == "lance" then
			-- (it runs the whole line before he does)
			local go = act.after - 0.42
			if t < act.after + 0.1 then
				local k = math.clamp((t - 0.3) / go, 0, 1)
				local p = act.from + act.dir * (act.length * k)
				if k > 0 and k < 1 and now - act.last > 0.09 then
					act.last = now
					mark(p, 8)
				end
				return p, act.dir, if k > 0 and k < 1 then act.length / go else 0, false
			end
			act = nil
		else
			-- (the other: up on the water, and through)
			local long = act.length / act.run
			if t < act.after then
				return act.from, act.dir, if t > act.after - 0.3 then 20 else 0, true
			elseif t < act.after + long then
				return act.from + act.dir * ((t - act.after) * act.run), act.dir, act.run, true
			end
			act = nil
		end
	end
	if b then
		local r = b.PrimaryPart
		local look = flat(r.CFrame.LookVector)
		return V(r.Position.X, mid.Y, r.Position.Z), if look.Magnitude > 0.1 then look.Unit else q.dir, flat(r.AssemblyLinearVelocity).Magnitude, false
	end
	local a = now * View.PACE / View.RING
	local p = mid + V(math.cos(a), 0, math.sin(a)) * View.RING
	return p, V(-math.sin(a), 0, math.cos(a)), View.PACE, false
end
function View.step(now: number, dt: number, eye: Vector3)
	stepThings(now)
	local far = (eye - mid).Magnitude
	if far > View.FAR then
		if w and far > View.FAR * 1.15 then
			w.model:Destroy()
			w = nil
		end
		return
	end
	View.state.on = true
	if not w then
		if now < (View.state.again or 0) then
			return
		end
		View.state.again = now + 6
		local ok, q = pcall(View.build)
		w = if ok then q else nil
		if not w then
			return
		end
	end
	local q = w
	local at, dir, pace, up = where(now, q)
	-- (never a jump across the lake: it slides there under the water)
	local d = at - q.at
	if d.Magnitude > 90 and not act and not held then
		q.at = at
	else
		q.at += d * (1 - math.exp(-dt * (if act or held then 30 else 14)))
	end
	local turned = q.dir:Lerp(dir, 1 - math.exp(-dt * 9))
	q.dir = if turned.Magnitude > 0.05 then turned.Unit else dir
	local want = if up then 1 else 0
	if q.k ~= want then
		if (q.k < 0.02) and up then
			mark(q.at, 26)
			sound("water.burst", q.at, { volume = 1.3 })
			fx("dust", q.at, 5, 10, SALT)
		end
		q.k = math.clamp(q.k + (if up then dt * 3.2 else -dt * 3), 0, 1)
	end
	put(q)
	q.t += dt
	if q.rig then
		pcall(function()
			client("MonsterAnim").animate(q.rig, dt, q.t)
		end)
	end
	-- hoof marks on empty water, while there is nobody on it
	if not findBoss() and not held then
		if now > (View.state.hoof or 0) then
			View.state.hoof = now + 0.34
			mark(q.at + V((math.random() - 0.5) * 3, 0, (math.random() - 0.5) * 3), 4.5)
			if far < 330 then
				sound("step.water", q.at, { volume = 0.7, pitch = 0.8 })
			end
		end
	end
	local _ = { two, pace }
end
function View.away()
	View.state.on = false
	for _, q in things do
		q.part:Destroy()
	end
	things = {}
	if w then
		w.model:Destroy()
		w = nil
	end
	if View.state.folder then
		View.state.folder:Destroy()
		View.state.folder = nil
	end
	act, held, boss, two = nil, nil, nil, false
end
local _ = UP
return View
