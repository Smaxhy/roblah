--!native
--[[
	NOTHING FLOATS, NOTHING GAPES (the built city and every far place). The owner, having played it:
	"alot of buildings have gaps and are flying".
		lune run tests/world_gaps_check [all]     (all: print every offender, not the worst twelve)

	Every part a player can see is measured by what is really drawn: the packed mesh's own vertices
	(Hunter/KitPack, as each client builds them), a loose piece of a mesh on its own, or the plain
	part. Both looks are checked: the meshes near the camera, and the plain parts further off or
	before the meshes are built.

	  1. a mesh fills its box (Roblox stretches a mesh's own bounds to the part's Size)
	  2. everything seen is held up: it touches something that touches ... the ground
	  3. every building stands on its ground, and so does everything set down on it
	  4. no building has a hole you can see through where its wall should be
	  5. a building that falls takes its signs and shopfronts with it
	  6. what the client always has stands on ground the client always has
	  7. a part is only hidden once every mesh that replaces it is there
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame
local ALL = false
local ASK: string? = nil
for _, a in process.args do
	ALL = ALL or a == "all"
	ASK = string.match(a, "^ask=(.+)$") or ASK
end
local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil or tostring(detail) == "" then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end
local Frames = require("./cframe") -- (lune's own CFrame.lookAt turns the wrong way)
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = Frames, Color3 = roblox.Color3,
	Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = function(...)
		print("  warn", ...)
	end,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local KitCodec = Loader.require(shared.Hunter.KitCodec)
local WorldKit = Loader.require(shared.Hunter.WorldKit)
local Map = Loader.require(server.HunterLive.Map)
local root = I.new("Folder")
local city = Map.build(root)

-- ── the meshes: each one's loose pieces, as boxes in the unit box ────────────────────────
print("1. the meshes")
local LOOSE: { [string]: { any } } = {}
do
	local short = {}
	for _, e in KitCodec.entries("world") do
		local m = KitCodec.load(e)
		local n = m.nv
		local parent = table.create(n, 0)
		local px, py, pz = table.create(n, 0), table.create(n, 0), table.create(n, 0)
		local seen = {}
		for i = 1, n do
			local x, y, z = KitCodec.position(m, i - 1)
			px[i], py[i], pz[i] = x, y, z
			local k = math.floor(x * 4096 + 0.5) * 73856093 + math.floor(y * 4096 + 0.5) * 19349663 + math.floor(z * 4096 + 0.5) * 83492791
			parent[i] = seen[k] or i
			seen[k] = seen[k] or i
		end
		local function find(i)
			while parent[i] ~= i do
				parent[i] = parent[parent[i]]
				i = parent[i]
			end
			return i
		end
		local tb = KitCodec.triangles(m)
		for t = 0, m.nt - 1 do
			local a = find(buffer.readu32(tb, t * 12) + 1)
			local b = find(buffer.readu32(tb, t * 12 + 4) + 1)
			local c = find(buffer.readu32(tb, t * 12 + 8) + 1)
			parent[b] = a
			parent[find(c)] = a
		end
		local by, list = {}, {}
		local lo, hi = { 9, 9, 9 }, { -9, -9, -9 }
		for i = 1, n do
			local r = find(i)
			local b = by[r]
			if not b then
				b = { 9, 9, 9, -9, -9, -9 }
				by[r] = b
				table.insert(list, b)
			end
			local p = { px[i], py[i], pz[i] }
			for k = 1, 3 do
				b[k], b[k + 3] = math.min(b[k], p[k]), math.max(b[k + 3], p[k])
				lo[k], hi[k] = math.min(lo[k], p[k]), math.max(hi[k], p[k])
			end
		end
		LOOSE[e[1]] = list
		for k = 1, 3 do
			if math.abs(lo[k] + 0.5) > 0.004 or math.abs(hi[k] - 0.5) > 0.004 then
				table.insert(short, string.format("%s %s %.3f..%.3f", e[1], ({ "X", "Y", "Z" })[k], lo[k], hi[k]))
			end
		end
	end
	check(#short == 0, "every packed mesh fills its box", table.concat(short, "; ", 1, math.min(#short, 12)))
end

-- ── what is seen, as boxes ─────────────────────────────────────────────────────────────
local function cframeOf(p)
	return if p.CFrame.Position.Magnitude < 1e-6 and p.Position.Magnitude > 1e-6 then CF.new(p.Position) * (p.CFrame - p.CFrame.Position) else p.CFrame
end
local function boxOf(cf, cx, cy, cz, hx, hy, hz)
	local c = cf * V3.new(cx, cy, cz)
	local r, u, b = cf.RightVector, cf.UpVector, -cf.LookVector
	local ex = math.abs(r.X) * hx + math.abs(u.X) * hy + math.abs(b.X) * hz
	local ey = math.abs(r.Y) * hx + math.abs(u.Y) * hy + math.abs(b.Y) * hz
	local ez = math.abs(r.Z) * hx + math.abs(u.Z) * hy + math.abs(b.Z) * hz
	return { c.X, c.Y, c.Z, r.X, r.Y, r.Z, u.X, u.Y, u.Z, b.X, b.Y, b.Z, hx, hy, hz, c.X - ex, c.X + ex, c.Y - ey, c.Y + ey, c.Z - ez, c.Z + ez }
end
-- two boxes within `slack` of each other (separating axes)
local function touch(a, b, slack: number): boolean
	if a[16] > b[17] + slack or b[16] > a[17] + slack or a[18] > b[19] + slack or b[18] > a[19] + slack or a[20] > b[21] + slack or b[20] > a[21] + slack then
		return false
	end
	local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	for pass = 1, 2 do
		local p, q = if pass == 1 then a else b, if pass == 1 then b else a
		for k = 0, 2 do
			local x, y, z = p[4 + k * 3], p[5 + k * 3], p[6 + k * 3]
			local reach = p[13 + k] + slack
			for j = 0, 2 do
				reach += math.abs(x * q[4 + j * 3] + y * q[5 + j * 3] + z * q[6 + j * 3]) * q[13 + j]
			end
			if math.abs(dx * x + dy * y + dz * z) > reach then
				return false
			end
		end
	end
	return true
end

-- (an Instance is handed back as a fresh reference here: parts go by number, a parent by its own)
local parts, family = {}, {}
do
	local n = 0
	for _, p in city:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.97 then
			table.insert(parts, p)
			local up = p.Parent
			local id = up:GetAttribute("GapId")
			if not id then
				n += 1
				id = n
				up:SetAttribute("GapId", id)
			end
			family[#parts] = id
			-- (setting Position moves the CFrame in the engine; here they are kept apart)
			p.CFrame = cframeOf(p)
		end
	end
end
local function nameOf(p): string
	local at = cframeOf(p).Position
	local up = {}
	local q = p.Parent
	while q and q ~= city do
		table.insert(up, 1, q.Name)
		q = q.Parent
	end
	return string.format("%s/%s%s at %.0f, %.1f, %.0f", table.concat(up, "/"), p.Name, if p:GetAttribute("WorldRole") then " (" .. p:GetAttribute("WorldRole") .. ")" else "", at.X, at.Y, at.Z)
end
-- the pieces each part is drawn as: nil when it isn't drawn at all
local function scene(meshes: boolean)
	local nodes = {}
	local covers, drawn = {}, {}
	for i, p in parts do
		local cf, s = cframeOf(p), p.Size
		local list = nil
		local role = p:GetAttribute("WorldRole")
		if meshes and role then
			local pieces = WorldKit.pieces(p)
			if pieces and #pieces > 0 then
				local turn = p:GetAttribute("WorldTurn") or 0
				local f = if turn ~= 0 then cf * CF.Angles(0, math.rad(turn), 0) else cf
				local size = if math.floor(turn / 90 + 0.5) % 2 == 1 then V3.new(s.Z, s.Y, s.X) else s
				list = {}
				local lo, hi = V3.new(9e9, 9e9, 9e9), V3.new(-9e9, -9e9, -9e9)
				for _, pc in pieces do
					lo, hi = lo:Min(pc.c - pc.s / 2), hi:Max(pc.c + pc.s / 2)
					for _, b in LOOSE[pc.mesh] or {} do
						local sx, sy, sz = pc.s.X * size.X, pc.s.Y * size.Y, pc.s.Z * size.Z
						table.insert(list, boxOf(f, pc.c.X * size.X + (b[1] + b[4]) / 2 * sx, pc.c.Y * size.Y + (b[2] + b[5]) / 2 * sy, pc.c.Z * size.Z + (b[3] + b[6]) / 2 * sz,
							(b[4] - b[1]) / 2 * sx, (b[5] - b[2]) / 2 * sy, (b[6] - b[3]) / 2 * sz))
					end
				end
				local entry = WorldKit.DATA.roles[role]
				if WorldKit.coversOf(p) then
					table.insert(drawn, { of = family[i], f = f, mid = (lo + hi) / 2 * size, half = (hi - lo) / 2 * size + V3.one * 0.35, entry = entry })
				end
				if entry.keep then
					table.insert(list, boxOf(cf, 0, 0, 0, s.X / 2, s.Y / 2, s.Z / 2))
				end
			end
		end
		if not list then
			if meshes and p:GetAttribute("WorldCover") then
				table.insert(covers, i)
			end
			local shape = if p:IsA("Part") then p.Shape.Name else "Block"
			local hx, hy, hz = s.X / 2, s.Y / 2, s.Z / 2
			if shape == "Ball" then
				local r = math.min(hx, hy, hz)
				hx, hy, hz = r, r, r
			elseif shape == "Cylinder" then
				local r = math.min(hy, hz)
				hy, hz = r, r
			end
			list = { boxOf(cf, 0, 0, 0, hx, hy, hz) }
		end
		nodes[i] = list
	end
	if meshes then
		local by = {}
		for _, d in drawn do
			by[d.of] = by[d.of] or {}
			table.insert(by[d.of], d)
		end
		for _, i in covers do
			for _, d in by[family[i]] or {} do
				local l = CF.new():ToObjectSpace(d.f * CF.new(d.mid)):PointToObjectSpace(cframeOf(parts[i]).Position)
				if math.abs(l.X) <= d.half.X and math.abs(l.Y) <= d.half.Y and math.abs(l.Z) <= d.half.Z then
					nodes[i] = nil
					break
				end
			end
		end
	end
	return nodes
end

local clock = os.clock()
local function lap(what)
	if ALL then
		print(string.format("  [%s %.1f s]", what, os.clock() - clock))
	end
	clock = os.clock()
end
local SLACK = 0.12
local CELL = 24
local SCENES: { [boolean]: any } = {}
local function study(what: string, meshes: boolean, keep: ((number, any) -> boolean)?)
	local whole = SCENES[meshes] or scene(meshes)
	SCENES[meshes] = whole
	local nodes = whole
	if keep then
		nodes = {}
		for i, p in parts do
			nodes[i] = if keep(i, p) then whole[i] else nil
		end
	end
	lap("scene")
	-- (a node: the loose pieces of one part that touch each other)
	local N, owner, ofPart = {}, {}, {}
	for i, p in parts do
		local list = nodes[i]
		if not list then
			continue
		end
		local left = table.clone(list)
		while #left > 0 do
			local group = { table.remove(left) }
			local g = 1
			while g <= #group do
				for j = #left, 1, -1 do
					if touch(group[g], left[j], SLACK) then
						table.insert(group, left[j])
						left[j] = left[#left]
						left[#left] = nil
					end
				end
				g += 1
			end
			table.insert(N, group)
			table.insert(owner, p)
			table.insert(ofPart, i)
		end
	end
	local grid: { [number]: { any } } = {}
	local function cells(b)
		return math.floor((b[16] - SLACK) / CELL), math.floor((b[17] + SLACK) / CELL), math.floor((b[20] - SLACK) / CELL), math.floor((b[21] + SLACK) / CELL)
	end
	local big = {}
	for i, group in N do
		for _, b in group do
			local x0, x1, z0, z1 = cells(b)
			if (x1 - x0) * (z1 - z0) > 400 then
				table.insert(big, { b, i })
				continue
			end
			for x = x0, x1 do
				for z = z0, z1 do
					local k = x * 100003 + z
					local c = grid[k]
					if not c then
						c = {}
						grid[k] = c
					end
					table.insert(c, { b, i })
				end
			end
		end
	end
	lap("groups")
	local held = table.create(#N, false)
	local queue = {}
	for i, p in owner do
		local s = p.Size
		if (s.X >= 90 and s.Z >= 28 or s.Z >= 90 and s.X >= 28) and N[i][1][19] < 1 then
			held[i] = true
			table.insert(queue, i)
		end
	end
	local at = 1
	while at <= #queue do
		local i = queue[at]
		at += 1
		for _, b in N[i] do
			for _, o in big do
				if not held[o[2]] and touch(b, o[1], SLACK) then
					held[o[2]] = true
					table.insert(queue, o[2])
				end
			end
			local x0, x1, z0, z1 = cells(b)
			for x = x0, x1 do
				for z = z0, z1 do
					for _, o in grid[x * 100003 + z] or {} do
						if not held[o[2]] and touch(b, o[1], SLACK) then
							held[o[2]] = true
							table.insert(queue, o[2])
						end
					end
				end
			end
		end
	end
	lap("spread")
	local loose = {}
	for i, p in owner do
		if not held[i] then
			local vol, low = 0, math.huge
			for _, b in N[i] do
				vol += b[13] * b[14] * b[15] * 8
				low = math.min(low, b[18])
			end
			table.insert(loose, { p = p, vol = vol, low = low, i = i })
		end
	end
	table.sort(loose, function(a, b)
		return a.vol > b.vol
	end)
	-- how far it is from the nearest thing that is held up, and what that is
	local function nearest(i)
		local reach = 0.25
		while reach < 40 do
			local best = nil
			for _, b in N[i] do
				for _, o in big do
					if held[o[2]] and touch(b, o[1], reach / 2) then
						best = o[2]
					end
				end
				for x = math.floor((b[16] - reach) / CELL), math.floor((b[17] + reach) / CELL) do
					for z = math.floor((b[20] - reach) / CELL), math.floor((b[21] + reach) / CELL) do
						for _, o in grid[x * 100003 + z] or {} do
							if held[o[2]] and touch(b, o[1], reach / 2) then
								best = o[2]
							end
						end
					end
				end
			end
			if best then
				return string.format("under %.2g studs from %s", reach, owner[best].Name)
			end
			reach *= 1.6
		end
		return "nothing near"
	end
	local kinds, order = {}, {}
	for _, l in loose do
		local role = l.p:GetAttribute("WorldRole")
		local key = l.p.Name .. (if role then "/" .. role else "")
		if not kinds[key] then
			kinds[key] = { n = 0, first = nameOf(l.p), vol = l.vol, i = l.i }
			table.insert(order, key)
		end
		kinds[key].n += 1
	end
	if ASK then
		for _, l in loose do
			if l.p.Name == ASK then
				print("   ?", nameOf(l.p), nearest(l.i), l.p.Size)
			end
		end
	end
	check(#loose == 0, string.format("%s: everything seen is held up (%d pieces of %d parts)", what, #N, #parts), string.format("%d floating, of %d kinds", #loose, #order))
	for k = 1, math.min(#order, if ALL then #order else 12) do
		local e = kinds[order[k]]
		print(string.format("          %4d x %-34s %s: %s (%.0f cubic studs)", e.n, order[k], e.first, nearest(e.i), e.vol))
	end
	return N, ofPart, held, grid, big
end
print("2. held up")
local t0 = os.clock()
local _, ofPart, _, grid, big = study("the meshes", true)
study("the plain parts", false)

print("3. on its ground")
do
	-- (a mass is stood on something under it, not only leaning on what is beside it: looked at under
	-- its middle, its corners and its sides)
	local bad, n = {}, 0
	local nodes = SCENES[true]
	for i, p in parts do
		local s = p.Size
		if not nodes[i] or not p.CanCollide or p.Name == "TunnelDark" or s.Y < 6 or s.X * s.Y * s.Z < 1500 then
			continue
		end
		local cf = cframeOf(p)
		if cf.UpVector.Y < 0.99 then
			continue
		end
		n += 1
		local low = cf.Position.Y - s.Y / 2
		local on = 0
		for ax = -4, 4 do
			for az = -4, 4 do
				if on > 0 then
					break
				end
				local q = cf * V3.new(ax * s.X * 0.11, -s.Y / 2, az * s.Z * 0.11)
				local found = false
				local function try(o)
					local b = o[1]
					local dx, dy, dz = q.X - b[1], math.clamp(low, b[18], b[19]) - b[2], q.Z - b[3]
					-- (that box has its top at this point, a hand's width of slack, or this foot goes down into it)
					if ofPart[o[2]] ~= i and b[19] > low - 0.14 and b[18] < low + s.Y * 0.4 and math.abs(dx * b[4] + dy * b[5] + dz * b[6]) < b[13] + 0.1 and math.abs(dx * b[7] + dy * b[8] + dz * b[9]) < b[14] + 0.1 and math.abs(dx * b[10] + dy * b[11] + dz * b[12]) < b[15] + 0.1 then
						found = true
					end
				end
				for _, o in big do
					try(o)
				end
				for _, o in grid[math.floor(q.X / CELL) * 100003 + math.floor(q.Z / CELL)] or {} do
					if found then
						break
					end
					try(o)
				end
				on += if found then 1 else 0
			end
		end
		if on == 0 then
			table.insert(bad, { on = on, vol = s.X * s.Y * s.Z, t = nameOf(p) })
		end
	end
	table.sort(bad, function(a, b)
		return a.vol > b.vol
	end)
	check(#bad == 0, string.format("every mass stands on something under it (%d of them)", n), #bad .. " don't")
	for k = 1, math.min(#bad, if ALL then 60 else 10) do
		print("          " .. bad[k].t)
	end
	-- a building's four corners, on ground
	local off = {}
	for _, b in Map.buildings do
		for ax = -1, 1, 2 do
			for az = -1, 1, 2 do
				local q = b.center + V3.new(ax * (b.w / 2 - 0.5), 0.5, az * (b.d / 2 - 0.5))
				local found = false
				local function try(o)
					local x = o[1]
					found = found or (q.X >= x[16] and q.X <= x[17] and q.Z >= x[20] and q.Z <= x[21] and x[19] > q.Y - 0.1 and x[18] < q.Y - 0.3)
				end
				for _, o in big do
					try(o)
				end
				for _, o in grid[math.floor(q.X / CELL) * 100003 + math.floor(q.Z / CELL)] or {} do
					try(o)
				end
				if not found then
					table.insert(off, string.format("%s at %.0f, %.1f, %.0f", b.model.Name, q.X, q.Y, q.Z))
				end
			end
		end
	end
	check(#off == 0, string.format("all four corners of every building are on the ground (%d buildings)", #Map.buildings), table.concat(off, "; ", 1, math.min(#off, 6)))
end
lap("on its ground")

print("4. walls that close")
do
	-- (every building's wall and roof mesh, looked at straight on from each side: no ray gets through)
	local wanted = {}
	for _, p in parts do
		local role = p:GetAttribute("WorldRole")
		if role and (p.Name == "Mass" or p.Name == "Roof" and role ~= "bus_shelter") then
			local entry = WorldKit.DATA.roles[role]
			for _, opt in if entry.list then entry.list else { role } do
				wanted[if type(opt) == "table" then opt[2] else opt] = p.Name == "Roof"
			end
		end
	end
	local open, n = {}, 0
	local names = {}
	for role in wanted do
		table.insert(names, role)
	end
	table.sort(names)
	for _, role in names do
		n += 1
		local entry = WorldKit.DATA.roles[role]
		-- (all its meshes together, in the part's own unit box)
		local tris = {}
		for _, pc in WorldKit.DATA.roles[role].p do
			for _, e in KitCodec.entries("world") do
				if e[1] == pc[1] then
					local m = KitCodec.load(e)
					local tb = KitCodec.triangles(m)
					local c, s = { pc[3], pc[4], pc[5] }, { pc[6], pc[7], pc[8] }
					local v = table.create(m.nv)
					for i = 1, m.nv do
						local x, y, z = KitCodec.position(m, i - 1)
						v[i] = { c[1] + x * s[1], c[2] + y * s[2], c[3] + z * s[3] }
					end
					for t = 0, m.nt - 1 do
						table.insert(tris, { v[buffer.readu32(tb, t * 12) + 1], v[buffer.readu32(tb, t * 12 + 4) + 1], v[buffer.readu32(tb, t * 12 + 8) + 1] })
					end
				end
			end
		end
		local _ = entry
		local G = 28
		for _, view in if wanted[role] then { { 1, 3, 2, 1, "above" } } else { { 1, 2, 3, 1, "the back" }, { 1, 2, 3, -1, "the front" }, { 3, 2, 1, 1, "the right" }, { 3, 2, 1, -1, "the left" } } do
			local u, w, k, sgn = view[1], view[2], view[3], view[4]
			local seen = table.create(G * G, false)
			for _, t in tris do
				local ax, ay, bx, by, cx, cy = t[1][u], t[1][w], t[2][u], t[2][w], t[3][u], t[3][w]
				local area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
				if math.abs(area) < 1e-9 then
					continue
				end
				-- (only a face turned to the eye is drawn)
				local face = if k == 2 then -area else (if k == 3 then area else -area)
				if face * sgn <= 0 then
					continue
				end
				for i = math.max(0, math.floor((math.min(ax, bx, cx) + 0.5) * G - 0.5)), math.min(G - 1, math.ceil((math.max(ax, bx, cx) + 0.5) * G - 0.5)) do
					for j = math.max(0, math.floor((math.min(ay, by, cy) + 0.5) * G - 0.5)), math.min(G - 1, math.ceil((math.max(ay, by, cy) + 0.5) * G - 0.5)) do
						if not seen[i * G + j + 1] then
							local x, y = (i + 0.5) / G - 0.5 + 0.0007, (j + 0.5) / G - 0.5 + 0.0011
							local a = ((bx - x) * (cy - y) - (cx - x) * (by - y)) / area
							local b = ((cx - x) * (ay - y) - (ax - x) * (cy - y)) / area
							if a >= -1e-6 and b >= -1e-6 and a + b <= 1 + 1e-6 then
								seen[i * G + j + 1] = true
							end
						end
					end
				end
			end
			local miss = 0
			for i = 1, G * G do
				miss += if seen[i] then 0 else 1
			end
			if miss > 0 then
				table.insert(open, string.format("%s from %s: %.0f%%", role, view[5], miss / G / G * 100))
			end
		end
	end
	check(#open == 0, string.format("no wall or roof mesh has a hole you can see through (%d of them, from every side)", n), table.concat(open, "; "))
end
lap("walls")

print("5. a building that falls")
do
	-- (each in turn would be 600 runs: all that can fall at once shows the same leftovers)
	local gone = {}
	local some = {}
	for i, p in parts do
		p:SetAttribute("GapPart", i)
	end
	local down = 0
	for _, b in Map.buildings do
		if b.repairable then
			down += 1
			local list = Map.hangersOf(b)
			table.insert(list, b.model)
			table.insert(list, b.far)
			for _, c in list do
				if c:IsA("BasePart") then
					gone[c:GetAttribute("GapPart") or 0] = true
				end
				for _, q in c:GetDescendants() do
					if q:IsA("BasePart") then
						gone[q:GetAttribute("GapPart") or 0] = true
					end
				end
			end
		end
	end
	local _ = some
	study(string.format("with the %d that can fall down", down), true, function(i)
		return not gone[i]
	end)
end

print("6. from far off")
do
	local Persistent = roblox.Enum.ModelStreamingMode.Persistent
	local memo = {}
	local function always(p): boolean
		local q = p.Parent
		while q and q ~= city do
			if q:IsA("Model") and q.ModelStreamingMode == Persistent then
				return true
			end
			q = q.Parent
		end
		return false
	end
	for i, p in parts do
		memo[i] = always(p)
	end
	study("with only what every client always has", false, function(i)
		return memo[i]
	end)
end

print("7. while the meshes load")
do
	local V = {}
	local tried, early = 0, {}
	for i, p in parts do
		local role = p:GetAttribute("WorldRole")
		if not role or V[role] then
			continue
		end
		local entry = WorldKit.DATA.roles[role]
		if not entry or not entry.p or #entry.p < 2 then
			continue
		end
		V[role] = true
		tried += 1
		-- a kit that has every mesh of it but the last
		local kit = I.new("Model")
		kit.Name = WorldKit.KIT_NAME
		local last = entry.p[#entry.p][1]
		for _, pc in entry.p do
			if pc[1] ~= last and not kit:FindFirstChild(pc[1]) then
				local q = I.new("Part")
				q.Name = pc[1]
				q.Parent = kit
			end
		end
		local seen = p.Transparency
		WorldKit.setKit(kit)
		pcall(WorldKit.dressOne, p)
		if p.Transparency > seen + 0.01 or p:GetAttribute("WorldDressed") then
			table.insert(early, role)
		end
	end
	WorldKit.setKit(nil)
	check(tried > 5 and #early == 0, string.format("no part is hidden while a mesh of it is still missing (%d kinds of more than one mesh)", tried), table.concat(early, ", "))
end
print(string.format("  (%.1f s)", os.clock() - t0))
if fails > 0 then
	print(fails .. " FAILED")
	process.exit(1)
end
print("ALL PASSED")
