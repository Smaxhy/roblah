--[[
	THE GROUND OF THE ARC ISLANDS (BitLeveling, server), out of chunky blocks. An island is
	described (how far inland a point is, how high it stands, what grows there, its paths, its
	caves) and this turns the description into as few parts as it can: the ground is a grid of
	square cells at stepped heights (a level every STEP studs, so every edge between two levels is
	a real ledge and every tall one a cliff), and cells that match are laid as one block.

		Land.new(spec) -> land
			spec.half   { x, z } studs from the middle to the grid's edge
			spec.cell, spec.step, spec.shore (level 0's height)
			spec.inside(x, z) -> number          how far inland, in studs (below 0: sea)
			spec.raise(x, z, inland) -> number   the height wanted there
			spec.kind(x, z, y, inland) -> string one of spec.kinds: { top = Color3, mat, rock = Color3, bare = true? }
			spec.paths  { { id, w, nodes = { { x, y, z } }, look = Color3, mat, bridge = true?, cave = height? } }
			spec.rooms  { { id, x, z, rx, rz, floor, height } }   a chamber under the ground (an ellipse)
			spec.pads   { { x, z, r, y } }                        flat ground for a place
			spec.sunk(x, z) -> level?            ground below the shore (-1, -2: a drowned street, a basin),
			                                     nil elsewhere; what water lies over it is the island's own
		land.top(x, z)      the ground's height in the open (path or ledge)
		land.floor(x, z)    where feet stand: a cave's floor if there is one here, else the top
		land.isLand(x, z), land.area (studs squared you can stand on), land.slope...
		land.build(B)       B: Land.builder(root, origin, pace)
		Land.builder(root, origin, pace?) -> B
			B.group(name) ; B.put(name, pos, size, color, mat, solid?, rot?, o?) ; B.count
			(pace: called after every part and every row of looking; it rests when its slice is used up)
			o = { shape, clear, shine, shadow, wedge, corner,
			      role, turn    the world kit's mesh for this part (Hunter/WorldKit), and the degrees it is turned
			      cover         only there for the parts-built look: gone once the mesh around it is on
			      ghost         never seen itself: only its mesh is
			      loose }       stands on something else than the ground (it isn't grown down to it)
			B.close(at, reach?) -> is this a place a Hunter walks right past (a way, a place, a hall)?
			B.roles             how many parts have a mesh so far

	Nothing here moves, nothing here is random from one build to the next.
]]

local Land = {}
local V, A, M = Vector3.new, CFrame.Angles, Enum.Material
local pi2 = math.pi / 2
local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max
-- (a cell's level, where there is no ground: the sea, and a shaft open to the sky)
local SEA, SHAFT = -90, -91

-- the same number for the same place, 0..1
local function hash(a: number, b: number, c: number?): number
	local s = math.sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
	return s - floor(s)
end
Land.hash = hash
-- slow rolling noise, -1..1
function Land.roll(x: number, z: number, scale: number, seed: number?): number
	local s = seed or 0
	local a, b = x / scale, z / scale
	return (math.sin(a * 1.7 + s) * math.cos(b * 1.3 - s * 0.7) + math.sin(a * 0.9 - b * 1.9 + s * 1.3) * 0.6 + math.sin(b * 3.1 + a * 0.5 + s * 2.1) * 0.35) / 1.95
end
-- inside an ellipse, in studs from its edge (positive in it)
function Land.blob(x: number, z: number, cx: number, cz: number, rx: number, rz: number, turn: number?): number
	local dx, dz = x - cx, z - cz
	if turn then
		local c, s = math.cos(turn), math.sin(turn)
		dx, dz = dx * c + dz * s, -dx * s + dz * c
	end
	local k = sqrt((dx / rx) ^ 2 + (dz / rz) ^ 2)
	return (1 - k) * min(rx, rz)
end
-- the larger of two, rounded where they meet
function Land.join(a: number, b: number, k: number): number
	local h = max(k - abs(a - b), 0) / k
	return max(a, b) + h * h * k * 0.25
end

-- the nearest point on a path: how far off it, its height there, its half width
local plant: (any, Vector3, Vector3, CFrame) -> (Vector3, Vector3)
local function onPath(p: any, x: number, z: number): (number, number)
	local box = p.box
	if not box then
		box = { math.huge, math.huge, -math.huge, -math.huge }
		for _, n in p.nodes do
			box = { min(box[1], n[1] - 90), min(box[2], n[3] - 90), max(box[3], n[1] + 90), max(box[4], n[3] + 90) }
		end
		p.box = box
	end
	if x < box[1] or z < box[2] or x > box[3] or z > box[4] then
		return 1e4, p.nodes[1][2] -- (nowhere near it)
	end
	local best, bestY = math.huge, 0
	for i = 1, #p.nodes - 1 do
		local a, b = p.nodes[i], p.nodes[i + 1]
		local dx, dz = b[1] - a[1], b[3] - a[3]
		local len2 = dx * dx + dz * dz
		local t = if len2 > 0 then math.clamp(((x - a[1]) * dx + (z - a[3]) * dz) / len2, 0, 1) else 0
		local d = sqrt((x - a[1] - dx * t) ^ 2 + (z - a[3] - dz * t) ^ 2)
		if d < best then
			-- (flat at each end for the length of its pad, the slope between: see build)
			local len = sqrt(len2)
			local flat = min(p.w * 0.45, len * 0.3)
			local s = math.clamp((t * len - flat) / max(1, len - flat * 2), 0, 1)
			best, bestY = d, a[2] + (b[2] - a[2]) * s
		end
	end
	return best, bestY
end
Land.onPath = onPath

-- WHAT STANDS ON THE GROUND REACHES IT. The ground is stepped, so a wall, a rock or a post set down
-- by its middle can have a corner over a ledge: these pieces grow downwards until every corner of
-- their foot is in the earth (a house on a slope gets a taller footing, as a real one would).
local FEET: { [string]: boolean } = {}
for _, n in { "Trunk", "PalmFoot", "Root", "Boulder", "Crag", "Footing", "StoneHouse", "LanternPost", "SignPost", "TentPole", "TentBack", "Plinth", "WardStone", "DryStone", "Sandbags", "Stake", "Crate", "Kerb", "Post", "ArchFoot", "SeaStack", "Basalt", "ReefRock", "WindTower", "BellTower", "RelayHut", "Pillar", "Well", "RackPost", "Dais", "SaltHeap", "RimTooth", "GlassSpire", "GlassFoot", "Lighthouse", "Turbine", "PierLight", "WashPost", "Resin", "Throne", "HallColumn", "Bush", "Pampas", "ChestBody", "Cot", "FallenDrum", "GateFoot", "Wreckage", "EggBed", "RoomStep", "RibPost", "QuayStone", "CraneLeg", "MillFoot", "VanWheel", "Barrel", "Counter", "CraneFoot", "FlagPole", "MillStep" } do
	FEET[n] = true
end
Land.FEET = FEET
function plant(land: any, pos: Vector3, size: Vector3, rot: CFrame): (Vector3, Vector3)
	-- (the axis that stands: up in the world, whichever of the part's own it is)
	local axes = { rot.RightVector, rot.UpVector, -rot.LookVector }
	local own = { size.X, size.Y, size.Z }
	local k = 1
	for i = 2, 3 do
		if abs(axes[i].Y) > abs(axes[k].Y) then
			k = i
		end
	end
	if abs(axes[k].Y) < 0.8 then
		return pos, size
	end
	local down = if axes[k].Y > 0 then -axes[k] else axes[k]
	local a, b = axes[k % 3 + 1] * (own[k % 3 + 1] / 2), axes[(k + 1) % 3 + 1] * (own[(k + 1) % 3 + 1] / 2)
	local foot = pos + down * (own[k] / 2)
	local need = 0
	for i = -1, 1, 2 do
		for j = -1, 1, 2 do
			local v = foot + a * i + b * j
			local gap = v.Y - land.under(v.X, v.Z, v.Y)
			if gap > -1 and gap < 48 then
				need = max(need, gap + 1)
			end
		end
	end
	if need == 0 then
		return pos, size
	end
	need /= abs(axes[k].Y)
	own[k] += need
	return pos + down * (need / 2), V(own[1], own[2], own[3])
end

-- (which roles the world kit knows: a mesh that isn't made yet is not asked for, the blocks stay)
local made: { [string]: boolean }? = nil
local function has(role: string): boolean
	if not made then
		local list: { [string]: boolean } = {}
		pcall(function()
			local kit: any = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WorldKit"))
			for _, r in kit.ROLES do
				list[r] = true
			end
		end)
		made = list
	end
	return (made :: any)[role] == true
end
Land.has = has

function Land.builder(root: Instance, origin: Vector3, pace: (() -> ())?): any
	local B: any = { root = root, origin = origin, into = root, count = 0, batch = 0, lights = 0, roles = 0, reach = 40, pace = pace or function() end }
	function B.group(name: string, parent: Instance?): Model
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = parent or root
		B.into = m
		return m
	end
	function B.put(name: string, pos: Vector3, size: Vector3, color: Color3, mat: Enum.Material, solid: boolean?, rot: CFrame?, o: any?): BasePart
		if o and o.ghost and not has(o.role) then
			return nil :: any
		end
		if B.land and FEET[name] and not (o and o.loose) then
			pos, size = plant(B.land, pos, size, rot or CFrame.identity)
		end
		local p: any = Instance.new(if o and o.corner then "CornerWedgePart" elseif o and o.wedge then "WedgePart" else "Part")
		p.Name = name
		p.Anchored = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = size
		p.CFrame = CFrame.new(origin + pos) * (rot or CFrame.identity)
		p.Color, p.Material = color, mat
		p.CanCollide = solid == true
		p.CanTouch = false
		p.CanQuery = solid == true
		p.CastShadow = o ~= nil and o.shadow == true
		if o then
			if o.shape then
				p.Shape = o.shape
			end
			if o.clear then
				p.Transparency = o.clear
			end
			if o.shine then
				p.Reflectance = o.shine
			end
			if o.role and has(o.role) then
				p:SetAttribute("WorldRole", o.role)
				if o.turn then
					p:SetAttribute("WorldTurn", o.turn)
				end
				B.roles += 1
			end
			if o.cover then
				p:SetAttribute("WorldCover", true)
			end
			if o.ghost then
				p.Transparency = 1
				p:SetAttribute("WorldAlpha", o.clear or 0)
			end
		end
		p.Parent = B.into
		B.count += 1
		B.batch += 1
		if pace then
			pace()
		end
		return p
	end
	-- one thing of many parts, in a Model of its own (a part that is only a cover answers to a mesh beside it)
	function B.within(name: string, fn: () -> ()): Model
		local was = B.into
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = was
		B.into = m
		fn()
		B.into = was
		return m
	end
	-- a standing cylinder: across, tall
	function B.drum(name: string, pos: Vector3, w: number, h: number, color: Color3, mat: Enum.Material, solid: boolean?, o: any?): BasePart
		local q = o and table.clone(o) or {}
		q.shape = Enum.PartType.Cylinder
		return B.put(name, pos, V(h, w, w), color, mat, solid, A(0, 0, math.pi / 2), q)
	end
	-- THE WORLD KIT ON AN ISLAND: what stands beside a way, in a place or in a hall is a real model
	-- (client/KitDresser lays it near the camera), what stands out in the wild keeps its blocks. This says
	-- which: within `reach` studs of a way's edge or a place's
	local near: { [number]: boolean } = {}
	function B.close(at: Vector3, reach: number?): boolean
		local land = B.land
		if not land then
			return true
		end
		local m = reach or B.reach
		local key = floor(at.X / 6) * 100000 + floor(at.Z / 6) * 10 + (if reach then 1 else 0)
		if not reach and near[key] ~= nil then
			return near[key]
		end
		local yes = false
		for _, p in land.paths do
			if (onPath(p, at.X, at.Z)) < p.w / 2 + m then
				yes = true
				break
			end
		end
		if not yes then
			for _, p in land.spec.pads or {} do
				if (at.X - p.x) ^ 2 + (at.Z - p.z) ^ 2 < (p.r + m * 0.5) ^ 2 then
					yes = true
					break
				end
			end
		end
		if not reach then
			near[key] = yes
		end
		return yes
	end
	function B.lamp(host: BasePart, color: Color3, range: number, bright: number?)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color, range, bright or 1.6
		l.Shadows = false
		l.Parent = host
		B.lights += 1
	end
	return B
end

function Land.new(spec: any, pace: (() -> ())?): any
	local breathe = pace or function() end
	local cell, step, shore = spec.cell or 24, spec.step or 8, spec.shore or 2
	local nx, nz = math.ceil(spec.half[1] / cell), math.ceil(spec.half[2] / cell)
	local land: any = { breathe = function() end, spec = spec, cell = cell, step = step, shore = shore, nx = nx, nz = nz, paths = spec.paths or {}, rooms = spec.rooms or {} }
	local W = nx * 2
	local function id(i: number, j: number): number
		return (j + nz) * W + (i + nx) + 1
	end
	local lvl: { number }, kind: { string }, lowF: { [number]: number }, lowC: { [number]: number } = {}, {}, {}, {}
	local sunk = spec.sunk
	local function levelOf(y: number): number
		return max(if sunk then -3 else 0, floor((y - shore) / step + 0.001))
	end
	-- (under a path the ground follows it closely: quarter steps, so its edge is a kerb, not a wall)
	local function bedOf(y: number): number
		return max(if y < shore - 0.5 then -3 else 0, floor((y - shore - 0.3) / step * 4) / 4)
	end
	local function yOf(k: number): number
		return shore + k * step
	end
	-- the heights
	for j = -nz, nz - 1 do
		for i = -nx, nx - 1 do
			if i % 8 == 0 then
				breathe()
			end
			local x, z = (i + 0.5) * cell, (j + 0.5) * cell
			local d = spec.inside(x, z)
			lvl[id(i, j)] = (if sunk then sunk(x, z) else nil) or (if d <= 0 then SEA else max(0, levelOf(spec.raise(x, z, d) + step * 0.5)))
		end
	end
	-- lone cells give way to their neighbours (fewer blocks, cleaner ledges)
	for _ = 1, 2 do
		local new = table.clone(lvl)
		for j = -nz + 1, nz - 2 do
			breathe()
			for i = -nx + 1, nx - 2 do
				local own = lvl[id(i, j)]
				local a, b, c, e = lvl[id(i - 1, j)], lvl[id(i + 1, j)], lvl[id(i, j - 1)], lvl[id(i, j + 1)]
				local same = (if a == own then 1 else 0) + (if b == own then 1 else 0) + (if c == own then 1 else 0) + (if e == own then 1 else 0)
				if same == 0 then
					local t = { a, b, c, e }
					table.sort(t)
					new[id(i, j)] = t[2]
				elseif same == 1 and own > SEA and (a == b and a > SEA and a ~= own or c == e and c > SEA and c ~= own) then
					new[id(i, j)] = if a == b and a ~= own then a else c
				end
			end
		end
		lvl = new
	end
	-- the flat ground places stand on
	for _, p in spec.pads or {} do
		for j = floor((p.z - p.r) / cell), floor((p.z + p.r) / cell) do
			for i = floor((p.x - p.r) / cell), floor((p.x + p.r) / cell) do
				local x, z = (i + 0.5) * cell, (j + 0.5) * cell
				if i >= -nx and i < nx and j >= -nz and j < nz and (x - p.x) ^ 2 + (z - p.z) ^ 2 <= (p.r + cell * 0.2) ^ 2 then
					lvl[id(i, j)] = levelOf(p.y)
				end
			end
		end
	end
	-- the ground gives way to the paths, and to what lies under it
	for _, p in land.paths do
		if p.bridge then
			continue
		end
		local reach = p.w / 2 + cell * (if p.cave then 0.62 else 0.55)
		local lo, hi = { math.huge, math.huge }, { -math.huge, -math.huge }
		for _, n in p.nodes do
			lo = { min(lo[1], n[1]), min(lo[2], n[3]) }
			hi = { max(hi[1], n[1]), max(hi[2], n[3]) }
		end
		for j = max(-nz, floor((lo[2] - reach) / cell)), min(nz - 1, floor((hi[2] + reach) / cell)) do
			breathe()
			for i = max(-nx, floor((lo[1] - reach) / cell)), min(nx - 1, floor((hi[1] + reach) / cell)) do
				local x, z = (i + 0.5) * cell, (j + 0.5) * cell
				local d, y = onPath(p, x, z)
				if d <= reach then
					local k = id(i, j)
					-- (on a slope: under its lowest part in this cell, so no turf comes up through the path)
					if not p.cave then
						for q = 0, 3 do
							local _, y2 = onPath(p, x + (q % 2 * 2 - 1) * cell * 0.36, z + (floor(q / 2) * 2 - 1) * cell * 0.36)
							y = min(y, y2)
						end
					end
					if p.cave then
						local roof = y + p.cave
						if yOf(lvl[k]) > roof + 3 then
							lowF[k] = min(lowF[k] or math.huge, y - 1)
							lowC[k] = max(lowC[k] or -math.huge, roof)
						else
							lvl[k] = bedOf(y)
						end
					else
						lvl[k] = bedOf(y)
					end
				end
			end
		end
	end
	for _, r in land.rooms do
		for j = max(-nz, floor((r.z - r.rz) / cell)), min(nz - 1, floor((r.z + r.rz) / cell)) do
			for i = max(-nx, floor((r.x - r.rx) / cell)), min(nx - 1, floor((r.x + r.rx) / cell)) do
				local x, z = (i + 0.5) * cell, (j + 0.5) * cell
				local k2 = ((x - r.x) / r.rx) ^ 2 + ((z - r.z) / r.rz) ^ 2
				if k2 <= 1 then
					local k = id(i, j)
					-- (the vault: higher in the middle)
					local roof = r.floor + r.height * (if k2 < 0.3 then 1 elseif k2 < 0.68 then 0.84 else 0.62)
					if yOf(lvl[k]) > roof + 3 then
						lowF[k], lowC[k] = r.floor, max(roof, lowC[k] or -math.huge)
					elseif not lowF[k] then
						-- (too little rock for the vault: the chamber stands open here. Where a tunnel
						-- already runs under it the rock stays, and the tunnel's own roof)
						lvl[k] = levelOf(r.floor)
					end
				end
			end
		end
	end
	-- (an opening in the ground over a chamber: the sky shows)
	for _, s in spec.skylights or {} do
		for j = floor((s.z - s.r) / cell), floor((s.z + s.r) / cell) do
			for i = floor((s.x - s.r) / cell), floor((s.x + s.r) / cell) do
				local k = id(i, j)
				if ((i + 0.5) * cell - s.x) ^ 2 + ((j + 0.5) * cell - s.z) ^ 2 <= s.r ^ 2 and lowF[k] then
					lvl[k] = SHAFT -- (nothing over the floor here)
				end
			end
		end
	end
	-- what each cell is
	local count, highest = 0, 0
	for j = -nz, nz - 1 do
		breathe()
		for i = -nx, nx - 1 do
			local k = id(i, j)
			if lvl[k] > SEA or lowF[k] then
				local x, z = (i + 0.5) * cell, (j + 0.5) * cell
				local y = if lvl[k] > SEA then yOf(lvl[k]) else shore
				kind[k] = spec.kind(x, z, y, spec.inside(x, z))
				count += if lvl[k] > SEA and lowF[k] then 2 else 1
				highest = max(highest, y)
			end
		end
	end
	land.area, land.cells, land.peak = count * cell * cell, count, highest

	local function at(x: number, z: number): number?
		local i, j = floor(x / cell), floor(z / cell)
		if i < -nx or i >= nx or j < -nz or j >= nz then
			return nil
		end
		return id(i, j)
	end
	function land.isLand(x: number, z: number): boolean
		local k = at(x, z)
		return k ~= nil and (lvl[k] > SEA or lowF[k] ~= nil)
	end
	-- the ledge itself, without the paths
	function land.ledge(x: number, z: number): number
		local k = at(x, z)
		return if k and lvl[k] > SEA then yOf(lvl[k]) else spec.bed or -3
	end
	function land.top(x: number, z: number): number
		for _, p in land.paths do
			if not p.cave then
				local d, y = onPath(p, x, z)
				if d <= p.w / 2 then
					return y
				end
			end
		end
		return land.ledge(x, z)
	end
	function land.roofed(x: number, z: number): boolean
		local k = at(x, z)
		return k ~= nil and lowF[k] ~= nil
	end
	function land.ceiling(x: number, z: number): number?
		local k = at(x, z)
		return k and lowC[k] or nil
	end
	function land.floor(x: number, z: number): number
		local k = at(x, z)
		if k and lowF[k] then
			for _, p in land.paths do
				if p.cave then
					local d, y = onPath(p, x, z)
					if d <= p.w / 2 then
						return y
					end
				end
			end
			return lowF[k]
		end
		return land.top(x, z)
	end
	-- the earth below a point at height y (a cave's floor from inside it, the open ground from above)
	function land.under(x: number, z: number, y: number): number
		local k = at(x, z)
		if k and lowF[k] and (lvl[k] <= SEA or y < (lowC[k] or 0) + 1) then
			return lowF[k]
		end
		local g = land.ledge(x, z)
		for _, p in land.paths do
			if not p.cave and not p.bridge then
				local d, py = onPath(p, x, z)
				if d <= p.w * 0.45 and py > g and py < y + 1 then
					g = py
				end
			end
		end
		return if k and lvl[k] > SEA then g else max(g, -5)
	end
	-- the tallest step between a cell and its neighbours (0: open level ground)
	function land.drop(x: number, z: number): number
		local own = land.ledge(x, z)
		local worst = 0
		for _, d in { { cell, 0 }, { -cell, 0 }, { 0, cell }, { 0, -cell } } do
			worst = max(worst, abs(land.ledge(x + d[1], z + d[2]) - own))
		end
		return worst
	end
	-- the same place, moved inside its own ledge: never nearer than m to an edge
	function land.settle(x: number, z: number, m: number): (number, number)
		local own = land.ledge(x, z)
		local i, j = floor(x / cell), floor(z / cell)
		local fx, fz = x - i * cell, z - j * cell
		if fx < m and land.ledge(x - cell, z) ~= own then
			fx = m
		elseif fx > cell - m and land.ledge(x + cell, z) ~= own then
			fx = cell - m
		end
		if fz < m and land.ledge(x, z - cell) ~= own then
			fz = m
		elseif fz > cell - m and land.ledge(x, z + cell) ~= own then
			fz = cell - m
		end
		return i * cell + fx, j * cell + fz
	end
	function land.kindAt(x: number, z: number): string?
		local k = at(x, z)
		return k and kind[k] or nil
	end

	-- the blocks: { x, z, w, d, level, kind, floor?, ceiling? }
	local function merge(keyOf: (number) -> any): { any }
		local done, out = {}, {}
		for j = -nz, nz - 1 do
			land.breathe()
			for i = -nx, nx - 1 do
				local k = id(i, j)
				local key = not done[k] and keyOf(k) or nil
				if key then
					local w = 1
					while i + w < nx and w < 14 and not done[id(i + w, j)] and keyOf(id(i + w, j)) == key do
						w += 1
					end
					local h = 1
					while j + h < nz and h < 14 do
						local ok = true
						for q = i, i + w - 1 do
							local n = id(q, j + h)
							if done[n] or keyOf(n) ~= key then
								ok = false
								break
							end
						end
						if not ok then
							break
						end
						h += 1
					end
					for r = j, j + h - 1 do
						for q = i, i + w - 1 do
							done[id(q, r)] = true
						end
					end
					table.insert(out, { x = (i + w / 2) * cell, z = (j + h / 2) * cell, w = w * cell, d = h * cell, k = k })
				end
			end
		end
		return out
	end

	function land.build(B: any)
		B.land = land
		land.breathe = B.pace
		-- (client/IslandSkin lays rock faces and ragged turf over these blocks, on each player's own device)
		if typeof(B.root) == "Instance" then
			B.root:SetAttribute("SkinCell", cell)
			B.root:SetAttribute("SkinShore", shore)
			B.root:SetAttribute("SkinStep", step)
			B.root:SetAttribute("SkinScored", spec.scored) -- (cracked, layered, ashy: Hunter/LandSkin)
			B.root:SetAttribute("SkinAt", B.origin)
		end
		local kinds = spec.kinds
		local deep = spec.deep or -9
		land.rocks = {} -- (the rock under each piece of ground, where it shows: IslandGround.banks takes back what a bank covers)
		-- (does a block stand higher than anything beside it?)
		local function bare(b: any, y: number): boolean
			local i0, j0 = floor((b.x - b.w / 2) / cell + 0.5), floor((b.z - b.d / 2) / cell + 0.5)
			local i1, j1 = i0 + floor(b.w / cell + 0.5) - 1, j0 + floor(b.d / cell + 0.5) - 1
			for i = i0 - 1, i1 + 1 do
				for j = j0 - 1, j1 + 1 do
					if i < i0 or i > i1 or j < j0 or j > j1 then
						if i < -nx or i >= nx or j < -nz or j >= nz then
							return true
						end
						local k = id(i, j)
						if lvl[k] <= SEA or lowF[k] or yOf(lvl[k]) < y - 2.1 then
							return true
						end
					end
				end
			end
			return false
		end
		-- the ground: one block down to the sea bed, and its turf
		for _, b in merge(function(k)
			return if lvl[k] > SEA then lvl[k] .. kind[k] .. (if lowC[k] then "r" .. floor(lowC[k] / 6) else "") else nil
		end) do
			local K = kinds[kind[b.k]]
			local y = yOf(lvl[b.k])
			local under = lowC[b.k]
			local n = hash(b.x, b.z)
			local rock = K.rock:Lerp(spec.shade or Color3.fromRGB(30, 30, 38), n * 0.16):Lerp(Color3.new(1, 1, 1), max(0, y / 260) * 0.12)
			local low = if under then floor(under / 6) * 6 + 1 else min(deep, y - 8)
			-- (its rock only where it shows: with ground as high or higher all round it, nobody ever sees it)
			if under or bare(b, y) then
				local p = B.put("Rock", V(b.x, (y - 1.9 + low) / 2, b.z), V(b.w, y - 1.9 - low, b.d), rock, K.side or M.Rock, true, nil, { shadow = y > 20 })
				if not under then
					table.insert(land.rocks, { part = p, x = b.x, z = b.z, w = b.w, d = b.d, y = y })
				end
			end
			local lip = if K.bare then 0 else 0.9
			-- (thick enough that a step of the land's smallest height shows no rock)
			B.put("Ground", V(b.x, y - 1.1 + n * 0.08, b.z), V(b.w + lip, 2.2, b.d + lip), K.top:Lerp(K.alt or K.rock, 0.05 + n * 0.17), K.mat, true)
		end
		-- the floors of what lies under it
		for _, b in merge(function(k)
			return if lowF[k] then "f" .. floor(lowF[k] * 2) else nil
		end) do
			local y = lowF[b.k]
			local n = hash(b.x, b.z, 3)
			local c = spec.cave or { top = Color3.fromRGB(96, 84, 72), mat = M.Ground }
			B.put("CaveFloor", V(b.x, (y + deep) / 2 + n * 0.05, b.z), V(b.w, y - deep, b.d), c.top:Lerp(Color3.new(0, 0, 0), n * 0.12), c.mat, true)
		end
		-- the cliffs: turned chunks and broken ledges on the tall faces, so no wall is one flat sheet
		B.group("Cliffs")
		for j = -nz + 1, nz - 2 do
			B.pace()
			for i = -nx + 1, nx - 2 do
				local k = id(i, j)
				local own = lvl[k]
				if own >= 2 and hash(i, j, 9) < (spec.crags or 0.34) then
					for q, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
						local other = lvl[id(i + d[1], j + d[2])]
						other = if other <= SEA then -1 else other
						if own - other >= 3 and hash(i, j, q) < 0.6 and not lowF[id(i + d[1], j + d[2])] then
							local x, z = (i + 0.5) * cell + d[1] * cell * 0.5, (j + 0.5) * cell + d[2] * cell * 0.5
							local blocked = false
							for _, p in land.paths do
								if not p.bridge and onPath(p, x + d[1] * 6, z + d[2] * 6) < p.w / 2 + 9 then
									blocked = true
									break
								end
							end
							if not blocked then
								local y0, y1 = yOf(if other == -1 then 0 else other), yOf(own)
								local h = (y1 - y0) * (0.42 + hash(i, j, 5) * 0.46)
								local w = cell * (0.5 + hash(i, j, 6) * 0.55)
								local K = kinds[kind[k]]
								local tone = K.rock:Lerp(spec.shade or Color3.fromRGB(30, 30, 38), hash(i, j, 7) * 0.26)
								local at = V(x, y0 + h / 2 - 2, z)
								B.put("Crag", at, V(w, h + 4, w * 0.55), tone, K.side or M.Rock, true, A(0, (if d[1] ~= 0 then pi2 else 0) + (hash(i, j, 8) - 0.5) * 0.7, 0), { shadow = true })
								if not K.bare and hash(i, j, 4) < 0.5 then
									B.put("CragTurf", at + V(0, h / 2 + 2.5, 0), V(w * 1.04, 1.2, w * 0.6), K.top:Lerp(K.alt or K.rock, 0.3), K.mat, false, A(0, (if d[1] ~= 0 then pi2 else 0) + (hash(i, j, 8) - 0.5) * 0.7, 0))
								end
							end
							break
						end
					end
				end
			end
		end
		-- the roofs of the chambers: a skin in their own colour (wax, warm rock), so none is a black lid
		if spec.cave and spec.cave.roof then
			for _, b in merge(function(k)
				return if lowC[k] and lvl[k] > SEA then "c" .. floor(lowC[k] / 6) else nil
			end) do
				local n = hash(b.x, b.z, 6)
				B.put("CaveRoof", V(b.x, floor(lowC[b.k] / 6) * 6 + 0.4 - n * 0.1, b.z), V(b.w, 1.6, b.d), spec.cave.roof:Lerp(Color3.new(0, 0, 0), n * 0.18), spec.cave.roofMat or M.Slate, false)
			end
		end
		-- the paths: a flat pad at each bend, a slope between
		B.group("Paths")
		for _, p in land.paths do
			if p.bridge then
				-- (own: the island lays it itself, in a group of its own, because it can fall)
				if not p.own then
					Land.bridge(B, p)
				end
				continue
			end
			local col, mat = p.look or Color3.fromRGB(150, 126, 92), p.mat or M.Ground
			for i, n in p.nodes do
				local a, c = p.nodes[max(1, i - 1)], p.nodes[min(#p.nodes, i + 1)]
				local yaw = math.atan2(c[1] - a[1], c[3] - a[3])
				B.put("PathPad", V(n[1], n[2] - 6 + hash(n[1], n[3]) * 0.05, n[3]), V(p.w * 1.02, 12, p.w * 1.02), col:Lerp(Color3.new(0, 0, 0), 0.05), mat, true, A(0, yaw, 0))
				local m = p.nodes[i + 1]
				if m then
					local from, to = V(n[1], n[2], n[3]), V(m[1], m[2], m[3])
					local flatLen = (V(to.X, 0, to.Z) - V(from.X, 0, from.Z)).Magnitude
					local cut = min(p.w * 0.45, flatLen * 0.3)
					local dir = V(to.X - from.X, 0, to.Z - from.Z).Unit
					local s, e = from + dir * cut, to - dir * cut
					local len = (e - s).Magnitude
					local frame = CFrame.lookAt(Vector3.zero, e - s)
					local mid = (s + e) / 2 - frame.UpVector * 6
					B.put("Path", mid, V(p.w * 0.94, 12, len + 1), col:Lerp(Color3.new(1, 1, 1), hash(i, p.w) * 0.07), mat, true, frame)
					-- (where the slope leaves the ledges behind: a bank of rock under it, down to them)
					local bays = max(1, math.ceil(len / 26))
					for q = 0, bays - 1 do
						local m0, m1 = s:Lerp(e, q / bays), s:Lerp(e, (q + 1) / bays)
						local low = min(m0.Y, m1.Y) - 10.5
						local earth = low
						for u = 0, 2 do
							for w = -1, 1 do
								local v = m0:Lerp(m1, u * 0.7 - 0.2) + V(dir.Z, 0, -dir.X) * w * p.w * 0.46
								earth = min(earth, max(land.under(v.X, v.Z, low), if sunk then -20 else -6))
							end
						end
						if low - earth > 0.2 and low - earth < 70 and not p.cave then
							local mm = (m0 + m1) / 2
							B.put("Bank", V(mm.X, (low + earth) / 2 - 0.5, mm.Z), V(p.w * 0.9, low - earth + 1, (V(m1.X, 0, m1.Z) - V(m0.X, 0, m0.Z)).Magnitude + 5), (p.bank or Color3.fromRGB(112, 104, 100)):Lerp(Color3.new(0, 0, 0), (q % 2) * 0.06), M.Rock, true, A(0, yaw, 0))
						end
					end
					-- (kerb stones, one side then the other)
					if not p.cave and not p.plain then
						for q = 1, floor(flatLen / 80) do
							local t = q / (floor(flatLen / 80) + 1)
							local sd = if q % 2 == 0 then 1 else -1
							local c2 = s:Lerp(e, t) + V(dir.Z, 0, -dir.X) * sd * (p.w * 0.5 + 1)
							local h = 1.5 + hash(q, i, p.w) * 1.8
							if abs(land.ledge(c2.X, c2.Z) - c2.Y) > 3 then
								continue
							end
							-- (broken stones: a slope on each, none like the next)
							B.put("Kerb", c2 + V(0, h * 0.3, 0), V(2.6 + hash(q, i) * 2, h, 3 + hash(i, q, 5) * 2), Color3.fromRGB(122, 116, 110):Lerp(Color3.fromRGB(160, 150, 138), hash(q, i, 7)), M.Slate, true, A(0.06, yaw + hash(i, q) * 6, 0.1), { wedge = true })
						end
					end
				end
			end
		end
	end
	return land
end

-- a rope bridge between two points: planks you walk on, sagging, posts and ropes
function Land.bridge(B: any, p: any)
	local wood, rope = Color3.fromRGB(128, 92, 62), Color3.fromRGB(196, 172, 124)
	for i = 1, #p.nodes - 1 do
		local a = V(p.nodes[i][1], p.nodes[i][2], p.nodes[i][3])
		local b = V(p.nodes[i + 1][1], p.nodes[i + 1][2], p.nodes[i + 1][3])
		local len = (b - a).Magnitude
		local dir = (b - a).Unit
		local side = V(dir.Z, 0, -dir.X).Unit
		local n = max(4, floor(len / 16))
		local sag = min(len * 0.055, 9)
		local prev = a
		for k = 1, n do
			local t = k / n
			local q = a:Lerp(b, t) - V(0, math.sin(t * math.pi) * sag, 0)
			local frame = CFrame.lookAt(Vector3.zero, q - prev)
			B.put("Plank", (prev + q) / 2 - V(0, 0.5, 0), V(p.w, 1, (q - prev).Magnitude + 0.4), wood:Lerp(Color3.new(0, 0, 0), (k % 3) * 0.09), M.WoodPlanks, true, frame)
			for s = -1, 1, 2 do
				B.put("Rope", (prev + q) / 2 + side * s * (p.w / 2) + V(0, 3.2, 0), V(0.4, 0.4, (q - prev).Magnitude + 0.6), rope, M.Fabric, false, frame)
				if k % 2 == 1 and k < n then
					B.put("RopeTie", q + side * s * (p.w / 2 - 0.1) + V(0, 1.4, 0), V(0.3, 4, 0.3), rope, M.Fabric)
				end
			end
			prev = q
		end
		-- (a rail you can't slide under, unseen)
		for s = -1, 1, 2 do
			for _, e in { a, b } do
				B.put("Post", e + side * s * (p.w / 2 + 0.6) + V(0, 2.4, 0), V(1.8, 8, 1.8), wood:Lerp(Color3.new(0, 0, 0), 0.3), M.Wood, true)
			end
		end
	end
end

return Land
