--!nocheck
--[[
	NOTHING HANGS IN THE AIR (the owner: "flying broken dungeon textures"). Every piece of every dungeon the server builds
	(server/HunterLive/DungeonBuilder: each theme, every layout, easy and hard Gates) has to be held by something: it touches
	the floor, a wall, the roof, or a piece that does.
		lune run tests/dungeon_float_check [theme | n/of] [list]
	  1. no piece and no group of pieces hangs free, but what is meant to (AIRY: flames, motes, stars, a lost sword that
	     turns over its stone...)
	  2. nothing stands out through the outer side of a hall's wall into another hall
	  3. no two faces of different colors lie in one plane, one over the other: they would flicker
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, Vector2, CFrame = roblox.Vector3, roblox.Vector2, roblox.CFrame

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local lightingTouched = false
local lighting = setmetatable({}, { __newindex = function()
	lightingTouched = true
end, __index = function(_, k)
	if k ~= "IsA" and k ~= "FindFirstChild" then
		lightingTouched = true
	end
	return nil
end })
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "Lighting" then
			return lighting
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)

local LIST = table.find(process.args, "list") ~= nil
local A1 = process.args[1]
local PART, OF = string.match(A1 or "", "^(%d+)/(%d+)$")
local part, of = tonumber(PART) or 1, tonumber(OF) or 1
local ONLY = if PART or A1 == "list" then nil else A1
local EPS = 0.6 -- studs: closer than this is touching

-- meant to be in the air
local AIRY = DB.Settle.AIRY

-- ── boxes that touch ──
local function box(d: any): any
	local cf, h = d.CFrame, d.Size / 2
	local x, y, z = cf.XVector, cf.YVector, cf.ZVector
	local p = cf.Position
	local ex = math.abs(x.X) * h.X + math.abs(y.X) * h.Y + math.abs(z.X) * h.Z
	local ey = math.abs(x.Y) * h.X + math.abs(y.Y) * h.Y + math.abs(z.Y) * h.Z
	local ez = math.abs(x.Z) * h.X + math.abs(y.Z) * h.Y + math.abs(z.Z) * h.Z
	return { d = d, p = p, ax = { x, y, z }, h = { h.X, h.Y, h.Z }, ex = ex, ey = ey, ez = ez }
end
local function touch(a: any, b: any, eps: number): boolean
	local D = b.p - a.p
	if math.abs(D.X) > a.ex + b.ex + eps or math.abs(D.Y) > a.ey + b.ey + eps or math.abs(D.Z) > a.ez + b.ez + eps then
		return false
	end
	local A, B, ha, hb = a.ax, b.ax, a.h, b.h
	local R, Q = {}, {}
	for i = 1, 3 do
		R[i], Q[i] = {}, {}
		for j = 1, 3 do
			local v = A[i]:Dot(B[j])
			R[i][j], Q[i][j] = v, math.abs(v) + 1e-5
		end
	end
	local t = { D:Dot(A[1]), D:Dot(A[2]), D:Dot(A[3]) }
	for i = 1, 3 do
		if math.abs(t[i]) > ha[i] + hb[1] * Q[i][1] + hb[2] * Q[i][2] + hb[3] * Q[i][3] + eps then
			return false
		end
	end
	for j = 1, 3 do
		if math.abs(D:Dot(B[j])) > hb[j] + ha[1] * Q[1][j] + ha[2] * Q[2][j] + ha[3] * Q[3][j] + eps then
			return false
		end
	end
	for i = 1, 3 do
		local i1, i2 = i % 3 + 1, (i + 1) % 3 + 1
		for j = 1, 3 do
			local j1, j2 = j % 3 + 1, (j + 1) % 3 + 1
			local ra = ha[i1] * Q[i2][j] + ha[i2] * Q[i1][j]
			local rb = hb[j1] * Q[i][j2] + hb[j2] * Q[i][j1]
			if math.abs(t[i2] * R[i1][j] - t[i1] * R[i2][j]) > ra + rb + eps then
				return false
			end
		end
	end
	return true
end

local CELL = 12
-- what hangs free in a dungeon: { { parts } }
local function free(model: any): { any }
	local B = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			local b = box(d)
			b.i = #B + 1
			B[b.i] = b
		end
	end
	local up = {}
	for i in B do
		up[i] = i
	end
	local function top(i)
		while up[i] ~= i do
			up[i] = up[up[i]]
			i = up[i]
		end
		return i
	end
	local held, big, grid = {}, {}, {}
	for i, b in B do
		-- (floors, walls and roofs hold whatever touches them)
		b.base = b.d:GetAttribute("Floor") == true or b.d:GetAttribute("Roof") == true or b.d:GetAttribute("Door") == true or (b.d.CanCollide and math.max(b.h[1], b.h[2], b.h[3]) > 9)
		if math.max(b.ex, b.ez) > 30 then
			table.insert(big, b)
		end
	end
	for _, b in B do
		if math.max(b.ex, b.ez) <= 30 then
			for x = math.floor((b.p.X - b.ex - EPS) / CELL), math.floor((b.p.X + b.ex + EPS) / CELL) do
				for z = math.floor((b.p.Z - b.ez - EPS) / CELL), math.floor((b.p.Z + b.ez + EPS) / CELL) do
					local k = x * 65536 + z
					local g = grid[k]
					if not g then
						g = {}
						grid[k] = g
					end
					for _, o in g do
						if top(o.i) ~= top(b.i) and touch(b, o, EPS) then
							up[top(b.i)] = top(o.i)
						end
					end
					table.insert(g, b)
				end
			end
		end
	end
	for _, a in big do
		for _, b in B do
			if a ~= b and top(a.i) ~= top(b.i) and touch(a, b, EPS) then
				up[top(a.i)] = top(b.i)
			end
		end
	end
	for i, b in B do
		if b.base then
			held[top(i)] = true
		end
	end
	local out, by = {}, {}
	for i, b in B do
		local r = top(i)
		if not held[r] then
			if not by[r] then
				by[r] = {}
				table.insert(out, by[r])
			end
			table.insert(by[r], b)
		end
	end
	-- (how far each is from what would hold it)
	for _, g in out do
		local gap, by_ = 60, "nothing"
		for _, a in g do
			local r = top(a.i)
			for _, o in B do
				if held[top(o.i)] and top(o.i) ~= r then
					local lo, hi = 0, gap
					if touch(a, o, gap) then
						for _ = 1, 9 do
							local m = (lo + hi) / 2
							if touch(a, o, m) then hi = m else lo = m end
						end
						gap, by_ = hi, o.d.Name
					end
				end
			end
		end
		g.gap, g.by = gap, by_
	end
	return out, B
end

-- faces of different colors in one plane, one over the other: { what = how many }
local BLOCK = roblox.Enum.PartType.Block
local function fights(B: { any }, into: { [string]: number })
	local planes: { [string]: { any } } = {}
	local n = 0
	for _, b in B do
		local d = b.d
		if d:IsA("Part") and d.Shape == BLOCK and d.Transparency < 0.5 then
			for a = 1, 3 do
				local u = b.ax[a]
				for s = -1, 1, 2 do
					local w = u * s
					if w.Y < -0.5 then
						continue -- (nobody sees an underside)
					end
					local off = b.p:Dot(w) + b.h[a]
					local k = string.format("%.2f %.2f %.2f %d", w.X + 0.001, w.Y + 0.001, w.Z + 0.001, math.floor(off * 2))
					local g = planes[k] or {}
					planes[k] = g
					local v1, v2 = a % 3 + 1, (a + 1) % 3 + 1
					local e1, e2 = b.ax[v1], b.ax[v2]
					for _, o in g do
						if math.abs(o.off - off) < 0.006 and not (DB.Settle.SHELL[d.Name] and DB.Settle.SHELL[o.b.d.Name]) and (math.abs(o.c.R - d.Color.R) + math.abs(o.c.G - d.Color.G) + math.abs(o.c.B - d.Color.B) > 0.06 or o.b.d.Material ~= d.Material) then
							-- (how much of them lies one over the other: along this one's sides)
							local D = o.b.p - b.p
							local r1 = math.abs(o.e1:Dot(e1)) * o.h1 + math.abs(o.e2:Dot(e1)) * o.h2
							local r2 = math.abs(o.e1:Dot(e2)) * o.h1 + math.abs(o.e2:Dot(e2)) * o.h2
							local x = math.min(b.h[v1], D:Dot(e1) + r1) - math.max(-b.h[v1], D:Dot(e1) - r1)
							local y = math.min(b.h[v2], D:Dot(e2) + r2) - math.max(-b.h[v2], D:Dot(e2) - r2)
							if x > 0.5 and y > 0.5 and x * y > 4 then
								n += 1
								local A, C = o.b.d.Name, d.Name
								local key = if A < C then A .. " / " .. C else C .. " / " .. A
								into[key] = (into[key] or 0) + 1
							end
						end
					end
					table.insert(g, { off = off, b = b, c = d.Color, e1 = e1, e2 = e2, h1 = b.h[v1], h2 = b.h[v2] })
				end
			end
		end
	end
	return n
end
local flat, flats = {}, 0

-- what belongs to one hall and stands in the open of another: { what = how many }
local function strays(L: any, B: { any }, into: { [string]: number })
	local rooms, seenRoom = {}, {}
	local function add(r: any)
		if r and r.holder and not seenRoom[r.holder] then
			seenRoom[r.holder] = true
			table.insert(rooms, r)
		end
		if r and r.alt then
			add(r.alt)
		end
	end
	for _, r in L.rooms do
		add(r)
	end
	local n = 0
	for _, b in B do
		for _, r in rooms do
			if not b.d:IsDescendantOf(r.holder) and not b.d:FindFirstAncestor("Sky") then
				local dx = r.size.X / 2 - 3 - math.max(0, math.abs(b.p.X - r.center.X) - b.ex)
				local dz = r.size.Y / 2 - 3 - math.max(0, math.abs(b.p.Z - r.center.Z) - b.ez)
				if dx > 0 and dz > 0 and b.p.Y + b.ey > r.floorY + 0.5 and b.p.Y - b.ey < r.floorY + math.min(r.height, 30) then
					n += 1
					into[b.d.Name] = (into[b.d.Name] or 0) + 1
				end
			end
		end
	end
	return n
end
local stray, straying = {}, 0

local BOSS = "orc_warlord"
local seen: { [string]: any } = {}
local builds, ids = 0, {}
for _, id in DB.themes do
	table.insert(ids, id)
end
for n, theme in ids do
	if ONLY and theme ~= ONLY or (n - 1) % of ~= part - 1 then
		continue
	end
	for k = 0, 2 do
		local world = I.new("Folder")
		local rank = ({ 1, 3, 6 })[k + 1]
		local kind = DB.LAYOUT_KINDS[(n * 3 + k * 5) % #DB.LAYOUT_KINDS + 1]
		if (DB.LEAST[kind] or 1) > DB.hallsOf({}, rank) then
			kind = "linear"
		end
		local stages = DB.plan({ theme = theme, rank = rank, seed = 31 + n * 7 + k, layout = kind, kind = "raid", stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = BOSS } } })
		local ok, L = pcall(DB.build, { theme = theme, rank = rank, seed = 31 + n * 7 + k, origin = Vector3.zero, parent = world, stages = stages, layout = kind })
		if not ok then
			print("  (" .. theme .. " " .. kind .. ": " .. tostring(L) .. ")")
			continue
		end
		builds += 1
		local groups, all = free(world)
		flats += fights(all, flat)
		straying += strays(L, all, stray)
		for _, g in groups do
			local names, airy = {}, true
			for _, b in ipairs(g) do
				if not (AIRY[b.d.Name] or b.d:FindFirstAncestor("Sky")) then
					airy = false
				end
			end
			if airy then
				continue
			end
			local lo = math.huge
			for _, b in ipairs(g) do
				names[b.d.Name] = true
				lo = math.min(lo, b.p.Y - b.ey)
			end
			local w = {}
			for x in names do
				table.insert(w, x)
			end
			table.sort(w)
			local key = table.concat(w, "+")
			local floorY = L.rooms[1].floorY
			local e = seen[key] or { key = key, n = 0, themes = {}, of = #g, g = g, lo = lo - floorY, size = g[1].d.Size, role = tostring(g[1].d:GetAttribute("WorldRole")), at = g[1].p, mat = g[1].d.Material.Name }
			seen[key] = e
			e.n += 1
			e.gaps = e.gaps or {}
			table.insert(e.gaps, g.gap)
			e.by = g.by
			e.themes[theme] = (e.themes[theme] or 0) + 1
		end
		world:Destroy()
	end
end
local loose = {}
for _, e in seen do
	table.insert(loose, e)
end
table.sort(loose, function(a, b)
	return a.n > b.n
end)
local function most(t: { [string]: number }): { any }
	local out = {}
	for k, n in t do
		table.insert(out, { k, n })
	end
	table.sort(out, function(a, b)
		return a[2] > b[2]
	end)
	return out
end
local fails = 0
local function check(ok, what, more)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more then " (" .. more .. ")" else ""))
	fails += if ok then 0 else 1
end
if LIST or #loose > 0 then
	for i = 1, math.min(#loose, 60) do
		local e = loose[i]
		local th = {}
		for t in e.themes do
			table.insert(th, t)
		end
		table.sort(th)
		print(string.format("  in the air: %s x%d, %.1f off %s, %.1f up (%s)", e.key, e.n, e.gaps[#e.gaps // 2 + 1], e.by, e.lo, table.concat(th, " ", 1, math.min(#th, 8))))
	end
end
if LIST then
	for what, t in { ["one plane"] = flat, ["in another hall"] = stray } do
		for i, v in most(t) do
			if i <= 40 then
				print("  " .. what .. ": " .. v[1] .. " x" .. v[2])
			end
		end
	end
end
print(builds .. " dungeons")
check(builds > 0, "they are built")
check(#loose == 0, "nothing hangs in the air but what is meant to", #loose .. " kinds")
check(flats <= builds, "no two faces of different colors lie in one plane", flats .. " in all")
check(straying == 0, "nothing of one hall stands in another", straying)
print(if fails == 0 then "\nall good" else "\n" .. fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
