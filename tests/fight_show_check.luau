--[[
	WHAT A FIGHT LOOKS LIKE (client/DodgeMoves, client/FightCam, client/FightShow), on stand-ins:
		lune run tests/fight_show_check
	  - every kind of fighter has a dodge for every way it can go, two of them in turn; each begins and ends standing,
	    keeps every limb over the floor and is over when the dodge is
	  - the picture leans, comes in and turns a little, and is exactly where it was within two seconds; never more than
	    the turn the keys allow; nothing at all with the switch off, with Reduced motion, with effects off
	  - the show asks for no more than its tier allows, and warms and cools
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local V, CF = roblox.Vector3.new, roblox.CFrame
local fails = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and more then "  (" .. tostring(more) .. ")" else ""))
	if not ok then
		fails += 1
	end
end
local clock = 100
local frames: { any } = {}
local function inst(c: string): any
	local o: any = { ClassName = c, kids = {} }
	function o.GetChildren(self)
		return self.kids
	end
	function o.FindFirstChildOfClass()
		return nil
	end
	return setmetatable(o, { __newindex = function(t, k, v)
		rawset(t, k, v)
		if k == "Parent" and v and v.kids then
			table.insert(v.kids, t)
			if c == "ScreenGui" then
				table.insert(frames, t)
			end
		end
	end })
end
local playerGui = inst("PlayerGui")
local me: any = nil
local camera = { CFrame = CF.new(0, 6, 14) * CF.Angles(math.rad(-10), 0, 0) }
Loader.globals = {
	Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, UDim2 = roblox.UDim2,
	workspace = { CurrentCamera = camera }, Instance = { new = inst },
	os = setmetatable({ clock = function()
		return clock
	end }, { __index = os }),
	game = { GetService = function(_, n)
		return if n == "Players" then { LocalPlayer = { Character = me, FindFirstChildOfClass = function()
			return playerGui
		end } } else {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local D, Cam, Show = Loader.require(client.DodgeMoves), Loader.require(client.FightCam), Loader.require(client.FightShow)

print("the dodges")
local WAYS = { { 1, 0, "ahead" }, { -1, 0, "back" }, { 0, 1, "right" }, { 0, -1, "left" } }
local none, same, bent, sunk, unfinished = {}, 0, {}, {}, {}
local many: { [any]: boolean } = {}
for style in D.STYLES do
	for _, kind in { "roll", "dash" } do
		for _, w in WAYS do
			local a = D.pick(style, kind, w[1], w[2], false)
			local b = D.pick(style, kind, w[1], w[2], true)
			if not a or not b then
				table.insert(none, style .. " " .. kind .. " " .. w[3])
			else
				many[a], many[b] = true, true
				same += if a == b then 1 else 0
			end
		end
	end
end
local styles, used = 0, 0
for _ in D.STYLES do
	styles += 1
end
for _ in many do
	used += 1
end
check(#none == 0 and styles >= 5, "every kind of fighter has one for every way", table.concat(none, ", "))
check(used >= 18, "and " .. used .. " different ones are used")
for name, clip in D.CLIPS do
	for _, mirror in { false, true } do
		for i = 0, 40 do
			local p = D.sample(clip, i / 40, mirror)
			for _, k in { "root", "ra", "la", "rl", "ll" } do
				for _, x in p[k] or {} do
					if x ~= x or math.abs(x) > 1000 then
						bent[name] = true
					end
				end
			end
			-- (how far down is how the body counts it; `lowest` counts up. Standing, the feet are at -3)
			p.root[4] = -p.root[4]
			local low = D.lowest(p) + 3
			p.root[4] = -p.root[4]
			if low < -0.2 then
				sunk[name] = math.min(sunk[name] or 0, low)
			end
			if i == 0 or i == 40 then
				local lean = (p.root[1] or 0) % 360
				local roll = (p.root[3] or 0) % 360
				lean, roll = math.min(lean, 360 - lean), math.min(roll, 360 - roll)
				if lean > 30 or roll > 30 then
					unfinished[name] = string.format("%s: lean %d roll %d", if i == 0 then "start" else "end", lean, roll)
				end
			end
		end
	end
	if clip.time < 0.3 or clip.time > 0.62 then
		unfinished[name] = "takes " .. clip.time
	end
end
local function list(t: any): string
	local o = {}
	for k, v in t do
		table.insert(o, k .. " " .. tostring(v))
	end
	return table.concat(o, ", ")
end
check(next(bent) == nil, "every pose of them is a real one", list(bent))
check(next(sunk) == nil, "no limb goes into the floor", list(sunk))
check(next(unfinished) == nil, "each begins and ends on its feet, in time", list(unfinished))

print("the camera")
local q = { effects = true, reduced = false, low = false }
local shake = 1
Cam.use({ CombatFx = { quality = function()
	return q
end, shakeScale = function()
	return shake
end } })
local function run(seconds: number, fps: number): (any, any)
	local most = { roll = 0, yaw = 0, pull = 0, drop = 0 }
	local last: any = nil
	for _ = 1, math.floor(seconds * fps) do
		clock += 1 / fps
		last = Cam.step(1 / fps)
		if last then
			for k in most do
				most[k] = math.max(most[k], math.abs(last[k]))
			end
		end
	end
	return most, last
end
check(Cam.step(1 / 60) == nil, "nothing is put on while nothing happens")
for _, fps in { 60, 20 } do
	Cam.clear()
	Cam.blow(V(1, 0, 0), { step = 1, force = 1 })
	local m, after = run(2, fps)
	check(after == nil and m.roll > math.rad(0.3) and m.roll < math.rad(3) and m.yaw == 0, string.format("a blow leans it %.1f degrees and it comes back (%d a second)", math.deg(m.roll), fps))
	Cam.blow(V(1, 0, 0), { step = 4, force = 1.6, ender = true })
	m, after = run(2, fps)
	check(after == nil and m.pull > 1.5 and m.pull < 4 and m.roll < math.rad(9), string.format("the last of a string brings it in %.1f studs and lets go", m.pull))
	Cam.dodge(V(-1, 0, 0), "roll")
	m, after = run(2, fps)
	check(after == nil and m.roll > math.rad(1) and m.roll < math.rad(7), string.format("a dodge leans it %.1f degrees and lets go", math.deg(m.roll)))
	Cam.beat("perfect")
	m, after = run(2.5, fps)
	check(after == nil and m.yaw > math.rad(4) and m.yaw <= math.rad(Cam.YAW_MOST) + 1e-6 and m.pull > 3, string.format("a perfect dodge turns it %.0f degrees, no more than %d", math.deg(m.yaw), Cam.YAW_MOST))
end
for _, kind in { "lane", "fan", "disc" } do
	Cam.clear()
	local turned = Cam.ult(V(0, 0, 0), V(0, 0, -1), kind, 0.3)
	local back = 0
	local most, last = 0, nil
	for _ = 1, 180 do
		clock += 1 / 60
		last = Cam.step(1 / 60)
		if last then
			most, back = math.max(most, math.abs(last.yaw)), math.max(back, last.pull)
		end
	end
	check(turned and last == nil and most > math.rad(15) and most <= math.rad(46) and back > 6, string.format("your ultimate (%s) is seen from %.0f degrees to the side and %.0f studs further back, then it lets go", kind, math.deg(most), back))
end
Cam.clear()
Cam.ult(V(0, 0, 0), V(1, 0, 0), "play", 0.3)
do
	local turned, back = 0, 0
	for _ = 1, 150 do
		clock += 1 / 60
		local now = Cam.step(1 / 60)
		if now then
			turned, back = math.max(turned, math.abs(now.yaw)), math.max(back, now.pull)
		end
	end
	check(turned < 1e-3 and back > 6, string.format("an ultimate you aim yourself never turns your view (%.1f degrees), it only stands %.0f studs further back", math.deg(turned), back))
end
-- (wherever you looked when you cast it: never from straight behind the beam, where it is a dot)
for _, off in { -70, -42, -20, 0, 20, 42, 70 } do
	Cam.clear()
	local way = math.rad(off)
	Cam.ult(V(0, 0, 0), V(-math.sin(way), 0, -math.cos(way)), "lane", 0.3)
	local seen = 0
	for _ = 1, 40 do
		clock += 1 / 60
		local now = Cam.step(1 / 60)
		seen = if now then math.abs(now.yaw - way) else seen
	end
	check(seen > math.rad(25) and seen < math.rad(75), string.format("a beam %d degrees off your view is seen from %.0f degrees beside it", off, math.deg(seen)))
end
run(3, 60)
local gui = frames[1]
check(gui ~= nil and #frames == 1 and gui.Enabled == false and gui.DisplayOrder < 0, "the black bars were there once, behind everything, and are gone")
Cam.beat("last")
run(0.3, 60)
check(gui.Enabled == true and not Cam.beat("ender"), "a smaller moment never cuts a greater one short")
run(3, 60)
for what, set in { ["the switch off"] = function()
	Cam.on = false
end, ["Reduced motion"] = function()
	Cam.on, q.reduced = true, true
end, ["effects off"] = function()
	q.reduced, q.effects = false, false
end } do
	Cam.on, q.reduced, q.effects = true, false, true
	set()
	Cam.blow(V(1, 0, 0), { step = 4, ender = true, force = 2 })
	Cam.dodge(V(1, 0, 0), "roll")
	check(not Cam.beat("perfect") and Cam.step(1 / 60) == nil, "with " .. what .. " the picture stays as it is")
end
Cam.on, q.reduced, q.effects = true, false, true
-- (off in the middle of one)
Cam.beat("last")
run(0.2, 60)
Cam.on = false
check(Cam.step(1 / 60) == nil and gui.Enabled == false, "switched off in the middle of one, it is gone at once")
Cam.on = true

print("the show")
local did: { [string]: number } = {}
local tier = "high"
local waiting: { any } = {}
local function counted(name: string): any
	return function()
		did[name] = (did[name] or 0) + 1
	end
end
local F: any = { quality = function()
	return q
end, tier = function()
	return tier
end, shakeScale = function()
	return 1
end, later = function(_, f)
	table.insert(waiting, f)
end, safe = function(name)
	did[name] = (did[name] or 0) + 1
end, palette = function()
	return { core = roblox.Color3.new(1, 0, 0) }
end }
for _, n in { "afterimage", "slowmo" } do
	F[n] = counted(n)
end
local root: any = { Position = V(0, 3, 0), CFrame = CF.new(0, 3, 0), Parent = true }
me = { Parent = true, FindFirstChild = function()
	return root
end, GetAttribute = function()
	return nil
end }
local dims, holds = 0, 0
Show.use({ CombatFx = F, FightCam = Cam, PlayerAnim = { dodgeClip = function()
	return D.CLIPS.flipOver
end, slow = counted("slow") }, WeaponFx = { glint = counted("glint") }, PostFx = { dim = function()
	dims += 1
end }, MonsterAnim = { tracked = { [{}] = { root = root } }, hold = function()
	holds += 1
end } })
-- (going: the body moves on with every one of them)
local function settle(going: boolean?)
	local i = 1
	while i <= #waiting do
		if going then
			root.Position += V(1.5, 0, 0)
		end
		waiting[i]()
		i += 1
	end
	table.clear(waiting)
end
local function fresh()
	table.clear(did)
	table.clear(waiting)
	dims, holds = 0, 0
	Cam.clear()
end
for _, t in { { "high", false, 5 }, { "mid", false, 4 }, { "low", true, 2 } } do
	fresh()
	Show._cool()
	tier, q.low = t[1], t[2]
	-- (the owner: "C to dodge also has some weird flash to it": no ghost on the body itself, no light along the weapon)
	root.Position = V(-8, 3, 0)
	Show.dodge(me, V(1, 0, 0), "roll", V(-8, 3, 0), true)
	check(not did.afterimage, "nothing is drawn over the body at the press")
	settle(true)
	check(did.afterimage == t[3] and (did.streak or 0) == 2 and not did.glint, string.format("a dodge leaves %d ghosts on a %s computer", t[3], t[1]), did.afterimage)
end
fresh()
tier, q.low = "high", false
root.Position = V(-8, 3, 0)
Show.dodge(me, V(1, 0, 0), "roll", V(-8, 3, 0), false)
settle(true)
check(did.afterimage == 2 and Cam.step(1 / 60) == nil, "somebody else's leaves two, and your picture alone")
fresh()
Show._cool()
Show.perfect(V(0, 3, 0))
settle()
check(did.slowmo == 1 and did.slow == 1 and holds == 2 and dims == 1 and Show.heat() > 0.2, "a perfect dodge holds the moment: the time, the body, the foe, the light")
Show._cool()
for i = 1, 12 do
	clock += 0.3
	Show.landed({ at = V(0, 3, 0), line = V(1, 0, 0), dir = V(0, 0, -1), color = roblox.Color3.new(1, 1, 1), force = 1, ender = i % 4 == 0, step = (i - 1) % 4 + 1 })
end
local hot = Show.heat()
check(hot > 0.7 and hot <= 1, string.format("three good strings warm you to %.2f", hot))
Show.hurt()
check(Show.heat() < hot, "a blow taken cools you")
clock += 8
check(Show.heat() == 0, "and so does standing about")
fresh()
q.reduced = true
Show.perfect(V(0, 3, 0))
settle()
check(holds == 0 and (did.afterimage or 0) == 0, "with Reduced motion the perfect dodge is only the slow moment and the dark")
q.reduced, q.effects = false, false
fresh()
Show.dodge(me, V(1, 0, 0), "roll", V(-8, 3, 0), true)
Show.landed({ at = V(0, 3, 0), line = V(1, 0, 0), dir = V(0, 0, -1), color = roblox.Color3.new(1, 1, 1), force = 1, ender = true })
settle()
check(next(did) == nil and dims == 0, "with effects off there is nothing")

print(string.format("\nfight_show_check: %d failed", fails))
if fails > 0 then
	process.exit(1)
end
