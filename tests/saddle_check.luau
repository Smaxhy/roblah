--[[
	ON A BEAST'S BACK, on the live server (server/HunterLive/Saddle; the numbers: Hunter/Rides GALLOP, CHARGE, BEHIND):
	  1. the long gallop: four seconds straight ahead and it stretches out, half as fast again and never over 96;
	     the sprint key gets it there at once; a bend, a wall and a hit end it; on foot nothing of it is left
	  2. the charge: a strike at a run rides down what is ahead, throws the small ones and not a boss, is worth its
	     blows and no more, comes once in a while, and isn't there at a walk
	  3. a friend behind: only a friend's, one at a time, near; they ride along, their weight is the beast's; off with
	     a jump, a blow, and when the rider gets off, dies or is taken into a Gate (and they stay where they were)
	Run: lune run tests/saddle_check
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true, players = 2 })
local env = rig.env
local player, session, S = rig.player, rig.session, env.S
local V3 = env.roblox.Vector3
local Rides = env.Loader.require(env.shared.Hunter.Rides)
local G, C = Rides.GALLOP, Rides.CHARGE
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. string.sub(tostring(extra), 1, 300) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function hum(p: any?): any
	return (p or player).Character:FindFirstChildOfClass("Humanoid")
end
local function root(p: any?): any
	return (p or player).Character:FindFirstChild("HumanoidRootPart")
end
local function at(name: string, p: any?): any
	return (p or player).Character:GetAttribute(name)
end
local function rest(n: number)
	for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
		env.tick(0.1)
	end
	env.flush()
end
-- they run that way for a while, as fast as they may
local function run(seconds: number, dir: any, share: number?)
	local top = 0
	for _ = 1, math.floor(seconds * 10 + 0.5) do
		root().AssemblyLinearVelocity = dir * hum().WalkSpeed * (share or 1)
		env.tick(0.1)
		top = math.max(top, hum().WalkSpeed)
	end
	env.flush()
	return top
end
local function stop()
	root().AssemblyLinearVelocity = V3.zero
	rest(0.8)
end
local function out(p: any?)
	(p or player).Character:SetAttribute("AtHome", nil);
	(p or player):SetAttribute("PlaceInside", nil)
end
local function be(class: string, level: number, rank: number?)
	rig.dress({ class = class, rank = rank or 4, kind = "typical", level = level })
	rig.life.gear.ride = nil
	out()
	rest(2.5)
end
local function press(): any
	rest(0.8)
	local r = S.handlers.hwBeast(player, session, {})
	env.flush()
	rest(0.2)
	return r
end
local function act(what: string, data: any, p: any?)
	local ok, why = pcall(env.serverLog.onServer, p or player, what, data or {})
	env.flush()
	if not ok then
		check(false, "the server answers " .. what, why)
	end
end
local ON = V3.new(0, 0, -1)

print("1. the long gallop")
do
	be("fighter", 60)
	local r = press()
	local pace = hum().WalkSpeed
	check(r.ok and at("Mounted") ~= nil, "on the beast", r.error)
	local top = run(3.5, ON)
	check(math.abs(top - pace) < 0.01 and not at("Gallop"), string.format("three and a half seconds: its own pace still (%.0f)", pace), top)
	top = run(2.5, ON)
	local want = math.min(G.most, pace * G.by)
	check(math.abs(top - want) < 0.5 and at("Gallop") == true, string.format("six seconds: all out (%.0f from %.0f)", top, pace), top)
	run(0.8, V3.new(1, 0, 0))
	run(0.5, V3.new(0, 0, 1))
	check(math.abs(hum().WalkSpeed - pace) < pace * 0.12 and not at("Gallop"), "two sharp corners: over", hum().WalkSpeed)
	run(6, ON)
	local fast = hum().WalkSpeed
	run(1, ON, 0.2)
	check(fast > pace * 1.4 and math.abs(hum().WalkSpeed - pace) < 0.01, "up against a wall: over", fast .. " " .. hum().WalkSpeed)
	run(6, ON)
	hum().Health = hum().MaxHealth * 0.9
	run(0.7, ON)
	check(math.abs(hum().WalkSpeed - pace) < 0.01, "a hit: over", hum().WalkSpeed)
	hum().Health = hum().MaxHealth
	-- (a wide bend, as a road has: about a third of a turn in two seconds)
	run(6, ON)
	local low = math.huge
	for i = 1, 20 do
		local a = i * 0.1
		root().AssemblyLinearVelocity = V3.new(math.sin(a), 0, -math.cos(a)) * hum().WalkSpeed
		env.tick(0.1)
		low = math.min(low, hum().WalkSpeed)
	end
	check(low > pace * 1.4, "a wide bend doesn't end it", low)
	stop()
	check(math.abs(hum().WalkSpeed - pace) < 0.01, "standing still, its own pace")
	act("sprint", { on = true })
	check(math.abs(hum().WalkSpeed - pace) < 0.01, "the sprint key, standing: nothing yet", hum().WalkSpeed)
	top = run(2.2, ON)
	check(math.abs(top - want) < 0.5, string.format("spurred on: all out in two seconds (%.0f)", top), top)
	act("sprint", { on = false })
	stop()
	press()
	local foot = hum().WalkSpeed
	check(at("Mounted") == nil and not at("Gallop") and math.abs(run(6, ON) - foot) < 0.01, "on foot nothing of it is left", hum().WalkSpeed)
	stop()
	be("ranger", 260, 5)
	press()
	check(run(7, ON) <= G.most + 0.01, string.format("the great one: never over %d (%.0f)", G.most, hum().WalkSpeed), hum().WalkSpeed)
	stop()
end

print("2. the charge")
do
	be("fighter", 60)
	local function sent(from: number): any
		for i = from, #env.serverLog.all do
			if env.serverLog.all[i].fx == "rideCharge" then
				return env.serverLog.all[i]
			end
		end
		return nil
	end
	local unit = S.HunterLive.power.playHelpers.unit(rig.life)
	local far = rig.dummy(4, 14)
	local near = rig.dummy(4, 8, nil, true)
	local boss = rig.dummy(4, 11, nil, true)
	boss.boss = true
	-- (a rig's dummy has so much Health that one blow is lost in it)
	for _, m in { far, near, boss } do
		m.hum.MaxHealth, m.hum.Health = 1e7, 1e7
	end
	press()
	-- (at a walk: only their own blow)
	root().AssemblyLinearVelocity = ON * 10
	local from = #env.serverLog.all + 1
	local h1 = far.hum.Health
	act("attack", {})
	check(at("Mounted") == nil and sent(from) == nil and far.hum.Health == h1, "at a walk a strike only gets them off")
	stop()
	rest(2)
	press()
	run(1.5, ON)
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 3, 3000))
	root().AssemblyLinearVelocity = ON * hum().WalkSpeed
	from = #env.serverLog.all + 1
	local was = { far.hum.Health, near.hum.Health, boss.hum.Health }
	act("attack", {})
	local e = sent(from)
	local took = was[1] - far.hum.Health
	check(at("Mounted") == nil and e ~= nil and e.n == 3, "at a run it rides down all three", e and e.n)
	check(was[2] > near.hum.Health and was[3] > boss.hum.Health and took > 0, "each is hurt")
	check(took <= unit * C.blows * 1.6 and took >= unit * C.blows * 0.4, string.format("worth about its blows (%.1f of them)", took / unit), took / unit)
	check((far.cool or 0) > env.now() and (near.heldUntil or 0) > env.now(), "the small ones are stunned")
	stop()
	rest(1.5)
	press()
	run(1.2, ON)
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 3, 3000))
	from = #env.serverLog.all + 1
	act("attack", {})
	check(sent(from) == nil, "not again so soon")
	stop()
	rest(C.again)
	press()
	run(1.2, ON)
	from = #env.serverLog.all + 1
	act("skill", { slot = "Q" })
	check(sent(from) ~= nil, "and with a move as well, later")
	stop()
	-- (the owner's lid: nothing an A-rank does in one blow is over 100K)
	be("fighter", 600, 5)
	rest(C.again)
	local m = rig.dummy(5, 9)
	m.hum.MaxHealth, m.hum.Health = 1e7, 1e7
	press()
	run(1.2, ON)
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 3, 3000))
	local hp = m.hum.Health
	act("attack", {})
	check(hp - m.hum.Health > 0 and hp - m.hum.Health < 100000, string.format("a strong A-rank's: %.0f", hp - m.hum.Health), hp - m.hum.Health)
	stop()
end

print("3. a friend behind")
do
	local kai, ks = env.players[2], env.sessions[2]
	be("fighter", 60)
	local function copy(t: any): any
		if type(t) ~= "table" then
			return t
		end
		local c = {}
		for k, x in t do
			c[k] = copy(x)
		end
		return c
	end
	env.setLife(2, copy(rig.life))
	env.sessions[2].openingFinished = true
	local res = S.handlers.hwWalk(kai, ks, { on = true })
	env.flush()
	rest(1)
	check(kai.Character ~= nil, "Kai walks the city too", res and res.error)
	out(kai)
	local real = S.HunterLive.friends
	local yes = false
	S.HunterLive.friends = { may = function()
		return yes
	end }
	local function beside(d: number)
		player.Character:PivotTo(env.roblox.CFrame.new(3000, 3, 3000))
		kai.Character:PivotTo(env.roblox.CFrame.new(3000 + d, 3, 3000))
	end
	local function ask(p: any?): any
		local r = S.handlers.hwBehind(kai, ks, p or { with = player.UserId })
		env.flush()
		return r
	end
	beside(6)
	local r = ask()
	check(r.ok == false, "nobody gets on behind somebody on foot", r.error)
	press()
	r = ask()
	check(r.ok == false and string.find(tostring(r.error), "friends", 1, true) ~= nil, "not a stranger", r.error)
	yes = true
	beside(60)
	r = ask()
	check(r.ok == false and at("Carries") == nil, "not from across the street", r.error)
	beside(6)
	r = ask()
	check(r.ok == true and at("Behind", kai) == player.UserId and at("Carries") == kai.UserId and hum(kai).PlatformStand == true, "a friend, near: up behind them", r.error)
	local weightless, w = true, root(kai):FindFirstChild("RideBehind")
	for _, d in kai.Character:GetDescendants() do
		if d:IsA("BasePart") and not d.Massless then
			weightless = false
		end
	end
	check(w ~= nil and w.Part0 == root() and w.Part1 == root(kai) and weightless, "joined to the rider, and no weight of their own")
	r = ask()
	check(r.ok == false, "once is enough")
	rest(1)
	check(at("Behind", kai) == player.UserId, "a second later still there")
	r = ask({ off = true })
	local heavy = 0
	for _, d in kai.Character:GetDescendants() do
		if d:IsA("BasePart") and not d.Massless then
			heavy += 1
		end
	end
	check(r.ok and at("Behind", kai) == nil and at("Carries") == nil and hum(kai).PlatformStand == false and heavy >= 5 and root(kai):FindFirstChild("RideBehind") == nil, "a jump: off, on their own feet, as heavy as before", heavy)
	local function up()
		beside(6)
		if at("Mounted") == nil then
			press()
			beside(6)
		end
		local a = ask()
		rest(0.3)
		return a.ok and at("Behind", kai) ~= nil
	end
	check(up(), "up again")
	act("attack", {}, kai)
	check(at("Behind", kai) == nil, "a blow of theirs: off")
	check(up(), "up again")
	press()
	rest(0.3)
	check(at("Mounted") == nil and at("Behind", kai) == nil and hum(kai).PlatformStand == false, "the rider gets off: so do they")
	check(up(), "up again")
	local r2 = S.handlers.hwBeast(kai, ks, {})
	env.flush()
	check(r2.ok == true and at("Behind", kai) == nil, "V gets them off", r2.error)
	check(up(), "up again")
	-- (the rider is taken into a Gate, and the two are one body)
	rest(0.3)
	player.Character:PivotTo(env.roblox.CFrame.new(9000, -400, 0))
	kai.Character:PivotTo(env.roblox.CFrame.new(9000, -400, 2))
	rest(0.3)
	local where = root(kai).CFrame.Position
	check(at("Behind", kai) == nil and (where - V3.new(3000, 3, 3000)).Magnitude < 12, "taken off somewhere: the friend stays where they were", where)
	check(up(), "up again")
	hum().Health = 0
	rest(0.3)
	check(at("Behind", kai) == nil, "the rider falls: off")
	S.HunterLive.friends = real
end

print(if failed == 0 then "saddle_check: all good" else "saddle_check: " .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
