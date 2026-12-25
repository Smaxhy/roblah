--[[
	THE FLOOR PLANS OF THE HOMES (Hunter/HomePlans, RoomShell, HomeThings), checked as numbers and as
	parts, for every home with none, some and all of its rooms added.
		lune run tests/home_plans_check
	  1. nothing stands in anything else, in a doorway, on a stair or through a wall
	  2. nothing tall stands in front of a window; what hangs is against a wall that is there
	  3. every part of every piece rests on the floor, a wall or another part; nothing is tipped over
	  4. every room can be walked to from the front door, on both floors
	  5. where people stand is free; a bigger home is a bigger place; triangles
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local V, CF = roblox.Vector3, roblox.CFrame
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	game = { GetService = function(_, name)
		return if name == "ReplicatedStorage" then { WaitForChild = function()
			return shared
		end } else {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Plans = Loader.require(shared.Hunter.HomePlans)
local Shell = Loader.require(shared.Hunter.RoomShell)
local Things = Loader.require(shared.Hunter.HomeThings)
local Homes = Loader.require(server.HunterLive.Homes)
local PlaceInside = Loader.require(shared.Hunter.PlaceInside)
local Kit = Loader.require(shared.Hunter.MonsterKit)

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	if not ok then
		failures += 1
		print("  FAIL  " .. msg .. (if detail and detail ~= "" then ": " .. tostring(detail) else ""))
	else
		print("  ok    " .. msg)
	end
end
-- a box on the floor: x0, x1, z0, z1 of a piece's footprint
local function boxOf(cf: any, w: number, d: number): { number }
	local a, b = cf * V.new(-w / 2, 0, 0), cf * V.new(w / 2, 0, -d)
	return { math.min(a.X, b.X), math.max(a.X, b.X), math.min(a.Z, b.Z), math.max(a.Z, b.Z) }
end
local function hits(a: { number }, b: { number }, slack: number?): boolean
	local s = slack or 0.05
	return a[1] < b[2] - s and a[2] > b[1] + s and a[3] < b[4] - s and a[4] > b[3] + s
end

-- (what stands on its own feet: it needs no wall, and a window can be behind it)
local LOOSE = { floorlamp = true, plant = true, dummy = true, ride = true, watertank = true, sheets = true, piano = true, globe = true }
local lastArea = 0
for tier = 0, 6 do
	local plan = Plans[tier]
	local before = 0
	for _, step in { { 0, 0 }, { 3, 0 }, { 3, 1 }, { 3, 2 }, { 3, 3 }, { 0, 1 }, { 0, 3 } } do
		local rooms, finish = step[1], step[2]
		print(string.format("%s, %d rooms added, done up %d", plan.id, rooms, finish))
		local by = {}
		for _, r in plan.rooms do
			by[r.id] = r
		end
		local bad, tall, hang, tight = {}, {}, {}, {}
		local boxes = {}
		local walls = Shell.walls(plan)
		local list = Homes.things(plan, rooms, finish)
		for _, t in list do
			local s = Things.SIZE[t.kind]
			local r = by[t.room]
			local y = r.y or 0
			local bx = boxOf(t.cf, s.w, s.d)
			local tag = t.kind .. "@" .. t.room .. " " .. t.side .. tostring(t.along)
			local mx, mz = (bx[1] + bx[2]) / 2, (bx[3] + bx[4]) / 2
			if mx < r.x0 or mx > r.x1 or mz < r.z0 or mz > r.z1 then
				table.insert(bad, tag .. " is not in its room")
			end
			for _, w in walls do
				local full = w.fence ~= nil and w.y == y
				for _, sp in w.spans do
					full = full or (sp[1] < y + s.h - 0.2 and sp[2] > y + 0.2)
				end
				if full and hits(bx, if w.axis == "x" then { w.a, w.b, w.line - 0.35, w.line + 0.35 } else { w.line - 0.35, w.line + 0.35, w.a, w.b }) then
					table.insert(bad, tag .. " goes through the wall")
				end
			end
			if s.h > (r.h or 12) and not r.out and t.kind ~= "pillar" then
				table.insert(bad, tag .. " is taller than its room")
			end
			for _, o in boxes do
				if o.y == y and not s.flat and not o.flat and hits(bx, o) then
					table.insert(bad, tag .. " in " .. o.tag)
				end
			end
			for _, st in plan.stairs or {} do
				if y == st.y0 and hits(bx, { st.x0, st.x1, math.min(st.from, st.to), math.max(st.from, st.to) }) and not s.flat then
					table.insert(bad, tag .. " on the stair")
				end
				-- (the head and the foot of a stair)
				local dir = if st.to < st.from then -1 else 1
				local foot, top = st.from - dir * 2.4, st.to + dir * 2.4
				for _, q in { { st.y0, foot }, { st.y1, top } } do
					if q[1] == y and not s.flat and hits(bx, { st.x0 + 0.6, st.x1 - 0.6, q[2] - 1.6, q[2] + 1.6 }) then
						table.insert(bad, tag .. " at the end of the stair")
					end
				end
			end
			for _, h in plan.holes do
				local mid = (h.from + h.to) / 2
				if h.axis and (h.y or 0) == y then
					local way = h.kind == "door" or h.kind == "front" or h.kind == "slide" or (h.kind == "open" and h.to - h.from < 16)
					if way and not s.flat then
						local half = if h.kind == "slide" then 2.6 elseif h.kind == "open" then math.min(3, (h.to - h.from) / 2) else (h.to - h.from) / 2
						local lane = if h.axis == "x" then { mid - half, mid + half, h.line - 2.6, h.line + 2.6 } else { h.line - 2.6, h.line + 2.6, mid - half, mid + half }
						if hits(bx, lane) and h.kind ~= "open" or (h.kind == "open" and h.h and h.h < 12 and hits(bx, lane) and t.kind ~= "table") then
							table.insert(bad, tag .. " in the way of a " .. h.kind)
						end
					end
					if (h.kind == "window" or h.kind == "glass") and s.h > 4.4 and not LOOSE[t.kind] then
						local pane = if h.axis == "x" then { h.from + 0.4, h.to - 0.4, h.line - 1.4, h.line + 1.4 } else { h.line - 1.4, h.line + 1.4, h.from + 0.4, h.to - 0.4 }
						if hits(bx, pane) then
							table.insert(tall, tag)
						end
					end
				end
			end
			-- against a wall: there has to be one behind it, floor to seven high
			if t.side ~= "C" and not r.out and not LOOSE[t.kind] then
				local axis = if t.side == "N" or t.side == "S" then "x" else "z"
				local line = if t.side == "N" then r.z0 elseif t.side == "S" then r.z1 elseif t.side == "W" then r.x0 else r.x1
				local c = if axis == "x" then (r.x0 + r.x1) / 2 + t.along else (r.z0 + r.z1) / 2 + t.along
				local need = if s.h > 6 then 6.5 elseif s.h > 4.4 then 4 else 0
				local held = 0
				for _, w in walls do
					if w.axis == axis and w.line == line then
						for _, sp in w.spans do
							if sp[1] <= y + 0.1 and sp[2] >= y + need then
								held += math.max(0, math.min(w.b, c + s.w / 2) - math.max(w.a, c - s.w / 2))
							end
						end
					end
				end
				if need > 0 and held < s.w - 0.9 then
					table.insert(hang, tag)
				end
			end
			table.insert(boxes, { bx[1], bx[2], bx[3], bx[4], y = y, flat = s.flat, tag = tag })
		end
		check(#bad == 0, "everything has its own place", table.concat(bad, "; "))
		check(#tall == 0, "no window is blocked", table.concat(tall, "; "))
		check(#hang == 0, "what leans on a wall has one behind it", table.concat(hang, "; "))
		-- where people stand
		local function free(name: string, p: any, half: number)
			local r = by[p[1]]
			local x, z = (r.x0 + r.x1) / 2 + p[2], (r.z0 + r.z1) / 2 + p[3]
			local me = { x - half, x + half, z - half, z + half }
			for _, o in boxes do
				if o.y == (r.y or 0) and not o.flat and hits(me, o) then
					table.insert(tight, name .. " in " .. o.tag)
				end
			end
			if x - 1 < r.x0 or x + 1 > r.x1 or z - 1 < r.z0 or z + 1 > r.z1 then
				table.insert(tight, name .. " in the wall")
			end
		end
		free("you", plan.spawn, 1.8)
		free("the trouble", plan.trouble, 2.2)
		for _, p in plan.family do
			free("family", p, 1)
		end
		for _, p in plan.wait do
			free("a caller", p, 1)
		end
		check(#tight == 0, "room for the people", table.concat(tight, "; "))

		-- walking: a grid of 1-stud steps on each floor, joined by the stairs
		do
			local function solidAt(y: number, x: number, z: number): boolean
				for _, o in boxes do
					if o.y == y and not o.flat and x > o[1] - 0.9 and x < o[2] + 0.9 and z > o[3] - 0.9 and z < o[4] + 0.9 then
						return true
					end
				end
				for _, w in walls do
					local full = false
					for _, sp in w.spans do
						full = full or (sp[1] < y + 5 and sp[2] > y + 0.5)
					end
					if full or (w.fence and w.y == y) then
						local u, v = if w.axis == "x" then x else z, if w.axis == "x" then z else x
						if u > w.a - 0.9 and u < w.b + 0.9 and math.abs(v - w.line) < 1.3 then
							return true
						end
					end
				end
				for _, h in plan.holes do
					local y0 = h.y or 0
					if y0 == y and (h.kind == "rail" or h.kind == "window" or h.kind == "glass" or h.kind == "gate" or h.kind == "slide" or h.kind == "front") then
						local u, v = if h.axis == "x" then x else z, if h.axis == "x" then z else x
						local mid = (h.from + h.to) / 2
						if u > h.from - 0.9 and u < h.to + 0.9 and math.abs(v - h.line) < 1.3 and not (h.kind == "slide" and math.abs(u - mid) < 2.1) then
							return true
						end
					end
				end
				return false
			end
			local seen, queue = {}, {}
			local function push(y: number, x: number, z: number)
				local k = y .. ":" .. x .. ":" .. z
				if seen[k] then
					return
				end
				local on = nil
				for _, r in plan.rooms do
					if (r.y or 0) == y and x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 then
						on = r
						break
					end
				end
				for _, st in plan.stairs or {} do
					if y == st.y0 and x > st.x0 - 0.9 and x < st.x1 + 0.9 and z > math.min(st.from, st.to) - 0.9 and z < math.max(st.from, st.to) + 0.9 then
						-- (up or down the stair)
						if math.abs(z - st.from) < 2 then
							push(st.y1, math.floor((st.x0 + st.x1) / 2), math.floor(st.to + (if st.to < st.from then -2 else 2)))
						end
						return
					end
				end
				if not on or solidAt(y, x, z) then
					return
				end
				seen[k] = on.id
				table.insert(queue, { y, x, z })
			end
			local s = by[plan.spawn[1]]
			push(0, math.floor((s.x0 + s.x1) / 2 + plan.spawn[2]), math.floor((s.z0 + s.z1) / 2 + plan.spawn[3]))
			local i = 1
			while queue[i] do
				local q = queue[i]
				i += 1
				for _, st in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					push(q[1], q[2] + st[1], q[3] + st[2])
				end
			end
			local got = {}
			for _, id in seen do
				got[id] = (got[id] or 0) + 1
			end
			local lost = {}
			for _, r in plan.rooms do
				if (got[r.id] or 0) < 6 then
					table.insert(lost, r.id)
				end
			end
			check(#lost == 0, "every room can be walked to", table.concat(lost, ", "))
		end

		-- the parts: what rests on what
		local folder = roblox.Instance.new("Folder")
		local ok, model, p = pcall(Homes.build, folder, tier, V.new(0, 0, 0), rooms, { ride = "gw_ride_sports", finish = finish, look = ({ "birch", "night", "dojo" })[finish] })
		check(ok, "it builds", if ok then nil else model)
		if ok then
			local parts, tipped = {}, {}
			for _, d in model:GetDescendants() do
				-- (the forge and the circle are other modules', drawn whole by each client)
				if d:IsA("BasePart") and d.Name ~= "Anvil" and d.Parent.Name ~= "EnchantSet" then
					local r, h = d.CFrame - d.CFrame.Position, d.Size / 2
					local e = V.new(math.abs(r.XVector.X) * h.X + math.abs(r.YVector.X) * h.Y + math.abs(r.ZVector.X) * h.Z, math.abs(r.XVector.Y) * h.X + math.abs(r.YVector.Y) * h.Y + math.abs(r.ZVector.Y) * h.Z, math.abs(r.XVector.Z) * h.X + math.abs(r.YVector.Z) * h.Y + math.abs(r.ZVector.Z) * h.Z)
					local c = d.CFrame.Position
					local base = string.sub(d.Name, 1, 4) ~= "View" and (d.Name == "Floor" or d.Name == "Wall" or d.Name == "Ceiling")
					local v = string.sub(d.Name, 1, 4) == "View"
					if not v then
						-- (the parked sports car's wing: its two thin stays are in its meshes only, not in its
						-- blocks, so it may stand up to half a stud over the boot. Nothing else may)
						local wing = d.Parent.Name == "ParkedRide" and d.Name == "Piece" and math.min(d.Size.X, d.Size.Y, d.Size.Z) < 0.2
						table.insert(parts, { n = d.Name, lo = c - e, hi = c + e, on = base, wing = wing })
						-- (upright, lying flat, or turned about the up axis: nothing leans but a hand rail)
						local upright = false
						for _, a in { r.XVector, r.YVector, r.ZVector } do
							upright = upright or math.abs(a.Y) > 0.999
						end
						if not upright and d.Name ~= "HandRail" and d.Name ~= "CrestColour" and d.Name ~= "RuneBar" then
							table.insert(tipped, d.Name)
						end
					end
				end
			end
			local grew = true
			while grew do
				grew = false
				for _, a in parts do
					if not a.on then
						for _, b in parts do
							if b.on and a.lo.X <= b.hi.X + 0.12 and a.hi.X >= b.lo.X - 0.12 and a.lo.Y <= b.hi.Y + (if a.wing then 0.5 else 0.12) and a.hi.Y >= b.lo.Y - 0.12 and a.lo.Z <= b.hi.Z + 0.12 and a.hi.Z >= b.lo.Z - 0.12 then
								a.on, grew = true, true
								break
							end
						end
					end
				end
			end
			local floating, once = {}, {}
			for _, a in parts do
				if not a.on and not once[a.n] then
					once[a.n] = true
					table.insert(floating, string.format("%s (%.1f, %.1f, %.1f)", a.n, (a.lo.X + a.hi.X) / 2, a.lo.Y, (a.lo.Z + a.hi.Z) / 2))
				end
			end
			check(#floating == 0, "nothing floats: every part rests on the floor, a wall or another part", table.concat(floating, "; "))
			check(#tipped == 0, "nothing is tipped over", table.concat(tipped, ", "))
			-- (the ride in the garage: its blocks are looked at above; its meshes stand on the floor too)
			local ride = model:FindFirstChild("ParkedRide", true)
			if ride then
				local design = ride:GetAttribute("MonsterDesign")
				local d = Kit.design(design)
				local root = ride:FindFirstChild("HumanoidRootPart")
				local s = root.Size.Y / d.root.Y
				local lo = math.huge
				for _, g in Kit.groups(design) do
					lo = math.min(lo, root.CFrame.Position.Y - d.rootY * s + (g.at.Y - g.size.Y / 2) * s)
				end
				local under = math.huge
				for _, a in parts do
					if a.n == "Floor" and root.CFrame.Position.X >= a.lo.X and root.CFrame.Position.X <= a.hi.X and root.CFrame.Position.Z >= a.lo.Z and root.CFrame.Position.Z <= a.hi.Z then
						under = math.min(under, math.abs(lo - a.hi.Y))
					end
				end
				check(under < 0.06, "the ride in the garage stands on its wheels", string.format("%.2f off the floor", under))
			end
			local tris = PlaceInside.triangles(model)
			print(string.format("        %d parts, %d triangles, %d spots", #parts, tris, #p.spots))
			check(tris <= 34000, "under 34,000 triangles", tris)
			if finish > 0 and rooms == 3 then
				check(#parts > before + (if finish == 1 then 20 else 8), "doing it up shows: more in it than the step before", before .. " -> " .. #parts)
			end
			before = #parts
		end
		if rooms == 0 and finish == 0 then
			local area = 0
			for _, r in plan.rooms do
				area += if r.out then 0 else (r.x1 - r.x0) * (r.z1 - r.z0)
			end
			check(area > lastArea * 1.3, string.format("%d square studs of rooms, well bigger than the one before", area), lastArea)
			lastArea = area
		end
	end
end
if failures > 0 then
	print(string.format("\nhome_plans_check: %d FAILED", failures))
	process.exit(1)
end
print("\nhome_plans_check: all held")
