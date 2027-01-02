--[[
	WHAT AN ISLAND'S GROUND IS LIKE FROM CLOSE BY (BitLeveling, server). The land is laid in level ledges on
	a grid (IslandLand); this rounds their edges off and breaks their flats where people walk:

		Ground.shore(B, land, o)    THE WATER'S EDGE. Wherever low ground meets the sea the beach runs on
		                            down into it, wet and darker, with a line of foam where the two meet:
		                            whoever is in the water walks out of it. A step of the coast is filled
		                            in slantwise, so the shore runs in slants and not in right angles.
		                            Under a cliff there is only foam.
		                            o = { sand = { [kind of ground] = the beach's colour }, KINDS }
		Ground.banks(B, land, o)    THE STEPS OF THE LAND: a slope of turf (or sand, salt, stone) up each one
		                            of up to o.most studs, so the land is hills you walk over and not a pile
		                            of boxes; a bush or a stone where two of them meet round a corner. Taller
		                            ones stay cliffs, the lowest (a knee high) are left as they are. The
		                            rock a bank covers is taken away again, so the banks are part of the
		                            land: whoever sees one sees the other.
		                            o = { most, corners = studs from a way's edge (where those stand), KINDS }
		Ground.litter(B, land, o)   beside the ways, what grows and lies there: grass and flowers, stones,
		                            shells, starfish and weed on the sand, broken crust and crystals on the
		                            salt, pools on the sea floor, patches of another colour in the flats.
		                            o = { every = studs between two on one side, KINDS, skip = { [way] = true },
		                            wide = the same for a second row further out, on the open lawns and sands }

	The same place always gives the same thing.
]]

local Land = require(script.Parent:WaitForChild("IslandLand"))
local Props = require(script.Parent:WaitForChild("IslandProps"))

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local pi = math.pi
local hash = Land.hash
local CYL = Enum.PartType.Cylinder
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local FOAM = C(238, 250, 250)
local SALT = M.Salt or M.Marble

local Ground = {}

-- ── the water's edge ─────────────────────────────────────────────────────────
function Ground.shore(B: any, land: any, o: any)
	local c = land.cell
	local top = land.shore + 0.02
	local tall = land.shore + 4.12 -- (from the ground down to the bed the sea has)
	-- a cell: its kind where it is low ground a beach leads down from, "" where it is high, nil at sea
	local function own(i: number, j: number): string?
		local x, z = (i + 0.5) * c, (j + 0.5) * c
		if not land.isLand(x, z) then
			return nil
		end
		local y = land.ledge(x, z)
		local kind = land.kindAt(x, z)
		return if y > 1 and y < land.shore + 1 and kind and o.sand[kind] then kind else ""
	end
	local function foam(foot: Vector3, rot: CFrame, out: Vector3, off: number, len: number, wide: number, clear: number)
		B.put("Surf", foot + out * off + V(0, -0.27, 0), V(len, 0.24, wide), FOAM, M.SmoothPlastic, false, rot, { clear = clear })
	end
	-- a length of beach: foot the middle of the ground's edge, out the way to the sea
	local function beach(foot: Vector3, out: Vector3, len: number, kind: string, h: number)
		local rot = CFrame.lookAt(Vector3.zero, out)
		local deep = 15 + h * 5
		B.put("Beach", foot + out * (deep / 2 - 0.5) + V(0, top - tall / 2, 0), V(len, tall, deep), o.sand[kind], M.Sand, true, rot, { wedge = true, shine = 0.05 })
		foam(foot, rot * A(0, (h - 0.5) * 0.05, 0), out, (top + 0.3) / tall * deep + 0.3, len + 3, 2 + h * 1.6, 0.16)
	end
	-- a step in the coast (a sea cell with ground on two sides that meet): the half of it at the corner is
	-- ground, and the beach goes down from the slant
	local filled: { [number]: string } = {}
	local function id(i: number, j: number): number
		return (i + 1000) * 4000 + j + 1000
	end
	for i = -land.nx, land.nx - 1 do
		land.breathe()
		for j = -land.nz, land.nz - 1 do
			if own(i, j) == nil then
				local w, e, n, s2 = own(i - 1, j), own(i + 1, j), own(i, j - 1), own(i, j + 1)
				local kx, kz = w or e, n or s2
				if kx and kz and kx ~= "" and kz ~= "" and not (w and e) and not (n and s2) then
					local e1, e2 = V(if w then 1 else -1, 0, 0), V(0, 0, if n then 1 else -1)
					local mid = V((i + 0.5) * c, 0, (j + 0.5) * c)
					local K = o.KINDS[kx]
					B.put("Beach", mid + V(0, top - tall / 2, 0), V(tall, c, c), K.top:Lerp(K.alt, 0.1), K.mat, true, CFrame.fromMatrix(Vector3.zero, e1:Cross(-e2), e1, -e2), { wedge = true })
					beach(mid, (e1 + e2).Unit, c * 1.42 + 6, kx, hash(i, j, 3))
					filled[id(i, j)] = kx
				end
			end
		end
	end
	for q, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local dx, dz = d[1], d[2]
		local lines, along = if dx ~= 0 then land.nx else land.nz, if dx ~= 0 then land.nz else land.nx
		local out = V(dx, 0, dz)
		-- (what lies at the edge of cell k of line i: nil unless the sea is right beside it)
		local function edge(i: number, k: number): string?
			local a, b = if dx ~= 0 then i else k, if dx ~= 0 then k else i
			local kind = own(a, b)
			return if kind and own(a + dx, b + dz) == nil and not filled[id(a + dx, b + dz)] then kind else nil
		end
		for i = -lines, lines - 1 do
			land.breathe()
			local k = -along
			while k < along do
				local kind = edge(i, k)
				if not kind then
					k += 1
					continue
				end
				-- (one to four cells of the same edge in one piece, each piece its own depth)
				local n = 1
				local most = 2 + math.floor(hash(i, k, q) * 2.99)
				while n < most and k + n < along and edge(i, k + n) == kind do
					n += 1
				end
				local at, mid = (i + (if dx + dz > 0 then 1 else 0)) * c, (k + n / 2) * c
				local foot = if dx ~= 0 then V(at, 0, mid) else V(mid, 0, at)
				local h = hash(k, i, q + 4)
				if kind ~= "" then
					beach(foot, out, n * c + 1, kind, h)
				elseif hash(k, i, q + 9) < 0.5 then
					foam(foot, CFrame.lookAt(Vector3.zero, out) * A(0, (h - 0.5) * 0.08, 0), out, 4, n * c + 4, 5 + h * 5, 0.4)
				end
				k += n
			end
		end
	end
end

-- ── the steps of the land ────────────────────────────────────────────────────
function Ground.banks(B: any, land: any, o: any)
	local c = land.cell
	local function high(i: number, j: number): number?
		local x, z = (i + 0.5) * c, (j + 0.5) * c
		return if land.isLand(x, z) and not land.roofed(x, z) then land.ledge(x, z) else nil
	end
	local ends: { [string]: number } = {}
	local corners: { any } = {}
	local capped: { [string]: boolean } = {} -- (the outer corners that are filled in)
	local covered: { [string]: boolean } = {} -- (the cell edges a bank lies against, by the edge's middle)
	for q, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local dx, dz = d[1], d[2]
		local lines, along = if dx ~= 0 then land.nx else land.nz, if dx ~= 0 then land.nz else land.nx
		local out = V(dx, 0, dz)
		local rot = CFrame.lookAt(Vector3.zero, out)
		-- (the step down from cell k of line i: how tall, the ground's height, its kind; nil where there is
		-- none to speak of, or where a way goes through it)
		local function step(i: number, k: number): (number?, number?, string?)
			local a, b = if dx ~= 0 then i else k, if dx ~= 0 then k else i
			local y0, y1 = high(a, b), high(a + dx, b + dz)
			if not y0 or not y1 or y0 - y1 < 2.5 or y0 - y1 > (o.most or 13) then
				return nil
			end
			local foot = V((a + 0.5 + dx * 0.5) * c, 0, (b + 0.5 + dz * 0.5) * c)
			if o.keep and o.keep(foot.X, foot.Z) then
				return nil
			end
			local cut = false
			for _, p in land.paths do
				cut = cut or not p.cave and Land.onPath(p, foot.X, foot.Z) - p.w / 2 < c * 0.5 + 1
			end
			if cut then
				-- (a way close by: only where the slope stays off it)
				for t = -1, 1 do
					for _, r in { 1, 0.4 } do
						local x, z = foot.X + out.X * (y0 - y1) * r + math.abs(dz) * t * c * 0.5, foot.Z + out.Z * (y0 - y1) * r + math.abs(dx) * t * c * 0.5
						for _, p in land.paths do
							if not p.cave and Land.onPath(p, x, z) < p.w / 2 + 0.6 then
								return nil
							end
						end
					end
				end
			end
			return y0 - y1, y0, land.kindAt((a + 0.5) * c, (b + 0.5) * c)
		end
		for i = -lines, lines - 1 do
			land.breathe()
			local k = -along
			while k < along do
				local tall, y, kind = step(i, k)
				if not tall or not y then
					k += 1
					continue
				end
				local n = 1
				while n < 6 and k + n < along do
					local t2, y2, k2 = step(i, k + n)
					if t2 ~= tall or y2 ~= y or k2 ~= kind then
						break
					end
					n += 1
				end
				local at, mid = (i + (if dx + dz > 0 then 1 else 0)) * c, (k + n / 2) * c
				local foot = if dx ~= 0 then V(at, 0, mid) else V(mid, 0, at)
				local h = hash(k, i, q + 14)
				local K = o.KINDS[kind or "grass"] or o.KINDS.grass
				local deep = math.min(tall * (1.05 + h * 0.4), 13)
				-- ITS ENDS ARE NEVER CUT OFF: where it stops with nothing beside it, it slopes down sideways too. Round an
				-- outer corner that piece lies beyond its end, between it and the bank round the corner; where a way passes,
				-- it takes the last few studs of the bank itself
				local across = V(math.abs(dz), 0, math.abs(dx))
				local right = rot.RightVector
				local cutAt = { [0] = 0, [1] = 0 }
				local look = K.top:Lerp(K.alt, 0.3 + h * 0.3):Lerp(BLACK, 0.05)
				local mid_ = y + 0.08 - (tall + 0.1) / 2
				for e = 0, 1 do
					local to = if e == 0 then k - 1 else k + n
					if to < -along or to >= along or step(i, to) then
						continue
					end
					local hi = high(if dx ~= 0 then i else to, if dx ~= 0 then to else i) or -99
					local lo = high(if dx ~= 0 then i + dx else to, if dx ~= 0 then to else i + dz) or -99
					if lo > y - 2 then
						continue -- (it runs into higher ground)
					end
					local tip = foot + across * (e - 0.5) * n * c
					local dir = across * (e * 2 - 1)
					local w = math.min(deep, c * 0.42)
					if o.ends == false or not B.close(tip, 22) then
						continue -- (far from every way nobody sees how it ends)
					end
					local beyond = hi < y - 2
					if beyond then
						local m = tip + dir * (w / 2) + out * (deep / 2)
						for _, p in land.paths do
							beyond = beyond and (p.cave or Land.onPath(p, m.X, m.Z) > p.w / 2 + deep * 0.7)
						end
						beyond = beyond and lo > -90 and hi > -90 and lo > y - tall - 1
					end
					if beyond then
						local key = tip.X .. " " .. tip.Z
						if capped[key] then
							continue
						end
						capped[key] = true
					else
						cutAt[e] = w
					end
					-- (the block stands in its corner with its high edge against the bank and the cliff)
					local plus = dir:Dot(right) > 0
					B.put("Bank", tip + dir * (if beyond then w / 2 - 0.2 else -w / 2) + out * (deep / 2 - 0.5) + V(0, mid_, 0), if plus then V(w, tall + 0.1, deep) else V(deep, tall + 0.1, w), look, K.mat, true, rot * A(0, if plus then pi else -pi / 2, 0), { corner = true })
				end
				local less = cutAt[0] + cutAt[1]
				B.put("Bank", foot + across * ((cutAt[0] - cutAt[1]) / 2) + out * (deep / 2 - 0.5) + V(0, mid_, 0), V(n * c + 0.4 - less, tall + 0.1, deep), look, K.mat, true, rot, { wedge = true })
				for e = 0, n - 1 do
					local p = foot + across * (e + 0.5 - n / 2) * c
					covered[p.X .. " " .. p.Z] = not (e == 0 and cutAt[0] > 0 or e == n - 1 and cutAt[1] > 0)
				end
				-- (its ends: remembered, for the corners)
				for e = 0, 1 do
					local p = foot + V(math.abs(dz), 0, math.abs(dx)) * (e - 0.5) * n * c
					local key = p.X .. " " .. p.Z
					if ends[key] and ends[key] ~= q then
						local m = V(p.X, y - tall, p.Z)
						if hash(p.X, p.Z, 15) < 0.36 and land.isLand(p.X + 1, p.Z + 1) and B.close(m, o.corners) then
							table.insert(corners, { m, 3 + tall * 0.5, K, h })
						end
					end
					ends[key] = q
				end
				k += n
			end
		end
	end
	-- (a group of their own: they come and go with whoever is near, the banks are part of the land)
	B.group("Corners")
	for _, q in corners do
		local at, r, K = q[1], q[2], q[3]
		if K.mat == M.Grass or K.mat == M.LeafyGrass then
			B.put("Bush", at + V(0, r * 0.32, 0), V(r * 1.5, r * 1.1, r * 1.4), K.alt, M.LeafyGrass, false, A(0, q[4] * 9, 0), Props.kit(B.close(at, 12), "foliage_mass"))
		else
			B.put("Boulder", at + V(0, r * 0.3, 0), V(r * 1.5, r * 1.1, r * 1.3), K.rock, M.Slate, true, A(0.1, q[4] * 9, 0.08), Props.kit(B.close(at, 12), "rock_mass"))
		end
	end
	-- a rock with a bank against every side that showed is seen no more: it needn't be there
	for _, r in land.rocks or {} do
		land.breathe()
		local seen = false
		for q, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local long, wide = if d[1] ~= 0 then r.d else r.w, if d[1] ~= 0 then r.w else r.d
			for e = 1, math.floor(long / c + 0.5) do
				local off = (e - 0.5) * c - long / 2
				local x, z = r.x + d[1] * wide / 2 + math.abs(d[2]) * off, r.z + d[2] * wide / 2 + math.abs(d[1]) * off
				local ax, az = x + d[1] * c / 2, z + d[2] * c / 2
				local low = not land.isLand(ax, az) or land.roofed(ax, az) or land.ledge(ax, az) < r.y - 2.1
				seen = seen or low and not covered[x .. " " .. z]
			end
		end
		if not seen then
			r.part:Destroy()
			B.count -= 1
		end
	end
end

-- ── what lies there ──────────────────────────────────────────────────────────
-- (a wedge lying on its side is a leaf, a splinter or a flake: broad at one end, a point at the other)
local FLAT = A(0, 0, pi / 2)
local function stones(B: any, at: Vector3, r: number, tint: Color3, h: number)
	B.put("Pebble", at + V(0, r * 0.24, 0), V(r * 1.1, r * 0.8, r * 1.5), tint, M.Slate, false, A(0.1, h * 20, 0.12), { wedge = true })
	B.put("Pebble", at + V(math.cos(h * 30) * r * 1.3, r * 0.12, math.sin(h * 30) * r * 1.3), V(r * 0.7, r * 0.5, r * 0.8), tint:Lerp(WHITE, 0.12), M.Slate, false, A(0, h * 40, 0.1), { wedge = true })
end
local function shells(B: any, at: Vector3, h: number)
	local t = h * 40
	if h < 0.4 then
		-- (a starfish)
		for k = 0, 2 do
			B.put("Starfish", at + V(0, 0.12, 0), V(0.42, 0.26 + k * 0.03, 2.1), C(236, 122, 82):Lerp(C(240, 178, 96), h * 2), M.Sand, false, A(0, t + k * pi / 3, 0))
		end
	elseif Land.has("shells") and Props.level(B, at, 2.4) then
		B.put("Shell", at + V(0, 0.3, 0), V(3, 0.6, 3) * (0.9 + h * 0.5), C(248, 226, 206):Lerp(C(236, 172, 160), h), M.SmoothPlastic, false, A(0, t, 0), { wedge = true, role = "shells" })
	else
		B.put("Shell", at + V(0, 0.3, 0), V(0.3, 1.5, 1.5), C(248, 226, 206):Lerp(C(236, 172, 160), h), M.SmoothPlastic, false, A(0, t, pi / 2 - 0.4), { shape = CYL })
		B.put("Shell", at + V(math.cos(t) * 1.5, 0.24, math.sin(t) * 1.5), V(0.7, 0.6, 1.5), C(226, 158, 104), M.SmoothPlastic, false, A(0, t * 2, 0.2), { wedge = true })
		if h > 0.75 then
			B.put("Shell", at + V(-math.sin(t) * 1.3, 0.2, math.cos(t) * 1.3), V(0.26, 1, 1), C(250, 240, 226), M.SmoothPlastic, false, A(0.2, t, pi / 2 - 0.2), { shape = CYL })
		end
	end
end
local function weed(B: any, at: Vector3, h: number, tint: Color3)
	for k = 0, 1 do
		B.put("Weed", at + V(k * 0.8, 0.14 + k * 0.1, 0), V(0.24, 1.3, 4.6 - k), tint:Lerp(BLACK, k * 0.16), M.LeafyGrass, false, A(0, h * 30 + k * 1.1, 0) * FLAT, { wedge = true })
	end
end

function Ground.litter(B: any, land: any, o: any)
	-- (level ground, m studs round a point)
	local function flat(x: number, z: number, m: number): boolean
		local y = land.top(x, z)
		for q = 0, 3 do
			if math.abs(land.top(x + (q % 2 * 2 - 1) * m, z + (math.floor(q / 2) * 2 - 1) * m) - y) > 0.12 then
				return false
			end
		end
		return true
	end
	local function patch(at: Vector3, w: number, tint: Color3, mat: any, more: any?)
		if flat(at.X, at.Z, w * 0.36) then
			local p = if more then table.clone(more) else {}
			p.shape = CYL
			B.put("Patch", at + V(0, 0.09, 0), V(0.14, w, w), tint, mat, false, FLAT, p)
		end
	end
	-- (out on the flats: large and low things, one or two pieces each: a stretch of other grass, the line of
	-- weed the last tide left, wheel tracks, ripples in the sand, a wide shallow pool)
	local function strip(name: string, at: Vector3, yaw: number, size: Vector3, tint: Color3, mat: any)
		B.put(name, at + V(0, size.Y / 2 + 0.03, 0), size, tint, mat, false, A(0, yaw, 0))
	end
	local function wide(at: Vector3, kind: string, dir: Vector3, g: number, h: number)
		local K = o.KINDS[kind] or o.KINDS.grass
		local along = math.atan2(-dir.Z, dir.X)
		local pick = hash(at.X, at.Z, 47)
		if kind == "sand" then
			local long = 15 + g * 9
			if not flat(at.X, at.Z, long * 0.5) then
				return
			elseif pick < 0.62 then
				local yaw = along + (h - 0.5) * 0.4
				local d = V(math.cos(yaw), 0, -math.sin(yaw))
				strip("Wrack", at, yaw, V(long, 0.16, 1 + h * 0.7), C(82, 90, 54), M.LeafyGrass)
				strip("Wrack", at + d * (long * 0.72) + V(0, 0.02, 0), yaw + 0.24, V(long * 0.6, 0.16, 0.9), C(104, 92, 58), M.LeafyGrass)
			else
				for s = -1, 1, 2 do
					strip("Track", at + V(-dir.Z, 0, dir.X) * (s * 1.7), along + (h - 0.5) * 0.1, V(long, 0.08, 0.8), K.top:Lerp(C(150, 122, 82), 0.5), M.Sand)
				end
			end
		elseif kind == "seabed" then
			if pick < 0.5 and flat(at.X, at.Z, 9) then
				for s = -1, 1, 2 do
					strip("Ripple", at + V(0, 0, s * 1.9), 0.5 + (g - 0.5) * 0.5 + s * 0.05, V(17 + g * 8, 0.12, 1.5), K.top:Lerp(WHITE, 0.16 + 0.1 * h), M.Sand)
				end
			else
				patch(at, 10 + g * 9, C(96, 170, 184), M.Glass, { clear = 0.2, shine = 0.2 })
			end
		elseif kind == "salt" then
			patch(at, 13 + g * 11, C(240, 212, 212), SALT)
		elseif kind == "hive" or kind == "ash" or kind == "ember" or kind == "slope" then
			patch(at, 13 + g * 10, K.alt:Lerp(BLACK, 0.12), K.mat)
		else
			patch(at, 14 + g * 13, K.alt:Lerp(C(150, 180, 80), g * 0.45), K.mat)
			if pick < 0.5 then
				Props.tuft(B, at + V(3 + g * 4, 0, 2 - h * 6), 2 + g * 1.4, K.top:Lerp(C(150, 184, 84), 0.35), nil, 1)
			end
		end
	end
	for n, p in land.paths do
		if p.cave or p.bridge or o.skip and o.skip[p.id] then
			continue
		end
		for i = 1, #p.nodes - 1 do
			land.breathe()
			local n0, n1 = p.nodes[i], p.nodes[i + 1]
			local out = V(n1[1] - n0[1], 0, n1[3] - n0[3])
			for k = 1, if o.wide then math.floor(out.Magnitude / o.wide + 0.5) else 0 do
				for s = -1, 1, 2 do
					local h, g = hash(k * s, i, n * 11), hash(i * s, n, k * 7)
					local t = (k - 0.5 + (g - 0.5) * 0.7) / math.max(1, math.floor(out.Magnitude / o.wide + 0.5))
					local lat = s * (p.w / 2 + 15 + h * 27)
					local d = out.Unit
					local x, z = n0[1] + out.X * t + d.Z * lat, n0[3] + out.Z * t - d.X * lat
					local free = land.isLand(x, z) and not land.roofed(x, z)
					for _, q in if free then land.paths else {} do
						free = free and (q.cave or Land.onPath(q, x, z) > q.w / 2 + 9)
					end
					if free then
						wide(V(x, land.top(x, z), z), land.kindAt(x, z) or "grass", d, g, h)
					end
				end
			end
			local a, b = p.nodes[i], p.nodes[i + 1]
			local run = V(b[1] - a[1], 0, b[3] - a[3])
			local dir = run.Unit
			local many = math.floor(run.Magnitude / o.every + 0.5)
			for k = 1, many do
				for s = -1, 1, 2 do
					local h, g = hash(k * s, i, n * 5), hash(i * s, n, k * 3)
					local t = (k - 0.5 + (g - 0.5) * 0.8) / many
					local lat = s * (p.w / 2 + 1.6 + h * 8)
					local x, z = a[1] + run.X * t + dir.Z * lat, a[3] + run.Z * t - dir.X * lat
					x, z = land.settle(x, z, 2)
					local y = land.top(x, z)
					if not land.isLand(x, z) or land.roofed(x, z) or math.abs(y - (a[2] + (b[2] - a[2]) * t)) > 9 then
						continue
					end
					local over = false
					for _, q in land.paths do
						over = over or not q.cave and Land.onPath(q, x, z) < q.w / 2 + 0.8
					end
					if over then
						continue
					end
					local at, kind = V(x, y, z), land.kindAt(x, z) or "grass"
					local K = o.KINDS[kind] or o.KINDS.grass
					local pick = hash(x, z, 31)
					if kind == "sand" then
						if pick < 0.42 then
							shells(B, at, g)
						elseif pick < 0.62 then
							weed(B, at, g, C(84, 96, 54))
						elseif pick < 0.8 then
							stones(B, at, 0.9 + g, C(176, 160, 140), h)
						else
							patch(at, 7 + g * 6, K.top:Lerp(C(196, 164, 116), 0.45), M.Sand)
						end
					elseif kind == "salt" then
						if pick < 0.5 then
							-- (the crust, broken and pushed up)
							for q = 0, 1 do
								B.put("Crust", at + V(q * 1.7, 0.2, q * 0.9), V(0.5, 2.6 + g * 1.6, 3.4 + h * 2), WHITE:Lerp(C(226, 216, 220), q * 0.6), SALT, false, A(0, g * 20 + q * 2, 0) * FLAT * A(0, 0, 0.14 - q * 0.3), { wedge = true })
							end
						elseif pick < 0.8 then
							for q = 0, 1 do
								B.put("Crystal", at + V(q * 0.9, 0.7 - q * 0.2, q * 0.4), V(0.7, 2.2 - q * 0.8, 0.9), C(244, 236, 246), M.Glass, false, A(0.2 - q * 0.5, g * 20 + q, 0.16), { wedge = true, clear = 0.1 })
							end
						else
							patch(at, 6 + g * 6, C(238, 206, 206), SALT)
						end
					elseif kind == "seabed" then
						if pick < 0.4 then
							shells(B, at, g)
						elseif pick < 0.72 then
							weed(B, at, g, C(58, 98, 70))
						else
							patch(at, 5 + g * 6, C(96, 170, 184), M.Glass, { clear = 0.2, shine = 0.2 })
						end
					elseif kind == "glass" then
						if pick < 0.6 then
							Props.tuft(B, at, 2.2 + g * 1.4, C(116, 196, 178):Lerp(C(150, 170, 220), h * 0.5), nil, 2 + math.floor(h * 2))
						else
							for q = 0, 1 do
								B.put("Shard", at + V(q * 0.9, 0.7, q * 0.5), V(0.6, 2.4 - q * 0.9, 0.9), C(170, 232, 226), M.SmoothPlastic, false, A(0.3 - q * 0.7, g * 20, 0.2), { wedge = true, shine = 0.24 })
							end
						end
					elseif kind == "hive" or kind == "ash" or kind == "ember" or kind == "slope" then
						if pick < 0.7 then
							stones(B, at, 1 + g * 1.4, K.rock:Lerp(K.top, 0.3), h)
						else
							patch(at, 6 + g * 6, K.alt:Lerp(BLACK, 0.12), K.mat)
						end
					else
						local green = K.top:Lerp(C(150, 184, 84), 0.25 + h * 0.3)
						if pick < 0.56 then
							Props.tuft(B, at, 1.8 + g * 1.6, green, nil, 2 + math.floor(h * 2))
						elseif pick < 0.7 then
							Props.tuft(B, at, 1.8 + g, green, if g < 0.5 then C(250, 214, 96) else C(236, 132, 150), 2)
						elseif pick < 0.84 then
							stones(B, at, 0.9 + g, if kind == "chalk" then C(232, 228, 216) else C(150, 144, 136), h)
						else
							patch(at, 7 + g * 6, K.alt:Lerp(C(150, 180, 80), g * 0.4), K.mat)
						end
					end
				end
			end
		end
	end
end

return Ground
