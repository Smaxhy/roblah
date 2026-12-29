--[[
	THE WAYS A GATE IS LAID OUT (server/HunterLive/DungeonBuilder: plan, placeMore, build), the ones
	where the halls aren't a chain: hub, loop, field, shaft (the older ones: dungeon_types_check).
	For each, at every rank, in a rock place and a built one, by an ordinary and a Red Gate's plan:
	  1. it is built as asked, one room a stage, inside its part budget
	  2. no two rooms stand in each other
	  3. there is a way: from where a Hunter comes in to every door of the room, through each door and
	     into the next, with no wall across it (and floor all the way under it); a hatch has a hole under
	     it, and floor where you land
	  4. the halls that can be taken in any order say so, and the doors their group opens are shut
		lune run tests/dungeon_layouts_check [layout] [rank]
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local R = require("@lune/roblox")
local loader = require("./loader")
local shared = loader.preload(loader.node("src/shared", "LifeSim", nil))
local services = { ReplicatedStorage = { WaitForChild = function() return shared end } }
loader.globals = table.clone(R)
loader.globals.game = { GetService = function(_, name) return services[name] or {} end }
local server = loader.preload(loader.node("src/server", "Server", nil))
local DB = loader.require(server.HunterLive.DungeonBuilder)
local V3 = R.Vector3.new
local only, onlyRank = process.args[1], tonumber(process.args[2])
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. string.sub(tostring(detail), 1, 420) else ""))
	if not ok then
		failures += 1
	end
end
local LETTER = { "E", "D", "C", "B", "A", "S" }
local PLACES = { { "cavern", "crypt" }, { "cavern", "crypt" }, { "forge", "ruin" }, { "hive", "manor" }, { "lair", "library" }, { "rift", "throne" } }

local function solids(model: any): { any }
	local out = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and (p.Name == "Wall" or p.Name == "Floor" or p.Name == "Hatch" or p.Name == "Stair" or p.Name == "Door" or p.Name == "LateDoor") then
			table.insert(out, p)
		end
	end
	return out
end
local function hits(p: any, at: any, pad: number): boolean
	local l = p.CFrame:PointToObjectSpace(at)
	return math.abs(l.X) < p.Size.X / 2 + pad and math.abs(l.Y) < p.Size.Y / 2 and math.abs(l.Z) < p.Size.Z / 2 + pad
end
-- a walk from a to b, two studs above the floor: a wall across it, or no floor under it
local function walk(list: { any }, a: any, b: any): string?
	local n = math.max(2, math.ceil((b - a).Magnitude / 3))
	for i = 0, n do
		local at = a:Lerp(b, i / n)
		local under = false
		for _, p in list do
			if p.Name == "Wall" and hits(p, at + V3(0, 3, 0), 1.5) then
				return string.format("a wall at %.0f, %.0f, %.0f", at.X, at.Y, at.Z)
			end
			if (p.Name == "Floor" or p.Name == "Hatch") and hits(p, at - V3(0, 0.6, 0), 0.1) then
				under = true
			end
			-- (out of a hall and up or down to the next: the stair starts at the door, and its floor isn't level)
			if p.Name == "Stair" then
				local l = p.CFrame:PointToObjectSpace(at)
				under = under or (math.abs(l.X) < p.Size.X / 2 and math.abs(l.Z) < p.Size.Z / 2 and math.abs(l.Y) < p.Size.Y / 2 + 1)
			end
		end
		if not under then
			return string.format("no floor at %.0f, %.0f, %.0f", at.X, at.Y, at.Z)
		end
	end
	return nil
end

-- 0. A GATE SAID TO BE A KIND OF PLACE IS ONE: how often each is what was asked, over many seeds (a fork
-- that found no room for itself became a plain line of halls)
if not only or only == "plans" then
	print("what is asked for is what is built")
	for _, kind in { "branch", "descent", "climb", "arena", "maze", "gauntlet", "islands", "hub", "field", "shaft", "loop", "rush" } do
		local n, plain, at = 0, 0, {}
		for rank = 1, 6 do
			if (kind == "loop" and rank < 2) or (kind == "rush" and rank < 5) then
				continue
			end
			local lost = 0
			for seed = 1, 80 do
				local plan = DB.plan({ rank = rank, kind = "raid", seed = seed * 131 + rank, theme = PLACES[rank][1 + seed % 2], layout = kind, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = "goblin_champion" } } })
				n += 1
				if plan[1].layout ~= kind then
					plain += 1
					lost += 1
				end
			end
			if lost > 0 then
				table.insert(at, string.format("%s %d of 80", LETTER[rank], lost))
			end
		end
		check(plain / n <= 0.03, string.format("%-8s %d of %d plans", kind, n - plain, n), table.concat(at, ", "))
	end
	if only then -- (lune run tests/dungeon_layouts_check plans: this row alone, a few seconds)
		process.exit(if failures == 0 then 0 else 1)
	end
end

for _, kind in { "hub", "loop", "field", "shaft" } do
	if only and only ~= kind then
		continue
	end
	print(kind)
	local broke, over, inside, blocked, group = {}, {}, {}, {}, {}
	local built, most = 0, 0
	for rank = onlyRank or 1, onlyRank or 6 do
		for _, theme in PLACES[rank] do
			for _, gate in { "raid", "red" } do
				local plan = DB.plan({ rank = rank, kind = gate, seed = rank * 7 + #theme, theme = theme, layout = kind, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = "goblin_chief" } } })
				if kind == "loop" and (#plan < 5 or rank < 2) then -- (an E-rank place is never a loop: DungeonBuilder.layoutOf)
					continue
				end
				local tag = string.format("%s %s %s", theme, LETTER[rank], gate)
				local holder = R.Instance.new("Folder")
				local ok, L = pcall(DB.build, { theme = theme, rank = rank, seed = 5 + rank, origin = V3(40, -900, 70), parent = holder, stages = plan, red = gate == "red" })
				if not ok then
					table.insert(broke, tag .. " " .. tostring(L))
					continue
				end
				built += 1
				if L.kind ~= kind or #L.rooms ~= #plan then
					table.insert(broke, string.format("%s: %s, %d rooms for %d", tag, tostring(L.kind), #L.rooms, #plan))
					continue
				end
				local budget = DB.budget(plan, rank)
				most = math.max(most, L.parts / budget)
				if L.parts > budget then
					table.insert(over, string.format("%s %d > %d", tag, L.parts, budget))
				end
				for i = 1, #L.rooms do
					for j = i + 1, #L.rooms do
						local a, b = L.rooms[i], L.rooms[j]
						local dx = (a.size.X + b.size.X) / 2 - math.abs(a.center.X - b.center.X)
						local dz = (a.size.Y + b.size.Y) / 2 - math.abs(a.center.Z - b.center.Z)
						local dy = math.min(a.floorY + a.height, b.floorY + b.height) - math.max(a.floorY, b.floorY)
						if dx > 0.5 and dz > 0.5 and dy > 0.5 then
							table.insert(inside, string.format("%s: %d in %d", tag, i, j))
						end
					end
				end
				-- the ways
				local list = solids(L.model)
				local function flat(v: any, y: number): any
					return V3(v.X, y, v.Z)
				end
				for i, room in L.rooms do
					local y = room.floorY
					local near, mid = flat(room.near, y), room.center
					local bad = walk(list, near, flat(mid, y))
					if bad then
						table.insert(blocked, string.format("%s, room %d, in to the middle: %s", tag, i, bad))
					end
					if room.kind ~= "boss" then
						bad = walk(list, flat(mid, y), flat(room.exitCF.Position, y) + (if kind == "shaft" then V3(0, 0, 0) else room.exitCF.LookVector * 9))
						if bad then
							table.insert(blocked, string.format("%s, room %d, the middle to the way on: %s", tag, i, bad))
						end
						if #room.spawns < 6 then
							table.insert(blocked, string.format("%s, room %d: %d spots for monsters", tag, i, #room.spawns))
						end
					end
					for _, s in room.spawns do
						if math.abs(s.X - mid.X) > room.size.X / 2 or math.abs(s.Z - mid.Z) > room.size.Y / 2 then
							table.insert(blocked, string.format("%s, room %d: a spot outside it", tag, i))
							break
						end
					end
					if kind == "shaft" and L.rooms[i + 1] then
						-- straight down through the hatch, on to the next floor
						local at = room.exitCF.Position
						local nxt = L.rooms[i + 1]
						local k = at.Y + 2
						while k > nxt.floorY + 0.5 do
							for _, p in list do
								if p.Name ~= "Hatch" and p.Name ~= "Wall" and hits(p, V3(at.X, k, at.Z), 2) then
									table.insert(blocked, string.format("%s, floor %d: the well is shut by a %s", tag, i, p.Name))
									k = -1e9
									break
								end
							end
							k -= 1.5
						end
						if (flat(nxt.near, 0) - flat(at, 0)).Magnitude > 1 then
							table.insert(blocked, string.format("%s, floor %d: the landing isn't under the hatch", tag, i))
						end
					end
				end
				-- the groups
				if kind == "hub" or kind == "field" then
					local free = 0
					for _, room in L.rooms do
						if room.group then
							free += 1
						end
					end
					local doors, need = 0, 0
					for _, g in L.groups or {} do
						doors += #g.doors
						need += g.need
						if #g.doors == 0 or g.need > g.of then
							table.insert(group, tag .. ": a group with no door, or that can't be done")
						end
					end
					if free < 2 or (kind == "field" and #plan - 1 > 3 and doors < 2) then
						table.insert(group, string.format("%s: %d halls in any order, %d doors", tag, free, doors))
					end
					local _ = need
				end
				holder:Destroy()
			end
		end
	end
	local function list(t: { string }): string
		return #t .. ": " .. table.concat(t, "; ")
	end
	check(#broke == 0 and built > 0, string.format("%d builds, laid out as asked", built), list(broke))
	check(#over == 0, string.format("inside the part budget (the fullest %.0f%%)", most * 100), list(over))
	check(#inside == 0, "no room stands in another", list(inside))
	check(#blocked == 0, "every way through is open and has floor under it", list(blocked))
	if kind == "hub" or kind == "field" then
		check(#group == 0, "halls in any order, and shut doors that wait for them", list(group))
	end
end
print(if failures == 0 then "dungeon_layouts_check: all ok" else string.format("dungeon_layouts_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
