--!native
--!optimize 2
--[[
	A WHOLE ARC ISLAND TO MEASURE (no check by itself: tests/island_faults_check and tools/isle use it).
	The island as the server lays it, and as a player near by sees it: the blocks the client hides are hidden, the shapes
	it lays instead (Hunter/LandSkin, LavaLay) are there as triangles.

		Model.load(which, { late = true? }) -> W     late: after the eruption
		W.parts   { { name, cf, size, shape, solid, seen, part } }
		W.shapes  { { label, mat, pos, tri, col, b? } }   drawn by the client, in the island's own frame
		Model.index(W)                      makes the two below quick
		W.column(x, z) -> solids, seen      { lo, hi, who } of every solid over that place; { y, who } of every surface drawn
		W.ray(solid, o, d, far) -> t?, who  the first solid (or the first thing drawn) that way
]]
local Loader = require("./loader")
local process = require("@lune/process")
local roblox: any = require("@lune/roblox")
local task = require("@lune/task")
local I, V3 = roblox.Instance, roblox.Vector3
process.env.LIFESIM_PACK = "BitLeveling"

local floor, abs, min, max, sqrt = math.floor, math.abs, math.min, math.max, math.sqrt
local Model = {}
local MODULE = { kettlehorn = "Kettlehorn", jeju = "Jeju", saltwind = "SaltwindIsland" }

local shared, server
local function boot()
	if shared then
		return
	end
	Loader.globals = {
		Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
		Vector2 = roblox.Vector2, Vector3 = V3, CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum, warn = print, task = task,
	}
	shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	Loader.globals.game = { GetService = function(_, name)
		return if name == "ReplicatedStorage" then { WaitForChild = function()
			return shared
		end, FindFirstChild = function()
			return shared
		end } else {}
	end }
	server = Loader.preload(Loader.node("src/server", "Server", nil))
end
function Model.shared(): any
	boot()
	return shared
end

function Model.load(which: string, o: any?): any
	boot()
	local HL = server.HunterLive
	local Land = Loader.require(HL.IslandLand)
	local Island = Loader.require(HL[MODULE[which]])
	local Lib = Loader.require(shared.Hunter.LandSkin)
	local root = I.new("Model")
	root.Name = "Island_" .. which
	local B = Land.builder(root, V3.zero)
	Island.build(B, nil)
	if o and o.late and Island.change then
		if Island.drain then
			Island.drain(root, 1)
		end
		Island.change(root, Land.builder(root, V3.zero))
	end
	local W: any = { which = which, island = Island, land = Island.land(), root = root, parts = {}, shapes = {}, Land = Land }
	local ground, laid = {}, {}
	local Lay = if which == "kettlehorn" then Loader.require(shared.Hunter.LavaLay) else nil
	W.rules = if Lay then Loader.require(shared.Games.BitLeveling.LavaRules) else nil
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			local name = p.Name
			if Lib.GROUND[name] then
				table.insert(ground, p)
			end
			local worn = p:GetAttribute("WorldRole") ~= nil
			local hidden = Lib.chunks[name] or Lib.hides(name) and not worn or Lay and Lay.HIDES[name]
			if Lay and Lay.HIDES[name] then
				table.insert(laid, { name = name, cf = p.CFrame, size = p.Size, plate = p:GetAttribute("Plate"), tree = p:GetAttribute("Tree") })
			end
			local shape = if p:IsA("CornerWedgePart") then "CornerWedge" elseif p:IsA("WedgePart") then "Wedge" elseif p:IsA("Part") then p.Shape.Name else "Block"
			table.insert(W.parts, {
				name = name, cf = p.CFrame, size = p.Size, shape = shape, solid = p.CanCollide, worn = worn,
				seen = not hidden and (p.Transparency < 0.97 or worn), part = p, field = p:GetAttribute("Field"), color = p.Color, mat = p.Material.Name, clear = p.Transparency,
			})
		end
	end
	if root:GetAttribute("SkinCell") then
		local land = Lib.read(ground, V3.zero, root:GetAttribute("SkinCell"), root:GetAttribute("SkinShore"), root:GetAttribute("SkinStep"))
		land.scored = root:GetAttribute("SkinScored")
		Lib.grow(land, Lib.unpack(Lib.pack(root, V3.zero)))
		W.skin = land
		for _, t in Lib.tiles(land) do
			for mat, b in Lib.tile(land, t[1], t[2], true) do
				table.insert(W.shapes, { label = "skin " .. mat, mat = mat, pos = b.pos, tri = b.tri, col = b.col, skin = true })
			end
		end
	end
	if Lay then
		if o and o.lava then
			for _, p in W.parts do
				local f = p.field and W.rules.BY[p.field]
				if f and not f.own then
					p.cf += V3.new(0, W.rules.offset(f, 0, o.lava) - f.rest, 0)
				end
			end
		end
		for _, m in Lay.all(W.rules, W.skin, laid, o and o.lava or 0) do
			if m.kind ~= "puff" and #m.b.tri > 0 then
				local pos = table.create(#m.b.pos)
				for n, v in m.b.pos do
					pos[n] = m.cf:PointToWorldSpace(v * m.scale)
				end
				table.insert(W.shapes, { label = m.name or m.kind, mat = m.mat, pos = pos, tri = m.b.tri, col = m.b.col, color = m.color, field = m.field })
			end
		end
	end
	return W
end

-- ── rays ──
-- a convex part, by its own axes: what of a line lies in it
local function prep(p: any): any
	local cf, s = p.cf, p.size
	local a, r, u, b = cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector
	local hx, hy, hz = s.X / 2, s.Y / 2, s.Z / 2
	local ex, ey, ez = abs(r.X) * hx + abs(u.X) * hy + abs(b.X) * hz, abs(r.Y) * hx + abs(u.Y) * hy + abs(b.Y) * hz, abs(r.Z) * hx + abs(u.Z) * hy + abs(b.Z) * hz
	return { who = p, px = a.X, py = a.Y, pz = a.Z, rx = r.X, ry = r.Y, rz = r.Z, ux = u.X, uy = u.Y, uz = u.Z, bx = b.X, by = b.Y, bz = b.Z, hx = hx, hy = hy, hz = hz,
		shape = if p.shape == "Wedge" then 1 elseif p.shape == "Cylinder" then 2 elseif p.shape == "Ball" then 3 elseif p.shape == "CornerWedge" then 4 else 0,
		x0 = a.X - ex, x1 = a.X + ex, y0 = a.Y - ey, y1 = a.Y + ey, z0 = a.Z - ez, z1 = a.Z + ez }
end
Model.prep = prep
local function through(q: any, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number): (number?, number?)
	local wx, wy, wz = ox - q.px, oy - q.py, oz - q.pz
	local lx, ly, lz = wx * q.rx + wy * q.ry + wz * q.rz, wx * q.ux + wy * q.uy + wz * q.uz, wx * q.bx + wy * q.by + wz * q.bz
	local mx, my, mz = dx * q.rx + dy * q.ry + dz * q.rz, dx * q.ux + dy * q.uy + dz * q.uz, dx * q.bx + dy * q.by + dz * q.bz
	local t0, t1 = -1e9, 1e9
	local hx, hy, hz = q.hx, q.hy, q.hz
	local function slab(l: number, m: number, h: number): boolean
		if abs(m) < 1e-9 then
			return abs(l) <= h
		end
		local a, b = (-h - l) / m, (h - l) / m
		if a > b then
			a, b = b, a
		end
		t0, t1 = max(t0, a), min(t1, b)
		return t0 <= t1
	end
	if q.shape == 2 or q.shape == 3 then
		local A, B, C
		if q.shape == 2 then
			if not slab(lx, mx, hx) then
				return nil, nil
			end
			local r = min(hy, hz)
			A, B, C = my * my + mz * mz, ly * my + lz * mz, ly * ly + lz * lz - r * r
		else
			local r = min(hx, hy, hz)
			A, B, C = mx * mx + my * my + mz * mz, lx * mx + ly * my + lz * mz, lx * lx + ly * ly + lz * lz - r * r
		end
		if A < 1e-12 then
			if C > 0 then
				return nil, nil
			end
		else
			local D = B * B - A * C
			if D < 0 then
				return nil, nil
			end
			local s = sqrt(D)
			t0, t1 = max(t0, (-B - s) / A), min(t1, (-B + s) / A)
		end
		if t0 > t1 then
			return nil, nil
		end
		return t0, t1
	end
	if not slab(lx, mx, hx) or not slab(ly, my, hy) or not slab(lz, mz, hz) then
		return nil, nil
	end
	if q.shape == 1 then
		-- (a wedge: high at its back (+Z), down to its front: y/hy <= z/hz)
		local f0, fd = ly / hy - lz / hz, my / hy - mz / hz
		if abs(fd) < 1e-9 then
			if f0 > 0 then
				return nil, nil
			end
		elseif fd > 0 then
			t1 = min(t1, -f0 / fd)
		else
			t0 = max(t0, -f0 / fd)
		end
		if t0 > t1 then
			return nil, nil
		end
	end
	if q.shape == 4 then
		-- (a corner wedge: high over +X -Z: y/hy <= x/hx and y/hy <= -z/hz)
		for n = 0, 1 do
			local f0 = ly / hy + (if n == 0 then -lx / hx else lz / hz)
			local fd = my / hy + (if n == 0 then -mx / hx else mz / hz)
			if abs(fd) < 1e-9 then
				if f0 > 0 then
					return nil, nil
				end
			elseif fd > 0 then
				t1 = min(t1, -f0 / fd)
			else
				t0 = max(t0, -f0 / fd)
			end
		end
		if t0 > t1 then
			return nil, nil
		end
	end
	return t0, t1
end
Model.through = through

local CELL = 8
local function key(i: number, j: number): number
	return (i + 2048) * 4096 + j + 2048
end
function Model.index(W: any)
	local S, D, T = {}, {}, {} -- (solids, drawn parts, drawn triangles; by cell)
	local function lay(t: any, q: any, x0: number, x1: number, z0: number, z1: number)
		for i = floor(x0 / CELL), floor(x1 / CELL) do
			for j = floor(z0 / CELL), floor(z1 / CELL) do
				local k = key(i, j)
				local l = t[k]
				if l then
					l[#l + 1] = q
				else
					t[k] = { q }
				end
			end
		end
	end
	for _, p in W.parts do
		local q = prep(p)
		p.q = q
		if p.solid then
			lay(S, q, q.x0, q.x1, q.z0, q.z1)
		end
		if p.seen then
			lay(D, q, q.x0, q.x1, q.z0, q.z1)
		end
	end
	-- (a triangle: one corner, two sides, its box)
	for _, m in W.shapes do
		local pos, tri = m.pos, m.tri
		for n = 1, #tri, 3 do
			local a, b, c = pos[tri[n]], pos[tri[n + 1]], pos[tri[n + 2]]
			local ax, ay, az, bx, by, bz, cx, cy, cz = a.X, a.Y, a.Z, b.X, b.Y, b.Z, c.X, c.Y, c.Z
			local q = { ax, ay, az, bx - ax, by - ay, bz - az, cx - ax, cy - ay, cz - az, min(ay, by, cy), max(ay, by, cy), m }
			lay(T, q, min(ax, bx, cx), max(ax, bx, cx), min(az, bz, cz), max(az, bz, cz))
		end
	end
	local NONE = {}
	local function hit(q: any, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number): number?
		local e1x, e1y, e1z, e2x, e2y, e2z = q[4], q[5], q[6], q[7], q[8], q[9]
		local px, py, pz = dy * e2z - dz * e2y, dz * e2x - dx * e2z, dx * e2y - dy * e2x
		local det = e1x * px + e1y * py + e1z * pz
		if abs(det) < 1e-9 then
			return nil
		end
		local inv = 1 / det
		local sx, sy, sz = ox - q[1], oy - q[2], oz - q[3]
		local u = (sx * px + sy * py + sz * pz) * inv
		if u < -1e-4 or u > 1.0001 then
			return nil
		end
		local qx, qy, qz = sy * e1z - sz * e1y, sz * e1x - sx * e1z, sx * e1y - sy * e1x
		local v = (dx * qx + dy * qy + dz * qz) * inv
		if v < -1e-4 or u + v > 1.0001 then
			return nil
		end
		return (e2x * qx + e2y * qy + e2z * qz) * inv
	end
	function W.solids(x: number, z: number): { any }
		local out = {}
		for _, q in S[key(floor(x / CELL), floor(z / CELL))] or NONE do
			if x >= q.x0 and x <= q.x1 and z >= q.z0 and z <= q.z1 then
				local a, b = through(q, x, 0, z, 0, 1, 0)
				if a and b and b - a > 0.02 then
					out[#out + 1] = { a, b, q.who }
				end
			end
		end
		return out
	end
	function W.seen(x: number, z: number): { any }
		local out = {}
		local k = key(floor(x / CELL), floor(z / CELL))
		for _, q in D[k] or NONE do
			if x >= q.x0 and x <= q.x1 and z >= q.z0 and z <= q.z1 then
				local a, b = through(q, x, 0, z, 0, 1, 0)
				if a and b then
					out[#out + 1] = { a, q.who }
					out[#out + 1] = { b, q.who }
				end
			end
		end
		for _, q in T[k] or NONE do
			local t = hit(q, x, 0, z, 0, 1, 0)
			if t then
				out[#out + 1] = { t, q[12] }
			end
		end
		return out
	end
	-- level rays and slanting ones. solid: false looks at what is drawn. all: every surface on the way, unsorted
	function W.ray(solid: boolean, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, far: number, all: any?): (number?, any?)
		local best, who = far, nil
		local i, j, was = 0, 0, nil
		local y0, y1 = min(oy, oy + dy * far), max(oy, oy + dy * far)
		local n = math.ceil(far / 2.5)
		for s = 0, n do
			local t = far * s / n
			i, j = floor((ox + dx * t) / CELL), floor((oz + dz * t) / CELL)
			local k = key(i, j)
			if k ~= was then
				was = k
				for _, q in (if solid then S else D)[k] or NONE do
					if q.y1 >= y0 and q.y0 <= y1 then
						local a, b = through(q, ox, oy, oz, dx, dy, dz)
						if a and b then
							if all then
								all[#all + 1] = { a, q.who }
								all[#all + 1] = { b, q.who }
							end
							if a >= 0 and a < best then
								best, who = a, q.who
							elseif not solid and b >= 0 and a < 0 and b < best then
								best, who = b, q.who
							end
						end
					end
				end
				if not solid then
					for _, q in T[k] or NONE do
						if q[11] >= y0 and q[10] <= y1 then
							local a = hit(q, ox, oy, oz, dx, dy, dz)
							if a then
								if all then
									all[#all + 1] = { a, q[12] }
								end
								if a >= 0 and a < best then
									best, who = a, q[12]
								end
							end
						end
					end
				end
			end
		end
		return if who then best else nil, who
	end
end

-- ── where feet can get ──
Model.STEP, Model.JUMP, Model.HEAD = 4, 7, 5.2
-- the floors over a place: the tops of what is solid there, where a body fits over them
local function floorsAt(W: any, x: number, z: number): { any }
	local s = W.solids(x, z)
	local out = {}
	if #s == 0 then
		return out
	end
	table.sort(s, function(a, b)
		return a[1] < b[1]
	end)
	local hi, who = s[1][2], s[1][3]
	for n = 2, #s do
		if s[n][1] > hi + Model.HEAD then
			out[#out + 1] = { hi, who }
			hi, who = s[n][2], s[n][3]
		elseif s[n][2] > hi then
			hi, who = s[n][2], s[n][3]
		end
	end
	out[#out + 1] = { hi, who }
	return out
end
Model.floorsAt = floorsAt
-- everywhere a Hunter comes to on foot (and with a jump) from these places: { { x, y, z, who } }
function Model.reach(W: any, from: { { number } }): { any }
	local D = Model.STEP
	local cols: { [number]: any } = {}
	local function col(i: number, j: number): any
		local k = key(i, j)
		local c = cols[k]
		if not c then
			c = { f = floorsAt(W, i * D + 0.13, j * D + 0.17), seen = {} }
			cols[k] = c
		end
		return c
	end
	local out, at = {}, 1 -- (each remembers in [7] where it was come to from)
	local function go(i: number, j: number, y: number, up: number, di: number, dj: number)
		local c = col(i, j)
		for n, f in c.f do
			-- (and nothing between here and there: a wall is thinner than a step)
			-- (and down only as far as the first floor there)
			local over = c.f[n + 1]
			if f[1] - y <= up and f[1] > -1.6 and not c.seen[n] and not (over and over[1] <= y + 5)
				and (di == 0 and dj == 0 or not W.ray(true, (i - di) * D + 0.13, max(y, f[1]) + 1.7, (j - dj) * D + 0.17, di, 0, dj, 1 * D)) then
				-- (the highest he can stand on that isn't over his head)
				c.seen[n] = true
				out[#out + 1] = { i * D + 0.13, f[1], j * D + 0.17, f[2], i, j, at - 1 }
			end
		end
	end
	for _, p in from do
		go(floor(p[1] / D), floor(p[2] / D), p[3] or 1e3, 0, 0, 0)
	end
	while at <= #out do
		local q = out[at]
		at += 1
		for di = -1, 1 do
			for dj = -1, 1 do
				if di ~= 0 or dj ~= 0 then
					go(q[5] + di, q[6] + dj, q[2], Model.JUMP, di, dj)
				end
			end
		end
	end
	return out
end

-- ── what is wrong with it ──
-- a fault: { kind, who, x, y, z, by }. kinds:
--   "air"     you stand over what is drawn      "sunk"    you stand in what is drawn
--   "wall"    something solid that isn't drawn  "ghost"   rock that is drawn and lets you through
Model.LOOSE = { air = 1.3, sunk = 1.6, wall = 1.5, ghost = 2.6 }
local SOFT = {} -- (what is meant to be walked through)
for _, n in { "Turf", "Fern", "Leaf", "Crown", "Bush", "Weed", "Coral", "Surf", "Foam", "Kerb", "Pebble", "Tuft", "Flower", "Patch", "Rope", "RopeTie", "Shell", "Sign", "Banner", "LavaSheet", "DeepWater", "SpringPool", "Sea", "Water", "Grass" } do
	SOFT[n] = true
end
Model.SOFT = SOFT
function Model.faults(W: any, reached: { any }, every: number?): { any }
	local L = Model.LOOSE
	local out = {}
	local function add(kind, who, x, y, z, by)
		out[#out + 1] = { kind = kind, who = who, x = x, y = y, z = z, by = by }
	end
	local dirs = {}
	for a = 0, 7 do
		dirs[a + 1] = { math.cos(a * math.pi / 4), math.sin(a * math.pi / 4) }
	end
	local function named(w: any): string
		return w.label or w.name
	end
	for n, q in reached do
		if n % (every or 1) ~= 0 then
			continue
		end
		local x, y, z = q[1], q[2], q[3]
		-- feet
		local best, over = math.huge, nil
		local low = nil
		for _, s in W.seen(x, z) do
			local d = s[1] - y
			if abs(d) < abs(best) then
				best, low = d, s[2]
			end
			if d > L.sunk and d < 5 and not SOFT[named(s[2])] then
				over = s
			end
		end
		if best < -L.air or best > L.sunk then
			-- (on the edge of something steep: what is drawn is beside your feet and not under them)
			for _, d in dirs do
				if W.ray(false, x, y - 0.3, z, d[1], 0, d[2], 1.9) then
					best = 0
					break
				end
			end
		end
		if best < -L.air or best > L.sunk then
			add("air", q[4].name, x, y, z, if best == math.huge then 99 else best)
		elseif over and best > -0.3 and over[1] - y > L.sunk and not SOFT[named(over[2])] and named(over[2]):sub(1, 4) == "skin" then
			add("sunk", named(over[2]), x, y, z, over[1] - y)
		end
		-- and the body: what stops it, and what should
		for _, d in dirs do
			for _, up in { 1.9, 3.9 } do
				local t, who = W.ray(true, x, y + up, z, d[1], 0, d[2], 7)
				if t and t > 0.05 then
					-- (only grazed: you slide along it)
					local a, b = through(who.q, x, y + up, z, d[1], 0, d[2])
					if a and b and b - a < 2.5 then
						continue
					end
					local all = {}
					W.ray(false, x, y + up, z, d[1], 0, d[2], 9, all)
					local ok, near = false, 99
					for _, s in all do
						if s[1] > t then
							near = min(near, s[1] - t)
						end
						if s[1] > t - 3 and s[1] < t + L.wall then
							ok = true
							break
						end
					end
					-- (a slope: what you touch lies just over or just under what is drawn)
					if not ok then
						local hx, hz = x + d[1] * (t + 0.05), z + d[2] * (t + 0.05)
						for _, s in W.seen(hx, hz) do
							if abs(s[1] - y - up) < L.wall then
								ok = true
								break
							end
						end
					end
					if not ok then
						add("wall", who.name, x + d[1] * t, y + up, z + d[2] * t, near)
					end
				end
			end
		end
	end
	return out
end
-- the sides of the lava that can be seen: every 2 studs round each sheet, where nothing as high as its surface stands
-- just outside. at: where the sheets' tops are for that swell (-1, 0, 1)
function Model.edges(W: any, swell: number): { any }
	local out = {}
	local R = W.rules
	local sheets, falls = {}, {}
	for _, p in W.parts do
		if p.name == "LavaFall" then
			table.insert(falls, p)
		end
		if p.name == "LavaSheet" then
			local f = R.BY[p.field]
			table.insert(sheets, { p = p, f = f, top = p.part:GetAttribute("Rest") + R.offset(f, 0, if f.own then f.idle else swell) - f.rest })
		end
	end
	for _, s in sheets do
		local cf, h = s.p.part.CFrame, s.p.size / 2
		for side = 0, 3 do
			local a, b = if side < 2 then h.X else h.Z, if side < 2 then h.Z else h.X
			for k = 0, floor(a) do
				local u = -a + (k + 0.5) * 2 * a / (floor(a) + 1)
				local v = (b + 0.4) * (if side % 2 == 0 then 1 else -1)
				local p = cf * V3.new(if side < 2 then u else v, 0, if side < 2 then v else u)
				local hid = false
				for _, o in sheets do
					local q = o.p.part.CFrame:PointToObjectSpace(V3.new(p.X, cf.Y, p.Z))
					hid = hid or o ~= s and abs(q.X) <= o.p.size.X / 2 and abs(q.Z) <= o.p.size.Z / 2 and o.top > s.top - 1.2
				end
				-- (or the curtain of a fall hangs over it)
				for _, o in falls do
					local q = o.cf:PointToObjectSpace(V3.new(p.X, o.cf.Y, p.Z))
					hid = hid or abs(q.X) < o.size.X / 2 + 1 and abs(q.Z) < 6 and o.cf.Y + o.size.Y / 2 > s.top - 4.5
				end
				if not hid then
					local top = -99
					for _, e in W.solids(p.X, p.Z) do
						top = max(top, e[2])
					end
					-- (lava that lies under its bed isn't there to be seen)
					if top < s.top - 0.05 then
						table.insert(out, { kind = "edge", who = s.f.id, x = p.X, y = s.top, z = p.Z, by = s.top - top })
					end
				end
			end
		end
	end
	return out
end
-- the same by who, for reading
function Model.tell(list: { any }, most: number?)
	local by = {}
	for _, f in list do
		local k = f.kind .. "  " .. f.who
		local g = by[k]
		if not g then
			g = { n = 0, at = {} }
			by[k] = g
		end
		g.n += 1
		if g.n % 7 == 1 and #g.at < 6 then
			table.insert(g.at, string.format("(%d, %d, %d: %.1f)", f.x, f.y, f.z, f.by))
		end
	end
	local names = {}
	for k in by do
		table.insert(names, k)
	end
	table.sort(names, function(a, b)
		return by[a].n > by[b].n
	end)
	for i = 1, math.min(#names, most or 40) do
		print(string.format("    %5d  %-28s %s", by[names[i]].n, names[i], table.concat(by[names[i]].at, " ")))
	end
end

return Model
