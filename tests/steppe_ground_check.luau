--[[
	The ground of the Hollow Steppe (server/HunterLive/SteppeTiles, Hunter/SteppeLand):
	  no tile over 3,000 parts, all of the land together under 20,000; no gap to fall through anywhere, also not
	  between tiles; no step a hoof could catch on; trails without a hole; two players far apart both have ground;
	  a tile goes a minute after the last one left and leaves nothing.
		lune run tests/steppe_ground_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I, V3 = roblox.Instance, roblox.Vector3
local bad, good = 0, 0
local function check(name: string, ok: any, note: any?)
	if ok then
		good += 1
		print("  ok    " .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	else
		bad += 1
		print("  FAIL  " .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	end
end
local workspace = I.new("Folder")
Loader.globals = {
	Instance = I, Vector3 = V3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, workspace = workspace, warn = print,
	task = { spawn = function(f, ...) f(...) end, wait = function() return 0 end, delay = function() end, defer = function() end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	return if name == "ReplicatedStorage" then { WaitForChild = function() return shared end, FindFirstChild = function() return nil end } else workspace
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Land = Loader.require(shared.Hunter.SteppeLand)
local Tiles = Loader.require(server.HunterLive.SteppeTiles)

-- all of it at once: the most there can ever be
local root = I.new("Folder")
local most, all, blocks = 0, 0, {}
local wild: { any } = {}
for ti = 0, Land.TILES.x - 1 do
	for tj = 0, Land.TILES.z - 1 do
		local t = Tiles.build(root, ti, tj)
		most, all = math.max(most, t.parts), all + t.parts
		local n = 0
		for _, p in t.model:GetDescendants() do
			if p:IsA("BasePart") then
				n += 1
				if p.Name == "SteppeWild" and p.CanCollide then
					table.insert(wild, { inv = p.CFrame:Inverse(), s = p.Size / 2, at = p.CFrame.Position, name = t.model.Name })
				end
				if p.Name == "SteppeGround" then
					table.insert(blocks, { cf = p.CFrame, inv = p.CFrame:Inverse(), s = p.Size / 2, wedge = p.ClassName == "WedgePart", solid = p.CanCollide })
				end
			end
		end
		if n ~= t.parts then
			check("a tile counts its parts right", false, ti .. "," .. tj .. ": " .. n .. " and " .. t.parts)
		end
	end
end
check("no tile over " .. Tiles.MOST .. " parts", most <= Tiles.MOST, most)
check("the whole land awake: under 20,000 parts", all <= 20000, all)

-- which blocks stand near a place
local grid: { [number]: { any } } = {}
for _, b in blocks do
	local p = b.cf.Position - Land.ORIGIN
	local r = math.max(b.s.X, b.s.Y, b.s.Z) * 1.5
	for i = math.floor((p.X - r) / 96), math.floor((p.X + r) / 96) do
		for j = math.floor((p.Z - r) / 96), math.floor((p.Z + r) / 96) do
			local k = (i + 500) * 1000 + j + 500
			grid[k] = grid[k] or {}
			table.insert(grid[k], b)
		end
	end
end
-- the top of the ground there, from the blocks alone (a ray straight down through each)
local function top(x: number, z: number): number?
	local best = nil
	for _, b in grid[(math.floor(x / 96) + 500) * 1000 + math.floor(z / 96) + 500] or {} do
		local from = b.inv:PointToWorldSpace(Land.ORIGIN + V3.new(x, 500, z))
		local way = b.inv:VectorToWorldSpace(V3.new(0, -1, 0))
		local t0, t1 = 0, 2000
		for _, a in { "X", "Y", "Z" } do
			local o, d, h = (from :: any)[a], (way :: any)[a], (b.s :: any)[a]
			if math.abs(d) < 1e-7 then
				if math.abs(o) > h then
					t0, t1 = 1, 0
				end
			else
				local p, q = (-h - o) / d, (h - o) / d
				t0, t1 = math.max(t0, math.min(p, q)), math.min(t1, math.max(p, q))
			end
		end
		if t0 <= t1 then
			if b.wedge then
				-- (what a wedge is: y no higher than its slope, from the foot at the front to the top at the back)
				local hit = from + way * (t0 + 0.01)
				if hit.Y / b.s.Y > hit.Z / b.s.Z + 0.03 then
					continue
				end
			end
			local y = 500 - t0
			best = if best then math.max(best, y) else y
		end
	end
	return best
end
local holes, steps, wrong, seen = {}, {}, {}, 0
for x = -3060, 3060, 17 do
	for z = -2290, 2290, 19 do
		if Land.solid(x, z) and Land.solid(x + 1.5, z) and Land.solid(x - 1.5, z) and Land.solid(x, z + 1.5) and Land.solid(x, z - 1.5) then
			seen += 1
			local y = top(x, z)
			local want = Land.y(x, z)
			if not y then
				table.insert(holes, x .. "," .. z)
			elseif math.abs(y - want) > 0.9 then
				table.insert(wrong, x .. "," .. z .. ": " .. string.format("%.1f", y - want))
			end
		elseif not Land.solid(x, z) and top(x, z) and Land.inside(x, z) < -40 then
			table.insert(wrong, "over nothing " .. x .. "," .. z)
		end
	end
end
check("no gap in the ground at " .. seen .. " places", #holes == 0, #holes .. " " .. table.concat(holes, " ", 1, math.min(#holes, 6)))
check("the blocks stand as high as the land says", #wrong == 0, #wrong .. " " .. table.concat(wrong, " ", 1, math.min(#wrong, 6)))
-- along the seams between tiles, a hand's width either side
local seam, n = {}, 0
for ti = 1, Land.TILES.x - 1 do
	local x = -Land.HALF.x + ti * Land.TILE
	for z = -2290, 2290, 7 do
		for _, d in { -0.2, 0, 0.2 } do
			if Land.solid(x - 2, z) and Land.solid(x + 2, z) then
				n += 1
				local y = top(x + d, z)
				if not y then
					table.insert(seam, x .. "," .. z)
				elseif math.abs(y - Land.y(x, z)) > 0.9 then
					table.insert(steps, x .. "," .. z .. ": " .. string.format("%.1f", y - Land.y(x, z)))
				end
			end
		end
	end
end
for tj = 1, Land.TILES.z - 1 do
	local z = -Land.HALF.z + tj * Land.TILE
	for x = -3060, 3060, 7 do
		for _, d in { -0.2, 0, 0.2 } do
			if Land.solid(x, z - 2) and Land.solid(x, z + 2) then
				n += 1
				local y = top(x, z + d)
				if not y then
					table.insert(seam, x .. "," .. z)
				elseif math.abs(y - Land.y(x, z)) > 0.9 then
					table.insert(steps, x .. "," .. z .. ": " .. string.format("%.1f", y - Land.y(x, z)))
				end
			end
		end
	end
end
check("no gap between two tiles at " .. n .. " places", #seam == 0, #seam .. " " .. table.concat(seam, " ", 1, math.min(#seam, 6)))
check("no step between two tiles", #steps == 0, #steps .. " " .. table.concat(steps, " ", 1, math.min(#steps, 6)))

-- a gallop along every trail: never a hole, never a jolt
local trip, last = {}, nil
for _, t in Land.TRAILS do
	for i = 1, #t.nodes - 1 do
		local a, b = t.nodes[i], t.nodes[i + 1]
		local l = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		for d = 0, l, 4 do
			local x, z = a[1] + (b[1] - a[1]) * d / l, a[2] + (b[2] - a[2]) * d / l
			local y = top(x, z)
			if not y then
				table.insert(trip, t.id .. " " .. math.floor(x) .. "," .. math.floor(z))
			elseif last and d > 0 and math.abs(y - last) > 1.7 then
				table.insert(trip, "a jolt on " .. t.id .. " at " .. math.floor(x) .. "," .. math.floor(z) .. " " .. string.format("%.1f", y - last))
			end
			last = y
		end
	end
end
check("every trail is whole and smooth", #trip == 0, table.concat(trip, "; ", 1, math.min(#trip, 5)))
root:Destroy()

-- two players at the two ends of it
local T = Tiles.new(workspace, {})
local function who(x: number, z: number, vx: number?): any
	return { pos = Land.at(x, z, 5), vel = V3.new(vx or 0, 0, 0) }
end
T.look(0, { who(Land.CAMP.x, 0), who(2300, 300) })
check("two players far apart both have ground", T.stands(Land.CAMP.x, 0) and T.stands(2300, 300) and T.stands(Land.CAMP.x + 600, 0) and T.stands(2300 - 600, 300))
local c = T.count()
check("nothing between them is built", not T.stands(0, 0), c.tiles .. " tiles, " .. c.parts .. " parts")
check("each has ground a stream's reach ahead", (function()
	for _, p in { { Land.CAMP.x, 0 }, { 2300, 300 } } do
		for a = 0, 15 do
			local t = a / 16 * math.pi * 2
			local x, z = p[1] + math.cos(t) * 512, p[2] + math.sin(t) * 512
			if Land.solid(x, z) and not T.stands(x, z) then
				return false
			end
		end
	end
	return true
end)())
-- the first one gallops east: the ground is always there first
local late = 0
for s = 0, 40 do
	local x = Land.CAMP.x + s * 96
	T.look(s, { who(math.min(x, 1300), 0, 96), who(2300, 300) })
	if not T.stands(math.min(x + 500, 1800), 0) then
		late += 1
	end
end
check("a gallop never outruns the ground", late == 0, late)
check("where they came from still stands for a while", T.stands(0, 0))
T.look(200, { who(2300, 300) })
check("a minute after the last one left it is away", not T.stands(Land.CAMP.x, 0) and T.stands(2300, 300))
T.look(300, {})
local left = 0
for _, d in T.root:GetDescendants() do
	left += 1
end
check("putting away leaves nothing behind", T.count().tiles == 0 and left == 0, left)
T.need(0, 500, 400)
check("whoever arrives has ground at once", T.stands(0, 500) and T.count().tiles == 1)
T.close()
check("closed: the folder is gone too", #workspace:GetChildren() == 0)
-- things stand on ground, off the trails, and there is one to see everywhere
local float, inway, count = 0, 0, 0
for ti = 0, Land.TILES.x - 1 do
	for tj = 0, Land.TILES.z - 1 do
		for _, t in Land.things(ti, tj) do
			count += 1
			float += if t.y or Land.solid(t.x, t.z) then 0 else 1 -- (what has a height of its own hangs)
			inway += if t.y then 0 elseif Land.offTrail(t.x, t.z) < 2 and t.k ~= "rib" and t.k ~= "vertebra" and t.k ~= "skull" then 1 else 0
		end
	end
end
-- ── Lantern Canyon ──
local function gap(x: number, from: number): number
	-- (what a rider sees between the two rims, straight across)
	local a, c = from, from
	while not Land.solid(x, a) and a > from - 300 do
		a -= 1
	end
	while not Land.solid(x, c) and c < from + 300 do
		c += 1
	end
	return c - a
end
local wide = {}
for _, q in Land.LEAPS do
	for _, off in { -18, 0, 18 } do
		local w = gap(q.x + off, q.z)
		if w < 88 or w > 104 or math.abs(Land.y(q.x, q.z - 60) - Land.y(q.x, q.z + 60)) > 0.5 then
			table.insert(wide, q.x + off .. ": " .. w)
		end
	end
end
check("where the canyon is leapt it is 96 across, and both rims are as high", #wide == 0, table.concat(wide, "; "))
do
	local n = 0
	for x = Land.CRACK[1][1] + 120, Land.CRACK[#Land.CRACK][1] - 90, 24 do
		n += if gap(x, (Land.crackAt(x))) >= 88 then 0 else 1
	end
	check("the crack has no hole in it: nobody walks across", n == 0, n)
	-- (the hanging stones: from one to the next is a step or a small jump, all the way down and to the chest)
	local far, last = {}, nil
	for _, t in Land.CANYON.things do
		if t.k == "ledge" and t.z < 1700 and t.y < Land.y(t.x, t.z) - 4 then
			if last then
				local reach = (last.long + t.long) / 2
				local dx = t.x - last.x
				local lead = dx - reach
				local drop = (t.y + t.long / 2 * math.sin(t.pitch)) - (last.y - last.long / 2 * math.sin(last.pitch))
				if lead > 13 or drop > 5 or drop < -5 then
					table.insert(far, string.format("%d: gap %.0f, step %.1f", t.x, lead, drop))
				end
			end
			last = t
		end
	end
	check("the way down is one stone after the other", #far == 0, table.concat(far, "; "))
	local N = Land.CANYON
	check("and it ends over the wind that catches you", N.floor > Land.FALL + 60 and Land.solid(N.top.x, N.top.z), N.floor)
end
-- (the bones stand over the road: a rider and what they ride, 18 high and 12 wide, goes under all of them)
local struck = {}
for _, q in Land.TRAILS do
	for i = 2, #q.nodes do
		local a, b = q.nodes[i - 1], q.nodes[i]
		local d = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		for s = 0, d, 5 do
			local x, z = a[1] + (b[1] - a[1]) * s / d, a[2] + (b[2] - a[2]) * s / d
			if not Land.solid(x, z) then
				continue
			end
			for _, w in wild do
				if (w.at - Land.at(x, z, 20)).Magnitude < 90 then
					for _, side in { -6, 0, 6 } do
						for _, up in { 2, 9, 18 } do
							local at = w.inv * Land.at(x + (b[2] - a[2]) / d * side, z - (b[1] - a[1]) / d * side, up)
							if math.abs(at.X) < w.s.X and math.abs(at.Y) < w.s.Y and math.abs(at.Z) < w.s.Z then
								struck[w] = string.format("%s at %d, %d", w.name, x, z)
							end
						end
					end
				end
			end
		end
	end
end
local where = {}
for _, v in struck do
	table.insert(where, v)
end
check("nothing solid stands in a rider's way on any trail", #where == 0, table.concat(where, "; "))
check("nothing floats, nothing blocks a trail", float == 0 and inway == 0, count .. " things, " .. float .. " floating, " .. inway .. " in the way")
print(string.format("%d ok, %d failed", good, bad))
process.exit(if bad > 0 then 1 else 0)
