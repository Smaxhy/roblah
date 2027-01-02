--[[
	THE BOILOVER (Hunter/Boilover, on Kettlehorn): the wave of stone the great film ends with, as a place.
	What holds you up lies right under what you see; you get from the Hunter's rock ashore, under it, and up on top.
		lune run tests/boilover_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local V3, CF = roblox.Vector3, require("./cframe")
local I = roblox.Instance
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	return if name == "ReplicatedStorage" then { WaitForChild = function()
		return shared
	end } else {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Wave = Loader.require(shared.Hunter.Boilover)
local M = Loader.require(server.HunterLive.Kettlehorn)
local land = M.land()

-- how high somebody stands at a place, coming from `y`: the ground, or a block of the wave no higher than a step over it
local slabs = Wave.slabs()
local function hit(s: any, x: number, z: number): (number?, number?) -- (its top and its underside over a place)
	local c, h = s.cf, s.size / 2
	local o = c:PointToObjectSpace(V3.new(x, 0, z))
	local d = c:VectorToObjectSpace(V3.new(0, 1, 0))
	local lo, hi = -math.huge, math.huge
	for _, k in { "X", "Y", "Z" } do
		local p, q, half = o[k], d[k], h[k]
		if math.abs(q) < 1e-6 then
			if math.abs(p) > half then
				return nil, nil
			end
		else
			local a, b = (-half - p) / q, (half - p) / q
			lo, hi = math.max(lo, math.min(a, b)), math.min(hi, math.max(a, b))
		end
	end
	if lo > hi then
		return nil, nil
	end
	return hi, lo
end
local function ground(x: number, z: number): number
	return if land.isLand(x, z) then land.floor(x, z) else -4
end
print("THE STONE")
do
	check(#slabs <= 420, #slabs .. " blocks hold it", #slabs)
	local off, worst, n = 0, 0, 0
	for i = -18, 18 do
		local u = i / 20
		for k = 2, 5.6, 0.4 do
			local p = Wave.frame * Wave.point(u, k / 13)
			if p.Y > ground(p.X, p.Z) + 1 and not Wave.inDoor(Wave.point(u, k / 13)) then
				-- (how far the nearest block is under it, or how deep it lies in one)
				local apart, deep = math.huge, 0
				for _, s in slabs do
					local o, half = s.cf:PointToObjectSpace(p), s.size / 2
					local q = V3.new(math.abs(o.X), math.abs(o.Y), math.abs(o.Z)) - half
					local far = V3.new(math.max(q.X, 0), math.max(q.Y, 0), math.max(q.Z, 0)).Magnitude
					apart = math.min(apart, far)
					if far == 0 then
						deep = math.max(deep, math.min(-q.X, -q.Y, -q.Z))
					end
				end
				n += 1
				local d = if apart > 0 then apart else deep
				worst = math.max(worst, d)
				off += if d > 2 then 1 else 0
			end
		end
	end
	check(off / n < 0.05 and worst < 3.5, string.format("what holds you up lies under what you see: %d of %d places further off than 2 studs, the worst %.1f", off, n, worst))
	-- no hole anywhere up there somebody could fall through (every 2.6 studs across, 1.5 along)
	local holes, seen, first = 0, 0, nil
	for i = -92, 92 do
		local u = i / 100
		for k = 0.6, 6, 0.08 do
			local own = Wave.point(u, k / 13)
			local p = Wave.frame * own
			if p.Y > ground(p.X, p.Z) + 3 and not Wave.inDoor(own) then
				seen += 1
				local held = false
				for _, s in slabs do
					if math.abs(s.cf.Position.X - p.X) + math.abs(s.cf.Position.Z - p.Z) < 110 then
						local top, under = hit(s, p.X, p.Z)
						if top and top > p.Y - 7 and under < p.Y + 5 then
							held = true
							break
						end
					end
				end
				if not held then
					holes += 1
					first = first or string.format("at u %.2f, k %.2f, %.0f up", u, k, p.Y)
				end
			end
		end
	end
	check(holes == 0, string.format("no hole in it: %d places looked at", seen), string.format("%d of %d, the first %s", holes, seen, tostring(first)))
	for _, low in { false, true } do
		local tris = 0
		for _, m in Wave.shapes(low) do
			tris += #m.b.tri / 3
		end
		check(tris < (if low then 2600 else 7000), string.format("%d triangles %s", tris, if low then "on a weak phone" else "in full"))
	end
end
table.insert(slabs, Wave.PERCH)
for _, s in Wave.toes() do
	table.insert(slabs, s)
end
print("THE WAY")
local function walk(pts: { any }, y: number, step: number): (boolean, any)
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local n = math.ceil(math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2) / 2)
		for k = 1, n do
			local x, z = a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n
			local floor = ground(x, z)
			for _, s in slabs do
				local top, under = hit(s, x, z)
				if top and top <= y + step and top > floor then
					floor = top
				end
			end
			for _, s in slabs do
				local top, under = hit(s, x, z)
				if top and under < floor + 5.6 and top > floor + step then
					return false, string.format("blocked at %d, %d: a block from %.1f to %.1f over a floor of %.1f", x, z, under, top, floor)
				end
			end
			if floor > y + step then
				return false, string.format("a step from %.1f up to %.1f at %d, %d", y, floor, x, z)
			end
			y = floor
		end
	end
	return true, y
end
do
	local rock = Wave.rock.Position
	check(math.abs(rock.Y - 3 - (Wave.PERCH.cf.Position.Y + Wave.PERCH.size.Y / 2)) < 0.6, "the Hunter stands on the rock when the film is over")
	check(not land.isLand(rock.X, rock.Z) and ground(rock.X, rock.Z) == -4, "in the water off the beach, where one can wade")
	local peak = V3.new(0, 0, -170) - rock
	local look = Wave.rock.LookVector
	local door = Wave.frame * V3.new(Wave.DOOR.x, 0, Wave.DOOR.from) - rock
	local function turn(a: any, b: any): number
		return math.deg(math.acos(math.clamp((a.X * b.X + a.Z * b.Z) / math.sqrt((a.X ^ 2 + a.Z ^ 2) * (b.X ^ 2 + b.Z ^ 2)), -1, 1)))
	end
	check(turn(door, peak) < 6, string.format("the mountain stands right over the low place of it (%.1f degrees apart), %.0f from straight ahead", turn(door, peak), turn(look, peak)))
	local path = { { rock.X, rock.Z } }
	for _, p in { { Wave.DOOR.x, -40 }, { Wave.DOOR.x, -56 }, { Wave.DOOR.x, -124 }, { Wave.DOOR.x + 4, -170 } } do
		local q = Wave.frame * V3.new(p[1], 0, p[2])
		table.insert(path, { q.X, q.Z })
	end
	local ok, why = walk(path, 0.2, 7.4)
	check(ok, "from the rock through the water, under the wave and out behind it", why)
	-- (dry feet: the lava ran ahead as far as their rock before it went cold)
	do
		local p0 = Wave.frame * V3.new(1, 0, -2)
		local p1 = Wave.frame * V3.new(9, 0, -46)
		local dry, y = walk({ { p0.X, p0.Z }, { p1.X, p1.Z } }, 0.2, 1.6)
		check(dry and y > 0, "from the rock ashore over its toes, without a jump and with dry feet", y)
	end
	for _, side in { -1, 1 } do
		local up = {}
		for _, s in { 0.02, 0.12, 0.2, 0.28, 0.33 } do
			local q = Wave.frame * Wave.point(side * 0.36, s)
			table.insert(up, { q.X, q.Z })
		end
		local ok2, y = walk(up, ground(up[1][1], up[1][2]), 7.4)
		check(ok2 and y > 50, string.format("up its back to the crest, %s of the way through (%s)", if side < 0 then "west" else "east", tostring(y)), y)
	end
end
print(if failures == 0 then "boilover_check: all ok" else "boilover_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
