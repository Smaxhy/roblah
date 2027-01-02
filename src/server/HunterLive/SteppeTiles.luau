--[[
	THE GROUND OF THE HOLLOW STEPPE (BitLeveling, server): what feet and hooves stand on, a tile at a time
	(768 studs), round whoever is there. The land itself is Hunter/SteppeLand; this stands it up out of the island
	kit's blocks (IslandLand.builder), one tilted block a cell, and takes it away a minute after the last one left.

		local T = Tiles.new(parent, { pace = fn? })
		T.look(now, { { pos = Vector3, vel = Vector3 } })   which tiles are wanted; builds, puts away
		T.need(x, z)          stands the tile there up at once (whoever arrives never falls through)
		T.stands(x, z)        is it there?
		T.count()             { tiles, parts }
		T.close()             all of it away

	Nobody waits for a tile: they are built 640 studs ahead, and further the way you ride. What a client draws over
	these blocks (client/SteppeWorld) goes by their names: SteppeGround, SteppeRock, SteppeWild.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HunterShared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
local Land = require(HunterShared:WaitForChild("SteppeLand")) :: any
local Kit = require(script.Parent:WaitForChild("IslandLand")) :: any

local Tiles = {}
Tiles.AHEAD = 640 -- studs from somebody to the edge of a tile that must stand
Tiles.SECONDS = 6 -- (and that far along the way they are going)
Tiles.KEEP = 60 -- seconds a tile stands with nobody near
Tiles.BUDGET = 0.004 -- seconds of building a frame
Tiles.MOST = 3000 -- parts a tile (tests/steppe_ground_check)

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local floor, abs, max, sin, cos = math.floor, math.abs, math.max, math.sin, math.cos
local CYL = Enum.PartType.Cylinder

-- a slab whose top is the land's own face over { x0, z0 } to { x1, z1 }
local function face(B: any, name: string, x0: number, z0: number, x1: number, z1: number, color: Color3, mat: Enum.Material, thick: number)
	local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
	local y, sx, sz = Land.y(mx, mz)
	local up = V(-sx, 1, -sz).Unit
	local right = V(1, sx, 0).Unit
	local back = right:Cross(up)
	-- (as wide as its corners need, seen along its own axes)
	local w, d = 0, 0
	for _, q in { V(x1 - mx, (x1 - mx) * sx + (z1 - mz) * sz, z1 - mz), V(x1 - mx, (x1 - mx) * sx - (z1 - mz) * sz, mz - z1) } do
		w, d = max(w, abs(q:Dot(right))), max(d, abs(q:Dot(back)))
	end
	return B.put(name, V(mx, y, mz) - up * (thick / 2), V(w * 2 + 0.3, thick, d * 2 + 0.3), color, mat, true, CFrame.fromMatrix(Vector3.zero, right, up, back))
end
-- a half cell cut across: a wedge lying on its side (`s`: which corner is square, SteppeLand.sub)
local function cut(B: any, name: string, x0: number, z0: number, e: number, s: number, color: Color3, mat: Enum.Material, thick: number)
	local ax, az = if s == 1 or s == 4 then x0 else x0 + e, if s == 1 or s == 2 then z0 else z0 + e
	local y, sx, sz = Land.y(x0 + e / 2, z0 + e / 2)
	local px, pz = if ax == x0 then 1 else -1, if az == z0 then 1 else -1
	local a, b = V(px, sx * px, 0), V(0, sz * pz, pz)
	local PAD = 0.6 -- (over its neighbors' edges by this much: tilted sides leave no slit)
	local la, lb = a.Magnitude * e + PAD * 2, b.Magnitude * e + PAD * 2
	local ua = a.Unit
	local ub = (b - ua * b:Dot(ua)).Unit
	local up = V(-sx, 1, -sz).Unit
	local at = V(ax, y + (ax - x0 - e / 2) * sx + (az - z0 - e / 2) * sz, az)
	-- (a WedgePart is square at its foot's back edge: -Y and +Z; its own Y runs along one side, -Z along the other)
	local mid = at + ua * (la / 2 - PAD) + ub * (lb / 2 - PAD) - up * (thick / 2)
	local yv, zv = ua, -ub
	return B.put(name, mid, V(thick, la, lb), color, mat, true, CFrame.fromMatrix(Vector3.zero, yv:Cross(zv), yv, zv), { wedge = true })
end
Tiles.face, Tiles.cut = face, cut

local THINGS: { [string]: (any, any, number) -> () } = {}
function THINGS.stone(B, t, y)
	B.put("SteppeWild", V(t.x, y + 2.2 * t.s, t.z), V(12, 7.4, 10) * t.s, Land.C.rock, M.Slate, true, A(0, t.turn, 0.1), { loose = true })
end
function THINGS.slab(B, t, y)
	B.put("SteppeWild", V(t.x, y + 1.2 * t.s, t.z), V(14, 4.6, 9) * t.s, Land.C.rock, M.Slate, true, A(0, t.turn, 0.2), { loose = true })
end
function THINGS.spire(B, t, y)
	B.put("SteppeWild", V(t.x, y + 10 * t.s, t.z), V(8, 24, 7) * t.s, Land.C.rock, M.Slate, true, A(0, t.turn, -0.12), { loose = true })
end
function THINGS.marker(B, t, y)
	B.put("SteppeWild", V(t.x, y + 9 * t.s, t.z), V(4.4, 20, 3) * t.s, C(140, 138, 150), M.Slate, true, A(0, t.turn, -0.12), { loose = true })
	B.put("SteppeWild", V(t.x, y + 12.4 * t.s, t.z), V(4.8, 1, 3.4) * t.s, C(64, 140, 255), M.Fabric, false, A(0, t.turn, -0.12), { loose = true })
end
function THINGS.tree(B, t, y)
	local cf = A(0, t.turn, 0)
	local at = V(t.x, y, t.z)
	B.put("SteppeWild", at + cf:VectorToWorldSpace(V(1.6, 8, 0) * t.s), V(18, 3.2, 3.2) * t.s, C(104, 80, 68), M.Wood, true, cf * A(0, 0, math.pi / 2 - 0.22), { shape = CYL, loose = true })
	B.put("SteppeWild", at + cf:VectorToWorldSpace(V(16, 25, 0) * t.s), V(24, 5, 15) * t.s, C(206, 142, 72), M.LeafyGrass, false, cf * A(0, 0, -0.1), { loose = true })
end
function THINGS.rib(B, t, y)
	local cf = A(0, t.turn, 0)
	local at = V(t.x, y, t.z)
	local last = nil
	for i = 0, 6 do
		local u = i / 6
		local p = V(26 * sin(u * 1.95 * 1.35) - 74 * u ^ 2.4, -14 + 178 * sin(u * 1.72) / sin(1.72), 0) * t.s
		if last then
			local mid, d = (last + p) / 2, p - last
			local w = (15 - u * 10) * t.s
			B.put("SteppeWild", at + cf:VectorToWorldSpace(mid), V(w, d.Magnitude + 3, w * 0.8), Land.C.bone, M.Limestone, i < 4, cf * A(0, 0, math.atan2(-d.X, d.Y)), { loose = true })
		end
		last = p
	end
end
function THINGS.vertebra(B, t, y)
	local cf = A(0, t.turn, 0) * A(0, 0, t.roll)
	local at = V(t.x, y + t.up, t.z)
	B.put("SteppeWild", at, V(22, 20, 32) * t.s, Land.C.bone, M.Limestone, t.up < 40, cf, { loose = true })
	B.put("SteppeWild", at + cf:VectorToWorldSpace(V(0, 24, 7) * t.s), V(5, 34, 9) * t.s, Land.C.bone, M.Limestone, false, cf * A(0.4, 0, 0), { loose = true })
end
function THINGS.skull(B, t, y)
	local cf = A(0, t.turn, 0)
	local at = V(t.x, y, t.z)
	local function put(p: Vector3, size: Vector3, solid: boolean, turn: CFrame?)
		B.put("SteppeWild", at + cf:VectorToWorldSpace(p), size, Land.C.bone, M.Limestone, solid, if turn then cf * turn else cf, { loose = true })
	end
	put(V(0, 92, 24), V(116, 100, 100), true)
	put(V(0, 62, -78), V(62, 54, 104), true)
	for s = -1, 1, 2 do
		put(V(s * 60, 26, 4), V(15, 76, 16), true, A(0, 0, s * -0.14))
		put(V(s * 38, 20, -146), V(14, 14, 74), true, A(-0.42, 0, 0))
		put(V(s * 86, 142, 70), V(14, 14, 74), false, A(0, s * 0.5, 0))
	end
end
-- (the canyon's: a rock's flat top is as wide as it looks and stands exactly where it is drawn)
function THINGS.ledge(B, t, y)
	local cf = A(0, t.turn, 0) * A(t.pitch, 0, 0)
	B.put("SteppeWild", V(t.x, y, t.z) - cf.UpVector * 3, V(t.wide - 1, 6, t.long - 1), Land.C.rock, M.Slate, true, cf, { loose = true })
end
function THINGS.post(B, t, y)
	local cf = A(0, t.turn, 0)
	B.put("SteppeWild", V(t.x, y + 5 * t.s, t.z), V(1.2, 12, 1.2) * t.s, C(78, 82, 106), M.Slate, true, cf, { loose = true })
	B.put("SteppeWild", V(t.x, y + 8.1 * t.s, t.z) + cf:VectorToWorldSpace(V(0, 0, -2.9)) * t.s, V(1.7, 2, 1.7) * t.s, if t.blue then C(96, 176, 255) else C(255, 196, 112), M.Neon, false, cf, { loose = true })
end
function THINGS.arm(B, t, y)
	local cf = A(0, t.turn, 0)
	local at = V(t.x, y, t.z)
	B.put("SteppeWild", at + V(0, 9, 0) + cf:VectorToWorldSpace(V(0, 0, 2.6)), V(7, 28, 7), C(112, 114, 138), M.Slate, true, cf, { loose = true })
	B.put("SteppeWild", at + V(0, 29, 0) + cf:VectorToWorldSpace(V(0, 0, -13)), V(4, 4, 32), C(112, 114, 138), M.Slate, false, cf * A(0.12, 0, 0), { loose = true })
end
function THINGS.string(B, t, y)
	for i = 1, 3 do
		B.put("SteppeWild", V(t.x, y - 13 * t.s, t.z + (i - 2) * 30 * t.s), V(1.6, 1.8, 1.6), C(255, 196, 112), M.Neon, false, nil, { loose = true })
	end
end
-- (one of the Standing Herd: a body on its legs, a neck and a head)
function THINGS.horse(B, t, y)
	local cf = A(0, t.turn, 0)
	local at = V(t.x, y, t.z)
	local function put(p: Vector3, size: Vector3, solid: boolean, turn: CFrame?)
		B.put("SteppeWild", at + cf:VectorToWorldSpace(p) * t.s, size * t.s, C(148, 146, 160), M.Slate, solid, if turn then cf * turn else cf, { loose = true })
	end
	put(V(0, 7.6, 1), V(4.6, 5, 11), true)
	put(V(0, 2.6, 1), V(4, 5.6, 9), true)
	put(V(0, 11, -6), V(2.4, 7, 3), false, A(-0.6, 0, 0))
	put(V(0, 13, -9), V(2, 2.4, 4.6), false, A(-0.3, 0, 0))
end
Tiles.THINGS = THINGS

-- one tile, whole. -> its model
function Tiles.build(root: Instance, ti: number, tj: number, pace: (() -> ())?): any
	local model = Instance.new("Model")
	model.Name = "Steppe_" .. ti .. "_" .. tj
	local B = Kit.builder(model, Land.ORIGIN, pace)
	local x0, z0 = Land.tileBox(ti, tj)
	local CELL, SUB = Land.CELL, Land.SUB
	local n = Land.TILE / CELL
	local ci, cj = ti * n, tj * n
	B.group("Ground")
	local used: { [number]: boolean } = {}
	local function whole(i: number, j: number): boolean
		local a, b = (ci + i) * 2, (cj + j) * 2
		return i < n and j < n and not used[i * 100 + j] and Land.sub(a, b) == "full" and Land.sub(a + 1, b) == "full" and Land.sub(a, b + 1) == "full" and Land.sub(a + 1, b + 1) == "full"
	end
	local function look(i: number, j: number): (Color3, Enum.Material, string)
		local x, z = x0 + (i + 0.5) * CELL, z0 + (j + 0.5) * CELL
		local salt = Land.offLake(x, z) < -20
		return if salt then Land.C.salt else Land.tint(x, z), if salt then M.Sand else M.Grass, if salt then "salt" else "earth"
	end
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			local x, z = x0 + i * CELL, z0 + j * CELL
			if whole(i, j) then
				local color, mat, kind = look(i, j)
				local _, sx, sz = Land.y(x + CELL / 2, z + CELL / 2)
				-- (a level place in as few blocks as it can: the lake is a handful)
				local w, d = 1, 1
				if sx == 0 and sz == 0 then
					local function same(a: number, b: number): boolean
						local _, ax, az = Land.y(x0 + (a + 0.5) * CELL, z0 + (b + 0.5) * CELL)
						if not whole(a, b) or ax ~= 0 or az ~= 0 then
							return false
						end
						local _, _, k = look(a, b)
						return k == kind
					end
					while i + w < n and same(i + w, j) do
						w += 1
					end
					local more = true
					while more and j + d < n do
						for a = i, i + w - 1 do
							more = more and same(a, j + d)
						end
						d += if more then 1 else 0
					end
				end
				for a = i, i + w - 1 do
					for b = j, j + d - 1 do
						used[a * 100 + b] = true
					end
				end
				face(B, "SteppeGround", x, z, x + w * CELL, z + d * CELL, color, mat, Land.THICK)
			elseif not used[i * 100 + j] then
				-- (a cell the land ends in: its half cells, and rock under them)
				local color, mat = look(i, j)
				for a = 0, 1 do
					for b = 0, 1 do
						local s = Land.sub((ci + i) * 2 + a, (cj + j) * 2 + b)
						local hx, hz = x + a * SUB, z + b * SUB
						if s == "full" then
							face(B, "SteppeGround", hx, hz, hx + SUB, hz + SUB, color, mat, Land.THICK)
						elseif s then
							cut(B, "SteppeGround", hx, hz, SUB, s, color, mat, Land.THICK)
						end
						if s then
							local deep = 40 + Land.hash(hx, hz) * 46
							local slim = if s == "full" then 40 else 26
							local px = hx + SUB / 2 + (if s == "full" then 0 elseif s == 1 or s == 4 then -9 else 9)
							local pz = hz + SUB / 2 + (if s == "full" then 0 elseif s == 1 or s == 2 then -9 else 9)
							B.put("SteppeRock", V(px, (Land.y(px, pz)) - 6 - deep / 2, pz), V(slim, deep, slim), Land.C.rock, M.Slate, true, nil, { loose = true })
						end
					end
				end
			end
		end
	end
	B.group("Wild")
	for _, t in Land.things(ti, tj) do
		THINGS[t.k](B, t, t.y or (Land.y(t.x, t.z)))
	end
	model:SetAttribute("Parts", B.count)
	model.Parent = root
	return { model = model, parts = B.count, ti = ti, tj = tj }
end

function Tiles.new(parent: Instance, o: any?): any
	local T: any = { by = {}, building = nil, root = nil, made = 0 }
	local opts = o or {}
	local wait = opts.wait or task.wait
	local root = Instance.new("Folder")
	root.Name = "HollowSteppe"
	root.Parent = parent
	T.root = root
	local function key(ti: number, tj: number): number
		return ti * 100 + tj
	end
	local open = true
	local function build(ti: number, tj: number, now: number, atOnce: boolean?): any
		local k = key(ti, tj)
		if T.by[k] then
			return T.by[k]
		end
		local slice = os.clock()
		local t = Tiles.build(root, ti, tj, if atOnce then nil else function()
			if os.clock() - slice > Tiles.BUDGET then
				wait()
				slice = os.clock()
			end
		end)
		if not open or T.by[k] then
			t.model:Destroy()
			return T.by[k]
		end
		t.wanted = now
		T.by[k] = t
		T.made += 1
		if opts.onTile then
			opts.onTile(t)
		end
		return t
	end
	function T.need(x: number, z: number, now: number?): any
		local ti, tj = Land.tileOf(x, z)
		local t = build(ti, tj, now or os.clock(), true)
		if t then
			t.wanted = now or os.clock()
		end
		return t
	end
	function T.stands(x: number, z: number): boolean
		return T.by[key(Land.tileOf(x, z))] ~= nil
	end
	-- how far from a place to the edge of a tile
	local function away(x: number, z: number, ti: number, tj: number): number
		local x0, z0, x1, z1 = Land.tileBox(ti, tj)
		return math.sqrt(max(x0 - x, x - x1, 0) ^ 2 + max(z0 - z, z - z1, 0) ^ 2)
	end
	function T.look(now: number, who: { any })
		local want: { any } = {}
		for ti = 0, Land.TILES.x - 1 do
			for tj = 0, Land.TILES.z - 1 do
				local d = 1e9
				for _, w in who do
					local x, z = Land.of(w.pos)
					d = math.min(d, away(x, z, ti, tj))
					local v = w.vel
					if v and v.Magnitude > 20 then
						d = math.min(d, away(x + v.X * Tiles.SECONDS, z + v.Z * Tiles.SECONDS, ti, tj) + 200)
					end
				end
				if d < Tiles.AHEAD then
					local t = T.by[key(ti, tj)]
					if t then
						t.wanted = now
					else
						table.insert(want, { ti = ti, tj = tj, d = d })
					end
				end
			end
		end
		for k, t in T.by do
			if now - t.wanted > Tiles.KEEP then
				T.by[k] = nil
				if opts.offTile then
					opts.offTile(t)
				end
				t.model:Destroy()
			end
		end
		table.sort(want, function(a, b)
			return a.d < b.d
		end)
		-- (whoever has no ground under them has it now; the rest a little every frame, the nearest first)
		for _, w in want do
			if w.d <= 60 then
				build(w.ti, w.tj, now, true)
			end
		end
		if #want > 0 and not T.building then
			T.building = true
			task.spawn(function()
				local ok, err = pcall(function()
					for _, w in want do
						if open then
							build(w.ti, w.tj, now)
						end
					end
				end)
				T.building = nil
				if not ok then
					warn("[Steppe] a tile: " .. tostring(err))
				end
			end)
		end
	end
	function T.count(): any
		local tiles, parts = 0, 0
		for _, t in T.by do
			tiles += 1
			parts += t.parts
		end
		return { tiles = tiles, parts = parts }
	end
	function T.close()
		open = false
		for _, t in T.by do
			if opts.offTile then
				opts.offTile(t)
			end
		end
		table.clear(T.by)
		root:Destroy()
	end
	local _ = floor
	return T
end

return Tiles
