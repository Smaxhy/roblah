--[[
	TWO ROOMS IN A ROW NEVER LOOK THE SAME, measured on what is built, not on what it is called.
		lune run tests/dungeon_rooms_check                 every kind of place, every layout it has, at the lowest,
		                                                   the middle and the highest of its ranks
		lune run tests/dungeon_rooms_check part 1 4        a quarter of the places
		lune run tests/dungeon_rooms_check only <layout> [place]
		lune run tests/dungeon_rooms_check list            names every pair that is alike
	What a Hunter sees from the way in is compared, hall by hall with the next one they walk into:
		SIZE    width, length and roof, each within an eighth
		FLOOR   the floor seen from the way in, ten by ten: where something tall stands, where something low, where the
		        ground is high, where there is none. How much of the two is the same, 0 to 1 (a room of the same plan moved a step is 0.6 or more)
		GREAT   the great things on its floor (DungeonStands), and what the hall is about (its event, a mid-boss, a set piece)
	Alike: the same SIZE, more than ALIKE of the FLOOR and nothing GREAT to tell them apart. None may be.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3 = roblox.Vector3
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Types = DB.Types
local RANKS = { "E", "D", "C", "B", "A", "S" }
local args = process.args
local ONLY, PLACE = args[1] == "only" and args[2], args[1] == "only" and args[3]
local PART, OF = if args[1] == "part" then tonumber(args[2]) or 1 else 0, if args[1] == "part" then tonumber(args[3]) or 4 else 1
local LIST = table.find(args, "list") ~= nil
local ALIKE, STEP = 0.6, 0.125
local N = 10

-- a room as it is seen from its way in: four layers of ten by ten (tall, low, high ground, no ground)
local function look(e: any, holder: any): any
	local W, D = e.size.X, e.size.Y
	local into = Vector3.new(e.center.X - e.near.X, 0, e.center.Z - e.near.Z)
	into = if math.abs(into.X) > math.abs(into.Z) then Vector3.new(math.sign(into.X), 0, 0) else Vector3.new(0, 0, if into.Z == 0 then -1 else math.sign(into.Z))
	local right = Vector3.new(-into.Z, 0, into.X)
	local deep, wide = if into.X ~= 0 then W else D, if into.X ~= 0 then D else W
	local layers = { {}, {}, {}, {} }
	for k = 1, N * N do
		layers[1][k], layers[2][k], layers[3][k], layers[4][k] = 0, 0, 0, 0
	end
	-- (a floor of platforms: how much of each piece of it has nothing to stand on, from sixteen points)
	local M = 4
	for i = 1, if e.islands then N * M else 0 do
		for j = 1, N * M do
			local at = e.center + right * ((i - 0.5) / (N * M) - 0.5) * wide + into * ((j - 0.5) / (N * M) - 0.5) * deep
			local on = false
			for _, q in e.islands do
				on = on or at.X > q.x0 and at.X < q.x1 and at.Z > q.z0 and at.Z < q.z1
			end
			local c = math.floor((j - 1) / M) * N + math.floor((i - 1) / M) + 1
			layers[4][c] += if on then 0 else 1 / (M * M)
		end
	end
	for _, p in holder:GetDescendants() do
		if not p:IsA("BasePart") or not p.CanCollide then
			continue
		end
		local cf, s = p.CFrame, p.Size
		local x, y, z = cf.RightVector, cf.UpVector, cf.LookVector
		local hy = (math.abs(x.Y) * s.X + math.abs(y.Y) * s.Y + math.abs(z.Y) * s.Z) / 2
		local low, top = cf.Position.Y - hy - e.floorY, cf.Position.Y + hy - e.floorY
		local off = cf.Position - e.center
		local u, v = off:Dot(right), off:Dot(into)
		if low > 4 or top < 2 or math.abs(u) > wide / 2 - 6 or math.abs(v) > deep / 2 - 6 then
			continue
		end
		local function half(axis: any): number
			return (math.abs(x:Dot(axis)) * s.X + math.abs(y:Dot(axis)) * s.Y + math.abs(z:Dot(axis)) * s.Z) / 2
		end
		local hu, hv = half(right), half(into)
		if hu < 1 and hv < 1 then
			continue
		end
		-- (a broad low top is ground to stand on; the rest is tall enough to hide behind, or low enough to see over)
		local layer = layers[if hu > 6 and hv > 6 and top < 12 then 3 elseif top >= 9 then 1 else 2]
		for i = math.max(1, math.floor((u - hu + wide / 2) / wide * N) + 1), math.min(N, math.ceil((u + hu + wide / 2) / wide * N)) do
			for j = math.max(1, math.floor((v - hv + deep / 2) / deep * N) + 1), math.min(N, math.ceil((v + hv + deep / 2) / deep * N)) do
				layer[(j - 1) * N + i] = 1
			end
		end
	end
	local great = {}
	for _, q in e.stands or {} do
		great[q.which] = true
	end
	return { wide = wide, deep = deep, high = e.height or 0, layers = layers, great = great, about = tostring(e.event or (e.mid and "mid") or (e.islands and "islands") or (e.grove and "grove") or "plain") }
end
-- how much of two floors is the same (each cell reaches half into the ones beside it: a step aside isn't another plan)
local function soft(l: { number }): { number }
	local out = {}
	for j = 1, N do
		for i = 1, N do
			local best = l[(j - 1) * N + i]
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local a, b = i + d[1], j + d[2]
				if a >= 1 and a <= N and b >= 1 and b <= N then
					best = math.max(best, l[(b - 1) * N + a] * 0.5)
				end
			end
			out[(j - 1) * N + i] = best
		end
	end
	return out
end
local function floors(a: any, b: any): number
	local both, any_ = 0, 0
	for k = 1, 4 do
		local x, y = soft(a.layers[k]), soft(b.layers[k])
		for c = 1, N * N do
			both += math.min(x[c], y[c])
			any_ += math.max(x[c], y[c])
		end
	end
	return if any_ == 0 then 1 else both / any_
end
local function near(a: number, b: number): boolean
	return math.abs(a - b) <= math.max(a, b) * STEP
end
local function told(a: any, b: any): boolean -- (something great in the one that isn't in the other)
	if a.about ~= b.about then
		return true
	end
	for k in a.great do
		if not b.great[k] then
			return true
		end
	end
	for k in b.great do
		if not a.great[k] then
			return true
		end
	end
	return false
end

local tally: { [string]: any } = {}
local bare = 0
local hist = table.create(10, 0)
for k, t in Types.list do
	if t.breakOnly or k % OF ~= PART % OF or PLACE and PLACE ~= t.id then
		continue
	end
	local ranks = {}
	for _, r in { t.ranks[1], t.ranks[math.ceil(#t.ranks / 2)], t.ranks[#t.ranks] } do
		ranks[r] = true
	end
	for _, layout in t.layouts or {} do
		if ONLY and ONLY ~= layout then
			continue
		end
		local row = tally[layout] or { gates = 0, pairs = 0, alike = 0, plan = 0, size = 0, names = {} }
		tally[layout] = row
		for r in ranks do
			local seed = 900 + r * 71 + #t.id * 17
			local stages = DB.plan({ theme = t.id, rank = r, seed = seed, layout = layout, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
			local L = DB.build({ theme = t.id, rank = r, seed = seed, layout = layout, stages = stages, origin = Vector3.new(0, 0, 0) })
			row.gates += 1
			local before: { [number]: any } = {}
			local arena = {}
			for i, e in L.rooms do
				local m = L.model:FindFirstChild("Room" .. i)
				if e.bossSpot or not m or e.arena or arena[m] then
					continue
				end
				arena[m] = true
				local now = look(e, m)
				before[i] = now
				local was = before[i - 1]
				if not was then
					continue
				end
				row.pairs += 1
				local f = floors(was, now)
				local size = near(was.wide, now.wide) and near(was.deep, now.deep) and near(was.high, now.high)
				hist[math.clamp(math.floor(f * 10) + 1, 1, 10)] += 1
				row.size += if size then 1 else 0
				row.plan += if f > ALIKE then 1 else 0
				if size and f > ALIKE and not told(was, now) then
					row.alike += 1
					table.insert(row.names, string.format("%s %s %d-%d %s/%s %s %.2f", RANKS[r], t.id, i - 1, i, tostring(L.rooms[i - 1].shape), tostring(e.shape), now.about, f))
				end
			end
			L.model:Destroy()
		end
	end
end
local failures, all, alike = 0, 0, 0
for _, layout in { "linear", "branch", "descent", "climb", "arena", "maze", "gauntlet", "islands", "rush", "hub", "loop", "field", "shaft" } do
	local row = tally[layout]
	if row and row.pairs > 0 then
		all += row.pairs
		alike += row.alike
		failures += if row.alike == 0 then 0 else 1
		print(string.format("  %s %s: %d Gates, %d halls with the next one: %d alike (the same size %d, the same floor %d)", if row.alike == 0 then "ok   " else "FAIL ", layout, row.gates, row.pairs, row.alike, row.size, row.plan))
		for i = 1, if LIST then #row.names else math.min(6, #row.names) do
			print("        " .. row.names[i])
		end
	end
end
local h = {}
for i, n in hist do
	h[i] = string.format("%.1f:%d", (i - 1) / 10, n)
end
print("  how much of the floor is the same: " .. table.concat(h, "  "))
print(string.format("%s\ndungeon_rooms_check: %d of %d pairs alike%s", "", alike, all, if failures == 0 then ", all ok" else string.format(", %d layouts FAILED", failures)))
process.exit(if failures == 0 then 0 else 1)
