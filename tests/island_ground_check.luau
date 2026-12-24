--[[
	THE GROUND OF THE ARC ISLANDS (server/HunterLive/SaltwindIsland, Jeju over IslandLand), built
	headless on real Roblox instance types.
		lune run tests/island_ground_check
	  1. the budget: parts, lights, sizes; everything anchored; the ground three times what it was
	  2. every place the operation uses can be walked to from the pier (steps a Hunter can jump)
	  3. what must stay shut until the finale is shut: no way into the hall but the seals
	  4. every point is on dry, open ground; patrols can walk their rounds; the bosses' arenas are flat
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I, V3 = roblox.Instance, roblox.Vector3

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end

Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum,
	warn = print, game = { GetService = function() return {} end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Land = Loader.require(server.HunterLive.IslandLand)

-- (what the islands were before the arcs: studs squared you could stand on, and their parts)
local BEFORE = { saltwind = { area = 0.63e6, parts = 426 }, jeju = { area = 1.03e6, parts = 2159 } }
local STEP = 7.5 -- the lowest rank's jump clears this much

for _, spec in { { "saltwind", "SaltwindIsland" }, { "jeju", "Jeju" } } do
	local id = spec[1]
	local M = Loader.require(server.HunterLive[spec[2]])
	M.east = 1500
	print(string.upper(id))
	local land = M.land()
	local root = I.new("Model")
	local breaths = 0
	local B = Land.builder(root, V3.new(0, 0, 0), function()
		breaths += 1
	end)
	M.build(B)
	local count, lights, solid, loose, huge, streams = 0, 0, 0, 0, 0, 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
			solid += if d.CanCollide then 1 else 0
			loose += if d.Anchored then 0 else 1
			huge += if math.max(d.Size.X, d.Size.Y, d.Size.Z) > 2048 then 1 else 0
		elseif d:IsA("Light") then
			lights += 1
		elseif d:IsA("ParticleEmitter") then
			streams += 1
		end
	end
	print(string.format("  %d parts (%d solid), %d real lights, %d emitters, %.2f million studs squared, peak %d studs", count, solid, lights, streams, land.area / 1e6, land.peak))
	check(count <= 8200, "within the budget of 8,200 parts", count)
	check(lights <= 24 and streams <= 4, "few real lights and emitters", lights)
	check(loose == 0 and huge == 0, "all anchored, none too big for the engine", loose .. " loose, " .. huge .. " too big")
	check(breaths >= count, "the build can stop for breath at every single part, and while it measures the ground", breaths)
	check(land.area >= BEFORE[id].area * 2.8, string.format("about three times the ground it had (%.1fx)", land.area / BEFORE[id].area))
	check(land.peak >= 210, "a mountain you see from the boat", land.peak)

	-- ── walking it ──
	local G = 8
	local function layers(x: number, z: number): { number }
		local out = {}
		local function add(y: number)
			for _, o in out do
				if math.abs(o - y) < 0.6 then
					return
				end
			end
			table.insert(out, y)
		end
		local roofed = land.roofed(x, z)
		for _, p in land.paths do
			local d, y = Land.onPath(p, x, z)
			if d <= p.w / 2 then
				if not p.cave or roofed or y >= land.ledge(x, z) - 1 then
					add(y)
				end
			end
		end
		local top = land.ledge(x, z)
		local paved = false
		for _, p in land.paths do
			if not p.cave and not p.bridge and Land.onPath(p, x, z) <= p.w / 2 then
				paved = true
			end
		end
		if not paved and land.isLand(x, z) and top > -3 then
			add(top)
		end
		if roofed then
			local under = land.floor(x, z)
			add(under)
		elseif not land.isLand(x, z) and M.land().spec.inside(x, z) > -70 then
			add(-4) -- (the shallows: waded)
		end
		return out
	end
	local cache = {}
	local function at(i: number, j: number): { number }
		local k = i * 4096 + j
		local c = cache[k]
		if not c then
			c = layers(i * G, j * G)
			cache[k] = c
		end
		return c
	end
	local function walk(from: { number }, y: number, shut: ((number, number, number) -> boolean)?): { [string]: boolean }
		local seen = {}
		local queue = { { math.round(from[1] / G), math.round(from[2] / G), y } }
		local from2 = {}
		seen[queue[1][1] .. ":" .. queue[1][2] .. ":" .. math.round(y)] = true
		local head = 1
		while head <= #queue do
			local c = queue[head]
			head += 1
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local i, j = c[1] + d[1], c[2] + d[2]
				if math.abs(i * G) < M.half[1] + 40 and math.abs(j * G) < M.half[2] + 40 then
					for _, h in at(i, j) do
						-- (up a jump, down as far as you like; into a cave only under its roof)
						if h - c[3] <= STEP then
							local roof = land.ceiling(i * G, j * G)
							local key = i .. ":" .. j .. ":" .. math.round(h)
							-- (over a chamber open to the sky: down the shaft, unless its seal is across it)
							local shaft = roof and land.ledge(i * G, j * G) < 0 and not (id == "saltwind" and shut and shut(0, 0, 0) == nil)
							if not seen[key] and not (shut and shut(i * G, j * G, h)) and not (roof and h < roof - 1 and c[3] > roof - 5 and not shaft) then
								seen[key] = true
								from2[key] = c[1] .. ":" .. c[2] .. ":" .. math.round(c[3])
								table.insert(queue, { i, j, h })
							end
						end
					end
				end
			end
		end
		return seen, from2
	end
	local s = M.spots
	local function reached(seen: any, p: { number }, y: number?): boolean
		local want = y or (p :: any).y or land.floor(p[1], p[2])
		for di = -2, 2 do
			for dj = -2, 2 do
				local i, j = math.round(p[1] / G) + di, math.round(p[2] / G) + dj
				for _, h in at(i, j) do
					if math.abs(h - want) <= 8 and seen[i .. ":" .. j .. ":" .. math.round(h)] then
						return true
					end
				end
			end
		end
		return false
	end
	-- (from the end of the pier's path: the pier itself is a prop)
	local first = land.paths[1].nodes[1]
	local function sealed(open: boolean): (number, number, number) -> boolean
		return function(x, z, h)
			if open then
				return false
			end
			if x == 0 and z == 0 and h == 0 then
				return nil :: any -- (asked: do the seals stand)
			end
			for _, p in M.seals do
				local cf = roblox.CFrame.new(p.at[1], p.at[2] + p.size.Y * 0.4, p.at[3]) * roblox.CFrame.Angles(0, p.turn or 0, 0)
				local q = cf:PointToObjectSpace(V3.new(x, h + 3, z))
				if math.abs(q.X) <= p.size.X / 2 + 4 and math.abs(q.Y) <= p.size.Y / 2 + 4 and math.abs(q.Z) <= p.size.Z / 2 + 4.1 then
					return true
				end
			end
			return false
		end
	end
	local shut, trail = walk({ first[1], first[3] }, first[2], sealed(false))
	local open = walk({ first[1], first[3] }, first[2], sealed(true))
	local function each(list: any): { any }
		if list == nil then
			return {}
		end
		return if type(list[1]) == "number" then { list } else list
	end
	local late = { gate = false, nursery = true, comb = true, hall = true, bossFrom = true, crater = true, vent = true, peak = id == "jeju" }
	for name, list in s do
		if name == "land" or name == "boat" or name == "vent" or name == "runner" then
			continue
		end
		local bad = {}
		for k, p in each(list) do
			local inLate = late[name] or (name == "front" and k == "queen") or (name == "chests" and id == "jeju" and k == 5)
			if not reached(if inLate then open else shut, p) then
				table.insert(bad, string.format("%s (%d, %d) at %d", tostring(k), p[1], p[2], land.floor(p[1], p[2])))
			end
		end
		check(#bad == 0, string.format("%s: every one can be walked to%s", name, if late[name] then " once the way is open" else ""), table.concat(bad, "; "))
	end
	local boss = s.hall or s.crater
	local leak = ""
	if reached(shut, boss) then
		for key in shut do
			local p = string.split(key, ":")
			if math.abs(tonumber(p[1]) * G - boss[1]) < 16 and math.abs(tonumber(p[2]) * G - boss[2]) < 16 and math.abs(tonumber(p[3]) - land.floor(boss[1], boss[2])) < 4 then
				local k, n = key, 0
				while k and n < 26 do
					leak ..= k .. " < "
					k = trail[k]
					n += 1
				end
				break
			end
		end
	end
	check(not reached(shut, boss), "the boss's arena can't be reached while the seals stand", leak)
	-- how long it takes: the camp to every place, on foot, at a new Hunter's sprint (18 x 1.48 studs a
	-- second; every rank after that is faster)
	do
		local SPRINT = 18 * 1.48
		local function far(from: { number }, y: number, open2: boolean): { [string]: number }
			local dist, buckets, top = {}, {}, 0
			local function push(i, j, h, d)
				local key = i .. ":" .. j .. ":" .. math.round(h)
				if (dist[key] or math.huge) > d then
					dist[key] = d
					local b = math.floor(d / 4)
					buckets[b] = buckets[b] or {}
					table.insert(buckets[b], { i, j, h, d, key })
					top = math.max(top, b)
				end
			end
			push(math.round(from[1] / G), math.round(from[2] / G), y, 0)
			local b = 0
			local stop = sealed(open2)
			while b <= top do
				local list = buckets[b]
				local n = 1
				while list and n <= #list do
					local c = list[n]
					n += 1
					if dist[c[5]] == c[4] then
						for di = -1, 1 do
							for dj = -1, 1 do
								local i, j = c[1] + di, c[2] + dj
								if (di ~= 0 or dj ~= 0) and math.abs(i * G) < M.half[1] + 40 and math.abs(j * G) < M.half[2] + 40 then
									for _, h in at(i, j) do
										local up = h - c[3]
										local roof = land.ceiling(i * G, j * G)
										if up <= STEP and not stop(i * G, j * G, h) and not (roof and h < roof - 1 and c[3] > roof - 5) then
											-- (a jump up a ledge costs a moment; wading is slow)
											push(i, j, h, c[4] + G * (if di ~= 0 and dj ~= 0 then 1.414 else 1) * (if h < 0 then 1.6 else 1) + (if up > 3 then 10 else 0))
										end
									end
								end
							end
						end
					end
				end
				b += 1
			end
			return dist
		end
		local function to(dist: any, p: { number }): number
			local want = (p :: any).y or land.floor(p[1], p[2])
			local best = math.huge
			for di = -2, 2 do
				for dj = -2, 2 do
					local i, j = math.round(p[1] / G) + di, math.round(p[2] / G) + dj
					for _, h in at(i, j) do
						if math.abs(h - want) <= 8 then
							best = math.min(best, dist[i .. ":" .. j .. ":" .. math.round(h)] or math.huge)
						end
					end
				end
			end
			return best / SPRINT
		end
		local camp = far(s.camp, land.floor(s.camp[1], s.camp[2]), false)
		local worst, where = 0, ""
		for _, name in { "statues", "stones", "people", "light", "broods", "eggs", "relay", "wreck", "packs", "gate" } do
			for k, p in each(s[name]) do
				local foot = to(camp, p)
				if foot > worst then
					worst, where = foot, name .. " " .. k
				end
			end
		end
		check(worst <= 90, string.format("the furthest task is %.0f s from the camp at an E-rank's sprint: %s", worst, where))
	end
	-- patrols: every leg is walkable, end to end
	local broken = {}
	for r, round in M.rounds do
		for k, p in round do
			if not reached(shut, p) and not reached(open, p) then
				table.insert(broken, r .. "." .. k)
			end
		end
	end
	check(#broken == 0, "the patrols' rounds are all on ground they can walk", table.concat(broken, ", "))
	-- the arena is flat for its fight
	local base = land.floor(boss[1], boss[2])
	local flat, all = 0, 0
	for a = 0, 23 do
		for r = 10, if id == "jeju" then 84 else 92, 12 do
			all += 1
			local y = land.floor(boss[1] + math.cos(a / 24 * math.pi * 2) * r, boss[2] + math.sin(a / 24 * math.pi * 2) * r)
			flat += if math.abs(y - base) <= 2.5 then 1 else 0
		end
	end
	check(flat / all > 0.85, string.format("the boss's arena is flat (%d%%)", flat / all * 100))
	-- how much of the island you can get to before the finale
	local n = 0
	for _ in shut do
		n += 1
	end
	check(n * G * G > land.area * 0.6, string.format("most of the ground can be reached on foot (%.0f%%)", n * G * G / land.area * 100))
	root:Destroy()
end
print(if failures == 0 then "island_ground_check: all ok" else "island_ground_check: " .. failures .. " FAILED")
if failures > 0 then
	process.exit(1)
end
