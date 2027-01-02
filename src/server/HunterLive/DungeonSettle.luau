--!strict
--[[
	NOTHING HANGS IN THE AIR (server/HunterLive/DungeonBuilder calls it once, when a dungeon stands). A place is dressed by
	some ninety hands (its theme, its landmark, its scene, its stands, its detail), each from numbers of its own: how high
	this hall is, where its wall is, how big that pillar came out. Where the numbers didn't meet, a lamp stood a stud off
	its bracket, a rib ended short of the next, an awning hung under no roof. So at the end every piece is looked at:
	  a piece (or a group of pieces that touch) that touches nothing which stands goes the little way to what is nearest;
	  one that is too far from anything hangs on a cord, if there is something over it;
	  and one with nothing near and nothing over it isn't there (its light stays).
	What belongs in the air, by its name, is left alone (AIRY). tests/dungeon_float_check measures it, with sums of its own.
]]
local Settle = {}
local give = (require(script.Parent:WaitForChild("Breath")) :: any).give -- (nothing here is done in one frame)

Settle.EPS = 0.5 -- studs: closer than this is touching, to the eye
Settle.NEAR = 3.8 -- it goes this far
Settle.CORD = 60 -- and a cord is this long at most
Settle.AIRY = {} :: { [string]: boolean }
for w in string.gmatch("Star Cloud Bubble Jelly Trail Ash Mote Wisp Leaf Page Debris Crane CraneWing Lightning Rain Fog Smoke Aurora Sun BlackSun Corona EmberRing StarEmber LooseStreet RoadLine StoppedBird Bolt Incense RiftCube Shard GateStone OpenGate GateHeart Wyvern Writing Orb Orrery World Moon Halo SkyLights Glow StormCloud CloudSea WhiteFire Mirage FarIsland FarHill FarStalk Mountain Fragment VentSmoke BrassDial SmallSun Tear Void", "%S+") do
	Settle.AIRY[w] = true
end
local CELL = 16
local V3 = Vector3.new

-- a box in plain numbers: its middle, its three axes, half its sides, how far it reaches in the world
local abs, max, min, floor = math.abs, math.max, math.min, math.floor
local function boxOf(p: BasePart): any
	local s = p.Size
	local X, Y, Z, a, b, c, d, e, f, g, h, i = p.CFrame:GetComponents()
	local hx, hy, hz = s.X / 2, s.Y / 2, s.Z / 2
	return {
		p = p, X = X, Y = Y, Z = Z, hx = hx, hy = hy, hz = hz,
		-- (its axes: x is a d g, y is b e h, z is c f i)
		a = a, b = b, c = c, d = d, e = e, f = f, g = g, h = h, k = i,
		ex = abs(a) * hx + abs(b) * hy + abs(c) * hz,
		ey = abs(d) * hx + abs(e) * hy + abs(f) * hz,
		ez = abs(g) * hx + abs(h) * hy + abs(i) * hz,
	}
end
-- how far apart two boxes are (at least), and which way b lies from a (moved by mx, my, mz); nil: more than `most`
local function apart(A: any, B: any, most: number, mx: number?, my: number?, mz: number?): (number?, number?, number?, number?)
	local dx, dy, dz = B.X - A.X - (mx or 0), B.Y - A.Y - (my or 0), B.Z - A.Z - (mz or 0)
	local gx, gy, gz = abs(dx) - A.ex - B.ex, abs(dy) - A.ey - B.ey, abs(dz) - A.ez - B.ez
	if gx > most or gy > most or gz > most then
		return nil
	end
	local best, wx, wy, wz = gx, if dx < 0 then -1 else 1, 0, 0
	if gy > best then
		best, wx, wy, wz = gy, 0, if dy < 0 then -1 else 1, 0
	end
	if gz > best then
		best, wx, wy, wz = gz, 0, 0, if dz < 0 then -1 else 1
	end
	local function try(x: number, y: number, z: number): boolean
		local d = dx * x + dy * y + dz * z
		local gap = abs(d)
			- abs(A.a * x + A.d * y + A.g * z) * A.hx - abs(A.b * x + A.e * y + A.h * z) * A.hy - abs(A.c * x + A.f * y + A.k * z) * A.hz
			- abs(B.a * x + B.d * y + B.g * z) * B.hx - abs(B.b * x + B.e * y + B.h * z) * B.hy - abs(B.c * x + B.f * y + B.k * z) * B.hz
		if gap > best then
			if d < 0 then
				best, wx, wy, wz = gap, -x, -y, -z
			else
				best, wx, wy, wz = gap, x, y, z
			end
		end
		return gap <= most
	end
	for _, q in { A, B } do
		if not (try(q.a, q.d, q.g) and try(q.b, q.e, q.h) and try(q.c, q.f, q.k)) then
			return nil
		end
	end
	for i = 1, 3 do
		local ux, uy, uz
		if i == 1 then
			ux, uy, uz = A.a, A.d, A.g
		elseif i == 2 then
			ux, uy, uz = A.b, A.e, A.h
		else
			ux, uy, uz = A.c, A.f, A.k
		end
		for j = 1, 3 do
			local vx, vy, vz
			if j == 1 then
				vx, vy, vz = B.a, B.d, B.g
			elseif j == 2 then
				vx, vy, vz = B.b, B.e, B.h
			else
				vx, vy, vz = B.c, B.f, B.k
			end
			local x, y, z = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
			local m = math.sqrt(x * x + y * y + z * z)
			if m > 0.05 and not try(x / m, y / m, z / m) then
				return nil
			end
		end
	end
	return best, wx, wy, wz
end
Settle.apart = apart
Settle.boxOf = boxOf

-- the groups of a model that touch nothing which stands: { { box } }, every box, and what is held
function Settle.free(model: Instance): ({ { any } }, { any }, (any) -> boolean, (any, number) -> { any })
	local B: { any }, up: { number } = {}, {}
	for _, d in model:GetDescendants() do
		give()
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			local b = boxOf(d)
			b.i = #B + 1
			b.base = d:GetAttribute("Floor") == true or d:GetAttribute("Roof") == true or d:GetAttribute("Door") == true or (d.CanCollide and math.max(b.hx, b.hy, b.hz) > 9)
			B[b.i], up[b.i] = b, b.i
		end
	end
	local function top(i: number): number
		while up[i] ~= i do
			up[i] = up[up[i]]
			i = up[i]
		end
		return i
	end
	local grid: { [number]: { any } }, big: { any } = {}, {}
	local EPS = Settle.EPS
	local function join(a: any, b: any)
		local ta, tb = top(a.i), top(b.i)
		if ta ~= tb and apart(a, b, EPS) then
			up[ta] = tb
		end
	end
	local held: { [number]: boolean } = {}
	-- (what stands by itself needs no joining to what stands by itself)
	local first: number? = nil
	for _, b in B do
		if b.base then
			if first then
				up[top(b.i)] = top(first)
			else
				first = b.i
			end
		end
	end
	for _, b in B do
		give()
		if math.max(b.ex, b.ez) > 40 then
			table.insert(big, b)
			continue
		end
		for x = math.floor((b.X - b.ex - EPS) / CELL), math.floor((b.X + b.ex + EPS) / CELL) do
			for z = math.floor((b.Z - b.ez - EPS) / CELL), math.floor((b.Z + b.ez + EPS) / CELL) do
				local k = x * 65536 + z
				local g = grid[k]
				if not g then
					g = {}
					grid[k] = g
				end
				for _, o in g do
					join(b, o)
				end
				table.insert(g, b)
			end
		end
	end
	for _, a in big do
		give()
		for _, b in B do
			if a ~= b then
				join(a, b)
			end
		end
	end
	if first then
		held[top(first)] = true
	end
	local groups: { { any } }, by: { [number]: { any } } = {}, {}
	for i, b in B do
		local r = top(i)
		if not held[r] then
			local g = by[r]
			if not g then
				g = {}
				by[r] = g
				table.insert(groups, g)
			end
			table.insert(g, b)
		end
	end
	local function stands(b: any): boolean
		return held[top(b.i)] == true
	end
	-- what is round a box, as far as `r`
	local function near(b: any, r: number): { any }
		local out, seen = table.clone(big), {}
		for x = math.floor((b.X - b.ex - r) / CELL), math.floor((b.X + b.ex + r) / CELL) do
			for z = math.floor((b.Z - b.ez - r) / CELL), math.floor((b.Z + b.ez + r) / CELL) do
				for _, o in grid[x * 65536 + z] or {} do
					if not seen[o] then
						seen[o] = true
						table.insert(out, o)
					end
				end
			end
		end
		return out
	end
	return groups, B, stands, near
end

-- is it meant to be in the air?
function Settle.airy(g: { any }): boolean
	for _, b in g do
		if not (Settle.AIRY[b.p.Name] or b.p:FindFirstAncestor("Sky")) then
			return false
		end
	end
	return true
end

-- ── TWO FACES IN ONE PLANE ── of different colors flicker as you walk (a door's frame as deep as its wall, a band as wide as
-- its pillar, one mark on the floor over another): the smaller one stands out a finger's breadth, both ways
Settle.LIP = 0.07
local SHELL: { [string]: boolean } = { Floor = true, Wall = true, Ceiling = true, CornerWall = true }
Settle.SHELL = SHELL
function Settle.planes(model: Instance): number
	local planes: { [number]: { any } } = {}
	local grown = 0
	local BLOCK = Enum.PartType.Block
	local LIP = Settle.LIP
	for _, d in model:GetDescendants() do
		give()
		if not (d:IsA("Part") and d.Shape == BLOCK and d.Transparency < 0.5) then
			continue
		end
		local b = boxOf(d)
		local color, mat, solid, shell = d.Color, d.Material, d.CanCollide, SHELL[d.Name]
		local R, G, B = color.R, color.G, color.B
		for a = 1, 3 do
			-- (the face's own axis, and the two it lies along)
			local nx, ny, nz, h, ux, uy, uz, h1, vx, vy, vz, h2
			if a == 1 then
				nx, ny, nz, h, ux, uy, uz, h1, vx, vy, vz, h2 = b.a, b.d, b.g, b.hx, b.b, b.e, b.h, b.hy, b.c, b.f, b.k, b.hz
			elseif a == 2 then
				nx, ny, nz, h, ux, uy, uz, h1, vx, vy, vz, h2 = b.b, b.e, b.h, b.hy, b.c, b.f, b.k, b.hz, b.a, b.d, b.g, b.hx
			else
				nx, ny, nz, h, ux, uy, uz, h1, vx, vy, vz, h2 = b.c, b.f, b.k, b.hz, b.a, b.d, b.g, b.hx, b.b, b.e, b.h, b.hy
			end
			if h1 < 0.2 or h2 < 0.2 or h1 * h2 < 0.7 then
				continue
			end
			local out = if a == 1 then V3(1, 0, 0) elseif a == 2 then V3(0, 1, 0) else V3(0, 0, 1)
			local mine = false
			for s = -1, 1, 2 do
				local wx, wy, wz = nx * s, ny * s, nz * s
				if wy < -0.5 then
					continue -- (nobody sees an underside)
				end
				local off = b.X * wx + b.Y * wy + b.Z * wz + h
				local key = (((floor(wx * 40 + 0.5) + 41) * 83 + floor(wy * 40 + 0.5) + 41) * 83 + floor(wz * 40 + 0.5) + 41) * 1000003 + floor(off * 50 + 0.5)
				for more = -1, 1 do
					local g = planes[key + more]
					if not g then
						continue
					end
					for _, o in g do
						if mine or abs(o.off - off) > 0.008 then
							continue
						end
						local dx, dy, dz = o.b.X - b.X, o.b.Y - b.Y, o.b.Z - b.Z
						local x = dx * ux + dy * uy + dz * uz
						local r1 = abs(o.ux * ux + o.uy * uy + o.uz * uz) * o.h1 + abs(o.vx * ux + o.vy * uy + o.vz * uz) * o.h2
						x = min(h1, x + r1) - max(-h1, x - r1)
						if x <= 0.4 then
							continue
						end
						local y = dx * vx + dy * vy + dz * vz
						local r2 = abs(o.ux * vx + o.uy * vy + o.uz * vz) * o.h1 + abs(o.vx * vx + o.vy * vy + o.vz * vz) * o.h2
						y = min(h2, y + r2) - max(-h2, y - r2)
						if y <= 0.4 or x * y <= 3 or (o.mat == mat and abs(o.R - R) + abs(o.G - G) + abs(o.B - B) < 0.05) then
							continue
						end
						if shell and o.shell then
							continue -- (walls, floors and roofs: their outer sides)
						elseif (solid and not o.solid) or (solid == o.solid and o.h1 * o.h2 < h1 * h2) then
							if not o.done then
								o.done = true
								o.b.p.Size += o.out * (LIP * (1 + grown % 4 * 0.4))
								grown += 1
							end
						else
							mine = true
						end
					end
				end
				local g = planes[key]
				if not g then
					g = {}
					planes[key] = g
				end
				table.insert(g, { b = b, off = off, R = R, G = G, B = B, mat = mat, ux = ux, uy = uy, uz = uz, vx = vx, vy = vy, vz = vz, h1 = h1, h2 = h2, solid = solid, shell = shell, done = mine, out = out })
			end
			if mine then
				d.Size += out * (LIP * (1 + grown % 4 * 0.4))
				grown += 1
			end
		end
	end
	return grown
end

-- ── WHAT LIES ON THE FLOOR ── rugs, paths, rings and cracks lie over each other a hundredth of a stud apart: from across the
-- hall that is one plane as well, and it crawls. Wherever two lie one over the other the upper one lies a thumb higher
Settle.LAY = 0.045
function Settle.layers(model: Instance): number
	local flats: { any } = {}
	for _, d in model:GetDescendants() do
		give()
		if d:IsA("Part") and not d.CanCollide and d.Transparency < 0.9 then
			local b = boxOf(d)
			if b.ey < 0.4 and max(b.ex, b.ez) > 0.8 then
				b.top, b.color, b.mat = b.Y + b.ey, d.Color, d.Material
				table.insert(flats, b)
			end
		end
	end
	table.sort(flats, function(a, b)
		if a.top ~= b.top then
			return a.top < b.top
		end
		return a.ex * a.ez > b.ex * b.ez
	end)
	local grid: { [number]: { any } } = {}
	local raised = 0
	for _, b in flats do
		give()
		local top, seen = b.top, {}
		local x0, x1, z0, z1 = floor((b.X - b.ex) / CELL), floor((b.X + b.ex) / CELL), floor((b.Z - b.ez) / CELL), floor((b.Z + b.ez) / CELL)
		for x = x0, x1 do
			for z = z0, z1 do
				for _, o in grid[x * 65536 + z] or {} do
					if seen[o] then
						continue
					end
					seen[o] = true
					local gap = top - o.top
					if gap < Settle.LAY and gap > -0.3 and abs(o.X - b.X) < o.ex + b.ex - 0.1 and abs(o.Z - b.Z) < o.ez + b.ez - 0.1 and (o.color ~= b.color or o.mat ~= b.mat) and top - b.top < 0.3 and apart(b, o, -0.02, 0, o.Y - b.Y, 0) then
						top = o.top + Settle.LAY
					end
				end
			end
		end
		if top > b.top then
			b.p.CFrame += V3(0, top - b.top, 0)
			b.top = top
			raised += 1
		end
		for x = x0, x1 do
			for z = z0, z1 do
				local g = grid[x * 65536 + z]
				if not g then
					g = {}
					grid[x * 65536 + z] = g
				end
				table.insert(g, b)
			end
		end
	end
	return raised
end

-- ── ONE HALL OVER ANOTHER ── (a tower, a well) what stands in the lower one ends under the upper one's floor: a house front
-- or a standing stone as high as an open sky allows came up through the boards
function Settle.storeys(rooms: { any }): number
	local less = 0
	for _, r in rooms do
		for _, o in rooms do
			if o == r or not r.holder or not o.holder or o.floorY < r.floorY + 12 or abs(o.center.X - r.center.X) > (o.size.X + r.size.X) / 2 - 6 or abs(o.center.Z - r.center.Z) > (o.size.Y + r.size.Y) / 2 - 6 then
				continue
			end
			local most = o.floorY - 2.2
			for _, d in r.holder:GetDescendants() do
				give()
				if not d:IsA("BasePart") or SHELL[d.Name] or string.sub(d.Name, 1, 5) == "Hatch" or d:GetAttribute("Floor") or d:GetAttribute("Roof") or d:GetAttribute("Door") then
					continue
				end
				local b = boxOf(d)
				local over = b.Y + b.ey - most
				if over <= 0 or b.Y - b.ey > o.floorY + 60 or abs(b.X - o.center.X) > o.size.X / 2 - 3 + b.ex or abs(b.Z - o.center.Z) > o.size.Y / 2 - 3 + b.ez then
					continue
				end
				if b.e > 0.9 and b.hy * 2 - over > 6 then
					d.Size -= V3(0, over, 0)
					d.CFrame *= CFrame.new(0, -over / 2, 0)
				elseif #d:GetChildren() == 0 and not d.CanCollide and b.Y > most - 1 then
					d:Destroy()
					less += 1
				end
			end
		end
	end
	return less
end

-- the whole of it: how many parts there are more (cords) or fewer than there were
function Settle.run(model: Instance): (number, { moved: number, hung: number, gone: number })
	local said = { moved = 0, hung = 0, gone = 0 }
	local more = 0
	local groups, _, stands, near = Settle.free(model)
	for _, g in groups do
		give()
		if Settle.airy(g) then
			continue
		end
		-- what is nearest of all that stands
		local gap, mine, other = Settle.NEAR, nil, nil
		for _, a in g do
			for _, o in near(a, Settle.NEAR) do
				if stands(o) then
					local d = apart(a, o, gap)
					if d and d < gap then
						gap, mine, other = d, a, o
					end
				end
			end
		end
		if mine and other then
			local x, y, z = 0, 0, 0
			for _ = 1, 6 do
				local d, wx, wy, wz = apart(mine, other, 20, x, y, z)
				if not d or d <= 0 then
					break
				end
				d += 0.06
				x, y, z = x + (wx :: number) * d, y + (wy :: number) * d, z + (wz :: number) * d
			end
			local by = V3(x, y, z)
			if by.Magnitude <= Settle.NEAR * 1.8 then
				for _, a in g do
					a.p.CFrame += by
				end
				said.moved += 1
				continue
			end
		end
		-- something over it to hang from?
		local high = g[1]
		for _, a in g do
			if a.Y + a.ey > high.Y + high.ey then
				high = a
			end
		end
		local y, over = high.Y + high.ey, nil
		local best = math.huge
		for _, o in near(high, 1) do
			local low = o.Y - o.ey
			if stands(o) and low > y - 0.5 and low - y < Settle.CORD and low < best and abs(o.X - high.X) < o.ex and abs(o.Z - high.Z) < o.ez then
				-- (really over it, and not only the box round it)
				local dx, dz = high.X - o.X, high.Z - o.Z
				if abs(dx * o.a + dz * o.g) < o.hx + 0.5 and abs(dx * o.b + dz * o.h) < o.hy + 0.5 and abs(dx * o.c + dz * o.k) < o.hz + 0.5 then
					best, over = low, o
				end
			end
		end
		if over then
			-- (two cords, out on its longest side: a leaning mast is held where it is, not where its box is)
			local ax, ay, az, reach = high.a, high.d, high.g, high.hx
			if high.hz > reach then
				ax, ay, az, reach = high.c, high.f, high.k, high.hz
			end
			if high.hy > reach then
				ax, ay, az, reach = high.b, high.e, high.h, high.hy
			end
			local wide = reach > 5 and abs(ay) < 0.9
			for s = -1, 1, 2 do
				local cord = Instance.new("Part")
				cord.Name = "Cord"
				cord.Anchored, cord.CanCollide, cord.CanQuery, cord.CanTouch, cord.CastShadow = true, false, false, false, false
				cord.Material, cord.Color = Enum.Material.Metal, Color3.fromRGB(52, 48, 46)
				local f = if wide then s * reach * 0.6 else 0
				local foot = V3(high.X + ax * f, high.Y + ay * f, high.Z + az * f)
				local len = over.Y - foot.Y
				cord.Size = V3(0.35, len, 0.35)
				cord.CFrame = CFrame.new(foot + V3(0, len / 2, 0))
				cord.Parent = high.p.Parent
				more += 1
				if not wide then
					break
				end
			end
			said.hung += 1
			continue
		end
		for _, a in g do
			if a.p:FindFirstChildWhichIsA("Light") then
				a.p.Transparency = 1
				a.p:SetAttribute("WorldRole", nil)
			elseif #a.p:GetChildren() == 0 and not a.p.CanCollide then
				a.p:Destroy()
				more -= 1
			end
		end
		said.gone += 1
	end
	Settle.layers(model)
	if Settle.planes(model) > 0 then
		Settle.planes(model) -- (one that stood out may have come level with a third)
	end
	return more, said
end

return Settle
