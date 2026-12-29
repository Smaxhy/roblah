--!nocheck
--[[
	A BODY THAT GOES LIMP (shared/Hunter/Limp, client/Ragdoll, server/HunterLive/Downed):
		lune run tests/ragdoll_check
	Thrown every way there is: no limb comes off, none is stretched or turned past what a joint allows, nothing goes
	through the floor or a wall, it lies still in time and near where the server says. It gets up without a jump. On
	the game's own bodies: the pose goes on the joints and comes off again to the last bit, and at most so many are
	thrown at once. And nobody trips: a body goes limp when it is down, never from a blow, a dash or a kerb.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local Loader = require("./loader")
local fails = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and more ~= nil then ": " .. tostring(more) else ""))
	fails += if ok then 0 else 1
end
local env = Stage.new({ device = "laptop" })
local CF, V3 = Stage.CF or roblox.CFrame, roblox.Vector3.new
-- (a flat floor, a wall at x = WALL, and past EDGE there is nothing: a ledge)
local WALL, EDGE = 1e9, 1e9
local function ground(_: any, from: any, way: any): any
	if way.Y < -1 then
		return if from.Z < EDGE and from.Y > 0 and from.Y + way.Y <= 0 then { Position = V3(from.X, 0, from.Z), Normal = V3(0, 1, 0), Instance = env.workspace } else nil
	end
	if way.X > 0 and from.X < WALL and from.X + way.X > WALL then
		return { Position = from + way * ((WALL - from.X) / way.X), Normal = V3(-1, 0, 0), Instance = env.workspace }
	end
	return nil
end
pcall(roblox.implementMethod, "Workspace", "Raycast", ground)
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
Loader.globals.RaycastParams = { new = function()
	return { AddToFilter = function() end }
end }
local Limp = env.hunter("Limp")

print("1. thrown every way there is")
local function standing(at: any, yaw: number): any
	local out = {}
	for name, cf in Limp.REST do
		out[name] = CF.new(at) * CF.Angles(0, yaw, 0) * cf
	end
	return out
end
local DEG = 180 / math.pi
local rand = roblox.Vector3 and math.random
local worst = { gap = 0, low = 0, turn = 0, wall = 0, far = 0, long = 0, high = 0, jump = 0, rise = 0 }
local count, lying = 0, 0
local function ray(from: any, way: any): (any, any)
	local h = ground(nil, from, way)
	return h and h.Position, h and h.Normal
end
math.randomseed(7)
for i = 1, 60 do
	local a = i / 60 * math.pi * 2 * 7
	local hard = 4 + (i % 6) * 5
	WALL = if i % 5 == 0 then 3.4 else 1e9
	local push = V3(math.sin(a) * hard, (i % 4) * 3, math.cos(a) * hard)
	local goal = V3(math.sin(a), 0, math.cos(a)) * math.min(hard / 4, 6)
	if goal.X > WALL - 1.8 then
		goal = V3(WALL - 1.8, 0, goal.Z)
	end
	local b = Limp.new(standing(V3(0, 3, 0), i), { push = push, velocity = if i % 7 == 0 then V3(0, 0, -18) else nil, goal = goal, ray = ray, floor = 0 })
	local t, was = 0, nil
	while Limp.step(b, 1 / 30) and t < 5 do
		t += 1 / 30
		local p = Limp.pose(b)
		for name, l in Limp.LIMBS do
			worst.gap = math.max(worst.gap, (p.Torso * l.on - p[name] * l.inn).Magnitude)
			local way = p.Torso:VectorToObjectSpace(if l.up then p[name].UpVector else p[name].UpVector * -1)
			-- (how far past its limits)
			worst.turn = math.max(worst.turn, math.acos(math.clamp(way:Dot(Limp.allowed(l, way)), -1, 1)) * DEG)
		end
		for _, c in Limp.corners(p) do
			worst.low = math.min(worst.low, c.Y)
			worst.wall = math.max(worst.wall, c.X - WALL)
		end
		if process.env.LOUD and WALL < 10 then
			for name, size in Limp.SIZE do
				local m = p[name].Position.X - WALL
				if m > -0.2 then
					print("  in the wall", i, string.format("%.2f", t), name, m, push)
				end
			end
		end
		if was then
			for name in Limp.SIZE do
				worst.jump = math.max(worst.jump, (p[name].Position - was[name].Position).Magnitude)
			end
		end
		was = p
	end
	count += 1
	worst.long = math.max(worst.long, t)
	local p = Limp.pose(b)
	local top = 0
	for _, c in Limp.corners(p) do
		top = math.max(top, c.Y)
	end
	worst.high = math.max(worst.high, top)
	if process.env.LOUD and (top >= 2.3 or i % 5 == 0) then
		print(i, "push", push, "top", top, "head", p.Head.Position.Y, "arms", p.R.Position.Y, p.L.Position.Y, "legs", p.RL.Position.Y, p.LL.Position.Y, "still after", t)
	end
	lying += if top < 2.3 then 1 else 0
	local m = p.Torso.Position
	worst.far = math.max(worst.far, V3(m.X - goal.X, 0, m.Z - goal.Z).Magnitude)
	-- and up again
	local from = Limp.to(p, CF.new(V3(goal.X, 3, goal.Z)):Inverse())
	local last = from
	for k = 1, 75 do
		local q = Limp.rise(from, k / 75)
		for _, c in Limp.corners(q) do
			worst.low = math.min(worst.low, c.Y + 3)
		end
		for name in Limp.SIZE do
			worst.rise = math.max(worst.rise, (q[name].Position - last[name].Position).Magnitude)
		end
		last = q
	end
	for name, cf in Limp.REST do
		worst.gap = math.max(worst.gap, (last[name].Position - cf.Position).Magnitude)
	end
end
check(worst.gap < 0.01, string.format("no limb comes off or is stretched, down or up (%d throws, at most %.4f)", count, worst.gap))
check(worst.turn < 1, string.format("no joint turns past what it allows (%.2f degrees)", worst.turn))
check(worst.low > -0.02, string.format("nothing goes through the floor (%.3f)", worst.low))
check(worst.wall < 0.75, string.format("nobody ends up in a wall (%.2f of a stud)", worst.wall))
check(worst.long <= Limp.STILL + 0.1, string.format("still after %.2f s at the latest", worst.long))
check(lying == count, string.format("all of them lie (the highest is %.1f studs over the floor)", worst.high), lying .. " of " .. count)
check(worst.far < 1.6, string.format("where the server says, give or take %.2f studs", worst.far))
check(worst.jump < 1.7, string.format("no jump on the way down (%.2f studs in a frame of 1/30)", worst.jump))
check(worst.rise < 0.45, string.format("no jump on the way up (%.2f studs in a frame of 1/60)", worst.rise))
WALL = 1e9

print("2. where the server lets them come to lie")
do
	-- (the stage has no server: the module only needs these)
	local Downed = require("@lune/luau").load(fs.readFile("src/server/HunterLive/Downed.luau"), { debugName = "Downed", environment = {
		require = function()
			return Limp
		end,
		game = { GetService = function(_, name)
			local folder: any = {}
			folder.WaitForChild = function()
				return folder
			end
			return if name == "Workspace" then env.workspace else folder
		end },
		Vector3 = roblox.Vector3, CFrame = CF, Instance = roblox.Instance, os = os, math = math, task = task, table = table, setmetatable = setmetatable, pcall = pcall, typeof = typeof, tostring = tostring, tonumber = tonumber,
	} })()
	local from = V3(0, 3, 0)
	local at = Downed.landing(from, V3(20, 0, 0), 6)
	check((at - V3(6, 3, 0)).Magnitude < 0.01, "thrown by a hard blow: six studs off", at)
	WALL = 3
	at = Downed.landing(from, V3(20, 0, 0), 6)
	check(at.X <= WALL - 1.7 and at.X >= 0, "a wall stops them", at)
	WALL, EDGE = 1e9, 4
	at = Downed.landing(from, V3(0, 0, 20), 6)
	check(at.Z < EDGE - 1 and at.Y == 3, "never over a ledge", at)
	EDGE = 1e9
	at = Downed.landing(V3(0, 40, 0), V3(0, 0, 0), 2)
	check(math.abs(at.Y - 3) < 0.01, "out of the air they come down to the floor", at)
end

print("3. on the game's own bodies")
do
	local Looks, R6Rig = env.hunter("Looks"), env.hunter("R6Rig")
	local Ragdoll = env.load("Ragdoll")
	local PlayerAnim = env.load("PlayerAnim")
	local street = env.load("StreetMotion")
	local place = roblox.Instance.new("Folder")
	place.Parent = env.workspace
	env.camera.CFrame = CF.lookAt(V3(0, 6, -20), V3(0, 2, 0))
	local function body(k: number, at: any, street_: boolean?): any
		local look = Looks.forPerson("hunter:r" .. k, nil, { class = "fighter" })
		local model = R6Rig.build(look, { name = "R" .. k, npc = true, weapon = { base = "jr_licence_blade", stars = 1 } })
		R6Rig.pose(model, CF.new(at))
		model.Parent = place
		local hum = model:FindFirstChildOfClass("Humanoid")
		if street_ and hum then
			hum:Destroy() -- (its floor can't be asked for here)
		end
		local js = {}
		for _, d in model:GetDescendants() do
			if d:IsA("Motor6D") then
				js[(string.gsub(d.Name, "Joint$", ""))] = d
				js[d.Name] = d
			end
		end
		return { model = model, root = model:FindFirstChild("HumanoidRootPart"), joints = js, rig = { joints = js } }
	end
	local function lay(b: any, at: any)
		b.model:SetAttribute("DownFrom", b.root.CFrame.Position)
		b.model:SetAttribute("DownPush", V3(14, 5, 3))
		b.model:SetAttribute("DownAt", env.now)
		b.root.CFrame = CF.new(at)
		b.model:SetAttribute("Down", true)
	end
	-- (a turn nobody has set yet can't be asked for here: it is none)
	local function turnOf(j: any): any
		local ok, v = pcall(function()
			return j.Transform
		end)
		return if ok and v then v else CF.new()
	end
	-- where its torso is, by its joints alone
	local function torso(b: any): any
		local j = b.joints.RootJoint
		return b.root.CFrame * j.C0 * turnOf(j) * j.C1:Inverse()
	end
	-- a player's body: the pose is on the joints' C0 (client/PlayerAnim)
	local p = body(1, V3(0, 3, 0))
	PlayerAnim.attach(p.model)
	local built = {}
	for name, j in p.joints do
		built[name] = j.C0
	end
	for _ = 1, 20 do
		env.now += 1 / 60
		PlayerAnim.step(1 / 60)
	end
	check(torso(p).Position.Y > 2.5, "standing, before")
	lay(p, V3(3, 3, 0))
	local top = 9
	for _ = 1, 170 do
		env.now += 1 / 60
		PlayerAnim.step(1 / 60)
	end
	top = torso(p).Position.Y
	check(top < 1.4 and top > 0.3, "a player's body lies on the floor", top)
	check(not Ragdoll.has[p.model].body.moving, "and is still")
	local wrist = p.joints["Right Wrist"]
	if wrist then
		local arm = p.root.CFrame
		local t = torso(p)
		local sh = p.joints["Right Shoulder"]
		arm = t * sh.C0 * turnOf(sh) * sh.C1:Inverse()
		local hand = arm * wrist.C0 * wrist.C1:Inverse()
		check(hand.Position.Y > 0.05 and hand.Position.Y < 0.9, "the weapon lies on the floor by the hand", hand.Position.Y)
	end
	-- somebody new gets up from there (a player's next body: server/HunterLive spawnCharacter)
	p.model:SetAttribute("DownWho", nil)
	p.model:SetAttribute("RiseAt", env.now)
	p.model:SetAttribute("Down", nil)
	local lastY, most = top, 0
	for _ = 1, 80 do
		env.now += 1 / 60
		PlayerAnim.step(1 / 60)
		local y = torso(p).Position.Y
		most = math.max(most, math.abs(y - lastY))
		lastY = y
	end
	check(math.abs(lastY - 3) < 0.35 and most < 0.2, "and stands up without a jump", string.format("%.2f, %.2f a frame", lastY, most))
	check(Ragdoll.has[p.model] == nil, "up: the body is its own again")
	PlayerAnim.release(p.model)
	local off = 0
	for name, j in p.joints do
		local a, b = { j.C0:GetComponents() }, { built[name]:GetComponents() }
		for i = 1, 12 do
			off = math.max(off, math.abs(a[i] - b[i]))
		end
	end
	check(off < 1e-4, "every joint is as it was built", off)
	-- an NPC's: on the Transform (client/StreetMotion)
	local n = body(2, V3(0, 3, 10), true)
	lay(n, V3(2, 3, 10))
	for _ = 1, 170 do
		env.now += 1 / 60
		street(n.model, env.camera.CFrame.Position, 1 / 60, env.now)
	end
	check(torso(n).Position.Y < 1.4, "an NPC lies as well", torso(n).Position.Y)
	n.model:SetAttribute("RiseAt", env.now)
	n.model:SetAttribute("Down", nil)
	for _ = 1, 100 do
		env.now += 1 / 60
		street(n.model, env.camera.CFrame.Position, 1 / 60, env.now)
	end
	check(math.abs(torso(n).Position.Y - 3) < 0.5, "and is up again", torso(n).Position.Y)
	-- many at once: a weak phone throws the first few, the others sink down
	env.load("Graphics").applied = "low"
	local many = {}
	for i = 1, 16 do
		local b = body(10 + i, V3(i * 3 - 24, 3, 4), true)
		lay(b, V3(i * 3 - 24, 3, 6))
		many[i] = b
	end
	local thrown = 0
	for f = 1, 100 do
		env.now += 1 / 60
		for _, b in many do
			street(b.model, env.camera.CFrame.Position, 1 / 60, env.now)
		end
		thrown = math.max(thrown, Ragdoll.count())
	end
	local all = 0
	for _, b in many do
		all += if torso(b).Position.Y < 1.4 then 1 else 0
	end
	check(thrown <= Ragdoll.MOST.low and thrown > 0, "a weak phone throws at most " .. Ragdoll.MOST.low .. " at once", thrown)
	check(all == 16, "and all sixteen of them lie", all)
	local t0 = os.clock()
	for _ = 1, 60 do
		env.now += 1 / 60
		for _, b in many do
			Ragdoll.hold(b.model, b.root, b.joints, nil, 1 / 60)
		end
	end
	check(Ragdoll.count() == 0, "none of them moves any more", Ragdoll.count())
	local _ = t0
	-- on one knee beside them
	local h = body(3, V3(-9, 3, 0))
	PlayerAnim.attach(h.model)
	h.model:SetAttribute("Doing", "help")
	for _ = 1, 40 do
		env.now += 1 / 60
		PlayerAnim.step(1 / 60)
	end
	check(torso(h).Position.Y < 2.3, "whoever helps kneels", torso(h).Position.Y)
	h.model:SetAttribute("Doing", nil)
	for _ = 1, 40 do
		env.now += 1 / 60
		PlayerAnim.step(1 / 60)
	end
	check(math.abs(torso(h).Position.Y - 3) < 0.35, "and stands again")
end

print("4. nobody trips: only who is down goes limp")
do
	local Steady = env.hunter("Steady")
	local off: { [string]: boolean } = {}
	for _, name in Steady.OFF do
		off[name] = true
	end
	check(off.Ragdoll and off.FallingDown, "the engine's own Ragdoll and FallingDown stay switched off")
	-- (nothing in the game turns them on again, or puts anybody in them)
	local bad = {}
	local function scan(dir: string)
		for _, f in fs.readDir(dir) do
			local path = dir .. "/" .. f
			if fs.isDir(path) then
				scan(path)
			elseif string.find(f, "%.luau$") and f ~= "Steady.luau" then
				local src = fs.readFile(path)
				for line in string.gmatch(src, "[^\n]+") do
					if (string.find(line, "HumanoidStateType.Ragdoll", 1, true) or string.find(line, "HumanoidStateType.FallingDown", 1, true)) and not string.find(line, "false", 1, true) and not string.find(line, "^%s*%-%-") then
						table.insert(bad, f .. ": " .. line)
					end
				end
			end
		end
	end
	scan("src")
	check(#bad == 0, "and nothing turns them on again", bad[1])
	-- a hit, a dash, a kerb: a body without the word Down is never touched
	local Ragdoll = env.load("Ragdoll")
	local m = roblox.Instance.new("Model")
	local root = roblox.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = m
	for _, key in { "Status", "Blocking", "LastHitAt", "CombatUntil", "Doing" } do
		m:SetAttribute(key, if key == "CombatUntil" then env.now + 5 else "stun")
	end
	check(Ragdoll.hold(m, root, {}, {}, 1 / 60) == false and Ragdoll.has[m] == nil, "a blow, a stun, a guard or a fall off a curb: the body stays its own")
	-- the word is written in one place only
	local n = 0
	for _, f in fs.readDir("src/server/HunterLive") do
		if string.find(f, "%.luau$") and f ~= "Downed.luau" then
			local src = fs.readFile("src/server/HunterLive/" .. f)
			for _ in string.gmatch(src, 'SetAttribute%("Down", true%)') do
				n += 1
			end
		end
	end
	check(n == 0, "only server/HunterLive/Downed says that somebody is down", n)
end

print(if fails == 0 then "ragdoll_check: all good" else "ragdoll_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
