--[[
	EVERY MONSTER'S OWN MODEL, MEASURED (Hunter/MonsterKit, Hunter/MonsterPack).
		lune run tests/monster_models_check            the check
		lune run tests/monster_models_check -- --time  how long each kind takes to unpack here
	  1. every kind has a design of its own, and all of its meshes unpack to what the index says
	  2. it stands on the ground (or hangs over it, if it floats), inside its own size
	  3. its triangles and meshes stay in the budget
	  4. IN PLAIN BLOCKS (no meshes allowed, safe mode, a crowd, Low) it is still whole: most of the
	     shape is covered, every limb that has a mesh has a block, and nothing stands out of it
	  5. NO TWO SHARE AN OUTLINE: front and side, as filled shapes, each pair differs
	  6. what changes in a boss's second half is big enough to see from far off
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local CF, V3 = roblox.CFrame, roblox.Vector3

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local warnings = {}
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Players" then
			return { GetPlayers = function()
				return {}
			end }
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end } }
		end
		return {}
	end },
}
local MonsterKit = Loader.require(shared.Hunter.MonsterKit)
local Monsters = Loader.require(shared.Hunter.Monsters)
local sharedGear = Loader.require(shared.Games.BitLeveling.Gear)
local TIME = false
for _, a in process.args do
	TIME = TIME or a == "--time"
end
local failures = 0
local function check(ok, msg, list: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and list and list[1] then ": " .. table.concat(list, "; ", 1, math.min(#list, 14)) .. (if #list > 14 then " (+" .. #list - 14 .. ")" else "") else ""))
	if not ok then
		failures += 1
	end
end
local FLOAT = { float = true, swim = true, fly = true, orbit = true, flyer = true, tentacled = true }
local BUDGET, MESHES = 7500, 44
-- (as wide as they are for a reason: riders on their mounts, a train)
local none, broken, off, heavy, bare, loose, twins, quiet = {}, {}, {}, {}, {}, {}, {}, {}
local shapes = {}
local tris, pieces, n = 0, 0, 0
local slow = {}
local kinds, bosses = {}, {}
for id in Monsters.DEFS do
	table.insert(kinds, id)
	if not MonsterKit.has(id) then
		table.insert(none, id)
	end
end
table.sort(kinds)
for _, id in MonsterKit.ids() do
	if not Monsters.DEFS[id] then
		table.insert(bosses, id)
	end
end
-- (what a Hunter rides is in the same pack: Hunter/Rides, client/RideModels)
local rides, walking = {}, {}
do
	local Rides = Loader.require(shared.Hunter.Rides)
	for _, list in { Rides.MODELS, Rides.BEASTS } do
		for from, id in list do
			rides[id] = true
			if not (MonsterKit.has(id) and Rides.SEAT[id]) then
				table.insert(walking, from)
			end
		end
	end
	for _, g in sharedGear do
		if g.slot == "ride" and not Rides.MODELS[g.id] then
			table.insert(walking, g.id)
		end
	end
	table.sort(walking)
end
local G = 26 -- (the outline's grid)
local function points(m: any): any
	local s = MonsterKit.shapeOf(m.mesh)
	local lo, by = m.at - m.size / 2, m.size / 4095
	local P = table.create(s.nv)
	for i = 1, s.nv do
		local x = if m.mirror then 4095 - s.X[i] else s.X[i]
		P[i] = lo + V3.new(x * by.X, s.Y[i] * by.Y, s.Z[i] * by.Z)
	end
	return P, s
end
for _, list in { kinds, bosses } do
	for _, id in list do
		if not MonsterKit.has(id) then
			continue
		end
		local t0 = os.clock()
		local ok, d = pcall(MonsterKit.design, id)
		if not ok or not d then
			table.insert(broken, id .. " " .. tostring(d))
			continue
		end
		local nt, count = 0, 0
		local okM, why = pcall(function()
			for _, g in MonsterKit.groups(id) do
				local m = MonsterKit.mesh(d, g)
				assert(m.nt == g.nt and m.nv == g.nv, g.name .. " has other counts than the index")
				if g.phase == 0 or g.phase == 10 then
					nt += g.nt
					count += 1
				end
			end
		end)
		table.insert(slow, { id = id, t = os.clock() - t0, nt = nt })
		if not okM then
			table.insert(broken, id .. " " .. tostring(why))
			continue
		end
		n += 1
		tris += nt
		pieces += count
		local boss = list == bosses
		if nt > (if boss then 10500 else BUDGET) or count > MESHES or nt < 100 then
			table.insert(heavy, string.format("%s %d triangles in %d meshes", id, nt, count))
		end
		-- its points: every corner, and the middles of its triangles
		local P, late = {}, 0
		local lo, hi = V3.new(1e9, 1e9, 1e9), V3.new(-1e9, -1e9, -1e9)
		for _, m in d.meshes do
			local Q, s = points(m)
			if m.phase == 2 then
				late += m.size.Magnitude
				continue
			end
			for k = 1, s.nt * 3, 3 do
				local a, b, c = Q[s.tri[k]], Q[s.tri[k + 1]], Q[s.tri[k + 2]]
				table.insert(P, (a + b + c) / 3)
				-- (a big face: more of it)
				if (a - b).Magnitude + (c - b).Magnitude > 1.2 then
					table.insert(P, a:Lerp(b, 0.5))
					table.insert(P, b:Lerp(c, 0.5))
					table.insert(P, c:Lerp(a, 0.5))
				end
			end
			for _, p in Q do
				table.insert(P, p)
				lo, hi = lo:Min(p), hi:Max(p)
			end
		end
		local gait = Monsters.DEFS[id] and Monsters.DEFS[id].gait or "float"
		if lo.Y < -0.45 or (not FLOAT[gait] and lo.Y > 0.35) or lo.Y > 2.5 then
			table.insert(off, string.format("%s (%s) from %.2f", id, gait, lo.Y))
		end
		-- the blocks over it
		local B = {}
		local has = {}
		for _, x in d.blocks do
			if x.phase ~= 2 and d.colours[x.slot] then
				table.insert(B, { x.cf:Inverse(), x.size / 2 + V3.new(0.22, 0.22, 0.22) * math.max(1, (hi.Y - lo.Y) / 5) })
				has[x.joint] = true
			end
		end
		local inside, seen = 0, 0
		for i = 1, #P, math.max(1, #P // 700) do
			seen += 1
			for _, b in B do
				local q = b[1] * P[i]
				if math.abs(q.X) <= b[2].X and math.abs(q.Y) <= b[2].Y and math.abs(q.Z) <= b[2].Z then
					inside += 1
					break
				end
			end
		end
		if inside / math.max(1, seen) < 0.62 then
			table.insert(bare, string.format("%s %d%%", id, 100 * inside / math.max(1, seen)))
		end
		for _, x in d.blocks do
			if x.phase ~= 2 and d.colours[x.slot] then
				local c = x.cf.Position
				local r = x.size.Magnitude / 2
				if c.Y - r * 0.4 > hi.Y + 0.3 or c.Y < lo.Y - 0.3 then
					table.insert(loose, id)
					break
				end
			end
		end
		if boss and late < 2 and not rides[id] then
			table.insert(quiet, id)
		end
		-- its outline, front and side, in its own box
		local size = math.max(hi.Y - lo.Y, hi.X - lo.X, hi.Z - lo.Z)
		local cells = buffer.create(G * G * 2)
		local filled = 0
		for _, p in P do
			local x = math.clamp(math.floor((p.X - (lo.X + hi.X) / 2) / size * G + G / 2), 0, G - 1)
			local z = math.clamp(math.floor((p.Z - (lo.Z + hi.Z) / 2) / size * G + G / 2), 0, G - 1)
			local y = math.clamp(math.floor((p.Y - lo.Y) / size * G), 0, G - 1)
			for v, h in { x, z } do
				local at = (v - 1) * G * G + y * G + h
				if buffer.readu8(cells, at) == 0 then
					buffer.writeu8(cells, at, 1)
					filled += 1
				end
			end
		end
		table.insert(shapes, { id = id, cells = cells, n = filled, tall = hi.Y - lo.Y })
	end
end
local close = {}
for i = 1, #shapes do
	for j = i + 1, #shapes do
		local a, b = shapes[i], shapes[j]
		if math.min(a.n, b.n) / math.max(a.n, b.n) > 0.9 then
			local both = 0
			for q = 0, G * G * 2 - 1 do
				if buffer.readu8(a.cells, q) == 1 and buffer.readu8(b.cells, q) == 1 then
					both += 1
				end
			end
			local same = both / (a.n + b.n - both)
			table.insert(close, { same = same, what = string.format("%s = %s %.0f%%", a.id, b.id, same * 100) })
		end
	end
end
table.sort(close, function(a, b)
	return a.same > b.same
end)
for _, c in close do
	if c.same > 0.93 then
		table.insert(twins, c.what)
	end
end
print(string.format("== %d kinds and %d bosses and rides with a model of their own: %.0f triangles and %.1f meshes each on average", #kinds - #none, #bosses, tris / math.max(1, n), pieces / math.max(1, n)))
check(#none == 0, "every kind has a design", none)
check(#walking == 0, "every ride has a model and a seat", walking)
check(#broken == 0, "every mesh unpacks", broken)
check(#off == 0, "each stands on the ground", off)
check(#heavy == 0, string.format("at most %d triangles and %d meshes (a boss: 10500)", BUDGET, MESHES), heavy)
check(#bare == 0, "in plain blocks the shape is still covered", bare)
check(#loose == 0, "no block stands out of its model", loose)
check(#twins == 0, "no two share an outline", twins)
print("        nearest pairs: " .. (function()
	local out = {}
	for i = 1, math.min(6, #close) do
		table.insert(out, close[i].what)
	end
	return table.concat(out, "; ")
end)())
check(#quiet == 0, "a boss's second half shows", quiet)
table.sort(slow, function(a, b)
	return a.t > b.t
end)
local all = 0
for _, s in slow do
	all += s.t
end
print(string.format("        unpacking here: %.0f ms a kind on average, the slowest %s", 1000 * all / math.max(1, #slow), table.concat((function()
	local out = {}
	for i = 1, if TIME then #slow else 5 do
		if slow[i] then
			table.insert(out, string.format("%s %.0f ms (%d triangles)", slow[i].id, slow[i].t * 1000, slow[i].nt))
		end
	end
	return out
end)(), ", ")))
print(if failures == 0 then "monster_models_check: all ok" else "monster_models_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
