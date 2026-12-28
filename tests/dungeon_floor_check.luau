--[[
	NO HOLES IN THE FLOOR (server/HunterLive/DungeonBuilder), measured a stud at a time.
		lune run tests/dungeon_floor_check                      every kind of place, every layout, two seeds
		lune run tests/dungeon_floor_check only <kind> [layout]
		lune run tests/dungeon_floor_check part 1 4 [wide]      a quarter of the kinds
	A walker sets out from the way in and goes everywhere a body can: a stud at a time, up to JUMP
	higher, wherever there is head room, over floors, stairs, ramps, bridges, ledges and rubble, with
	every door open (and, in a shaft, first with its hatches shut, then with them open). Every stud
	of ground it can step onto must have something solid under it: a stud with nothing (or only the
	unseen catch under a chasm) is a HOLE, unless a chasm is meant to be there and says so
	(room.chasms, or a pit: room.pits, server/HunterLive/DungeonDrops. Its rim is then checked for being
	plain to see: the last ground before it has a part with the Rim attribute in it or on it).
	Also: a room nobody could walk to is a fail (the walker found no way in), so is a foe, a chest or the
	way out standing where nobody gets to, and so is a floor that
	isn't anchored or can't be stood on.
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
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

local ONE = process.args[1] == "only"
local PART, OF = if process.args[1] == "part" then tonumber(process.args[2]) or 1 else 1, if process.args[1] == "part" then tonumber(process.args[3]) or 1 else 1
local LOOK = table.find(process.args, "look") ~= nil
-- (wide: the layouts with doors in their side walls, in every kind of place, three times over)
local WIDE = if table.find(process.args, "wide") then { "maze", "loop", "hub", "branch", "field" } else nil
local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then ": " .. detail else ""))
	if not ok then
		failures += 1
	end
end

local HOP = 13 -- (the first stud past a gap of twelve: DungeonBuilder's islands are eight to twelve apart)
local JUMP, HEAD = 7, 4.6 -- (what a body can get onto; the room it needs to stand)
local KEY = 8192
local Wedge = "WedgePart"

-- everything solid, as columns: cols[ix * KEY + iz] = { { top, bottom, part }, ... }
local function columns(model: any, open: boolean): any
	local cols, big = {}, {}
	for _, d in model:GetDescendants() do
		if not (d:IsA("BasePart") and d.CanCollide) or d:GetAttribute("Door") == true or (open and d.Name == "Hatch") then
			continue
		end
		local cf, half = d.CFrame, d.Size / 2
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local ex = math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z
		local ez = math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z
		local p = cf.Position
		local flat = math.abs(u.Y) > 0.9999 and (math.abs(r.X) > 0.9999 or math.abs(r.Z) > 0.9999)
		local wedge = d.ClassName == Wedge
		local x0, x1 = math.ceil(p.X - ex - 0.5 - 1e-3), math.floor(p.X + ex - 0.5 + 1e-3)
		local z0, z1 = math.ceil(p.Z - ez - 0.5 - 1e-3), math.floor(p.Z + ez - 0.5 + 1e-3)
		if flat and not wedge and (x1 - x0) * (z1 - z0) > 300 then
			-- (a great slab: by its own edges, 16 studs of it at a time)
			local e = { p.Y + half.Y, p.Y - half.Y, d, x0, x1, z0, z1 }
			for bx = x0 // 16, x1 // 16 do
				for bz = z0 // 16, z1 // 16 do
					local k = bx * KEY + bz
					local l = big[k]
					if not l then
						l = {}
						big[k] = l
					end
					table.insert(l, e)
				end
			end
			continue
		end
		for ix = x0, x1 do
			for iz = z0, z1 do
				local top, bot
				if flat and not wedge then
					top, bot = p.Y + half.Y, p.Y - half.Y
				else
					-- (the upright through the middle of this stud, in the part's own space)
					local o = cf:PointToObjectSpace(Vector3.new(ix + 0.5, p.Y, iz + 0.5))
					local dir = cf:VectorToObjectSpace(Vector3.new(0, 1, 0))
					local a, b = -math.huge, math.huge
					local function slab(oo: number, dd: number, h: number)
						if math.abs(dd) < 1e-9 then
							if math.abs(oo) > h + 1e-3 then
								a, b = 1, 0
							end
						else
							local t1, t2 = (-h - oo) / dd, (h - oo) / dd
							a, b = math.max(a, math.min(t1, t2)), math.min(b, math.max(t1, t2))
						end
					end
					slab(o.X, dir.X, half.X)
					slab(o.Y, dir.Y, half.Y)
					slab(o.Z, dir.Z, half.Z)
					if wedge and a <= b then
						-- (solid under the slope from its low front (-Z) to its high back (+Z))
						local n = Vector3.new(0, half.Z, -half.Y)
						local at0 = o:Dot(n)
						local dd = dir:Dot(n)
						if math.abs(dd) < 1e-9 then
							if at0 > 1e-3 then
								a, b = 1, 0
							end
						elseif dd > 0 then
							b = math.min(b, -at0 / dd)
						else
							a = math.max(a, -at0 / dd)
						end
					end
					if a > b then
						continue
					end
					top, bot = p.Y + b, p.Y + a
				end
				local k = ix * KEY + iz
				local c = cols[k]
				if not c then
					c = {}
					cols[k] = c
				end
				table.insert(c, { top, bot, d })
			end
		end
	end
	local scratch = {}
	return function(x: number, z: number): any
		local c, l = cols[x * KEY + z], big[(x // 16) * KEY + z // 16]
		if not l then
			return c
		end
		table.clear(scratch)
		for _, e in l do
			if x >= e[4] and x <= e[5] and z >= e[6] and z <= e[7] then
				table.insert(scratch, e)
			end
		end
		for _, e in c or {} do
			table.insert(scratch, e)
		end
		return if #scratch > 0 then scratch else nil
	end
end

-- where a body coming at height y can go in this column: the top it stands on; "wall"; or nil (nothing there)
local function stand(c: any, y: number): (any, any)
	if not c then
		return nil
	end
	local best, on, wall = nil, nil, false
	for _, s in c do
		local top = s[1]
		if top <= y + JUMP then
			if best == nil or top > best then
				-- (head room over it)
				local free = true
				for _, o in c do
					if o ~= s and o[2] < top + HEAD and o[1] > top + 0.05 then
						free = false
						break
					end
				end
				if free then
					best, on = top, s[3]
				else
					wall = wall or top > y - 1
				end
			end
		elseif s[2] < y + HEAD then
			wall = true -- (it stands across the way, too high to get onto)
		end
	end
	if wall and (best == nil or best < y - 3) then
		return "wall"
	end
	return best, on
end

local TIMES = { 0, 0, 0 }
local function walk(layout: any, plan: any, open: boolean, tag: string): { string }
	local c0 = os.clock()
	local cols = columns(layout.model, open)
	TIMES[2] += os.clock() - c0
	local out, seen = {}, {}
	-- (a rim that only lies on the floor: which studs it covers)
	local rims = {}
	for _, d in layout.model:GetDescendants() do
		if d:IsA("BasePart") and not d.CanCollide and d:GetAttribute("Rim") == true then
			local p, h = d.CFrame.Position, d.Size / 2
			for ix = math.ceil(p.X - h.X - 0.501), math.floor(p.X + h.X - 0.499) do
				for iz = math.ceil(p.Z - h.Z - 0.501), math.floor(p.Z + h.Z - 0.499) do
					rims[ix * KEY + iz] = true
				end
			end
		end
	end
	local e = layout.entry.Position
	local queue = { { math.floor(e.X), math.floor(e.Z), e.Y } }
	local y0 = stand(cols(queue[1][1], queue[1][2]), e.Y)
	if type(y0) ~= "number" then
		return { "nothing under the way in" }
	end
	queue[1][3] = y0
	local function where(x: number, z: number, y: number): string
		local best, bestD = nil, math.huge
		for i, room in layout.rooms do
			for _, L in { room, room.alt or room } do
				local dx = math.max(math.abs(x - L.center.X) - L.size.X / 2, 0)
				local dz = math.max(math.abs(z - L.center.Z) - L.size.Y / 2, 0)
				local d = dx + dz + math.abs(y - L.floorY) * 0.5
				if d < bestD then
					best, bestD = string.format("room %d (%s, %.0f x %.0f): %.0f across, %.0f in", i, tostring(L.shape or L.kind), L.size.X, L.size.Y, x - L.center.X, L.center.Z + L.size.Y / 2 - z), d
				end
			end
		end
		return tostring(best)
	end
	local head, tail = 1, 1
	local function mark(x: number, z: number, y: number): boolean
		local k = x * KEY + z
		local s = seen[k]
		if not s then
			seen[k] = { y }
			return true
		end
		for _, v in s do
			if math.abs(v - y) < 2.5 then
				return false
			end
		end
		table.insert(s, y)
		return true
	end
	mark(queue[1][1], queue[1][2], y0)
	local holes, first = 0, {}
	local from = {} -- (only one Gate at a time: `only`)
	local holeSeen = {}
	while head <= tail do
		local q = queue[head]
		queue[head] = false
		head += 1
		local x, z, y = q[1], q[2], q[3]
		for d = 1, 4 do
			local nx = x + (if d == 1 then 1 elseif d == 2 then -1 else 0)
			local nz = z + (if d == 3 then 1 elseif d == 4 then -1 else 0)
			local been = seen[nx * KEY + nz]
			if been then
				local done = false
				for _, v in been do
					done = done or math.abs(v - y) < 1.2
				end
				if done then
					continue
				end
			end
			local s, on = stand(cols(nx, nz), y)
			if s == "wall" then
				continue
			end
			if s == nil or (on and on:GetAttribute("Catch")) then
				local k = nx * KEY + nz
				-- (over a drop that is meant, a jump: as far as an E-rank clears at a run, and level with it)
				for h = 3, HOP do
					local jx, jz = x + (nx - x) * h, z + (nz - z) * h
					local t, onto = stand(cols(jx, jz), y)
					if t == "wall" then
						break
					elseif t and not onto:GetAttribute("Catch") then
						if t < y + 3 and t > y - 5 and mark(jx, jz, t) then
							tail += 1
							queue[tail] = { jx, jz, t }
						end
						break
					end
				end
				if not holeSeen[k] then
					holeSeen[k] = true
					local meant = false
					for _, room in layout.rooms do
						for _, L in { room, room.alt or room } do
							for _, list in { L.chasms or {}, L.pits or {} } do
								for _, h in list do
									if math.abs(y - L.floorY) < 12 and nx + 0.5 >= h.x0 - 1 and nx + 0.5 <= h.x1 + 1 and nz + 0.5 >= h.z0 - 1 and nz + 0.5 <= h.z1 + 1 then
										meant = true
									end
								end
							end
						end
					end
					if meant then
						-- (a drop that is meant is seen: the last ground before it is its pale rim, or a railed bridge)
						local seenRim, last = rims[x * KEY + z] == true, nil
						for _, o in cols(x, z) or {} do
							last = o[3]
							seenRim = seenRim or last:GetAttribute("Rim") == true or last:GetAttribute("Bridge") == true
						end
						if not seenRim and not first.plain then
							first.plain = true
							table.insert(out, "a drop with no rim, from " .. tostring(last) .. " in " .. where(nx, nz, y))
						end
					else
						holes += 1
						local w = where(nx, nz, y) .. string.format(", from %.0f above its floor", y - (tonumber(string.match(tostring(layout.rooms[1].floorY), "%-?%d+")) or 0))
						if ONE and not first[string.match(w, "^room %d+") or w] then
							-- (how it got out there: the last dozen steps)
							local path, k = {}, x * KEY + z
							for _ = 1, 14 do
								local f = from[k]
								if not f then
									break
								end
								table.insert(path, string.format("%s@%.0f,%.0f,%.0f", f[3], f[1], f[4] - layout.rooms[1].floorY, f[2]))
								k = f[1] * KEY + f[2]
							end
							print("        way out: " .. table.concat(path, " < "))
						end
						local kind = string.match(w, "^room %d+") or w
						if not first[kind] then
							first[kind] = true
							table.insert(out, w)
						end
					end
				end
				continue
			end
			if s > y + 2 then
				-- (a jump up: there must be room over the head it starts from, too)
				local free = true
				for _, o in cols(x, z) or {} do
					free = free and not (o[2] > y + 0.5 and o[2] < s + HEAD)
				end
				if not free then
					continue
				end
			end
			if mark(nx, nz, s) then
				if ONE and not from[nx * KEY + nz] then
					from[nx * KEY + nz] = { x, z, on and on.Name or "?", y }
				end
				tail += 1
				queue[tail] = { nx, nz, s }
			end
		end
	end
	if holes > 0 then
		out[1] = string.format("%d studs of hole, %s", holes, out[1])
	end
	-- (every room was walked into)
	for i, room in layout.rooms do
		for _, L in { room, room.alt or room } do
			local ok = false
			for _, p in L.spawns or {} do
				local s = seen[math.floor(p.X) * KEY + math.floor(p.Z)]
				for _, v in s or {} do
					ok = ok or math.abs(v - L.floorY) < 3
				end
				if ok then
					break
				end
			end
			if not ok and ONE and L.enterFrom == nil and LOOK then
				-- (what stands in its way in: every solid between the knee and the head, in the opening)
				local n = L.nearCF
				for _, d in layout.model:GetDescendants() do
					if d:IsA("BasePart") and d.CanCollide and not d:GetAttribute("Floor") and not d:GetAttribute("Door") then
						local o = n:PointToObjectSpace(d.CFrame.Position)
						if math.abs(o.X) < 14 and math.abs(o.Z) < 14 and math.abs(o.Y) < 14 and d.Name ~= "DoorFrame" then
							print("        by its way in: " .. d.Name .. " " .. tostring(d.Size) .. " at " .. tostring(o))
						end
					end
				end
			end
			if not ok and (open or not layout.kind or layout.kind ~= "shaft" or i == 1) then
				table.insert(out, "nobody can walk into room " .. i)
				break
			end
		end
	end
	-- (what you go there for: every foe where it is born, every chest, whoever is caged, the way out)
	if open or layout.kind ~= "shaft" then
		local function near(p: any, floorY: number, r: number): boolean
			for dx = -r, r do
				for dz = -r, r do
					for _, v in seen[(math.floor(p.X) + dx) * KEY + math.floor(p.Z) + dz] or {} do
						if math.abs(v - floorY) < 4.5 then
							return true
						end
					end
				end
			end
			return false
		end
		for i, room in layout.rooms do
			for _, L in { room, room.alt or room } do
				local spots: { any } = {}
				for _, p in L.spawns or {} do
					table.insert(spots, { p, "a foe is born", 1 })
				end
				if L.bossSpot then
					local n = L.near or (L.center + Vector3.new(0, 0, L.size.Y / 2))
					table.insert(spots, { L.bossSpot, "the boss's hoard", 5 })
					table.insert(spots, { L.bossSpot + Vector3.new(0, 0, 12), "a rare hoard", 5 })
					table.insert(spots, { L.center:Lerp(Vector3.new(n.X, L.center.Y, n.Z), 0.45), "the way out", 2 })
				elseif L.midSpot then
					table.insert(spots, { L.midSpot + Vector3.new(0, 0, 8), "the mid-boss's chest", 5 })
				elseif L.chestSpots then
					for _, p in L.chestSpots do
						table.insert(spots, { p, "a hoard's chest", 5 })
					end
				else
					table.insert(spots, { L.center + Vector3.new(0, 0, 6), "a hall's chest", if L.islands then 2 else 5 })
				end
				for _, a in L.annexes or {} do
					if a.chestSpot then
						table.insert(spots, { a.chestSpot, "a dead end's chest", 5, a.floorY })
					end
				end
				local said = {}
				for _, q in spots do
					if not said[q[2]] and not near(q[1], q[4] or L.floorY, q[3]) then
						said[q[2]] = true
						table.insert(out, string.format("nobody gets to where %s is in room %d (%s%s, %.0f x %.0f): %.0f across, %.0f in", q[2], i, tostring(L.shape or L.kind), if L.ground then ", " .. L.ground else "", L.size.X, L.size.Y, q[1].X - L.center.X, L.center.Z + L.size.Y / 2 - q[1].Z))
					end
				end
			end
		end
	end
	return out
end

local LAYOUTS = { "linear", "branch", "descent", "climb", "arena", "maze", "gauntlet", "islands", "rush", "hub", "loop", "field", "shaft", "double" }
local total = 0
for kth, t in Types.list or Types.kinds or {} do
	local id = t.id
	if ONE and id ~= process.args[2] or not ONE and kth % OF ~= PART % OF then
		continue
	end
	local bad, builds, t0 = {}, 0, os.clock()
	for li, lay in LAYOUTS do
		if ONE and process.args[3] and process.args[3] ~= "look" and process.args[3] ~= lay then
			continue
		end
		if WIDE then
			if not table.find(WIDE, lay) then
				continue
			end
		elseif not ONE and not table.find(t.layouts, lay) and (kth + li) % 9 ~= 0 then
			continue -- (its own layouts, and one in nine of the others)
		end
		for try = 1, if ONE or WIDE then 3 else 1 do
			local rank = (kth + li + try * 2) % 6 + 1
			if lay == "rush" then
				rank = 5 + (kth + try) % 2
			elseif (lay == "loop" or lay == "islands") and rank == 1 then
				rank = 2
			end
			local kind = if lay == "double" then "double" else "raid"
			local plan = DB.plan({ rank = rank, kind = kind, seed = 11 + kth * 13 + li * 7 + try * 101, theme = id, layout = if lay == "double" then nil else lay, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = Types.bossFor(id, rank, false) or "orc_warlord" } } })
			local parent = I.new("Folder")
			local b0 = os.clock()
			local ok, layout = pcall(DB.build, { theme = id, rank = rank, seed = 5 + rank + kth * 3 + try * 17, origin = Vector3.new(0, -900, 0), parent = parent, stages = plan })
			builds += 1
			TIMES[1] += os.clock() - b0
			local tag = string.format("%s rank %d", lay, rank)
			if not ok then
				table.insert(bad, tag .. ": " .. tostring(layout))
				continue
			end
			for _, open in if (layout.kind or "linear") == "shaft" then { false, true } else { false } do
				for _, w in walk(layout, plan, open, tag) do
					table.insert(bad, tag .. (if open then " (hatches open)" else "") .. ": " .. w)
				end
			end
			for _, d in layout.model:GetDescendants() do
				if d:IsA("BasePart") and d:GetAttribute("Floor") and not (d.CanCollide and d.Anchored) then
					table.insert(bad, tag .. ": a floor that can't be stood on: " .. d.Name)
				end
			end
			parent:Destroy()
		end
	end
	total += builds
	check(#bad == 0, string.format("%-12s %d Gates, no hole in any floor (%.0f s)", id, builds, os.clock() - t0), table.concat(bad, "\n          ", 1, math.min(#bad, if ONE then 60 else 8)))
end
if LOOK then
	print(string.format("built %.1f s, columns %.1f s", TIMES[1], TIMES[2]))
end
check(total > 0, "there are Gates to walk", tostring(total))
print(if failures == 0 then "\ndungeon_floor_check: all ok" else string.format("\ndungeon_floor_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
