--[[
	A CLASS'S OWN WAY TO TRAVEL, on the live server (the owner, Dec 29: "make flight only available for mage
	and others use mounts"). V flies a Mage and calls every other class its own beast:
	  1. nobody but a Mage can fly, whatever their level and upgrades
	  2. each class: no beast before Level 20 (and the answer says when), one from 20, the great one from
	     250 or the SS+ upgrade; called, they are faster and leap higher; let go, exactly as before
	  3. a blow, a move or a guard puts them on their feet; a hit they take doesn't; a run goes on
	  4. a new body starts on foot; a Gate, a home and the arena have no room for one
	  5. a beast that grows up while they ride it changes under them; a bike goes home when a beast comes,
	     and a beast goes when the bike is called
	Run: lune run tests/own_beast_check
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env = rig.env
local player, session, S = rig.player, rig.session, env.S
local Rides = env.Loader.require(env.shared.Hunter.Rides)
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. string.sub(tostring(extra), 1, 300) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function tick(n: number)
	for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
		env.tick(0.1)
	end
	env.flush()
end
-- (the rig drives one heartbeat: the upgrades' own two-second look round is asked for here, the way it would come)
local function look()
	S.handlers.hwLadder(player, session, {})
	env.flush()
end
local function hum(): any
	return player.Character:FindFirstChildOfClass("Humanoid")
end
local function at(name: string): any
	return player.Character:GetAttribute(name)
end
local function press(): any
	tick(0.8)
	local r = S.handlers.hwBeast(player, session, {})
	env.flush()
	return r
end
local function act(p: any, what: string, data: any)
	local ok, why = pcall(env.serverLog.onServer, p, what, data)
	if not ok then
		check(false, "the server answers " .. what, why)
	end
end
-- (they wake up at home: out into the street)
local function out()
	player.Character:SetAttribute("AtHome", nil)
	player:SetAttribute("PlaceInside", nil)
end
local function be(class: string, level: number, up: number?, rank: number?)
	rig.dress({ class = class, rank = rank or 4, kind = "typical", level = level, up = up })
	rig.life.gear.ride = nil
	out()
	tick(2.5)
end

print("1. who flies")
do
	local wrong = {}
	for _, class in { "fighter", "assassin", "tanker", "ranger", "healer" } do
		be(class, 600)
		if at("CanFly") then
			table.insert(wrong, class)
		end
	end
	check(#wrong == 0, "at Level 600 nobody but a Mage can fly", table.concat(wrong, ", "))
	be("mage", 240)
	local early, r = at("CanFly"), press()
	check(not early and r.ok == false and string.find(tostring(r.error), "250", 1, true) ~= nil and at("OwnBeast") == nil and at("Mounted") == nil, "a Mage at 240 hears when flight comes, and has no beast", r.error)
	be("mage", 260)
	check(at("CanFly") == true, "a Mage at 260 flies")
end

print("2. each class's two")
for class, two in Rides.CLASS do
	be(class, 12, nil, 2)
	local r = press()
	check(r.ok == false and string.find(tostring(r.error), "Level 20", 1, true) ~= nil and at("Mounted") == nil, class .. ": none at 12, and the answer says when", r.error)
	be(class, 40, nil, 3)
	local walk, jump = hum().WalkSpeed, hum().JumpPower
	r = press()
	local ride, leap = hum().WalkSpeed, hum().JumpPower
	check(r.ok and at("Mounted") == two[1].id and ride > walk * 1.4 and leap > jump * 1.3, string.format("%s: %s at 40 (%.0f on foot, %.0f on it; a leap of %.0f for %.0f)", class, two[1].name, walk, ride, leap, jump), r.error)
	local off = press()
	check(off.ok and at("Mounted") == nil and math.abs(hum().WalkSpeed - walk) < 0.01 and math.abs(hum().JumpPower - jump) < 0.01, class .. ": let go, exactly as before", string.format("%.2f %.2f", hum().WalkSpeed, hum().JumpPower))
	be(class, 260, nil, 5)
	walk, jump = hum().WalkSpeed, hum().JumpPower
	r = press()
	check(r.ok and at("Mounted") == two[2].id and hum().WalkSpeed >= math.min(64, walk * 1.95) and hum().WalkSpeed <= math.max(64, walk * 1.16) and hum().JumpPower > jump * 1.8, string.format("%s: %s at 260 (%.0f on foot, %.0f on it; a leap of %.0f for %.0f)", class, two[2].name, walk, hum().WalkSpeed, hum().JumpPower, jump), r.error)
end

print("3. fighting")
do
	be("fighter", 60, nil, 4)
	local walk = hum().WalkSpeed
	for _, x in { { "attack", { aim = nil } }, { "heavy", {} }, { "skill", { slot = "Q" } }, { "block", { on = true } } } do
		press()
		local was = at("Mounted")
		act(player, x[1], x[2])
		env.flush()
		local on = at("Mounted")
		act(player, "block", { on = false })
		tick(1.5)
		check(was ~= nil and on == nil and hum().WalkSpeed <= walk * 1.01, x[1] .. ": on their feet", tostring(was) .. " " .. tostring(on) .. " " .. hum().WalkSpeed)
	end
	press()
	local calm = hum().WalkSpeed
	act(player, "sprint", { on = true })
	env.flush()
	check(hum().WalkSpeed > calm * 1.2, string.format("a run on it goes on (%.0f)", hum().WalkSpeed))
	act(player, "sprint", { on = false })
	tick(0.5)
	check(math.abs(hum().WalkSpeed - calm) < 0.01, "and ends", hum().WalkSpeed)
end

print("4. where it has no place")
do
	local ch = player.Character
	for _, a in { "AtHome", "Arena", "InGate" } do
		if at("Mounted") == nil then
			press()
		end
		local was = at("Mounted")
		ch:SetAttribute(a, true)
		tick(2.5)
		look()
		local on = at("Mounted")
		local r = press()
		ch:SetAttribute(a, nil)
		tick(2.5)
		look()
		check(was ~= nil and on == nil and r.ok == false and type(r.error) == "string", a .. ": it lets them down, and doesn't come", tostring(was) .. " " .. tostring(on) .. " " .. tostring(r.error))
	end
	be("ranger", 60, nil, 4)
	local walk, jump = hum().WalkSpeed, hum().JumpPower
	press()
	S.handlers.hwWalk(player, session, { on = false })
	env.flush()
	player.Character = nil
	tick(6)
	rig.life.pending, rig.life.battle = nil, nil
	local again = S.handlers.hwWalk(player, session, { on = true })
	tick(1)
	check(again and again.ok and player.Character ~= nil, "back in the city", again and again.error)
	out()
	tick(2.5)
	check(at("Mounted") == nil and math.abs(hum().WalkSpeed - walk) < 0.01 and math.abs(hum().JumpPower - jump) < 0.01, "out of the city and back: on foot, at their own pace", string.format("%s %.1f of %.1f", tostring(at("Mounted")), hum().WalkSpeed, walk))
end

print("5. growing, and the bike")
do
	be("tanker", 240, nil, 5)
	press()
	local first, slow = at("Mounted"), hum().WalkSpeed
	local st = session.profile.Data.hlProg
	st.xp = 0
	for l = 1, 259 do
		st.xp += rig.P.xpFor(l) or 0
	end
	tick(2.5)
	look()
	check(first == "bear" and at("Mounted") == "warbear" and hum().WalkSpeed >= slow, "at 250 the great one comes while they ride", tostring(first) .. " " .. tostring(at("Mounted")))
	press()
	rig.life.stash = { "gw_ride_raid_bike" }
	tick(0.8)
	S.handlers.hwMount(player, session, {})
	local bike = rig.life.gear.ride
	press()
	check(bike == "gw_ride_raid_bike" and at("Mounted") == "warbear" and rig.life.gear.ride == nil and at("RideId") == nil and table.find(rig.life.stash, bike) ~= nil, "the bike goes home when the beast comes", tostring(bike) .. " " .. tostring(at("Mounted")))
	tick(0.8)
	S.handlers.hwMount(player, session, {})
	env.flush()
	check(at("Mounted") == nil and rig.life.gear.ride == "gw_ride_raid_bike" and at("RideId") == "gw_ride_raid_bike", "and the beast goes when the bike is called", tostring(at("Mounted")) .. " " .. tostring(rig.life.gear.ride))
end
print(if failed == 0 then "ALL OK" else failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
