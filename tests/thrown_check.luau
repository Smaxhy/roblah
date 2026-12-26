--[[
	THE LAST BLOW THROWS (server/HunterLive/Thrown): a small room with walls, a hole and a ledge, and
	foes in it that move as a Humanoid's body does (what is given is held only while it is given).
		lune run tests/thrown_check
	  1. it goes 4 to 9 studs, more for a harder knock, and lies there long enough to be caught
	  2. a wall stops it and holds it longer; a foe behind goes over too
	  3. never out of its room, over an edge, or left with no floor under it; the same monster, alive
	  4. one throw per foe in a second and a half; five in the air at the most
	  5. bosses, mid-bosses, elites and Hunters are not thrown
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local V, CF = roblox.Vector3.new, roblox.CFrame
local clock = 100
Loader.globals = { Vector3 = roblox.Vector3, CFrame = CF, os = { clock = function()
	return clock
end }, task = { delay = function() end } }
local T = Loader.require(Loader.preload(Loader.node("src/server/HunterLive", "HL", nil)).Thrown)
local fails = 0
local function check(ok: any, what: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	fails += if ok then 0 else 1
end
-- the room: 40 by 40 round 0, walls at 20, a hole where x is 8 to 14 and z over 5
local foes: { any } = {}
local function hole(p: any): boolean
	return p.X > 8 and p.X < 14 and p.Z > 5
end
local said: { any } = {}
local env = {
	clear = function(from: any, dir: any, studs: number): number
		local best = studs
		for _, axis in { "X", "Z" } do
			local d = dir[axis]
			if math.abs(d) > 1e-3 then
				best = math.min(best, math.max(0, ((if d > 0 then 20 else -20) - from[axis]) / d - 2.5))
			end
		end
		return best
	end,
	near = function(at: any, r: number)
		local out = {}
		for _, m in foes do
			if (m.model.PrimaryPart.Position - at).Magnitude < r + 1.5 then
				table.insert(out, m)
			end
		end
		return out
	end,
	floor = function(p: any, deep: number?): boolean
		return p.Y <= (deep or 9) and not hole(p) and math.abs(p.X) <= 20 and math.abs(p.Z) <= 20
	end,
	stun = function(m: any, s: number)
		m.held = math.max(m.held or 0, clock + s)
	end,
	fx = function(kind: string, d: any)
		table.insert(said, { kind, d })
	end,
	now = function()
		return clock
	end,
}
local function foe(x: number, z: number, o: any?): any
	local mr = { Position = V(x, 3, z), AssemblyLinearVelocity = V(0, 0, 0) }
	local m: any = { hum = { Health = 100 }, def = { size = 1 }, leash = { center = V(0, 0, 0), size = roblox.Vector2.new(40, 40) } }
	m.model = { PrimaryPart = mr, Parent = true, attrs = {}, SetAttribute = function(self: any, k: string, v: any)
		self.attrs[k] = v
	end, GetPivot = function()
		return CF.new(mr.Position)
	end, PivotTo = function(_, cf: any)
		mr.Position = cf.Position
	end }
	for k, v in o or {} do
		m[k] = v
	end
	table.insert(foes, m)
	return m
end
-- (the ground brakes a standing body in about a tenth of a second)
local function world(dt: number)
	clock += dt
	for _, m in foes do
		local mr = m.model.PrimaryPart
		local v = mr.AssemblyLinearVelocity
		local y = math.max(3, mr.Position.Y + v.Y * dt)
		local k = if y > 3.01 then 0.9 else 0.35
		mr.Position = V(math.clamp(mr.Position.X + v.X * dt, -19, 19), y, math.clamp(mr.Position.Z + v.Z * dt, -19, 19))
		mr.AssemblyLinearVelocity = V(v.X * k, if y <= 3 then 0 else v.Y - 196 * dt, v.Z * k)
	end
end
local function throw(m: any, dir: any, knock: number): (any, number)
	local from = m.model.PrimaryPart.Position
	local t = T.begin(m, dir, knock, env)
	if t then
		local on = true
		while on do
			world(0.05)
			on = T.step(t, 0.05)
		end
		T.over(t)
		for _ = 1, 11 do
			world(0.05)
		end
		T.settle(t)
	end
	local d = m.model.PrimaryPart.Position - from
	return t, V(d.X, 0, d.Z).Magnitude
end
local function fresh()
	table.clear(foes)
	table.clear(said)
	clock += 10
end

print("1. how far")
do
	local out, ok, last = {}, true, 0
	for _, k in { 12, 18, 24, 30, 44 } do
		fresh()
		local m = foe(-12, -10)
		local at = clock
		local _, d = throw(m, V(1, 0, 0), k)
		table.insert(out, string.format("%d: %.1f", k, d))
		ok = ok and d >= 3 and d <= 10.5 and d >= last - 0.1
		last = d
		-- (caught: down for longer than the longest pause after a string, 0.63 s, and a dash to it)
		ok = ok and m.held - at >= 0.63 + d / 40
	end
	check(ok, "studs by how hard the blow knocks, and still down when the next string can reach it", table.concat(out, ", "))
	fresh()
	local m = foe(0, 0)
	check(T.begin(m, V(1, 0, 0), 6, env) == nil, "a small push is not a throw")
end
do
	fresh()
	local m = foe(-12, -10, { def = { size = 2.8 } })
	m.model.PrimaryPart.Position = V(-12, 11, -10)
	local t = T.begin(m, V(1, 0, 0), 30, env)
	check(t ~= nil and t.far > 4, "a big one, whose middle is high over the floor, goes too")
	if t then
		T.over(t)
	end
end
print("2. walls and others")
do
	fresh()
	local m = foe(14, 0)
	local at = clock
	throw(m, V(1, 0, 0), 30)
	check(m.model.PrimaryPart.Position.X <= 19 and string.find(m.model.attrs.Flung, "wall") ~= nil and m.held - at > T.HOLD, "a wall stops it, and it stays down longer", string.format("x %.1f, %.2f s", m.model.PrimaryPart.Position.X, m.held - at))
	check(#said == 1 and said[1][1] == "thrown" and said[1][2].wall == true, "and it is seen hitting it")
	fresh()
	local a, b, c, d = foe(-10, 0), foe(-6, 0.5), foe(-5, -0.6), foe(-4, 0.4)
	throw(a, V(1, 0, 0), 30)
	local n = 0
	for _, o in { b, c, d } do
		n += if o.held then 1 else 0
	end
	check(n == 2, "two of those behind it go over, not the third", n)
end
print("3. never away")
do
	local out, worst = 0, 0
	for i = 1, 400 do
		fresh()
		local r = i * 2.39996
		local x, z = ((i * 7) % 37) - 18, ((i * 13) % 37) - 18
		if not hole(V(x, 0, z)) then
			local m = foe(x, z)
			throw(m, V(math.cos(r), 0, math.sin(r)), 12 + i % 33)
			local p = m.model.PrimaryPart.Position
			if hole(p) or math.abs(p.X) > 19.01 or math.abs(p.Z) > 19.01 or m.hum.Health ~= 100 then
				out += 1
			end
			worst = math.max(worst, math.abs(p.X), math.abs(p.Z))
		end
	end
	check(out == 0, "400 throws from everywhere, every way: none in the hole, none outside, none hurt", string.format("furthest %.1f of 20", worst))
	fresh()
	local m = foe(4, 10)
	local t = T.begin(m, V(1, 0, 0), 44, env)
	-- (whatever carried it there)
	m.model.PrimaryPart.Position = V(11, -8, 10)
	if t then
		T.over(t)
		check(T.settle(t) == false and math.abs(m.model.PrimaryPart.Position.X - 4) < 0.1, "one that has no floor under it all the same is put back where it stood")
	else
		check(false, "it was thrown")
	end
end
print("4. one at a time")
do
	fresh()
	local m = foe(-10, 0)
	local a = throw(m, V(1, 0, 0), 24)
	local b = T.begin(m, V(-1, 0, 0), 24, env)
	clock += T.AGAIN
	local c = T.begin(m, V(-1, 0, 0), 24, env)
	check(a and not b and c, "thrown once, not again within a second and a half, then again")
	T.over(c)
	fresh()
	local up = 0
	local all = {}
	for i = 1, 12 do
		local t = T.begin(foe(-15 + i * 2, -12), V(0, 0, 1), 24, env)
		if t then
			up += 1
			table.insert(all, t)
		end
	end
	for _, t in all do
		T.over(t)
	end
	check(up == T.AIR and T.count() == 0, "twelve struck at once: five fly", up)
end
print("5. who stays")
do
	fresh()
	local moved = {}
	for _, k in { "boss", "mid", "elite", "rival", "npcHunter" } do
		if T.begin(foe(0, 0, { [k] = true }), V(1, 0, 0), 40, env) then
			table.insert(moved, k)
		end
	end
	local fixed = foe(0, 0)
	fixed.model.PrimaryPart.Anchored = true
	if T.begin(fixed, V(1, 0, 0), 40, env) then
		table.insert(moved, "anchored")
	end
	check(#moved == 0, "a boss, a mid-boss, an elite and another Hunter are not thrown", table.concat(moved, ", "))
end
print("6. a perfect dodge")
do
	fresh()
	local m, e, b = foe(0, 0), foe(4, 0, { elite = true }), foe(-4, 0, { boss = true })
	local at = clock
	local s1, s2, s3 = T.stumble(m, V(0, 3, 4), env), T.stumble(e, V(4, 3, 4), env), T.stumble(b, V(-4, 3, 4), env)
	check(s1 == T.STUMBLE and s2 == T.STUMBLE_ELITE and s3 == 0 and m.held - at >= 0.7, "whoever swung stumbles past you, an elite for less long, a boss not", string.format("%.1f, %.1f, %.1f s", s1, s2, s3))
	check(T.stumble(m, V(0, 3, 4), env) == 0 and T.stumble(foe(8, 0), V(8, 3, 30), env) == 0, "not again at once, and not after an arrow from across the room")
	local edge = foe(9, 3)
	T.stumble(edge, V(9, 3, 8), env)
	for _ = 1, 20 do
		world(0.05)
	end
	check(not hole(edge.model.PrimaryPart.Position), "and never over an edge", string.format("z %.1f, the hole from 5", edge.model.PrimaryPart.Position.Z))
end
print(if fails == 0 then "\nthrown_check: ALL OK" else "\nthrown_check: " .. fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
