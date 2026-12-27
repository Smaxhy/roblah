--[[
	THE BUDGETS OF docs/DEVICES.md: what one player draws at once, on Low, Medium and High, in five places.
		lune run tests/device_budget_check               the check
		lune run tests/device_budget_check -- table      every number
	Counted from the real builders and the kits' own triangles (tests/device_rig says what it can't see).
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Rig = require("./device_rig")
local V3, CF, I = roblox.Vector3, roblox.CFrame, roblox.Instance
local TABLE = process.args[1] == "table" or process.args[2] == "table"
local failures = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local r = Rig.new()
local H = r.shared.Hunter
local R6Rig, Looks, Monsters, Weapons = r.load(H.R6Rig), r.load(H.Looks), r.load(H.Monsters), r.load(H.Weapons)
local BossLooks = r.load(H.BossLooks)
local Graphics = r.Graphics
local rng = roblox and { s = 7 } :: any
local function rand(a, b)
	rng.s = (rng.s * 48271) % 2147483647
	return a + (b - a) * rng.s / 2147483647
end

-- ── the people ──
local bases = {}
for _, w in Weapons.list do
	if not bases[w.family] then
		bases[w.family] = w.id
	end
end
local fams = {}
for f in bases do
	table.insert(fams, f)
end
table.sort(fams)
local players, townsfolk = {}, {}
for i, pr in Looks.PRESETS do
	if #players >= 16 then
		break
	end
	local look = Looks.applyPreset(Looks.DEFAULT, pr.id)
	local ok, m = pcall(R6Rig.build, look, { name = pr.id, class = look.class or string.match(pr.id, "^%a+"), rank = 5, weapon = { base = bases[fams[(i - 1) % #fams + 1]], stars = 4 } })
	if ok then
		table.insert(players, r.unit(m, { name = pr.id }))
	else
		check(false, "a Hunter builds", m)
	end
end
for i = 1, 12 do
	local ok, m = pcall(R6Rig.build, (Looks.forPerson("device:" .. i, nil, { civilian = true, crowd = true, mixed = true })), { name = "Civilian", npc = true, civilian = true })
	if ok then
		table.insert(townsfolk, r.unit(m))
	else
		check(false, "a townsman builds", m)
	end
end
local beasts = {}
do
	local names = {}
	for f in Monsters.FAMILIES do
		table.insert(names, f)
	end
	table.sort(names)
	for _, f in names do
		local ok, m = pcall(Monsters.build, Monsters.FAMILIES[f][1])
		if ok then
			table.insert(beasts, r.unit(m, { name = f }))
		end
	end
end
local boss = nil
do
	local worst = -1
	for i, id in BossLooks.ids() do
		if i % 12 == 1 then
			local info = BossLooks.info(id)
			local ok, u = pcall(function()
				local m = Monsters.build(info and info.kind or "warlord")
				BossLooks.apply(m, id, { rank = info and info.rank or 4 })
				return r.unit(m, { boss = true, name = id })
			end)
			if ok then
				local t = u.cost(40, Graphics.limits("high"))
				if t > worst then
					worst, boss = t, u
				end
			end
		end
	end
end
local function mean(list, d, L)
	local t, n = 0, 0
	for _, u in list do
		local a, b = u.cost(d, L)
		t += a
		n += b
	end
	return t / #list, n / #list
end

-- a crowd round a spot in front of the camera
local function spread(list, n, cam, near, far, crowd)
	local out = {}
	local dir = (cam.to - cam.from) * V3.new(1, 0, 1)
	dir = dir.Unit
	local right = V3.new(-dir.Z, 0, dir.X)
	for i = 1, n do
		local d = near + (far - near) * ((i - 0.5) / n)
		local at = cam.from + dir * d + right * rand(-0.55, 0.55) * d
		table.insert(out, { unit = list[(i - 1) % #list + 1], at = V3.new(at.X, cam.from.Y - 3, at.Z), crowd = crowd })
	end
	return out
end
local function join(...)
	local out = {}
	for _, t in { ... } do
		for _, e in t do
			table.insert(out, e)
		end
	end
	return out
end

-- ── the places ──
local places = {}
local V = V3.new
local function place(id, name, root, cams, people)
	table.insert(places, { id = id, name = name, pile = r.scatter(root), cams = cams, people = people })
end
do
	local root = I.new("Model")
	root.Parent = r.workspace
	local Map = r.load(r.server.HunterLive.Map)
	Map.build(root)
	local hq = Map.marks.hq_entrance
	local cams = {}
	for _, c in { { Map.crossing(7, 5) + V(-9, 9, 40), Map.crossing(7, 5) + V(4, 26, -200) }, { hq + V(34, 9, -62), hq + V(-4, 26, 10) }, { Map.crossing(12, 3) + V(-8, 9, 34), Map.blockCenter(12, 1) + V(10, 60, 0) } } do
		table.insert(cams, { from = c[1], to = c[2], streaming = 512 })
	end
	place("street", "a busy street, 16 players and 30 townsfolk", root, cams, function(cam)
		return join(spread(players, 16, cam, 8, 90), spread(townsfolk, 30, cam, 14, 220, true))
	end)
end
local DB = r.load(r.server.HunterLive.DungeonBuilder)
local BossScenes = r.load(r.shared.Games.BitLeveling.BossScenes)
local function dungeon(theme, want)
	local world = I.new("Model")
	local bossId = DB.Types.bossFor(theme, 4, false)
	local stages = DB.plan({ theme = theme, kind = "raid", rank = 4, seed = 7, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = bossId } } })
	local layout = DB.build({ theme = theme, rank = 4, seed = 7, origin = V(0, 0, 0), parent = world, stages = stages })
	local cams = {}
	for i, room in layout.rooms do
		if (want == "boss") == (room.bossSpot ~= nil) then
			local d = room.size.Y
			local zn = room.center.Z + d / 2
			table.insert(cams, { from = V(room.center.X + 6, room.floorY + 9, zn - 12), to = V(room.center.X, room.floorY + 7, zn - d * 0.7), streaming = 512 })
		end
	end
	return world, cams
end
local _ = BossScenes
for _, theme in { "cathedral", "market", "forge", "grove", "toybox" } do
	local world, cams = dungeon(theme, "halls")
	place("room", "a full Gate room (" .. theme .. "), 4 players and 12 monsters", world, cams, function(cam)
		return join(spread(players, 4, cam, 9, 30), spread(beasts, 12, cam, 14, 80))
	end)
end
for _, theme in { "cathedral", "throne" } do
	local world, cams = dungeon(theme, "boss")
	place("boss", "a boss (" .. theme .. "), 8 players with ultimates", world, cams, function(cam)
		return join(spread(players, 8, cam, 9, 60), spread({ boss }, 1, cam, 50, 70))
	end)
end
do
	local Land = r.load(r.server.HunterLive.IslandLand)
	for _, spec in { { "saltwind", "SaltwindIsland" }, { "jeju", "Jeju" } } do
		local M = r.load(r.server.HunterLive[spec[2]])
		M.east = 1500
		M.land()
		local root = I.new("Model")
		M.build(Land.builder(root, V(0, 0, 0), function() end))
		-- (looking across the middle of it from four sides)
		local pile = r.scatter(root)
		local cams = {}
		for k = 0, 3 do
			local a = k * math.pi / 2 + 0.4
			local at = V(math.cos(a) * 320, 60, math.sin(a) * 320)
			table.insert(cams, { from = at, to = V(0, 20, 0), streaming = 512 })
		end
		table.insert(places, { id = "island", name = "an island arc (" .. spec[1] .. "), 16 players and 20 monsters", pile = pile, cams = cams, people = function(cam)
			return join(spread(players, 16, cam, 9, 120), spread(beasts, 20, cam, 20, 200))
		end })
	end
end

do
	-- the Red Gate's forest: from the ground, between the trees and out over the lake
	local Land = r.load(r.server.HunterLive.IslandLand)
	local M = r.load(r.server.HunterLive.RedForestLand)
	local land = M.land()
	local root = I.new("Model")
	M.build(Land.builder(root, V(0, 0, 0), function() end))
	local cams = {}
	for _, c in { { { 0, 560 }, M.spots.glade }, { M.spots.glade, M.spots.lake }, { M.spots.lake, M.spots.camp }, { M.spots.hill, M.spots.ruins }, { { 262, -420 }, M.spots.camp } } do
		local a, b = c[1], c[2]
		table.insert(cams, { from = V(a[1], land.floor(a[1], a[2]) + 9, a[2]), to = V(b[1], land.floor(b[1], b[2]) + 9, b[2]), streaming = 512 })
	end
	table.insert(places, { id = "forest", name = "the Red Gate's forest, 6 players and 24 monsters", pile = r.scatter(root), cams = cams, people = function(cam)
		return join(spread(players, 6, cam, 9, 60), spread(beasts, 24, cam, 20, 185))
	end })
end

-- ── count ──
local OVER_LOW_ISLAND = 150000
local BUDGET = Graphics.BUDGET or { low = { tris = 150000 }, medium = { tris = 350000 }, high = { tris = 800000 } }
local KIND = { "street", "room", "boss", "island", "forest" }
for _, level in { "low", "medium", "high" } do
	for _, phone in if level == "low" then { true, false } else { false } do
		local L = Graphics.limits(level, phone)
		local refused = table.clone(L)
		refused.refused = true
		print(string.format("%s%s: one Hunter near %.0f triangles (%.0f meshes), at 100 studs %.0f, at 200 %.0f; a townsman near %.0f, at 100 %.0f; a monster near %.0f; the boss %.0f", level, if phone then " (phone)" else "",
			mean(players, 20, L), select(2, mean(players, 20, L)), (mean(players, 100, L)), (mean(players, 200, L)), (mean(townsfolk, 20, L)), (mean(townsfolk, 100, L)), (mean(beasts, 20, L)), (boss.cost(40, L))))
		print(string.format("  where no meshes may be built: a monster near %.0f triangles in %.0f shapes, at 100 studs %.0f in %.0f; the boss %.0f in %.0f", (mean(beasts, 20, refused)), (select(2, mean(beasts, 20, refused))), (mean(beasts, 100, refused)), (select(2, mean(beasts, 100, refused))), boss.cost(40, refused), (select(2, boss.cost(40, refused)))))
		for _, kind in KIND do
			local worst, where = nil, nil
			local plain = nil
			for _, p in places do
				if p.id == kind then
					for _, cam in p.cams do
						rng.s = 7
						local crowd = p.people(cam)
						local got = r.view(p.pile, crowd, cam, L)
						if not worst or got.tris + got.shadowTris > worst.tris + worst.shadowTris then
							worst, where = got, p.name
						end
						-- (the same view where the place builds no meshes: its monsters in Roblox's own shapes)
						if kind ~= "street" then
							got = r.view(p.pile, crowd, cam, refused)
							if not plain or got.tris > plain.tris then
								plain = got
							end
						end
					end
				end
			end
			local b = BUDGET[level]
			print(string.format("  %-62s in view %4dk triangles (people and monsters %3dk in %4d meshes), %5d parts (%4d laid), %4d groups, %3d lights, %4d particles; shadows %4dk; loaded %5d parts", where, worst.tris / 1000, worst.peopleTris / 1000, worst.unitMeshes, worst.parts, worst.laid, worst.groups, worst.lights, worst.live, worst.shadowTris / 1000, worst.loaded))
			if not TABLE then
				check(worst.lights <= b.lights, string.format("%s, %s: %d lamps at most", level, kind, b.lights), worst.lights)
				-- (where a level isn't there yet: the real number. It may only go down, until the budget is met
				-- and the line can go. docs/DEVICES.md says the same)
				local most = b.tris
				if level == "low" and kind == "island" then
					most = OVER_LOW_ISLAND
				end
				check(worst.tris <= most, string.format("%s, %s: %d triangles at most", level, kind, most), math.floor(worst.tris))
				if plain then
					check(plain.tris <= most, string.format("%s, %s, monsters in plain shapes: %d triangles at most", level, kind, most), math.floor(plain.tris))
				end
			end
		end
	end
end
print(if failures == 0 then "device_budget_check: all ok" else "device_budget_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
