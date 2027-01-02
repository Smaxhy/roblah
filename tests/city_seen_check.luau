--[[
	WHAT YOU SEE OF THE CITY, EVERY SIGN AND EVERY WALL OF IT (BitLeveling):
		lune run tests/city_seen_check [list] [plain|near|mid|far|all]      (plain, 15 s, when none is named)
	The whole city is built once, with the places on their lots, then looked at four ways: as plain parts, and with
	Hunter/SolidKit's shapes as they are near you, farther off and far.
	  1. nothing stands in front of a sign's words: straight on, from both sides and from the street below
	  2. the words fit their board and aren't pulled out of shape
	  3. no tree hides a shop's name from the pavement across the street
	  4. no two faces of different things lie in one plane (they flicker)
	  5. nothing hangs in the air
	  6. a block that stands in for a building from far off stays inside its walls; no sign is a blank board
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Scene = require("./city_scene")
local roblox = Scene.roblox
local CF = roblox.CFrame
-- (plain tables: a hundred times quicker to read here than the engine's own)
local V: any = {}
V.__index = V
local function vec(x: number, y: number, z: number): any
	return setmetatable({ X = x, Y = y, Z = z }, V)
end
V.__add = function(a, b)
	return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
V.__sub = function(a, b)
	return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
V.__mul = function(a, k)
	return vec(a.X * k, a.Y * k, a.Z * k)
end
function V:Dot(b)
	return self.X * b.X + self.Y * b.Y + self.Z * b.Z
end
function V:Cross(b)
	return vec(self.Y * b.Z - self.Z * b.Y, self.Z * b.X - self.X * b.Z, self.X * b.Y - self.Y * b.X)
end
function V:Len()
	return math.sqrt(self:Dot(self))
end
local V3 = { new = vec }
local function own(v: any): any
	return vec(v.X, v.Y, v.Z)
end
local LIST, only = false, nil
for _, a in process.args do
	if a == "list" then
		LIST = true
	elseif a ~= "--" then
		only = a
	end
end
local failures = 0
local clock = os.clock()
local function check(ok: boolean, msg: string, detail: any?)
	if LIST then
		print(string.format("   (%.1f s)", os.clock() - clock))
		clock = os.clock()
	end
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail then "\n        " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end

-- ── the boxes of it, in a grid ──
local CELL = 12
local boxes: { any }, grid: { [number]: { any } } = {}, {}
local seenBoxes = 0
local function cell(x: number, z: number): number
	return (x + 4000) * 8192 + z + 4000
end
local function pathOf(p: any): string
	local q = p
	while q and q:GetAttribute("WorldPiece") do
		p, q = q, q.Parent
	end
	return if q == nil or q == p then p.Name else q.Name .. ">" .. p.Name
end
local function gather()
	boxes, grid = {}, {}
	for _, p in Scene.root:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			local cf, s = p.CFrame, own(p.Size)
			local x, y, z = own(cf.XVector), own(cf.YVector), own(cf.ZVector)
			local h = V3.new(math.abs(x.X) * s.X + math.abs(y.X) * s.Y + math.abs(z.X) * s.Z, math.abs(x.Y) * s.X + math.abs(y.Y) * s.Y + math.abs(z.Y) * s.Z, math.abs(x.Z) * s.X + math.abs(y.Z) * s.Y + math.abs(z.Z) * s.Z) * 0.5
			local shape = if p.ClassName == "Part" then p.Shape.Name else p.ClassName
			if p:FindFirstChildOfClass("SpecialMesh") then
				shape = "Ball"
			end
			local c = own(cf.Position)
			local b = { p = p, c = c, x = x, y = y, z = z, hx = s.X / 2, hy = s.Y / 2, hz = s.Z / 2, lo = c - h, hi = c + h, shape = shape, color = own({ X = p.Color.R, Y = p.Color.G, Z = p.Color.B }), mat = p.Material.Name, clear = p.Transparency }
			b.square = (math.abs(x.X) + math.abs(x.Y) + math.abs(x.Z)) < 1.001 and (math.abs(y.X) + math.abs(y.Y) + math.abs(y.Z)) < 1.001
			table.insert(boxes, b)
			b.i = #boxes
			for gx = math.floor(b.lo.X / CELL), math.floor(b.hi.X / CELL) do
				for gz = math.floor(b.lo.Z / CELL), math.floor(b.hi.Z / CELL) do
					local k = cell(gx, gz)
					local g = grid[k]
					if not g then
						g = {}
						grid[k] = g
					end
					table.insert(g, b)
				end
			end
		end
	end
	seenBoxes = #boxes
end
-- the first thing between two points, and how far along (0..1)
local function between(a: any, b: any, skip: any, far: number?): (any, number)
	local d = b - a
	local best, who = 1, nil
	local x0, x1, z0, z1 = math.floor(math.min(a.X, b.X) / CELL), math.floor(math.max(a.X, b.X) / CELL), math.floor(math.min(a.Z, b.Z) / CELL), math.floor(math.max(a.Z, b.Z) / CELL)
	local lo, hi = vec(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)), vec(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z))
	for gx = x0, x1 do
		for gz = z0, z1 do
			for _, q in grid[cell(gx, gz)] or {} do
				if q.p == skip or q.clear > 0.6 or q.hi.X < lo.X or q.lo.X > hi.X or q.hi.Y < lo.Y or q.lo.Y > hi.Y or q.hi.Z < lo.Z or q.lo.Z > hi.Z then
					continue
				end
				local o = a - q.c
				local ox, oy, oz = o:Dot(q.x), o:Dot(q.y), o:Dot(q.z)
				local dx, dy, dz = d:Dot(q.x), d:Dot(q.y), d:Dot(q.z)
				if q.shape == "Ball" then
					ox, oy, oz, dx, dy, dz = ox / q.hx, oy / q.hy, oz / q.hz, dx / q.hx, dy / q.hy, dz / q.hz
					local A, B, C = dx * dx + dy * dy + dz * dz, ox * dx + oy * dy + oz * dz, ox * ox + oy * oy + oz * oz - 1
					local D = B * B - A * C
					if D > 0 then
						local t = (-B - math.sqrt(D)) / A
						if t >= 0 and t < best then
							best, who = t, q
						end
					end
					continue
				end
				local t0, t1 = 0, best
				local function slab(p0: number, v: number, h: number)
					if math.abs(v) < 1e-9 then
						if math.abs(p0) > h then
							t1 = -1
						end
					else
						local u, w = (-h - p0) / v, (h - p0) / v
						if u > w then
							u, w = w, u
						end
						t0, t1 = math.max(t0, u), math.min(t1, w)
					end
				end
				slab(ox, dx, q.hx)
				slab(oy, dy, q.hy)
				slab(oz, dz, q.hz)
				if t0 < t1 then
					best, who = t0, q
				end
			end
		end
	end
	return who, best
end

-- ── the signs ──
local TURN: any = { Front = { CF.new(), "X", "Y", "Z" }, Back = { CF.Angles(0, math.pi, 0), "X", "Y", "Z" }, Left = { CF.Angles(0, math.pi / 2, 0), "Z", "Y", "X" }, Right = { CF.Angles(0, -math.pi / 2, 0), "Z", "Y", "X" }, Top = { CF.Angles(-math.pi / 2, 0, 0), "X", "Z", "Y" } }
local WIDE = 0.62 -- (a heavy capital's width, in letter heights)
local signs = {}
local function readSigns()
	signs = {}
	for _, g in Scene.root:GetDescendants() do
		if g:IsA("SurfaceGui") and g.Parent:IsA("BasePart") and TURN[g.Face.Name] and g.Face.Name ~= "Top" then
			local p, t = g.Parent, TURN[g.Face.Name]
			local w, h, d = (p.Size :: any)[t[2]], (p.Size :: any)[t[3]], (p.Size :: any)[t[4]]
			local face = p.CFrame * t[1] * CF.new(0, 0, -d / 2)
			local px, py = g.CanvasSize.X, g.CanvasSize.Y
			local s = { p = p, face = face, w = w, h = h, at = own(face.Position), out = own(face.ZVector) * -1, right = own(face.XVector) * -1, up = own(face.YVector), pull = (w / px) / (h / py), rows = {}, words = "", gui = g }
			for _, l in g:GetDescendants() do
				if l:IsA("TextLabel") and l.Text ~= "" and l.TextTransparency < 0.9 then
					local lw, lh = l.Size.X.Scale * px + l.Size.X.Offset, l.Size.Y.Scale * py + l.Size.Y.Offset
					local lx, ly = l.Position.X.Scale * px + l.Position.X.Offset, l.Position.Y.Scale * py + l.Position.Y.Offset
					local rows = string.split(l.Text, "\n")
					local most = 0
					for _, r in rows do
						most = math.max(most, utf8.len(r) or #r)
					end
					local size = if l.TextScaled then math.min(lh / #rows / 1.1, lw / math.max(1, most * WIDE)) else l.TextSize
					table.insert(s.rows, { x = (lx + lw / 2) / px - 0.5, y = 0.5 - (ly + lh / 2) / py, w = math.min(lw, most * WIDE * size) / px, h = math.min(lh, size * #rows) / py, over = most * WIDE * size / lw, tall = size * #rows * 1.05 / lh, letter = size / py * h, out = lx < -1 or ly < -1 or lx + lw > px + 1 or ly + lh > py + 1 })
					s.words ..= (if s.words == "" then "" else " / ") .. string.gsub(l.Text, "\n", " ")
				end
			end
			if #s.rows > 0 then
				table.insert(signs, s)
			end
		end
	end
end
local WAYS = { { 0, 0, 0.09, "straight on" }, { 0.7, -0.1, 0.4, "from the left" }, { -0.7, -0.1, 0.4, "from the right" }, { 0, -0.35, 0.34, "from the street below" } }
local function tell(list: any): string
	local names = {}
	for k, e in list do
		table.insert(names, { k, e.n, e.say })
	end
	table.sort(names, function(a, b)
		return a[2] > b[2]
	end)
	local out = {}
	for i = 1, math.min(#names, if LIST then 400 else 14) do
		table.insert(out, string.format("%d x %s%s", names[i][2], names[i][1], if names[i][3] then "  e.g. " .. names[i][3] else ""))
	end
	return table.concat(out, "\n        ")
end
local function add(t: any, k: string, say: string?)
	t[k] = t[k] or { n = 0, say = say }
	t[k].n += 1
end
local function count(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local function place(v: any): string
	return string.format("(%.0f, %.1f, %.0f)", v.X, v.Y, v.Z)
end
local function covered(look: string)
	local bad = {}
	for _, s in signs do
		-- (from one side only is enough, where the other is a wall; a board at eye height is not read from below)
		local side = nil
		for w, way in WAYS do
			if w == 4 and s.at.Y < 7 then
				continue
			end
			local dir = (s.out + s.right * way[1] + V3.new(0, 1, 0) * way[2])
			dir *= 1 / dir:Len()
			local hit, n, by = 0, 0, {}
			for _, r in s.rows do
				for i = -4, 4 do
					for j = -1, 1 do
						local at = s.at + s.right * ((r.x + r.w * i / 8.4) * s.w) + s.up * ((r.y + r.h * j / 2.6) * s.h) + s.out * 0.01
						n += 1
						local who = between(at, at + dir * 9, s.p)
						-- (the climbing course in a rail city runs past its shops: those steps are to be jumped on)
						if who and not string.find(who.p.Name, "^Course") and who.p.Name ~= "Moss" then
							hit += 1
							by[pathOf(who.p)] = (by[pathOf(who.p)] or 0) + 1
						end
					end
				end
			end
			if hit / n > way[3] then
				local most, name = 0, "?"
				for k, c in by do
					if c > most then
						most, name = c, k
					end
				end
				local key, say = string.format("%s behind %s, %s", s.p.Name, name, way[4]), string.format("%q %d%% at %s", s.words, hit / n * 100, place(s.at))
				if w == 2 then
					side = { key, say }
				elseif w ~= 3 or side then
					add(bad, key, say)
					break
				end
			end
		end
	end
	check(count(bad) == 0, string.format("%s: the words of %d signs are free", look, #signs), tell(bad))
end
local function fits()
	local bad = {}
	for _, s in signs do
		for _, r in s.rows do
			if r.over > 1.02 or r.tall > 1.12 or r.out then
				add(bad, s.p.Name .. " too long for its board", s.words)
			elseif s.pull > 1.45 or s.pull < 0.69 then
				add(bad, string.format("%s pulled %.1f times as wide", s.p.Name, s.pull), s.words)
			elseif r.letter < 0.24 then
				add(bad, string.format("%s: letters of %.2f studs", s.p.Name, r.letter), s.words)
			end
		end
	end
	check(count(bad) == 0, "the words fit their boards", tell(bad))
end
-- a shop's name, from where people stand: across the street and along the pavement
local TREE = { StreetCrown = true, Crown = true, Leaves = true, StreetTrunk = true, TreeTrunk = true, Trunk = true, ["Garden crown"] = true }
local function trees()
	local bad = {}
	for _, s in signs do
		if s.p.Name == "ShopSign" or s.p.Name == "ShopFront" or s.p.Name == "PlaceSign" then
			for _, v in { { 0, 30 }, { 14, 26 }, { -14, 26 } } do
				local eye = s.at + s.out * v[2] + s.right * v[1]
				eye = V3.new(eye.X, 6, eye.Z)
				local hit, n, name = 0, 0, ""
				for _, r in s.rows do
					for i = -4, 4 do
						local at = s.at + s.right * ((r.x + r.w * i / 8.4) * s.w) + s.up * (r.y * s.h) + s.out * 0.01
						n += 1
						local who = between(at, eye, s.p)
						if who and TREE[who.p.Name] or who and who.p.Parent and TREE[who.p.Parent.Name] then
							hit += 1
							name = pathOf(who.p)
						end
					end
				end
				if hit / n > 0.34 then
					add(bad, string.format("%s hidden by %s", s.p.Name, name), string.format("%q %d%% at %s", s.words, hit / n * 100, place(s.at)))
					break
				end
			end
		end
	end
	return bad
end

-- ── faces in one plane ──
local function flicker(look: string)
	local bad = {}
	local AX = { "X", "Y", "Z" }
	local flat: any = { X = {}, Y = {}, Z = {} }
	for _, b in boxes do
		if b.square and b.shape ~= "Ball" and b.shape ~= "Cylinder" and b.clear < 0.5 then
			for k = 1, 3 do
				for side = 1, 2 do
					-- (an underside is seen from nowhere)
					if not (k == 2 and side == 2) then
						table.insert(flat[AX[k]], { at = if side == 1 then b.hi[AX[k]] else b.lo[AX[k]], side = side, b = b })
					end
				end
			end
		end
	end
	local function look2(a: any, b: any, k: number, side: number)
		local ax, u, v = AX[k], AX[k % 3 + 1], AX[(k + 1) % 3 + 1]
		local u0, u1, v0, v1 = math.max(a.lo[u], b.lo[u]), math.min(a.hi[u], b.hi[u]), math.max(a.lo[v], b.lo[v]), math.min(a.hi[v], b.hi[v])
		local ou, ov = u1 - u0, v1 - v0
		if ou < 0.3 or ov < 0.3 or ou * ov < 1.6 then
			return
		end
		local dc = math.abs(a.color.X - b.color.X) + math.abs(a.color.Y - b.color.Y) + math.abs(a.color.Z - b.color.Z)
		-- (the outer side of the mountains' bowl: nobody stands there)
		-- (and rock on the same rock is rock)
		if a.p.Name == "Rim" or b.p.Name == "Rim" or string.find(a.p.Name, "^cliff_") and string.find(b.p.Name, "^cliff_") then
			return
		end
		-- (far under the streets nobody looks)
		if k == 2 and a.hi.Y < -5 or k ~= 2 and v1 < -5 and v == "Y" or k ~= 2 and u1 < -5 and u == "Y" then
			return
		end
		if dc < 0.07 and a.mat == b.mat then
			return
		end
		-- (only where it can be seen: a point of it with nothing over it)
		local pa = (if side == 1 then a.hi[ax] + 0.02 else a.lo[ax] - 0.02)
		for _, e in { { 0, 0 }, { 0.3, 0.3 }, { -0.3, 0.3 }, { 0.3, -0.3 }, { -0.3, -0.3 } } do
			local at: any = { [u] = (u0 + u1) / 2 + e[1] * ou, [v] = (v0 + v1) / 2 + e[2] * ov, [ax] = pa }
			local from = V3.new(at.X, at.Y, at.Z)
			at[ax] += if side == 1 then 0.6 else -0.6
			if not between(from, V3.new(at.X, at.Y, at.Z), nil) then
				local m, n = pathOf(a.p), pathOf(b.p)
				if m > n then
					m, n = n, m
				end
				add(bad, m .. " = " .. n, string.format("%.0f studs at %s, %s", ou * ov, place(from), (if side == 1 then "+" else "-") .. ax))
				return
			end
		end
	end
	for k = 1, 3 do
		local list = flat[AX[k]]
		if LIST then
			print("   ", AX[k], #list, os.clock() - clock)
		end
		local u = AX[k % 3 + 1]
		if u == "Y" then
			u = AX[(k + 1) % 3 + 1]
		end
		-- (the faces of one plane, sorted along one way: only neighbours are laid against each other)
		table.sort(list, function(a, b)
			return a.at < b.at
		end)
		local i = 1
		while i <= #list do
			local j = i
			while j < #list and list[j + 1].at - list[j].at < 0.006 do
				j += 1
			end
			for side = 1, 2 do
				local row = {}
				for q = i, j do
					if list[q].side == side then
						table.insert(row, list[q].b)
					end
				end
				table.sort(row, function(a, b)
					return a.lo[u] < b.lo[u]
				end)
				-- (the long ones are kept aside, or everything would be laid against the ground)
				local long, short = {}, {}
				for _, b in row do
					table.insert(if b.hi[u] - b.lo[u] > 60 then long else short, b)
				end
				for x = 1, #short do
					local y = x + 1
					while y <= #short and short[y].lo[u] < short[x].hi[u] - 0.3 do
						look2(short[x], short[y], k, side)
						y += 1
					end
				end
				for x, a in long do
					for y = x + 1, #long do
						look2(a, long[y], k, side)
					end
					for _, b in short do
						look2(a, b, k, side)
					end
				end
			end
			i = j + 1
		end
	end
	check(count(bad) == 0, look .. ": no two faces fight for one plane", tell(bad))
end

local function whose(p: any): string
	local q = p
	while q do
		if q:GetAttribute("Place") then
			return " of " .. q:GetAttribute("Place")
		end
		q = q.Parent
	end
	return ""
end

-- ── in the air ──
local function touch(a: any, b: any, gap: number): boolean
	if a.lo.X > b.hi.X + gap or b.lo.X > a.hi.X + gap or a.lo.Y > b.hi.Y + gap or b.lo.Y > a.hi.Y + gap or a.lo.Z > b.hi.Z + gap or b.lo.Z > a.hi.Z + gap then
		return false
	end
	if a.square and b.square then
		return true
	end
	local d = b.c - a.c
	local function apart(n: any): boolean
		local r = math.abs(n:Dot(a.x)) * a.hx + math.abs(n:Dot(a.y)) * a.hy + math.abs(n:Dot(a.z)) * a.hz + math.abs(n:Dot(b.x)) * b.hx + math.abs(n:Dot(b.y)) * b.hy + math.abs(n:Dot(b.z)) * b.hz
		return math.abs(d:Dot(n)) > r + gap
	end
	for _, n in { a.x, a.y, a.z, b.x, b.y, b.z } do
		if apart(n) then
			return false
		end
	end
	for _, m in { a.x, a.y, a.z } do
		for _, n in { b.x, b.y, b.z } do
			local c = m:Cross(n)
			if c:Len() > 0.05 and apart(c * (1 / c:Len())) then
				return false
			end
		end
	end
	return true
end
local function floating(look: string)
	-- (farther off a few shapes are left out: half a stud there is nothing)
	local GAP = if look == "mid" or look == "far" then 0.55 else 0.16
	local held, queue = {}, {}
	for _, b in boxes do
		if b.lo.Y < 1.3 then
			held[b.i] = true
			table.insert(queue, b)
		end
	end
	local k = 1
	while k <= #queue do
		local b = queue[k]
		k += 1
		for gx = math.floor((b.lo.X - 0.6) / CELL), math.floor((b.hi.X + 0.6) / CELL) do
			for gz = math.floor((b.lo.Z - 0.6) / CELL), math.floor((b.hi.Z + 0.6) / CELL) do
				for _, q in grid[cell(gx, gz)] or {} do
					if not held[q.i] and touch(b, q, GAP) then
						held[q.i] = true
						table.insert(queue, q)
					end
				end
			end
		end
	end
	local bad = {}
	for _, b in boxes do
		if not held[b.i] and b.p.Name ~= "Steam" then
			add(bad, pathOf(b.p) .. whose(b.p), place(b.c))
		end
	end
	check(count(bad) == 0, look .. ": nothing hangs in the air", tell(bad))
end

-- ── stand-ins and blank boards ──
local function blanks(look: string)
	local bad = {}
	for _, b in boxes do
		local n = b.p.Name
		if n == "FarBuilding" then
			local out = 0
			for _, e in { { b.x, b.hx, b.z, b.hz }, { b.x * -1, b.hx, b.z, b.hz }, { b.z, b.hz, b.x, b.hx }, { b.z * -1, b.hz, b.x, b.hx } } do
				for _, s in { -0.8, 0, 0.8 } do
					local from = b.c + e[1] * (e[2] + 0.01) + e[3] * (e[4] * s)
					-- (a wall starts before it: walking out of it you come through one)
					local inside = false
					for _, q in grid[cell(math.floor(from.X / CELL), math.floor(from.Z / CELL))] or {} do
						if q ~= b then
							local o = from - q.c
							if math.abs(o:Dot(q.x)) < q.hx and math.abs(o:Dot(q.y)) < q.hy and math.abs(o:Dot(q.z)) < q.hz then
								inside = true
								break
							end
						end
					end
					out += if inside then 0 else 1
				end
			end
			if out > 0 then
				add(bad, "a far stand-in comes through the walls", place(b.c))
			end
		elseif (string.find(n, "Sign") or string.find(n, "Board") or string.find(n, "[Nn]ame") ) and not b.p:GetAttribute("WorldPiece") and not b.p:GetAttribute("WorldRole") and b.hy > 0.5 and math.max(b.hx, b.hz) > 1 and math.min(b.hx, b.hz) < 0.6 then
			local words = b.p:FindFirstChildOfClass("SurfaceGui") ~= nil
			if not words then
				-- (something drawn on it, or it is the back of a board that has words)
				for gx = math.floor(b.lo.X / CELL), math.floor(b.hi.X / CELL) do
					for gz = math.floor(b.lo.Z / CELL), math.floor(b.hi.Z / CELL) do
						for _, q in grid[cell(gx, gz)] or {} do
							if q ~= b and q.p:FindFirstChildOfClass("SurfaceGui") and touch(b, q, 0.1) then
								words = true
							elseif q ~= b and q.hy * math.max(q.hx, q.hz) < b.hy * math.max(b.hx, b.hz) * 1.05 and (q.c - b.c):Len() < math.max(b.hx, b.hz, b.hy) and touch(b, q, 0.1) then
								words = true
							end
						end
					end
				end
			end
			-- (from far off the boards of the lots carry no words)
			if not words and look ~= "far" then
				add(bad, n .. " is a blank board", place(b.c))
			end
		end
	end
	check(count(bad) == 0, "no blank boards, and the far stand-ins stay inside their walls", tell(bad))
end

-- ── the looks ──
local t0 = os.clock()
local function lots(detail: string, owned: boolean): { any }
	return Scene.lots(detail, owned)
end
local function undress()
	for _, p in Scene.city:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("WorldDressed") then
			Scene.WorldKit.undressOne(p)
		end
	end
end
for _, look in { { "plain", "full", false }, { "near", "full", true }, { "mid", "lite", false }, { "far", "far", true } } do
	if (only or "plain") ~= "all" and (only or "plain") ~= look[1] then
		continue
	end
	local name = look[1]
	local mine = lots(look[2], look[3])
	if name ~= "plain" then
		undress()
		Scene.dress(nil, ({ near = Scene.SolidKit.NEAR[1][2], mid = Scene.SolidKit.NEAR[2][2], far = Scene.SolidKit.NEAR[3][2] } :: any)[name])
	end
	gather()
	readSigns()
	print(string.format("%s: %d parts, %d signs (%.1f s)", name, seenBoxes, #signs, os.clock() - t0))
	covered(name)
	if name == "plain" or name == "near" then
		fits()
	end
	local bad = trees()
	check(count(bad) == 0, name .. ": every shop's name can be read from across the street", tell(bad))
	flicker(name)
	floating(name)
	blanks(name)
	for _, m in mine do
		m:Destroy()
	end
end
print(string.format("%.1f s", os.clock() - t0))
print(if failures == 0 then "city_seen_check: all ok" else "city_seen_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
