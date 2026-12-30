--[[
	WHO WALKS BEHIND YOU (client/SmallFriend): the Pebble Ring from Jeju and the knee-high stone grandfather who comes
	with it. He comes, follows, hops, stops, bows to another one, waits out of sight on a ride and in a film, and goes
	with the ring; never more than a few, and nothing is left.
		lune run tests/small_friend_check
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local Loader = require("./loader")
local env = Stage.new({ device = "laptop" })
local V, CF = roblox.Vector3.new, Stage.CF
local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil then "  [" .. tostring(more) .. "]" else ""))
	if not ok then
		failures += 1
	end
end

-- a floor with a step in it: 0, and 4 studs up from x = 40 on
Loader.globals.RaycastParams = { new = function()
	return {}
end }
roblox.implementMethod("Workspace", "Raycast", function(_, from, dir)
	local y = if from.X > 40 then 4 else 0
	if from.Y < y or from.Y + dir.Y > y then
		return nil
	end
	return { Position = V(from.X, y, from.Z), Normal = V(0, 1, 0) }
end)

local I = roblox.Instance
local RING = "ring=wr_little_grandfather"
local function person(name: string, at: any, worn: string): any
	local m = I.new("Model")
	m.Name = name
	local r = I.new("Part")
	r.Name, r.Size, r.CFrame = "HumanoidRootPart", V(2, 2, 1), CF.new(at)
	r.Parent = m
	local h = I.new("Humanoid")
	h.Parent = m
	h.MaxHealth, h.Health = 100, 100
	m.PrimaryPart = r
	m:SetAttribute("Wearables", worn)
	m:SetAttribute("Sheathed", true)
	m.Parent = env.workspace
	return m
end
local lp = env.services.Players.LocalPlayer
local people = { lp }
env.services.Players.GetPlayers = function()
	return people
end
local me = person("Mina", V(0, 3, 0), "neck=wr_deep_pearl_cord," .. RING)
lp.Character = me
env.camera.CFrame = CF.lookAt(V(0, 8, 16), V(0, 2, 0))

local Friend = env.load("SmallFriend")
Friend.start()
local function n(): number
	local c = 0
	for _ in Friend.list() do
		c += 1
	end
	return c
end
local function parts(): number
	local f = env.workspace:FindFirstChild("SmallFriends")
	return if f then #f:GetChildren() else 0
end
local function gap(m: any): number
	local f = Friend.list()[m]
	return if f then ((f.at - m.HumanoidRootPart.CFrame.Position) * V(1, 0, 1)).Magnitude else -1
end
-- walk a body along for a while
local function walk(m: any, to: any, speed: number)
	local r = m.HumanoidRootPart
	while (to - r.CFrame.Position).Magnitude > 0.3 do
		local at = r.CFrame.Position
		local way = to - at
		local next_ = at + way.Unit * math.min(way.Magnitude, speed / 30)
		r.CFrame = CF.lookAt(next_, next_ + way.Unit * V(1, 0, 1))
		env.step(1 / 30)
	end
end

print("1. he comes with the ring")
env.run(1.5)
local f = Friend.list()[me]
check(n() == 1 and f ~= nil and f.shown == true, "one, and he shows", n())
check(parts() > 15 and parts() < 45, "made of few pieces", parts())
check(gap(me) > 1.5 and gap(me) < 5.5, "beside the one who wears it", gap(me))
local low_, high = 99, -99
for _, q in f.me.parts do
	local y = q.p.CFrame.Position.Y
	low_, high = math.min(low_, y - 0.1), math.max(high, y)
end
check(low_ > -0.4 and high > 1.7 and high < 2.6, "on the ground, as high as your belt", string.format("%.1f to %.1f", low_, high))

print("2. he follows")
walk(me, V(0, 3, -60), 12)
check(gap(me) < 6 and f.pace > 0.6, "a walk", gap(me))
walk(me, V(0, 3, -160), 30)
check(gap(me) < 8 and f.hop > 0.6, "a run: he hops", gap(me))
env.run(3)
check(gap(me) < 5.6 and f.pace < 0.1, "you stop: he stands beside you", gap(me))
walk(me, V(60, 3, -160), 12)
me.HumanoidRootPart.CFrame = CF.new(60, 7, -160)
env.run(2)
check(math.abs(f.y - 4) < 0.1, "up a step", f.y)
me.HumanoidRootPart.CFrame = CF.new(-300, 3, 200)
env.camera.CFrame = CF.lookAt(V(-300, 8, 216), V(-300, 2, 200))
env.run(1.2)
check(gap(me) < 5.6 and math.abs(f.y) < 0.1, "through a Gate: he is there again", gap(me))
me:SetAttribute("WeaponFamily", "sword")
me:SetAttribute("Sheathed", false)
env.run(1)
check(f.hold > 0.6, "a weapon drawn: his hands go up", f.hold)
me:SetAttribute("Sheathed", true)

print("3. two of them")
local friend = person("Juno", V(-292, 3, 200), RING)
people = { lp, { Character = friend, UserId = 2 } }
local bowed, both = false, false
for _ = 1, 30 * 8 do
	env.step(1 / 30)
	local a, b = Friend.list()[me], Friend.list()[friend]
	if a and b then
		bowed = bowed or a.bow > 0.7
		both = both or (a.bow > 0.7 and b.bow > 0.7)
	end
end
check(n() == 2 and bowed and both, "they bow to each other", n())
local again = 0
for _ = 1, 30 * 8 do
	env.step(1 / 30)
	again = math.max(again, Friend.list()[me].bow)
end
check(again < 0.2, "once, not all the time", again)

print("4. out of sight")
local function hidden(m: any): boolean
	local q = Friend.list()[m]
	return q ~= nil and q.shown == false and q.me.parts[1].p.CFrame.Position.Y < -500
end
me:SetAttribute("Riding", "bike")
env.run(0.3)
check(hidden(me) and not hidden(friend), "on a ride he isn't there")
me:SetAttribute("Riding", nil)
env.run(0.8)
check(not hidden(me), "and is again when you get off")
me.Humanoid.Health = 0
env.run(0.2)
check(hidden(me), "nor while you are down")
me.Humanoid.Health = 100
local Cine = env.load("Cinematics")
local was = Cine.showing
Cine.showing = function()
	return true
end
env.run(0.2)
check(hidden(me) and hidden(friend), "nor in a film")
Cine.showing = was
env.run(0.8)
check(not hidden(me) and not hidden(friend), "and after it both are")

print("4b. the tern")
me:SetAttribute("Wearables", "ring2=wr_little_tern")
env.run(1.2)
local b = Friend.list()[me]
check(b and b.kind == "tern" and n() == 2, "another ring: she comes instead of him", b and b.kind)
local mine = 0
for _, q in b.me.parts do
	mine += if q.p.Parent then 1 else 0
end
check(mine > 10 and mine < 24, "of few pieces", mine)
local r = me.HumanoidRootPart
walk(me, V(-300, 3, 120), 14)
local over = b.me.parts[1].p.CFrame.Position - r.CFrame.Position
check(over.Magnitude < 6 and over.Y > 1.8 and b.perch < 0.1, "you walk: she flies along over your shoulder", over)
env.run(5)
over = r.CFrame:PointToObjectSpace(b.me.parts[1].p.CFrame.Position)
check(b.perch > 0.95 and (over - V(1.42, 1.5, 0.05)).Magnitude < 0.2, "you stand: she sits on it", over)
walk(me, V(-300, 3, 60), 30)
over = b.me.parts[1].p.CFrame.Position - r.CFrame.Position
check(over.Magnitude < 9 and b.perch < 0.1, "you run: she is off again, and keeps up", over.Magnitude)
me:SetAttribute("Sheathed", false)
env.run(2)
over = b.me.parts[1].p.CFrame.Position - r.CFrame.Position
check(over.Y > 3.5 and over.Magnitude < 8 and b.perch < 0.1, "you draw: she circles over you", over)
me:SetAttribute("Sheathed", true)
me:SetAttribute("Riding", "bike")
env.run(0.3)
check(hidden(me), "on a ride she isn't there either")
me:SetAttribute("Riding", nil)
me:SetAttribute("Wearables", RING)
env.run(1.2)

me:SetAttribute("Wearables", "ring=wr_little_grandfather,ring2=wr_little_tern")
env.run(1.2)
local first, other = Friend.list()
check(first[me] and first[me].kind == "stone" and other[me] and other[me].kind == "tern", "both rings on: both of them come")
me:SetAttribute("Wearables", "ring2=wr_little_tern")
env.run(1.2)
check(first[me] and first[me].kind == "tern" and other[me] == nil, "one ring off: one of them goes")
me:SetAttribute("Wearables", RING)
env.run(1.2)

print("4c. the kettle pup")
do
	local Pup = env.load("SmallPup")
	me:SetAttribute("Wearables", "ring=wr_kettle_pup")
	env.run(1.6)
	local k = Friend.list()[me]
	check(k and k.kind == "pup" and k.shown == true, "the Lid Ring: the pup comes", k and k.kind)
	local low, top, count = 99, -99, 0
	for _, q in k.me.parts do
		if q.p.Transparency < 0.4 then
			local y = q.p.CFrame.Position.Y
			low, top, count = math.min(low, y), math.max(top, y), count + 1
		end
	end
	check(low > 0 and low < 0.3 and top > 1.2 and top < 2 and count > 14 and count < 30, "knee high, on its feet, of few pieces", string.format("%.2f to %.2f, %d", low, top, count))
	walk(me, me.HumanoidRootPart.CFrame.Position + V(0, 0, -50), 14)
	check(gap(me) < 6.5 and k.pace > 0.6, "it trots after you", gap(me))
	-- (standing: three quick, one late, and the lid jumps at the last)
	local taps, high, was2 = 0, 0, 0
	for i = 1, 520 do
		local foot, lid = Pup.beat(1 + i / 100)
		taps += if foot > 0.5 and was2 <= 0.5 then 1 else 0
		was2, high = foot, math.max(high, lid)
	end
	check(taps == 4 and high > 0.9 and Pup.beat(0.5) == 0, "it taps: three quick, one late", taps)
	env.run(6)
	check(gap(me) < 5.6 and k.still > 4, "beside you, while you stand", gap(me))
	me:SetAttribute("Wearables", "ring=wr_little_grandfather,ring2=wr_kettle_pup")
	env.run(3)
	local a, c = Friend.list()
	local apart = if a[me] and c[me] then (a[me].at - c[me].at).Magnitude else 0
	check(a[me] and a[me].kind == "stone" and c[me] and c[me].kind == "pup" and apart > 2.5, "both rings: one on each side of you", apart)
	me:SetAttribute("Wearables", RING)
	env.run(1.2)
end

print("5. off again")
friend:SetAttribute("Wearables", RING .. "~")
env.run(1)
check(n() == 1 and Friend.list()[friend] == nil, "hidden in the gear page: he goes", n())
me:SetAttribute("Wearables", "neck=wr_deep_pearl_cord")
env.run(1)
check(n() == 0 and parts() == 0, "the ring is off: nothing of him is left", parts())
me:SetAttribute("Wearables", RING)
for i = 1, 14 do
	local m = person("P" .. i, V(-300 + i * 3, 3, 190), RING)
	table.insert(people, { Character = m, UserId = 100 + i })
end
env.run(1.2)
check(n() == Friend.MOST and Friend.list()[me] ~= nil, "a whole server with the ring: the nearest few, and yours", n())
env.load("Graphics").applied = "low"
env.run(1.2)
check(n() == Friend.MOST_LOW and Friend.list()[me] ~= nil, "on a weak device: fewer", n())
env.load("Graphics").applied = nil
for _, p in people do
	p.Character.Parent = nil
end
env.run(1)
check(n() == 0 and parts() == 0, "everybody leaves: nothing is left", parts())
check(#env.errors == 0, "no error", env.errors[1])

print(if failures == 0 then "small_friend_check: all ok" else "small_friend_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
