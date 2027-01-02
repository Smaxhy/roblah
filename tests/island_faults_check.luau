--[[
	WHAT IS WRONG WITH THE GROUND OF AN ARC ISLAND, as a player finds it (tests/island_model puts the island together as the
	server lays it and as somebody near by sees it):
		lune run tests/island_faults_check [kettlehorn|jeju|saltwind] [late] [tell]
	1. from the landing, everywhere a Hunter gets to on foot: do they stand on what is drawn, and does anything stop them
	   that isn't drawn (an invisible wall)
	2. the lava, drawn in, at rest and high: no side of a sheet is ever to be seen
	3. everybody who walks: along every way there is ground under each step, no step too high to jump and nothing in front
	4. wherever the server puts somebody down: on the ground, with room to stand
]]
local args = require("@lune/process").args
local Model = require("./island_model")
local which = args[1] or "kettlehorn"
local late, tell = table.find(args, "late") ~= nil, table.find(args, "tell") ~= nil
local fails, checks = 0, 0
local function check(ok: any, label: string)
	checks += 1
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. label)
end
local W = Model.load(which, { late = late })
Model.index(W)
local S = W.island.spots
local JUMP = 7.5 -- the lowest rank's jump clears this much (as in island_ground_check)

-- 1.
local from = { { S.land[1], S.land[2] }, { S.camp[1], S.camp[2] } }
if which == "kettlehorn" then
	table.insert(from, { 0, -68 }) -- (the shore of the Kettle: the way up is shut until the plug is blown out)
end
local reached = Model.reach(W, from)
local faults = Model.faults(W, reached, 3)
local n = { air = 0, sunk = 0, wall = 0 }
for _, f in faults do
	n[f.kind] += 1
end
local places = #reached / 3
if tell then
	Model.tell(faults)
end
-- (shares of the places looked at. What is left are edges where a rock's corner is rounded off)
local MOST = { air = 0.02, sunk = 0.006, wall = 0.06 }
for _, k in { "air", "sunk", "wall" } do
	check(n[k] / places < MOST[k], string.format("%s: %d at %d places (%s)", which, n[k], places,
		if k == "air" then "standing on nothing you see" elseif k == "sunk" then "standing in what you see" else "stopped by what you don't see"))
end

-- 2.
if W.rules then
	for _, s in { -1, 0, 1 } do
		local e = Model.edges(W, s)
		if tell then
			Model.tell(e)
		end
		check(#e == 0, string.format("lava %s: %d places where its side shows", if s < 0 then "drawn in" elseif s == 0 then "at rest" else "at its highest", #e))
	end
end

-- 3.
local function floorNear(x: number, z: number, y: number): number?
	local best = nil
	for _, f in Model.floorsAt(W, x, z) do
		if not best or math.abs(f[1] - y) < math.abs(best - y) then
			best = f[1]
		end
	end
	return best
end
do
	local steps, gaps, high, shut, first = 0, 0, 0, 0, {}
	local function bad(kind: string, id: string, x: number, y: number, z: number)
		if #first < 6 or tell then
			table.insert(first, string.format("%s on %s (%d, %d, %d)", kind, id, x, y, z))
		end
	end
	for _, p in W.land.paths do
		if p.id == "stair" and not late or p.id == "back" then
			continue -- (shut: by a rockfall until the eruption, and by the Hive's face until it comes down)
		end
		-- (the middle first; a rock may stand there when there is room to go by on the way itself)
		local was = nil
		for i = 1, #p.nodes - 1 do
			local a, b = p.nodes[i], p.nodes[i + 1]
			local dx, dz = b[1] - a[1], b[3] - a[3]
			local len = math.sqrt(dx * dx + dz * dz)
			for k = 0, math.floor(len / 2) do
				local u = math.min(1, k * 2 / len)
				local before = was or a[2]
				local kind, low = nil, nil
				steps += 1
				for side = 0, math.max(0, (p.w or 12) / 2 - 2) + (if p.cave then 8 else 0), 2 do
					for sign = -1, 1, 2 do
						local x, z = a[1] + dx * u - dz / len * side * sign, a[3] + dz * u + dx / len * side * sign
						local y = floorNear(x, z, before)
						local what = if not y or y < before - 9 then "a gap"
							elseif was and y - was > JUMP then "a wall"
							elseif W.ray(true, x, y + 3, z, dx / len, 0, dz / len, 2.5) and W.ray(true, x, y + 6.5, z, dx / len, 0, dz / len, 2.5) then "something in the way"
							else nil
						if not what then
							kind, low = nil, y
							break
						end
						kind = kind or what
					end
					if low then
						break
					end
				end
				if not low then
					gaps += if kind == "a gap" then 1 else 0
					high += if kind == "a wall" then 1 else 0
					shut += if kind == "something in the way" then 1 else 0
					bad(kind :: string, p.id, a[1] + dx * u, before, a[3] + dz * u)
				end
				was = low or a[2] + (b[2] - a[2]) * u -- (and go on from where the way should be)
			end
		end
	end
	check(gaps == 0 and high == 0 and shut == 0, string.format("%d steps along its %d ways: %d gaps, %d walls, %d times something in the way%s", steps, #W.land.paths, gaps, high, shut, if #first > 0 then ": " .. table.concat(first, "; ") else ""))
end

-- 4.
do
	local all, wrong = 0, {}
	local function spot(name: string, q: any)
		if type(q) ~= "table" then
			return
		elseif type(q[1]) == "table" then
			for i, r in q do
				spot(name .. i, r)
			end
			return
		elseif type(q[1]) ~= "number" or type(q[2]) ~= "number" then
			return
		end
		all += 1
		local want = (q.y or W.land.floor(q[1], q[2]))
		local y = floorNear(q[1], q[2], want)
		local free = y ~= nil
		if y then
			for a = 0, 7 do
				free = free and not W.ray(true, q[1], y + 3, q[2], math.cos(a * math.pi / 4), 0, math.sin(a * math.pi / 4), 1.6)
			end
		end
		if not y or math.abs(y - want) > 2.6 or not free then
			table.insert(wrong, string.format("%s (%d, %d: %.1f, says %.1f%s)", name, q[1], q[2], y or -99, want, if free then "" else ", no room"))
		end
	end
	for _, name in { "land", "camp", "campSpawns", "people", "pilot", "nests", "packs", "hearts", "crater", "boilover", "front", "station" } do
		if S[name] then
			spot(name, S[name])
		end
	end
	spot("round", W.island.rounds or {})
	check(#wrong == 0, string.format("%d places somebody is put down at: %d without ground or room%s", all, #wrong, if #wrong > 0 then ": " .. table.concat(wrong, "; ") else ""))
end
print(string.format("island_faults_check %s%s: %d checks, %d FAILED", which, if late then " (late)" else "", checks, fails))
if fails > 0 then
	error("island_faults_check failed")
end
