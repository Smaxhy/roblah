--[[
	WHAT YOU FALL BY UNDER THE WORLD (docs/DUNGEON_BENEATH.md, "Gravity"). Each client moves its own Hunter by it and
	nobody else's. Two things can change it, and both are only read here:

		the Gate's own     attributes on the model tagged Beneath: PullG, PullFrom, PullUntil (the server's clock)
		a box of it        parts tagged BeneathPull: G, Max (how fast at most), and for a column that carries you to a
		                   ledge: Top (the height it lets go at) and Push (studs a second toward the ledge)

	G IS WHAT YOU FALL BY, studs a second a second, up is more than 0: the world's own is -196. -78 is the Well: jumps are
	long and slow. +40 is falling up. The Gate's own goes before a box's.

	It is a force on your body, not steps of its place: so it is the same at 20 frames a second and at 144, and walking,
	a dash, an air dash, a blow that carries you and a wall all work as they always do. You steer in it as in any jump.
	However it ends, you come down softly (AFTER), and it always ends: the Gate's own after MOST seconds whatever it says.

	A SLAB THAT HANGS LETS YOU THROUGH FROM BELOW while you fall up (only on your own device): nobody sticks under one.

		Gravity.start()  Gravity.stop()
		Gravity.g() -> number        what you fall by now (the looks of it: dust that falls up, hair, the camera)
		Gravity.desired(g, max, vy) -> number     pure: what it gives a body that is this fast already
		Gravity.step(dt, who?, now?)     its own loop calls it, before the frame's physics (and the checks)
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Tags = game:GetService("CollectionService")

local Gravity: any = {}
Gravity.WORLD = 196.2
Gravity.RAMP = 0.35 -- seconds until it has you
Gravity.MAX = 52 -- how fast it lets you get, when nothing else is said
Gravity.MOST = 25 -- seconds at most the Gate's own can last
Gravity.AFTER = { g = -96, max = 46, secs = 4 } -- from when it lets go until you stand
Gravity.KICK = 15 -- off the floor, so that it has you
Gravity.OVER = { g = -58, max = 34 } -- past the top of a column: an arc onto the ledge
local V = Vector3.new

local st: any = { on = false, g = -Gravity.WORLD }
Gravity.st = st

-- what it gives a body that is already this fast: all of it, then less, and nothing at `max`. Faster than that (thrown, or
-- out of a fall), and it slows it down
function Gravity.desired(g: number, max: number, vy: number): number
	local s = vy * (if g > 0 then 1 else -1) / max
	local k = if s <= 0.6 then 1 else 1 - (s - 0.6) / 0.4
	return g * math.max(k, -260 / math.max(20, math.abs(g)))
end

-- ── what is about (the checks put their own in) ──
local boxes: { any }, boxesAt = {}, -99
local nowhere = false -- (no such place in the whole world, as of the last look: nothing to do)
function Gravity.tagged(tag: string): { any }
	local ok, list = pcall(function()
		return Tags:GetTagged(tag)
	end)
	return if ok then list else {}
end
local function lookBoxes(now: number)
	if now - boxesAt < 1 and now >= boxesAt then
		return
	end
	boxesAt = now
	boxes = {}
	for _, p in Gravity.tagged("BeneathPull") do
		if p.Parent and p:IsDescendantOf(Workspace) then
			local s = p.Size
			table.insert(boxes, { cf = p.CFrame, x = s.X / 2, y = s.Y / 2, z = s.Z / 2, big = s.X * s.Y * s.Z, G = tonumber(p:GetAttribute("G")) or -Gravity.WORLD, max = tonumber(p:GetAttribute("Max")) or Gravity.MAX, push = p:GetAttribute("Push"), top = tonumber(p:GetAttribute("Top")) })
		end
	end
	nowhere = #boxes == 0 and #Gravity.tagged("Beneath") == 0
end
local function boxAt(p: Vector3): any
	local best = nil
	for _, b in boxes do
		local q = b.cf:PointToObjectSpace(p)
		if math.abs(q.X) <= b.x and math.abs(q.Y) <= b.y and math.abs(q.Z) <= b.z and (not best or b.big < best.big) then
			best = b
		end
	end
	return best
end
local function gateAt(p: Vector3, now: number): any
	for _, m in Gravity.tagged("Beneath") do
		local from, untilT = tonumber(m:GetAttribute("PullFrom")), tonumber(m:GetAttribute("PullUntil"))
		local g = tonumber(m:GetAttribute("PullG"))
		if g and from and untilT and now >= from and now < math.min(untilT, from + Gravity.MOST) then
			local o = m:GetAttribute("Origin")
			if typeof(o) ~= "Vector3" or math.abs(o.X - p.X) < 1000 then
				return { G = g, max = tonumber(m:GetAttribute("PullMax")) or Gravity.MAX, from = from, gate = true }
			end
		end
	end
	return nil
end

-- ── the force ──
local function letGo()
	if st.force then
		pcall(function()
			st.force:Destroy()
		end)
		st.force = nil
	end
	if st.att then
		pcall(function()
			st.att:Destroy()
		end)
		st.att = nil
	end
	st.g, st.has = -Gravity.WORLD, nil
end
local function mass(root: any): number
	local ok, m = pcall(function()
		return root.AssemblyMass
	end)
	return if ok and type(m) == "number" and m > 0 and m < 1e5 then m else 14
end
local function push(root: any, a: number, dt: number)
	if not st.force or st.force.Parent ~= root then
		letGo()
		pcall(function()
			local att = Instance.new("Attachment")
			att.Name = "PullAttachment"
			att.Parent = root
			local f = Instance.new("VectorForce")
			f.Name = "Pull"
			f.Attachment0 = att
			f.RelativeTo = Enum.ActuatorRelativeTo.World
			f.ApplyAtCenterOfMass = true
			f.Force = Vector3.zero
			f.Parent = root
			st.att, st.force = att, f
		end)
	end
	if st.force then
		st.force.Force = V(0, mass(root) * a, 0)
	else
		-- (no such thing here: its speed, by the time that goes by)
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = V(v.X, v.Y + a * dt, v.Z)
	end
end

local params: any = nil
-- how far down the nearest floor is under somebody's feet (nil: none within `far`)
function Gravity.under(ch: any, p: Vector3, far: number): number?
	local d = nil
	pcall(function()
		if not params then
			params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.RespectCanCollide = true
		end
		params.FilterDescendantsInstances = { ch }
		local hit = Workspace:Raycast(p, V(0, -(far + 3), 0), params)
		d = if hit then p.Y - 3 - hit.Position.Y else nil
	end)
	return d
end
local function free(ch: any, root: any, dir: Vector3, far: number): number
	local ok, n = pcall(function()
		return (require((script.Parent :: any).Parent:WaitForChild("EndLook")) :: any).free(ch, root, dir, far)
	end)
	return if ok and type(n) == "number" then n else far
end

-- ── slabs that hang, from below ──
local opened: { [any]: boolean } = {}
local function holds(m: any, now: number): boolean
	local s = m:GetAttribute("S")
	if s == "hang" then
		return now >= (tonumber(m:GetAttribute("T")) or 0) + (tonumber(m:GetAttribute("D")) or 0)
	end
	return s == "on" or s == "warn"
end
local function pass(m: any, yes: boolean, now: number)
	if yes == (opened[m] == true) then
		return
	end
	opened[m] = if yes then true else nil
	local solid = not yes and holds(m, now)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide = solid
		end
	end
end
local function slabs(p: Vector3?, now: number)
	if not p then
		for m in table.clone(opened) do
			if m.Parent then
				pass(m, false, now)
			end
		end
		table.clear(opened)
		return
	end
	for _, m in Gravity.tagged("BeneathSlab") do
		if (tonumber(m:GetAttribute("Y")) or 0) > 4 and m:GetAttribute("S") == "hang" then
			local b = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
			if b then
				local c = b.CFrame.Position
				local near = (c.X - p.X) ^ 2 + (c.Z - p.Z) ^ 2 < 34 * 34
				-- (the soles under its top: it isn't there for you)
				pass(m, near and p.Y - 3 < c.Y + b.Size.Y / 2 - 0.6, now)
			end
		elseif opened[m] then
			pass(m, false, now)
		end
	end
end

-- ── every frame ──
function Gravity.g(): number
	return st.g
end
function Gravity.step(dt: number, who: any?, now_: number?)
	local now = now_ or Workspace:GetServerTimeNow()
	lookBoxes(now)
	if nowhere and not st.has and not st.after and not st.force and next(opened) == nil then
		return
	end
	who = who or Players.LocalPlayer
	local ch = who and who.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not root or not hum or hum.Health <= 0 or root.Anchored then
		letGo()
		st.after = nil
		if next(opened) then
			slabs(nil, now)
		end
		return
	end
	local p = root.CFrame.Position
	local q = gateAt(p, now) or boxAt(p)
	local stands = true
	pcall(function()
		stands = hum.FloorMaterial ~= Enum.Material.Air
	end)
	local vy = root.AssemblyLinearVelocity.Y

	if q and q.gate and q.G > 0 then
		slabs(p, now)
	elseif next(opened) then
		-- (over: whatever you are still inside of lets you out first)
		slabs(if stands then nil else p, now)
	end

	if not q then
		-- it has let go: softly down, then the world's own again
		if st.has then
			st.after = if st.has.up or vy > 20 then { t = Gravity.AFTER.secs, push = st.has.push and st.pushing and st.has.push or nil } else nil
			st.has, st.pushing = nil, nil
		end
		local a = st.after
		if a then
			a.t -= dt
			if a.t <= 0 or (stands and vy < 4) then
				st.after = nil
			end
		end
		if not st.after then
			letGo()
			return
		end
		st.g = Gravity.AFTER.g
		push(root, Gravity.desired(Gravity.AFTER.g, Gravity.AFTER.max, vy) + Gravity.WORLD, dt)
		if a.push then
			Gravity.carry(ch, hum, root, a.push, dt)
		end
		return
	end

	st.after = nil
	if not st.has or st.has.q ~= q.G then
		st.has = { q = q.G, up = q.G > 0, push = q.push, t = 0 }
	end
	local h = st.has
	h.t += dt
	local g, max = q.G, q.max
	local k = math.min(1, h.t / Gravity.RAMP)
	st.pushing = false
	if q.push and q.top and g > 0 and p.Y > q.top - 6 then
		-- (over the ledge: it lets go of you in an arc onto it)
		g, max, k = Gravity.OVER.g, Gravity.OVER.max, 1
		st.pushing = true
	elseif g > 0 and stands and vy < Gravity.KICK * 0.7 and (h.kicked or -9) < h.t - 0.25 then
		h.kicked = h.t
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
		end)
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = V(v.X, math.max(v.Y, Gravity.KICK), v.Z)
		vy = Gravity.KICK
	end
	if q.push and g > 0 and not stands then
		-- (a column keeps you: whoever runs into it goes up with it, and not out at its far side)
		local o = p - q.cf.Position
		local v = root.AssemblyLinearVelocity
		local x, z = v.X, v.Z
		local function kept(d: number, half: number, was: number): number
			local out = math.abs(d) - half * 0.5
			return if out > 0 and was * d > -out * 3 then -math.sign(d) * out * 3 else was
		end
		x, z = kept(o.X, q.x, x), kept(o.Z, q.z, z)
		if x ~= v.X or z ~= v.Z then
			root.AssemblyLinearVelocity = V(x, v.Y, z)
		end
	end
	st.g = g
	local want = Gravity.desired(g, max, vy)
	push(root, (want + Gravity.WORLD) * k, dt)
	if st.pushing then
		Gravity.carry(ch, hum, root, q.push, dt)
	end
end

-- toward the ledge, until there is floor under your feet. Against your own steering it gives way
function Gravity.carry(ch: any, hum: any, root: any, way: Vector3, dt: number)
	local speed = way.Magnitude
	if speed < 0.5 then
		return
	end
	local dir = way / speed
	local m = hum.MoveDirection
	if m.Magnitude > 0.1 and m:Dot(dir) < -0.3 then
		return
	end
	local p = root.CFrame.Position
	local d = Gravity.under(ch, p - dir * 2, 16)
	if d and d < 15 then
		return
	end
	-- (walking that way already: only what is missing)
	local have = math.max(0, root.AssemblyLinearVelocity:Dot(dir))
	local far = free(ch, root, dir, math.max(0, speed - have * 0.6) * dt)
	if far > 0 then
		root.CFrame += dir * far
	end
end

local con: any = nil
function Gravity.start()
	if con then
		return
	end
	st.on = true
	local told = false
	local function each(dt: number)
		local ok, why = pcall(Gravity.step, dt)
		if not ok and not told then
			told = true
			warn("[Beneath] the pull: " .. tostring(why))
		end
	end
	local ok = pcall(function()
		con = (RunService :: any).PreSimulation:Connect(each)
	end)
	if not ok or not con then
		con = RunService.Heartbeat:Connect(each)
	end
end
function Gravity.stop()
	if con then
		con:Disconnect()
		con = nil
	end
	st.on, st.after = false, nil
	letGo()
	slabs(nil, math.huge)
	boxes, boxesAt = {}, -99
end

return Gravity
