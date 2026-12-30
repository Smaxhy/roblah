--[[
	THE GROUND OF THE ARC ISLANDS (server/HunterLive/SaltwindIsland, Jeju over IslandLand), built
	headless on real Roblox instance types.
		lune run tests/island_ground_check
	  1. the budget: parts, lights, sizes; everything anchored; the ground three times what it was. An
	     island is streamed: what counts for a phone is what is always there (its outline and its sea)
	     and what stands within the streaming circle of wherever a Hunter is, not the whole of it
	  2. every place the operation uses can be walked to from the pier (steps a Hunter can jump)
	  3. what must stay shut until the finale is shut: no way into the hall but the seals
	  4. every point is on dry, open ground; patrols can walk their rounds; the bosses' arenas are flat
	  5. an island's own basin (the drowned town): no gap round its water, a bed under whoever wades
	     there, and streets nobody is stuck in once the tide is out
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
	warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
-- (the World kit is there, as in the game and in island_seat_check: a prop is its model then, not a heap of blocks.
-- Without it this counted 130 parts that no server ever builds)
Loader.globals.game = { GetService = function(_, name)
	return if name == "ReplicatedStorage" then { WaitForChild = function()
		return shared
	end } else {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Land = Loader.require(server.HunterLive.IslandLand)

-- (what the islands were before the arcs: studs squared you could stand on, and their parts)
local BEFORE = { saltwind = { area = 0.63e6, parts = 426 }, jeju = { area = 1.03e6, parts = 2159 }, kettlehorn = { area = 1.03e6, parts = 2159 } } -- (Kettlehorn never had a smaller one: measured by Jeju)
-- (all of it; what is always there; the densest circle of 512 studs, the place's streaming radius)
-- (all; always there, the grass and sand banks on Saltwind's steps with them; more around anybody: the
-- last two together are what a phone holds, 7500 on both)
local BUDGET = { saltwind = { 13780, 4800, 2700 }, jeju = { 8200, 4600, 2900 }, kettlehorn = { 8200, 4600, 2900 } }
-- (what can only be reached once a seal is down, beside the list every island has)
local LATE = { kettlehorn = { hearts = true, drum = true } }
local ALWAYS = { Land = true, Cliffs = true, Sea = true, Offing = true, Horizon = true, Reef = true, Peak = true, Crater = true, Tide = true, Banks = true }
local STEP = 7.5 -- the lowest rank's jump clears this much

local ONLY = process.args[1]
for _, spec in { { "saltwind", "SaltwindIsland" }, { "jeju", "Jeju" }, { "kettlehorn", "Kettlehorn" } } do
	local id = spec[1]
	if ONLY and ONLY ~= id then
		continue
	end
	local M = Loader.require(server.HunterLive[spec[2]])
	print(string.upper(id))
	local land = M.land()
	local root = I.new("Model")
	local breaths = 0
	local B = Land.builder(root, V3.new(0, 0, 0), function()
		breaths += 1
	end)
	M.build(B)
	local count, lights, solid, loose, huge, streams = 0, 0, 0, 0, 0, 0
	local always, near = 0, {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
			if ALWAYS[(d.Parent :: any).Name] then
				always += 1
			else
				table.insert(near, d.CFrame.Position)
			end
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
	check(count <= BUDGET[id][1], string.format("within the budget of %d parts", BUDGET[id][1]), count)
	do
		local worst, where = 0, ""
		for _, p in land.paths do
			for _, n in p.nodes do
				local c = 0
				for _, q in near do
					if (q.X - n[1]) ^ 2 + (q.Z - n[3]) ^ 2 < 512 ^ 2 then
						c += 1
					end
				end
				if c > worst then
					worst, where = c, p.id
				end
			end
		end
		check(always <= BUDGET[id][2] and worst <= BUDGET[id][3], string.format("a phone holds it: %d parts always there, and at most %d more around anybody (%s)", always, worst, where))
	end
	check(lights <= 24 and streams <= 4, "few real lights and emitters", lights)
	check(loose == 0 and huge == 0, "all anchored, none too big for the engine", loose .. " loose, " .. huge .. " too big")
	check(breaths >= count, "the build can stop for breath at every single part, and while it measures the ground", breaths)
	check(land.area >= BEFORE[id].area * 2.8, string.format("about three times the ground it had (%.1fx)", land.area / BEFORE[id].area))
	check(land.peak >= 210, "a mountain you see from the boat", land.peak)

	-- ── walking it ──
	local G = 8
	local full = true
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
		-- (the basin: with the tide in, its bed; with the tide out, the ground under it)
		local pool = M.lagoon
		if top < -3 and land.isLand(x, z) and full and pool and x > pool[1] and x < pool[3] and z > pool[2] and z < pool[4] then
			return { -4 }
		end
		if not paved and land.isLand(x, z) and top > -20 then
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
	-- 5. THE BASIN
	if M.lagoon then
		local q = M.lagoon
		local gap, wet = {}, 0
		for t = 0, 1, 0.02 do
			for _, e in { { q[1] + (q[3] - q[1]) * t, q[2] }, { q[1] + (q[3] - q[1]) * t, q[4] }, { q[1], q[2] + (q[4] - q[2]) * t }, { q[3], q[2] + (q[4] - q[2]) * t } } do
				if land.ledge(e[1], e[2]) < 1 then
					table.insert(gap, string.format("%d, %d", e[1], e[2]))
				end
			end
		end
		local out = {}
		for x = -M.half[1] + 14, M.half[1] - 14, 14 do
			for z = -M.half[2] + 14, M.half[2] - 14, 14 do
				if land.isLand(x, z) and land.ledge(x, z) < -3 and not land.roofed(x, z) then
					wet += 1
					if x < q[1] or x > q[3] or z < q[2] or z > q[4] then
						table.insert(out, x .. ", " .. z)
					end
				end
			end
		end
		check(#gap == 0 and #out == 0 and wet > 200, "the basin's water ends under dry land on every side", table.concat(gap, "; ") .. " / " .. table.concat(out, "; "))
		-- (every street down there leads out again)
		full = false
		local lost, seen2 = {}, {}
		for _, n in { { -470, 664 }, { -300, 700 }, { -640, 560 }, { -470, 500 }, { -470, 830 } } do
			local y = land.floor(n[1], n[2])
			seen2 = walk({ n[1], n[2] }, y)
			local home = false
			for key in seen2 do
				local k = string.split(key, ":")
				if math.abs(tonumber(k[1]) * G - first[1]) < 20 and math.abs(tonumber(k[2]) * G - first[3]) < 20 then
					home = true
				end
			end
			if y > -5 or not home then
				table.insert(lost, n[1] .. ", " .. n[2] .. " at " .. y)
			end
		end
		check(#lost == 0, "with the tide out nobody is stuck on the lagoon's floor", table.concat(lost, "; "))
		full = true
		table.clear(cache)
		-- the tide goes down and is gone
		M.drain(root, 0.5)
		local t = root:FindFirstChild("Tide")
		local sheet = t and t:FindFirstChild("Tide")
		-- (it goes EBB down: deeper than it did, or the old town's street would stand under water while people are carried out)
		check(sheet and math.abs(sheet.CFrame.Position.Y - (sheet:GetAttribute("Full") - M.EBB / 2)) < 0.1 and M.EBB > 13, "half way out, the water stands half as deep", sheet and sheet.CFrame.Position.Y)
		M.drain(root, 1)
		check(t and #t:GetChildren() == 0, "and then it is gone, and its bed with it", t and #t:GetChildren())
	end
	local shut, trail = walk({ first[1], first[3] }, first[2], sealed(false))
	local open = walk({ first[1], first[3] }, first[2], sealed(true))
	local function each(list: any): { any }
		if list == nil then
			return {}
		end
		return if type(list[1]) == "number" then { list } else list
	end
	local late = { gate = false, nursery = true, comb = true, well = true, lake = true, hall = true, bossFrom = true, crater = true, vent = true, peak = id ~= "saltwind" }
	for name in LATE[id] or {} do
		late[name] = true
	end
	for name, list in s do
		if name == "land" or name == "boat" or name == "vent" or name == "runner" or name == "crossing" then
			continue
		end
		local bad = {}
		for k, p in each(list) do
			local inLate = late[name] or (name == "front" and (k == "queen" or late.hearts)) or (name == "chests" and id ~= "saltwind" and k == 5)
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
		local function far(froms: { any }, open2: boolean): { [string]: number }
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
			for _, from in froms do
				push(math.round(from[1] / G), math.round(from[2] / G), land.floor(from[1], from[2]), 0)
			end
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
		-- (from the camp, or from where the relief runner can put you down)
		local froms = { s.camp }
		for _, p in s.posts or {} do
			table.insert(froms, p)
		end
		local dist = far(froms, false)
		local worst, where = 0, ""
		for _, name in { "statues", "stones", "people", "light", "broods", "eggs", "relay", "wreck", "packs", "gate", "station", "gauges", "valves", "pilot", "nests" } do
			for k, p in each(s[name]) do
				local foot = to(dist, p)
				if foot > worst then
					worst, where = foot, name .. " " .. k
				end
			end
		end
		check(worst <= if s.posts then 45 else 90, string.format("the furthest task is %.0f s from %s at an E-rank's sprint: %s", worst, if s.posts then "a runner's post" else "the camp", where))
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
	-- (Old Bellows is fought on stones that stand in a lake of lava, not on a round floor: every point of every one
	-- of them must lie on one level, not only most; how they move is tests/island_lava_check)
	local Lava = if id == "kettlehorn" then require("../src/shared/Games/BitLeveling/LavaRules") else nil
	if Lava then
		local stones, off = 0, 0
		for _, q in Lava.HEXES do
			if q.kind == "floor" then
				stones += 1
				for a = 0, 5 do
					for _, r in { 0, 6, 11 } do
						local y = land.floor(q.x + math.cos(a / 6 * math.pi * 2) * r, q.z + math.sin(a / 6 * math.pi * 2) * r)
						off += if math.abs(y - base) <= 0.5 then 0 else 1
					end
				end
			end
		end
		check(stones >= 16 and off == 0, string.format("the %d stones of the boss's arena lie on one level", stones), off)
		-- (between two that touch there is no gap to fall into: across every seam you walk on)
		local seams, open = 0, {}
		for a, q in Lava.HEXES do
			for b, o in Lava.HEXES do
				if b > a and q.kind == "floor" and o.kind == "floor" and math.abs(math.sqrt((q.x - o.x) ^ 2 + (q.z - o.z) ^ 2) - Lava.HEX.w) < 1 then
					seams += 1
					for u = 0.3, 0.7, 0.02 do
						for w = -6, 6, 3 do
							local x, z = q.x + (o.x - q.x) * u + (o.z - q.z) / Lava.HEX.w * w, q.z + (o.z - q.z) * u - (o.x - q.x) / Lava.HEX.w * w
							if math.abs(land.floor(x, z) - base) > 0.5 then
								open[a .. "-" .. b] = true
							end
						end
					end
				end
			end
		end
		check(seams >= 30 and next(open) == nil, string.format("nobody falls between them: %d seams, all closed", seams), next(open))
		-- (and whoever steps off into the lake gets out again on their own feet once he sleeps and nothing burns: from
		-- anywhere on its bed to a broken piece, from there onto the stone it leans on)
		local stuck, wet = {}, 0
		for x = -152, 152, 16 do
			for z = -280, -52, 16 do
				local y = land.ledge(x, z)
				if y < 246 and Lava.within(Lava.BY.kettle, x, z) > 0 then
					wet += 1
					local seen, out = walk({ x, z }, y), false
					for _, q in Lava.STEPS do
						local beside = false
						for di = -1, 1 do
							for dj = -1, 1 do
								local i, j = math.round(q[1] / G) + di, math.round(q[2] / G) + dj
								for _, h in at(i, j) do
									beside = beside or (h < 246 and seen[i .. ":" .. j .. ":" .. math.round(h)] == true)
								end
							end
						end
						out = out or beside
					end
					if not out then
						table.insert(stuck, x .. "," .. z)
					end
				end
			end
		end
		local bad = {}
		for k, q in Lava.STEPS do
			local part, touch = nil, false
			for _, p in root:GetDescendants() do
				if p.Name == "KettleStep" and math.abs(p.CFrame.Position.X - q[1]) < 1 and math.abs(p.CFrame.Position.Z - q[2]) < 1 then
					part = p
				end
			end
			local top = part and part.CFrame.Position.Y + part.Size.Y / 2
			-- (its middle is on no stone, and four studs further in there is one)
			for _, o in Lava.HEXES do
				local d = math.sqrt((o.x - q[1]) ^ 2 + (o.z - q[2]) ^ 2)
				touch = touch or (o.kind == "floor" and d > 15 and d < 15 + math.min(part and part.Size.X or 0, part and part.Size.Z or 0) / 2)
			end
			if not part or not part.CanCollide or top - Lava.BY.kettle.bed > STEP or base - top > STEP or not touch then
				table.insert(bad, tostring(k))
			end
		end
		check(#bad == 0, "and six broken pieces, each half the way up to the stone it leans on", table.concat(bad, " "))
		check(wet > 10 and #stuck == 0, string.format("the lake's bed has a way out from everywhere (%d places)", wet), #stuck .. ": " .. table.concat(stuck, " ", 1, math.min(8, #stuck)))
	end
	for a = 0, if Lava then -1 else 23 do
		for r = 10, if id == "saltwind" then 92 else 84, 12 do
			all += 1
			local y = land.floor(boss[1] + math.cos(a / 24 * math.pi * 2) * r, boss[2] + math.sin(a / 24 * math.pi * 2) * r)
			flat += if math.abs(y - base) <= 2.5 then 1 else 0
		end
	end
	if not Lava then
		check(flat / all > 0.85, string.format("the boss's arena is flat (%d%%)", flat / all * 100))
	end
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
