--[[
	THE SKIN OVER AN ISLAND'S GROUND (BitLeveling). The islands' ground is laid by the server out of level
	blocks (server/HunterLive/IslandLand): that is what everybody stands on and what the server can hold. This
	turns those blocks into what they should look like: rock faces broken into facets, columns where the rock is
	basalt, turf that hangs ragged over every edge, ground that isn't one flat color, boulders for the turned
	chunks. Only shapes and colors here, no Roblox meshes: client/IslandSkin builds those, near the camera, on each
	player's own device; tools/blender/island_shots draws the same shapes for pictures.

	The skin lies just outside the blocks and hides none of them but the chunks (`chunks`), so nothing can ever
	show a hole, and whoever stands on the block stands on the skin.

		LandSkin.read(parts, origin, cell, shore, step, rest?) -> land     parts: the "Land" group's own
		LandSkin.tiles(land) -> { { i, j } }                          those with any ground, TILE cells wide
		LandSkin.tile(land, i, j, fine, rest?) -> { [material name] = { pos, col, tri } }   in the island's own frame
		LandSkin.chunks                                                names of parts the skin draws itself
		LandSkin.pack(root) -> string                                   (server) what grows and stands out in the wild,
		                                                                small enough to be there for whoever is ashore
		LandSkin.unpack(text) -> { thing }                              land.wild[tile] = those of a tile
		LandSkin.WILD[name]                                             the parts that stand for: hidden where the skin is

	THE WILD: trees, rocks, basalt and sea stacks away from the ways are plain blocks (those beside a way wear the
	world kit's meshes: client/KitDresser). The skin draws them all as real shapes, near and far, so the mountain
	is green from the shore even where the blocks themselves have not streamed in. FAR tiles draw the ones beside
	the ways too, and the high ground as one broken slope over its ledges: a mountain, not a pile.
	Nothing is random: the same island always gives the same skin.
]]
local LandSkin = {}
LandSkin.TILE = 8
LandSkin.chunks = { Crag = true, CragTurf = true, CragCap = true } -- (a cap of snow lies like one of turf)
-- (what it is read from)
LandSkin.GROUND = { Ground = true, Rock = true, Crag = true, CragTurf = true, CragCap = true }

-- what a wild part is: a tier of a pine, a clump of leaves, a trunk, a rock, a bundle of basalt, a cap of turf
local WILD: { [string]: string } = {
	Pine = "p", Crown = "l", Bush = "l", Trunk = "t", Basalt = "b", Turf = "g",
	Bank = "s", Beach = "s", -- (the slopes up a step of the land: only told of, so that no rock is drawn through them)
	Thatch = "h", RoofRope = "x", ThatchTop = "x", -- (a thatched roof, round and tied down; "x": part of it, only hidden)
	Foam = "w",
	Bloom = "f", Fruit = "o", -- (a clump of azaleas in flower; a tangerine)
	RimTooth = "c", RimSnow = "x", -- (the broken teeth round a crater, with their snow)
	WardStone = "r", Boulder = "r", SeaStack = "r", ReefRock = "r", ArchFoot = "r", ArchTop = "r", FarRock = "r",
}
LandSkin.WILD = WILD
function LandSkin.hides(name: string): boolean
	local k = WILD[name]
	return k ~= nil and k ~= "s"
end
local LOOK = { p = "LeafyGrass", l = "LeafyGrass", t = "Wood", b = "Basalt", g = "Grass", r = "Slate", h = "Fabric", w = "SmoothPlastic", f = "SmoothPlastic", o = "SmoothPlastic", c = "Basalt" }
LandSkin.FIRM = 1.7 -- (studs between a big rock's shape and its block, no more)
LandSkin.HIGH = 72 -- (above this the far skin runs over the ledges)

local V, C3 = Vector3.new, Color3.new
local floor, abs, min, max, sin = math.floor, math.abs, math.min, math.max, math.sin
local BLACK, WHITE = C3(0, 0, 0), C3(1, 1, 1)
local SEA_FLOOR = -4

-- the same number for the same place, 0..1
local function hash(a: number, b: number, c: number?): number
	local h = sin(a * 12.9898 + b * 78.233 + (c or 0) * 37.719) * 43758.5453
	return h - floor(h)
end
-- a soft roll of light and dark over the ground, 0..1
local function roll(x: number, z: number, wide: number, seed: number): number
	return math.clamp(math.noise(x / wide + seed * 3.7, z / wide - seed * 1.9) * 0.9 + 0.5, 0, 1)
end

local function key(i: number, j: number): number
	return (i + 512) * 1024 + (j + 512)
end

-- ── the wild, in a few bytes each ─────────────────────────────────────────────
-- (printable signs only: 90 of them, two for a length)
local BASE, FIRST = 90, 35
local function two(x: number): string
	local n = math.clamp(floor(x + 0.5), 0, BASE * BASE - 1)
	return string.char(FIRST + floor(n / BASE), FIRST + n % BASE)
end
local function one(x: number): string
	return string.char(FIRST + math.clamp(floor(x + 0.5), 0, BASE - 1))
end
LandSkin.EACH = 19 -- (signs a thing)
-- the turn that lays straight up along this direction, the short way: what leans or lies is that after its yaw
local function leaning(up: Vector3): CFrame
	local axis = V(up.Z, 0, -up.X)
	if axis.Magnitude < 1e-3 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(up.Y, -1, 1)))
end
function LandSkin.pack(root: any, origin: Vector3): string
	local out = {}
	for _, p in root:GetDescendants() do
		local kind = WILD[p.Name]
		if kind and kind ~= "x" and p:IsA("BasePart") and (p.Transparency < 0.5 or kind == "w") then
			local at = p.CFrame.Position - origin
			local cf, size = p.CFrame, p.Size
			local up, right = cf.UpVector, cf.RightVector
			-- (a round trunk lies along its own X)
			if kind == "t" and size.X > size.Y * 1.5 then
				size, right, up = V(size.Y, size.X, size.Z), up, right
			end
			if kind == "s" and abs(up.Y) < 0.99 then
				-- (a corner's, laid on its side: the square it stands on)
				local w = size.X / 2
				local a, b, c = abs(cf.RightVector.X) * w + abs(up.X) * size.Y / 2 + abs(cf.LookVector.X) * size.Z / 2, abs(right.Y) * w + abs(up.Y) * size.Y / 2 + abs(cf.LookVector.Y) * size.Z / 2, abs(cf.RightVector.Z) * w + abs(up.Z) * size.Y / 2 + abs(cf.LookVector.Z) * size.Z / 2
				size, right, up = V(a, b, c) * 2, V(1, 0, 0), V(0, 1, 0)
			end
			if up.Y < 0 then
				up, right = -up, -right
			end
			right = leaning(up):VectorToObjectSpace(right)
			local yaw = math.atan2(-right.Z, right.X) % (2 * math.pi)
			local wears = p:GetAttribute("WorldRole") ~= nil
			local c = p.Color
			table.insert(out, (if wears then kind:upper() else kind) .. two((at.X + 2000) * 2) .. two((at.Y + 60) * 10) .. two((at.Z + 2000) * 2)
				.. two(size.X * 20) .. two(size.Y * 20) .. two(size.Z * 20) .. one(floor(yaw / (2 * math.pi) * BASE + 0.5) % BASE) .. one(math.acos(math.clamp(up.Y, -1, 1)) / (math.pi / 2) * 89) .. one(floor(math.atan2(up.Z, up.X) / (2 * math.pi) * BASE + 0.5) % BASE) .. one(c.R * 89) .. one(c.G * 89) .. one(c.B * 89))
		end
	end
	return table.concat(out)
end
function LandSkin.unpack(text: string): { any }
	local out = {}
	local byte = string.byte
	for n = 1, #text - LandSkin.EACH + 1, LandSkin.EACH do
		local function get(i: number): number
			local a, b = byte(text, n + i, n + i + 1)
			return (a - FIRST) * BASE + b - FIRST
		end
		local function sign(i: number): number
			return byte(text, n + i) - FIRST
		end
		local k = text:sub(n, n)
		local yaw = sign(13) / BASE * 2 * math.pi
		local tip, way = sign(14) / 89 * math.pi / 2, sign(15) / BASE * 2 * math.pi
		local lean = if tip == 0 then nil else leaning(V(math.cos(way) * sin(tip), math.cos(tip), sin(way) * sin(tip)))
		table.insert(out, {
			kind = k:lower(), worn = k ~= k:lower(),
			at = V(get(1) / 2 - 2000, get(3) / 10 - 60, get(5) / 2 - 2000), size = V(get(7), get(9), get(11)) / 20,
			yaw = yaw, turn = if lean then lean * CFrame.Angles(0, yaw, 0) else CFrame.Angles(0, yaw, 0), color = C3(sign(16) / 89, sign(17) / 89, sign(18) / 89),
		})
	end
	return out
end
function LandSkin.grow(land: any, things: { any })
	local T = LandSkin.TILE * land.cell
	land.wild = {}
	for _, g in things do
		if g.kind == "s" then
			table.insert(land.banks, { cf = CFrame.new(g.at) * CFrame.Angles(0, g.yaw, 0), half = g.size / 2 })
			continue
		end
		local k = key(floor(g.at.X / T), floor(g.at.Z / T))
		land.wild[k] = land.wild[k] or {}
		table.insert(land.wild[k], g)
	end
	local cell, half = land.cell, land.cell / 2
	-- (which edges a slope of turf already covers: no cliff is drawn there. By the cell it leads down into)
	local covered = {}
	for _, b in land.banks do
		local at: Vector3 = b.cf.Position
		local r = max(b.half.X, b.half.Z) + cell
		for i = floor((at.X - r) / cell), floor((at.X + r) / cell) do
			for j = floor((at.Z - r) / cell), floor((at.Z + r) / cell) do
				for side, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					-- (just outside the middle of that edge of the cell)
					local x, z = (i + 0.5) * cell + d[1] * (half + 1.2), (j + 0.5) * cell + d[2] * (half + 1.2)
					local v = b.cf:PointToObjectSpace(V(x, at.Y, z))
					if abs(v.X) < b.half.X and abs(v.Z) < b.half.Z then
						covered[key(i, j) * 4 + side] = max(covered[key(i, j) * 4 + side] or -1e9, at.Y + b.half.Y)
					end
				end
			end
		end
	end
	land.covered = covered
end

-- A SCORED LAND (root attribute SkinScored, set as land.scored: Kettlehorn): rock that was laid in one morning. Up
-- close its flats are cracked and drifted over with ash, its walls show the layers they came up in, and in a few of
-- the cracks it is still hot. Only where a tile is drawn in full: thin triangles just over the ground.
local SCORE = {
	dark = Color3.fromRGB(34, 30, 38), warm = Color3.fromRGB(255, 112, 40), -- art: a crack in lava rock, and what still glows in one
	soot = Color3.fromRGB(72, 64, 70), dust = Color3.fromRGB(148, 138, 138), -- art: ash on pale ground, and on dark
	-- the layers of sinter, and of lava rock
	pale = { Color3.fromRGB(196, 132, 84), Color3.fromRGB(226, 212, 190), Color3.fromRGB(132, 104, 96), Color3.fromRGB(214, 178, 136) }, -- art
	black = { Color3.fromRGB(38, 34, 42), Color3.fromRGB(84, 72, 74), Color3.fromRGB(58, 44, 46), Color3.fromRGB(74, 72, 84) }, -- art
}

function LandSkin.read(parts: { any }, origin: Vector3, cell: number, shore: number, step: number, rest: (() -> ())?): any
	local land: any = { cell = cell, shore = shore, step = step, cells = {}, banks = {}, chunk = {}, i0 = 1e9, i1 = -1e9, j0 = 1e9, j1 = -1e9 }
	local cells = land.cells
	local half = cell / 2
	for n, p in parts do
		if rest and n % 60 == 0 then
			rest()
		end
		local name = p.Name
		if name == "Ground" or name == "Rock" then
			local size: Vector3 = p.Size
			local at: Vector3 = p.CFrame.Position - origin
			-- (a slab reaches a little over its cells: whole cells only)
			local w, d = max(1, floor(size.X / cell + 0.3)), max(1, floor(size.Z / cell + 0.3))
			local i0, j0 = floor((at.X - w * half) / cell + 0.5), floor((at.Z - d * half) / cell + 0.5)
			for i = i0, i0 + w - 1 do
				for j = j0, j0 + d - 1 do
					local k = key(i, j)
					local c = cells[k]
					if not c then
						c = {}
						cells[k] = c
					end
					if name == "Ground" then
						c.y, c.top, c.mat = at.Y + size.Y / 2, p.Color, p.Material.Name
						land.i0, land.i1, land.j0, land.j1 = min(land.i0, i), max(land.i1, i), min(land.j0, j), max(land.j1, j)
					else
						c.rock, c.side, c.low = p.Color, p.Material.Name, at.Y - size.Y / 2
					end
				end
			end
		elseif LandSkin.chunks[name] then
			local at: Vector3 = p.CFrame.Position - origin
			local T = LandSkin.TILE * cell
			local k = key(floor(at.X / T), floor(at.Z / T))
			land.chunk[k] = land.chunk[k] or {}
			table.insert(land.chunk[k], { cf = CFrame.new(-origin) * p.CFrame, size = p.Size, color = p.Color, mat = p.Material.Name, turf = name ~= "Crag" })
		end
	end
	return land
end

function LandSkin.tiles(land: any): { { number } }
	local T = LandSkin.TILE
	local out = {}
	for i = floor(land.i0 / T) - 2, floor(land.i1 / T) + 2 do
		for j = floor(land.j0 / T) - 2, floor(land.j1 / T) + 2 do
			local any = land.wild ~= nil and land.wild[key(i, j)] ~= nil
			for a = i * T, i * T + T - 1 do
				for b = j * T, j * T + T - 1 do
					local c = land.cells[key(a, b)]
					if c and c.y then
						any = true
						break
					end
				end
				if any then
					break
				end
			end
			if any then
				table.insert(out, { i, j })
			end
		end
	end
	return out
end

-- is this tile mostly high ground? (its ledges are drawn from closer by only: from further off it is one slope)
function LandSkin.high(land: any, ti: number, tj: number): boolean
	local T = LandSkin.TILE
	local up, all = 0, 0
	for i = ti * T, ti * T + T - 1 do
		for j = tj * T, tj * T + T - 1 do
			local c = land.cells[key(i, j)]
			if c and c.y then
				all += 1
				up += if c.y > LandSkin.HIGH then 1 else 0
			end
		end
	end
	return all > 0 and up / all > 0.45
end

-- how high the ground looks there, near or far, whichever is more: what is laid on a slope lies on both of its shapes
function LandSkin.over(land: any, x: number, z: number): number
	local c = land.cell
	local i, j = floor(x / c), floor(z / c)
	local here = land.cells[key(i, j)]
	local y = if here and here.y then here.y else SEA_FLOOR
	if y <= LandSkin.HIGH then
		return y
	end
	local function corner(gi: number, gj: number): number
		local best = y
		for a = -1, 0 do
			for b = -1, 0 do
				local q = land.cells[key(gi + a, gj + b)]
				if q and q.y and q.y > best then
					best = q.y
				end
			end
		end
		return best + 0.6 + hash(gi, gj, 2) * 2.4
	end
	local u, v = x / c - i, z / c - j
	local a = corner(i, j) * (1 - u) + corner(i + 1, j) * u
	local b = corner(i, j + 1) * (1 - u) + corner(i + 1, j + 1) * u
	return a * (1 - v) + b * v
end

local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

function LandSkin.tile(land: any, ti: number, tj: number, fine: boolean, rest: (() -> ())?): { [string]: any }
	local cells, cell, step, shore = land.cells, land.cell, land.step, land.shore
	local T = LandSkin.TILE
	local out: { [string]: any } = {}
	local scored = fine and land.scored
	local function buf(mat: string): any
		local b = out[mat]
		if not b then
			b = { pos = {}, col = {}, tri = {} }
			out[mat] = b
		end
		return b
	end
	local function add(b: any, p: Vector3, c: Color3): number
		local n = #b.pos + 1
		b.pos[n], b.col[n] = p, c
		return n
	end
	local function tri(b: any, a: number, c: number, d: number)
		local t = b.tri
		local n = #t
		t[n + 1], t[n + 2], t[n + 3] = a, c, d
	end
	local function topOf(i: number, j: number): number
		local c = cells[key(i, j)]
		return if c and c.y then c.y else SEA_FLOOR
	end
	-- which way is out at a corner of the grid, at this height (the four cells round it: earth or air)
	local function outward(gi: number, gj: number, y: number): (number, number, number)
		local a, b = topOf(gi - 1, gj - 1) > y, topOf(gi, gj - 1) > y
		local c, d = topOf(gi - 1, gj) > y, topOf(gi, gj) > y
		local x = (if a then 1 else 0) + (if c then 1 else 0) - (if b then 1 else 0) - (if d then 1 else 0)
		local z = (if a then 1 else 0) + (if b then 1 else 0) - (if c then 1 else 0) - (if d then 1 else 0)
		return math.sign(x), math.sign(z), (if a then 1 else 0) + (if b then 1 else 0) + (if c then 1 else 0) + (if d then 1 else 0)
	end
	-- how far the rock stands out there
	local function rough(x: number, y: number, z: number, basalt: boolean): number
		if basalt then
			-- (columns: the same all the way up, each its own depth)
			local a, b2 = floor(x / 3.5 + 0.5), floor(z / 3.5 + 0.5)
			return (if (a + b2) % 2 == 0 then 1.7 else 0.35) + 0.95 * hash(a, b2, 3)
		end
		return 0.35 + 2.1 * hash(floor(x / 6.8 + 0.5), floor(z / 6.8 + 0.5), floor(y / 3.9 + 0.5)) ^ 1.4
	end

	-- a crack: a strip along these points, as wide as it says at each (seen from the side `out` points to)
	local function strip(b: any, pts: { any }, out3: Vector3, color: Color3, wide: number)
		local was
		for n, p in pts do
			local along = (pts[min(n + 1, #pts)][1] - pts[max(n - 1, 1)][1])
			local side = along:Cross(out3)
			side = if side.Magnitude > 1e-4 then side.Unit * p[2] * wide * 0.5 else V(0, 0, 0)
			local now = { add(b, p[1] - side, color), add(b, p[1] + side, color) }
			if was then
				tri(b, was[1], was[2], now[2])
				tri(b, was[1], now[2], now[1])
			end
			was = now
		end
	end
	local function crackTop(i: number, j: number, c: any)
		if hash(i, j, 41) < 0.22 then
			return
		end
		local y = c.y + 0.27
		local x0, z0 = i * cell, j * cell
		local mx, mz = x0 + cell * (0.25 + 0.5 * hash(i, j, 42)), z0 + cell * (0.25 + 0.5 * hash(i, j, 43))
		local turn = hash(i, j, 44) * 6.283
		local hot = hash(i, j, 45) > 0.72
		local col = c.top:Lerp(SCORE.dark, 0.78)
		for q = 0, if hash(i, j, 46) > 0.5 then 2 else 1 do
			local a = turn + q * (2.1 + 0.8 * hash(i, q, 47))
			local x, z = mx, mz
			local pts = { { V(x, y, z), 0.1 } } -- (thin at both ends: a crack is never cut off)
			for r = 1, 4 do
				a += (hash(i + r, j, 48 + q) - 0.5) * 1.5
				local far = cell * (0.13 + 0.12 * hash(i, j + r, 52 + q))
				x += math.cos(a) * far
				z += math.sin(a) * far
				-- (never out over an edge)
				if topOf(floor((x + math.sign(math.cos(a)) * 2.4) / cell), floor((z + math.sign(math.sin(a)) * 2.4) / cell)) ~= c.y then
					break
				end
				table.insert(pts, { V(x, y, z), 1.1 - r * 0.22 })
			end
			if #pts > 2 then
				pts[#pts][2] = 0.05
				strip(buf(c.side or "Slate"), pts, V(0, 1, 0), col, 1.3 + hash(i, j, 56) * 1.3)
				if hot and q < 2 then
					for _, p in pts do
						p[1] += V(0, 0.05, 0)
					end
					strip(buf("Neon"), pts, V(0, 1, 0), SCORE.warm, 0.6)
				end
			end
		end
	end

	-- FAR AWAY, THE HIGH GROUND: one slope over all its ledges, its corners as high as the highest round them
	local HIGH = LandSkin.HIGH
	local function peakAt(gi: number, gj: number): (number, Color3?, boolean)
		local best, col, snow = -1e9, nil, false
		for a = -1, 0 do
			for b = -1, 0 do
				local c = cells[key(gi + a, gj + b)]
				if c and c.y and c.y > HIGH and c.y > best then
					best, col, snow = c.y, c.top, c.mat == "Snow"
				end
			end
		end
		return best, col, snow
	end
	local function slope(i: number, j: number, c: any)
		local ids, ys, at = {}, {}, {}
		for n = 0, 3 do
			local gi, gj = i + n % 2, j + (if n > 1 then 1 else 0)
			local h, col = peakAt(gi, gj)
			ys[n] = h
			at[n] = V(gi * cell + (hash(gi, gj, 1) - 0.5) * 7, h + 0.6 + hash(gi, gj, 2) * 2.4, gj * cell + (hash(gi, gj, 3) - 0.5) * 7)
			ids[n] = col or c.top
		end
		local tint = c.rock or c.top
		local function face(a: number, b: number, d: number)
			local n = (at[b] - at[a]):Cross(at[d] - at[a])
			local steep = n.Magnitude < 1e-6 or abs(n.Unit.Y) < 0.8
			local b0 = buf(if steep then (c.side or "Slate") else c.mat)
			local mix = hash(i + a, j + d, 9)
			local function col(v: number): Color3
				return if steep then tint:Lerp(ids[v], 0.12):Lerp(BLACK, mix * 0.14) else ids[v]:Lerp(BLACK, mix * 0.08)
			end
			tri(b0, add(b0, at[a], col(a)), add(b0, at[b], col(b)), add(b0, at[d], col(d)))
		end
		if abs(ys[0] - ys[3]) < abs(ys[1] - ys[2]) then
			face(0, 2, 3)
			face(0, 3, 1)
		else
			face(0, 2, 1)
			face(1, 2, 3)
		end
		-- its foot, where the low ground begins
		local rock = buf(c.side or "Slate")
		for _, e in { { 1, 0, 1, 3 }, { -1, 0, 2, 0 }, { 0, 1, 3, 2 }, { 0, -1, 0, 1 } } do
			local other = topOf(i + e[1], j + e[2])
			if other <= HIGH then
				local p, q = at[e[3]], at[e[4]]
				local o = V(e[1], 0, e[2]) * 3
				local low = other - 1
				local t = tint:Lerp(BLACK, 0.08 + hash(i, j, 6) * 0.1)
				local a, b2, d, f = add(rock, p, t), add(rock, q, t), add(rock, V(p.X, low, p.Z) + o, t:Lerp(BLACK, 0.2)), add(rock, V(q.X, low, q.Z) + o, t:Lerp(BLACK, 0.2))
				tri(rock, a, b2, f)
				tri(rock, a, f, d)
			end
		end
	end

	for i = ti * T, ti * T + T - 1 do
		if rest then
			rest()
		end
		for j = tj * T, tj * T + T - 1 do
			local c = cells[key(i, j)]
			if not (c and c.y) then
				continue
			end
			local y: number = c.y
			if not fine and y > HIGH then
				slope(i, j, c)
				continue
			end
			local x0, z0 = i * cell, j * cell
			local turf = buf(c.mat)
			local grassy = c.mat == "Grass" or c.mat == "LeafyGrass"
			local function tone(x: number, z: number): Color3
				local n, m = roll(x, z, 52, 1), roll(x, z, 17, 2)
				local k = c.top
				k = if n > 0.5 then k:Lerp(WHITE, (n - 0.5) * 0.24) else k:Lerp(BLACK, (0.5 - n) * 0.3)
				if scored then
					-- (ash lies in drifts)
					local pale = k.R > 0.42
					if pale then
						-- (and warm water ran over pale ground, and left its rust there)
						k = k:Lerp(SCORE.pale[1], math.clamp((roll(x, z, 61, 6) - 0.5) * 2.4, 0, 0.42))
					end
					k = k:Lerp(if pale then SCORE.soot else SCORE.dust, math.clamp((roll(x, z, 37, 5) - 0.44) * 3, 0, if pale then 0.62 else 0.4))
				end
				return if grassy then k:Lerp(C3(0.78, 0.74, 0.4), max(0, m - 0.55) * 0.55) else k:Lerp(BLACK, m * 0.12)
			end
			-- the flat of it: four squares, the middle a little up
			if fine then
				local g = {}
				for a = 0, 2 do
					for b = 0, 2 do
						local x, z = x0 + a * cell / 2, z0 + b * cell / 2
						g[a * 3 + b + 1] = add(turf, V(x, y + 0.08 + (if a == 1 and b == 1 then 0.14 * hash(i, j, 4) else 0), z), tone(x, z))
					end
				end
				for a = 0, 1 do
					for b = 0, 1 do
						local p, q, r, s = g[a * 3 + b + 1], g[a * 3 + b + 2], g[a * 3 + b + 4], g[a * 3 + b + 5]
						if (a + b) % 2 == 0 then
							tri(turf, p, q, s)
							tri(turf, p, s, r)
						else
							tri(turf, p, q, r)
							tri(turf, q, s, r)
						end
					end
				end
				if scored then
					crackTop(i, j, c)
				end
			end
			-- its edges
			for side, d in SIDES do
				local other = topOf(i + d[1], j + d[2])
				if other > y - 2.6 then
					continue
				end
				local bank = land.covered[key(i, j) * 4 + side]
				if bank and bank > y - 3 then
					continue
				end
				local low = max(other, if c.low then c.low else other)
				if low > y - 2.6 then
					continue
				end
				local basalt = c.side == "Basalt"
				local cols = if not fine then 2 elseif basalt then 8 else 4
				-- along the edge, so that the rock's outside is the triangles' front
				local ax, az = if d[1] ~= 0 then x0 + (if d[1] > 0 then cell else 0) else x0, if d[2] ~= 0 then z0 + (if d[2] > 0 then cell else 0) else z0
				local ux, uz = if d[1] ~= 0 then 0 else 1, if d[1] ~= 0 then 1 else 0
				local flip = (d[1] < 0) or (d[2] > 0)
				local gi, gj = i + (if d[1] > 0 then 1 else 0), j + (if d[2] > 0 then 1 else 0)
				local function outAt(q: number, h: number): (number, number, number)
					if q == 0 then
						return outward(gi, gj, h)
					elseif q == cols then
						return outward(gi + ux, gj + uz, h)
					end
					return d[1], d[2], 2
				end
				-- FROM AFAR A STEP IS A SLOPE: its foot runs out, far in an inner corner and hardly at all round an
				-- outer one, so a coast or a hillside laid in squares runs in slants
				if not fine then
					local tall, sea = y - low, other == SEA_FLOOR
					local soft = grassy and tall < 11 and not sea
					local run = if sea then 13 else min(13, tall * 0.9)
					local b0 = buf(if soft then c.mat else (c.side or "Slate"))
					local tint = if soft then c.top:Lerp(BLACK, 0.16) else (c.rock or c.top:Lerp(C3(0.36, 0.36, 0.38), 0.8))
					local rim, foot = {}, {}
					for q = 0, cols do
						local x, z = ax + ux * q * cell / cols, az + uz * q * cell / cols
						local ox, oz, n = outAt(q, low + 1)
						local far = run * (if n == 1 then 0.35 elseif n == 3 then 1.35 else 0.95) * (0.8 + 0.4 * hash(floor(x / 6.8 + 0.5), floor(z / 6.8 + 0.5), 13))
						rim[q] = add(b0, V(x + ox * 0.5, y + 0.15, z + oz * 0.5), if soft then tone(x, z) else tint:Lerp(c.top, 0.3))
						foot[q] = add(b0, V(x + ox * far, low - (if sea then 0.6 else 0.3), z + oz * far), tint:Lerp(BLACK, hash(floor(x / 9), floor(z / 9), 2) * 0.16))
					end
					for q = 1, cols do
						local p1, p2, p3, p4 = rim[q - 1], rim[q], foot[q - 1], foot[q]
						if flip then
							p1, p2, p3, p4 = p2, p1, p4, p3
						end
						tri(b0, p1, p2, p4)
						tri(b0, p1, p4, p3)
					end
					if y - low < 24 then
						continue
					end
				end
				-- heights: where the turf ends, then every ledge's height below it (so faces meet), and between them
				local ys = { y - 1.3 }
				local from = floor((y - 1.3 - shore) / step - 0.02)
				for k = from, -2, -1 do
					local h = shore + k * step
					if fine and not basalt and ys[#ys] - (h + step / 2) > 1.4 and h + step / 2 > low + 0.6 then
						table.insert(ys, h + step / 2)
					end
					if h <= low + 0.6 then
						break
					end
					if ys[#ys] - h > 1 then
						table.insert(ys, h)
					end
				end
				table.insert(ys, low - 0.6)
				local rock = buf(c.side or "Slate")
				local tint = c.rock or c.top:Lerp(C3(0.36, 0.36, 0.38), 0.8)
				local grid = {}
				for r, h in ys do
					local foot = r == #ys
					for q = 0, cols do
						local x, z = ax + ux * q * cell / cols, az + uz * q * cell / cols
						local ox, oz = outAt(q, if foot then h + 1 else h)
						local o = rough(x, h, z, basalt) + (if foot and not basalt then 0.5 else 0)
						-- (bands in the stone, darker at the foot, moss under the turf)
						local band = hash(floor(h / 4 + 0.5), 7) * 0.12
						local k = tint:Lerp(BLACK, band + (if foot then 0.22 else 0)):Lerp(WHITE, hash(floor(x / 3), floor(z / 3), r) * 0.14)
						if scored then
							local set = if tint.R > 0.45 then SCORE.pale else SCORE.black
							k = k:Lerp(set[floor(hash(floor(h / 4 + 0.5), 57) * 3.99) + 1], 0.3 + 0.3 * hash(floor(h / 4 + 0.5), floor(x / 40 + z / 40), 58))
						end
						if grassy and r <= 2 and hash(floor(x / 6), floor(z / 6), 11) > 0.55 then
							k = k:Lerp(c.top, 0.35)
						end
						grid[(r - 1) * (cols + 1) + q + 1] = add(rock, V(x + ox * o, h, z + oz * o), k)
					end
				end
				for r = 1, #ys - 1 do
					for q = 1, cols do
						local a, b = (r - 1) * (cols + 1) + q, r * (cols + 1) + q
						local p1, p2, p3, p4 = grid[a], grid[a + 1], grid[b], grid[b + 1]
						if flip then
							p1, p2, p3, p4 = p2, p1, p4, p3
						end
						if (r + q) % 2 == 0 then
							tri(rock, p1, p2, p4)
							tri(rock, p1, p4, p3)
						else
							tri(rock, p1, p2, p3)
							tri(rock, p2, p4, p3)
						end
					end
				end
				if scored and y - low > 5 then
					local over = V(d[1], 0, d[2])
					local function on(r: number, q: number, f: number): Vector3
						return rock.pos[grid[(r - 1) * (cols + 1) + q + 1]]:Lerp(rock.pos[grid[r * (cols + 1) + q + 1]], f) + over * 0.24
					end
					-- (seams between two layers: they run on from one cell into the next at the same height)
					for r = 1, #ys - 1 do
						if hash(floor(ys[r] + 0.5), 59) > 0.38 then
							local f = 0.3 + 0.4 * hash(floor(ys[r] + 0.5), 60)
							local pts = {}
							for q = 0, cols do
								local at = on(r, q, f)
								local w = max(0, hash(floor((at.X + at.Z) / 9), floor(ys[r] + 0.5), 61) * 1.5 - 0.35)
								table.insert(pts, { at, w })
							end
							strip(rock, pts, over, tint:Lerp(SCORE.dark, 0.72), 0.95)
						end
					end
					-- (and one that broke open on the way up, from its foot)
					local h = hash(gi, gj, 62 + side)
					if h > 0.62 and #ys > 2 then
						local q = 1 + floor(hash(gi, gj, 63) * (cols - 1.01))
						local pts = {}
						local top = max(1, floor(#ys * 0.3 * hash(gi, gj, 64)) + 1)
						for r = top, #ys - 1 do
							local s = (r - top) / max(1, #ys - 1 - top)
							table.insert(pts, { on(r, q, 0), 0.1 + s * 1.1 })
							table.insert(pts, { on(r, q, 0.5) + V(ux, 0, uz) * (hash(gi + r, gj, 65) - 0.5) * (if basalt then 0.5 else 2), 0.2 + s * 1.1 })
						end
						strip(rock, pts, over, tint:Lerp(SCORE.dark, 0.8), 1.5)
						if h > 0.84 then
							for _, p in pts do
								p[1] += over * 0.1
							end
							strip(buf("Neon"), pts, over, SCORE.warm, 0.55)
						end
					end
				end
				-- the turf over it: out past the rock, rounded, its hem torn
				local hem = {}
				local wide = if fine then (if basalt then 4 else 4) else 2
				local far = if grassy then 1 else 0.55
				local rows = if fine then 4 else 3
				for q = 0, wide do
					local x, z = ax + ux * q * cell / wide, az + uz * q * cell / wide
					local ox, oz
					if q == 0 then
						ox, oz = outward(gi, gj, y - 0.6)
					elseif q == wide then
						ox, oz = outward(gi + ux, gj + uz, y - 0.6)
					else
						ox, oz = d[1], d[2]
					end
					local n = hash(floor(x / 6.8 + 0.5), floor(z / 6.8 + 0.5), 21)
					local o = 1.5 + 1.5 * n * far
					local drop = (1.7 + 3.2 * hash(floor(x / 6.8 + 0.5), floor(z / 6.8 + 0.5), 5) ^ 1.5) * (if grassy then 1 else 0.7)
					local t = tone(x, z)
					hem[q] = {
						add(turf, V(x, y + 0.08, z), t),
						-- (bare rock ends in teeth, not in a line)
						add(turf, V(x + ox * o, y - 0.12 + (if grassy or y - low < 7 then 0 else 2.6 * hash(floor(x / 6.8 + 0.5), floor(z / 6.8 + 0.5), 31)), z + oz * o), t:Lerp(WHITE, 0.07)),
						if rows == 4 then add(turf, V(x + ox * (o + 0.25), y - 1.1, z + oz * (o + 0.25)), t:Lerp(BLACK, 0.1)) else 0,
						add(turf, V(x + ox * max(0.7, o * 0.72), y - drop, z + oz * max(0.7, o * 0.72)), t:Lerp(BLACK, 0.3)),
					}
				end
				for q = 1, wide do
					local a, b = hem[q - 1], hem[q]
					if flip then
						a, b = b, a
					end
					local prev = 1
					for r = 2, 4 do
						if a[r] ~= 0 then
							tri(turf, a[prev], b[prev], b[r])
							tri(turf, a[prev], b[r], a[r])
							prev = r
						end
					end
				end
			end
		end
	end
	-- a rock, a clump of leaves, a cap of turf: a block with its corners broken off. taper: how much of its width
	-- its top keeps; flat: its top stays level (turf)
	-- (firm: this many studs at most between it and the block it stands for, which is what stops a Hunter: a big rock
	-- with a tenth of its width broken off would be a wall nobody sees)
	local function lump(b: any, cf: CFrame, s: Vector3, color: Color3, seed: number, soft: number, taper: number, flat: boolean?, firm: number?)
		local ids = {}
		local rx, rz = 0.2, 0.2
		if firm then
			local w = max(s.X, s.Z)
			taper, soft = max(taper, 1 - firm * 0.5 / w), min(soft, firm * 0.55 / w)
			rx, rz = min(0.2, firm * 0.7 / s.X), min(0.2, firm * 0.7 / s.Z)
		end
		for a = -1, 1 do
			for u = -1, 1 do
				for w = -1, 1 do
					local far3 = abs(a) + abs(u) + abs(w)
					if far3 > 0 then
						-- (corners in, edges by a little, faces out)
						local k = if far3 == 3 then 1 - soft else if far3 == 2 then 1 - soft * 0.25 else 1.05
						local jx, jy, jz = hash(a + 5, u + 7, seed + w), hash(u + 3, w + 9, seed + a), hash(w + 2, a + 8, seed + u)
						local t = if u > 0 then taper elseif u < 0 then 1 else (1 + taper) / 2 + 0.06
						local v = V(a * s.X * (k + (jx - 0.5) * rx) * t, u * s.Y * (if flat then 1 elseif firm then 1 + math.clamp((k + (jy - 0.5) * 0.16 - 1) * s.Y, -0.9, 0.9) / s.Y else k + (jy - 0.5) * 0.16), w * s.Z * (k + (jz - 0.5) * rz) * t)
						ids[(a + 1) * 9 + (u + 1) * 3 + w + 2] = add(b, cf:PointToWorldSpace(v), color:Lerp(BLACK, if u < 0 then 0.24 else 0):Lerp(WHITE, jx * 0.14 + (if u > 0 then 0.05 else 0)))
					end
				end
			end
		end
		local function at3(a: number, u: number, w: number): number
			return ids[(a + 1) * 9 + (u + 1) * 3 + w + 2]
		end
		for axis = 1, 3 do
			for sgn = -1, 1, 2 do
				if flat and axis == 2 and sgn < 0 then
					continue
				end
				for e = -1, 0 do
					for f = -1, 0 do
						local function v(p: number, q: number): number
							return if axis == 1 then at3(sgn, p, q) elseif axis == 2 then at3(q, sgn, p) else at3(p, q, sgn)
						end
						local p1, p2, p3, p4 = v(e, f), v(e + 1, f), v(e + 1, f + 1), v(e, f + 1)
						if sgn < 0 then
							p2, p4 = p4, p2
						end
						if (e + f) % 2 == 0 then
							tri(b, p1, p2, p3)
							tri(b, p1, p3, p4)
						else
							tri(b, p1, p2, p4)
							tri(b, p2, p3, p4)
						end
					end
				end
			end
		end
	end
	-- a standing shape of n sides: rings from the foot up { height, width } round a middle, closed on top
	local function turned(b: any, cf: CFrame, n: number, rings: { { number } }, color: Color3, seed: number, ragged: number, tilt: number, squash: number?)
		local last
		for r, g in rings do
			local ring = {}
			local top = r == #rings
			if g[2] <= 0 then
				ring[1] = add(b, cf:PointToWorldSpace(V(0, g[1], 0)), color:Lerp(WHITE, 0.1))
			else
				for q = 1, n do
					local a = (q + (r % 2) * 0.5 * (if ragged > 0 then 1 else 0)) / n * 2 * math.pi
					local w = g[2] * (1 - ragged * (if q % 2 == 0 then 0.5 + hash(q, seed, r) * 0.6 else hash(q, seed, r) * 0.25))
					local y = g[1] + (if top then math.cos(a + seed) * g[2] * tilt else 0) - (if ragged > 0 and q % 2 == 1 then g[2] * 0.12 else 0)
					ring[q] = add(b, cf:PointToWorldSpace(V(math.cos(a) * w, y, math.sin(a) * w * (squash or 1))), color:Lerp(BLACK, if r == 1 then 0.26 else 0.04):Lerp(WHITE, hash(q, seed) * 0.12))
				end
			end
			if last then
				for q = 1, n do
					local q2 = q % n + 1
					if #ring == 1 then
						tri(b, last[q], ring[1], last[q2])
					else
						tri(b, last[q], ring[q], ring[q2])
						tri(b, last[q], ring[q2], last[q2])
					end
				end
			end
			last = ring
		end
		if last and #last > 1 then
			local g = rings[#rings]
			local mid = add(b, cf:PointToWorldSpace(V(0, g[1], 0)), color:Lerp(WHITE, 0.14))
			for q = 1, n do
				tri(b, last[q], mid, last[q % n + 1])
			end
		end
	end
	-- the turned chunks on the cliffs: a crag each, narrower to the top unless turf lies on it
	local chunks = land.chunk[key(ti, tj)] or {}
	for n, g in chunks do
		if g.turf and not fine then
			continue
		end
		local capped = g.turf
		if not capped then
			for _, o in chunks do
				if o.turf and abs(o.cf.X - g.cf.X) < g.size.X / 2 and abs(o.cf.Z - g.cf.Z) < g.size.Z / 2 then
					capped = true
				end
			end
		end
		lump(buf(g.mat), g.cf, g.size / 2, g.color, floor(g.cf.X * 3 + g.cf.Z * 7 + n), 0.2, if capped then 1 else 0.62, g.turf, if fine then LandSkin.FIRM else nil)
	end
	-- what grows and stands out in the wild
	local tall = LandSkin.high(land, ti, tj)
	for n, g in (land.wild and land.wild[key(ti, tj)]) or {} do
		-- (those beside a way wear the kit's own mesh near by, and high up that is as far as the light tile starts)
		if g.worn and (fine or tall) then
			continue
		end
		if rest and n % 12 == 0 then
			rest()
		end
		local b = buf(LOOK[g.kind] or "Slate")
		local cf = CFrame.new(g.at) * (g.turn or CFrame.Angles(0, g.yaw, 0))
		local h: Vector3 = g.size / 2
		local seed = floor(g.at.X * 3 + g.at.Z * 7)
		if g.kind == "p" then
			-- (a skirt of boughs to a point)
			turned(b, cf, if fine then 10 else 7, { { -h.Y * 0.55, h.X * 0.5 }, { -h.Y * 0.95, h.X * 1.3 }, { h.Y * 1.5, 0 } }, g.color, seed, 0.34, 0)
		elseif g.kind == "l" then
			lump(b, cf, h * 1.08, g.color, seed, 0.3, 0.82)
		elseif g.kind == "t" then
			turned(b, cf, if fine then 6 else 4, { { -h.Y, h.X * 1.5 }, { -h.Y * 0.6, h.X * 1.02 }, { h.Y, h.X * 0.7 } }, g.color, seed, 0, 0)
		elseif g.kind == "b" then
			-- (one block of basalt is a bundle of six-sided columns that fill it out to its corners, each broken off a
			-- little lower than the next: what you climb and lean on is what you see)
			local w0 = min(h.X, h.Z)
			local nx, nz = math.clamp(floor(h.X / w0 * 2 + 0.5), 2, 8), math.clamp(floor(h.Z / w0 * 2 + 0.5), 2, 8)
			if not fine and nx * nz == 4 then
				nx, nz = 1, 2
			end
			local wx, wz = h.X / nx, h.Z / nz
			for k = 0, nx * nz - 1 do
				local foot = V((k % nx * 2 + 1 - nx) * wx, 0, (floor(k / nx) * 2 + 1 - nz) * wz)
				local top = h.Y - min(h.Y * 0.5, 1.3) * hash(k, seed, 4)
				turned(b, cf * CFrame.new(foot), 6, { { -h.Y, wx * 1.22 }, { top, wx * 1.22 } }, g.color:Lerp(BLACK, hash(k, seed, 8) * 0.16), seed + k, 0, 0.5 / max(wx, 1), wz / wx)
			end
		elseif g.kind == "w" then
			-- (foam round a rock in the sea: a torn ring)
			local ring = {}
			local sides = if fine then 14 else 9
			for q = 1, sides do
				local a = q / sides * 2 * math.pi
				local c, s = math.cos(a), math.sin(a)
				local o = 1 + 0.34 * hash(q, seed)
				local n = 0.72 + 0.14 * hash(q, seed, 2)
				ring[q] = { add(b, cf:PointToWorldSpace(V(c * h.X * n, h.Y + 0.1, s * h.Z * n)), g.color), add(b, cf:PointToWorldSpace(V(c * h.X * o, h.Y, s * h.Z * o)), g.color:Lerp(C3(0.5, 0.8, 0.86), 0.25)) }
			end
			for q = 1, sides do
				local a, d = ring[q], ring[q % sides + 1]
				tri(b, a[1], d[1], d[2])
				tri(b, a[1], d[2], a[2])
			end
		elseif g.kind == "h" then
			-- (deep eaves, a round back, and the ropes over it)
			local last
			for r, e in { { -h.Y, 0.95 }, { -h.Y * 0.3, 1.04 }, { h.Y * 0.95, 0.93 }, { h.Y + 1.7, 0.66 }, { h.Y + 2.9, 0.3 }, { h.Y + 3.2, 0 } } do
				local ring = {}
				local sides = if e[2] == 0 then 1 elseif fine then 18 else 10
				for q = 1, sides do
					local a = q / sides * 2 * math.pi
					local c, s = math.cos(a), math.sin(a)
					-- (a rounded oblong)
					local k = 1 / math.max((abs(c) ^ 3.4 + abs(s) ^ 3.4) ^ (1 / 3.4), 0.01)
					local sag = if r <= 3 then (hash(q, seed) - 0.5) * 0.5 else 0
					ring[q] = add(b, cf:PointToWorldSpace(V(c * k * h.X * e[2], e[1] + sag, s * k * h.Z * e[2])), g.color:Lerp(BLACK, if r == 1 then 0.42 elseif q % 3 == 0 then 0.24 else hash(q, r, seed) * 0.1):Lerp(WHITE, if r > 3 then 0.08 else 0))
				end
				for q = 1, if last then #last else 0 do
					local q2 = q % #last + 1
					if #ring == 1 then
						tri(b, last[q], ring[1], last[q2])
					else
						tri(b, last[q], ring[q], ring[q2])
						tri(b, last[q], ring[q2], last[q2])
					end
				end
				last = ring
			end
		elseif g.kind == "f" then
			-- (a cushion of buds; near by, open flowers on it: five petals and a pale heart each)
			-- (a single small head: a cup of petals and no more)
			local small = g.size.X < 2.4
			if small then
				turned(b, cf, 6, { { -h.Y, h.X * 0.5 }, { h.Y * 0.2, h.X * 1.05 }, { h.Y * 0.8, h.X * 0.5 } }, g.color:Lerp(BLACK, 0.1), seed, 0.1, 0)
			else
				lump(b, cf, h * 0.96, g.color:Lerp(BLACK, 0.16), seed, 0.5, 0.72)
			end
			for q = 1, if not fine then 0 elseif small then 1 else 6 do
				local a = q * 2.4 + seed
				local out_ = if q == 1 then 0 else 0.34 + 0.3 * hash(q, seed, 3)
				local n = V(math.cos(a) * out_, 1, math.sin(a) * out_).Unit
				local at = V(n.X * h.X * 1.02, n.Y * h.Y * (1.12 - out_ * 0.3), n.Z * h.Z * 1.02)
				local r = min(h.X, h.Z) * (0.36 + 0.14 * hash(q, seed, 5))
				local side = n:Cross(V(0.3, 0.1, 0.9)).Unit
				local ahead = n:Cross(side)
				local tint = g.color:Lerp(WHITE, 0.12 + 0.3 * hash(q, seed, 6))
				local heart = add(b, cf:PointToWorldSpace(at), tint:Lerp(C3(1, 0.94, 0.72), 0.7))
				for e = 1, 5 do
					local function on(turn: number, far: number, lift: number): number
						local t = e / 5 * 2 * math.pi + turn
						return add(b, cf:PointToWorldSpace(at + (side * math.cos(t) + ahead * math.sin(t)) * r * far + n * r * lift), tint)
					end
					local l, tip, w = on(-0.5, 0.62, 0.2), on(0, 1, 0.3), on(0.5, 0.62, 0.2)
					tri(b, heart, l, tip)
					tri(b, heart, tip, w)
				end
			end
		elseif g.kind == "o" then
			if fine then
				turned(b, cf, 7, { { -h.Y * 0.92, h.X * 0.45 }, { -h.Y * 0.3, h.X * 1.02 }, { h.Y * 0.4, h.X * 0.96 }, { h.Y * 0.95, 0 } }, g.color, seed, 0, 0)
			end
		elseif g.kind == "c" then
			-- (three splinters, the middle one the tallest, each with a little snow on its point)
			for q, e in { { 0, 1, 1.15 }, { -0.8, 0.62, 0.85 }, { 0.75, 0.74, 0.8 } } do
				local tall = h.Y * (e[2] + (hash(q, seed) - 0.5) * 0.16)
				local at = cf * CFrame.new(h.X * e[1], tall - h.Y, h.Z * (hash(seed, q) - 0.5) * 0.7) * CFrame.Angles((hash(q, seed, 4) - 0.5) * 0.22, 0, -e[1] * 0.16)
				lump(b, at, V(h.X * 1.05 * e[3], tall, h.Z * 1.2 * e[3]), g.color:Lerp(BLACK, 0.06 * q), seed + q, 0.3, 0.42)
				lump(buf("Snow"), at * CFrame.new(0, tall * 0.96, 0), V(h.X * 0.33 * e[3], tall * 0.07, h.Z * 0.38 * e[3]), C3(0.94, 0.96, 0.98), seed + 9 + q, 0.4, 0.6)
			end
		elseif g.kind == "g" then
			lump(b, cf, V(h.X * 0.9, h.Y * 1.5, h.Z * 0.9), g.color, seed, 0.16, 0.9)
		else
			local tall = h.Y > h.X * 1.3
			lump(b, cf, h, g.color, seed, if tall then 0.18 else 0.26, if tall then 0.84 else 0.76, nil, LandSkin.FIRM)
		end
	end
	for mat, b in out do
		if #b.tri == 0 then
			out[mat] = nil
		end
	end
	-- (from afar nobody sees what it is made of, and one mesh is one thing to draw)
	if not fine and next(out) then
		local all = { pos = {}, col = {}, tri = {} }
		for _, mat in { "Grass", "LeafyGrass", "Fabric", "Slate", "Basalt", "Rock", "Wood", "Sand", "Sandstone", "Ground", "Limestone", "Salt", "Snow", "SmoothPlastic" } do
			local b = out[mat]
			if b then
				out[mat] = nil
				local from = #all.pos
				table.move(b.pos, 1, #b.pos, from + 1, all.pos)
				table.move(b.col, 1, #b.col, from + 1, all.col)
				for _, v in b.tri do
					table.insert(all.tri, v + from)
				end
			end
		end
		if #all.tri > 0 then
			out.Concrete = all
		end
	end
	return out
end

return LandSkin
