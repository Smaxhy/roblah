--[[
	THE HOLLOW STEPPE, AS IT LOOKS (BitLeveling, client). The server stands up plain tilted blocks round whoever
	rides there (server/HunterLive/SteppeTiles); this lays the land's own shapes (Hunter/SteppeLook) over ALL of it
	on this device: hills round to the eye with their colors, broken rims, rocks, bent trees, the giant's bones, the
	white lake with the sky in it, and far under everything the clouds. The whole land is there from the first second,
	so nothing ever pops up before a galloping beast: what the server streams in lies hidden just under it.

	Nothing of it can be touched. Where meshes can't be made the blocks stay as they are, and plain blocks stand for
	the far hills.

		SteppeWorld.start()        waits until this player is there (or on the way: { fx = "steppe", come = true })
		SteppeWorld.dress(eye)     builds it all; SteppeWorld.undress()
		SteppeWorld.fx(d)          the server's messages of this land
		SteppeWorld.make(shape, material) -> part      one mesh (tools and checks put their own in)
		SteppeWorld.state          { on, tiles, meshes, why }
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HunterShared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(HunterShared:WaitForChild("SteppeLand")) :: any

local World: any = { state = { on = false, tiles = 0, meshes = 0 } }
World.BUDGET = 0.004 -- seconds of building a frame
World.HASTE = 0.014 -- (while the screen is covered on the way there)
World.EACH = 9 -- studs of ground for one repeat of a material
World.LEAVE = 20 -- seconds away from it before it is taken down

local V, A, M = Vector3.new, CFrame.Angles, Enum.Material
local rgb = Color3.fromRGB
local hash = Land.hash

local function low(): boolean
	local ok, G = pcall(function()
		return require((script.Parent :: any):FindFirstChild("Graphics"))
	end)
	return ok and G ~= nil and (G :: any).applied == "low"
end
World.low = low

local slice, budget = 0, World.BUDGET
local rest = function()
	if os.clock() - slice > budget then
		task.wait()
		slice = os.clock()
	end
end
World.rest = function()
	rest()
end

-- ── one mesh ──────────────────────────────────────────────────────────────────
-- the shape's corners round their middle. -> the middle, the box
function World.fill(em: any, s: any): Vector3
	local lo, hi = s.pos[1], s.pos[1]
	for _, p in s.pos do
		lo = V(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
		hi = V(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
	end
	local mid = (lo + hi) / 2
	local vs, cs, ns, us = {}, {}, {}, {}
	for n, p in s.pos do
		vs[n] = em:AddVertex(p - mid)
		cs[n] = em:AddColor(s.col[n], 1)
		if s.nrm then
			ns[n] = em:AddNormal(s.nrm[n])
		end
		if n % 40 == 0 then
			rest()
		end
	end
	local pos, T, e = s.pos, s.tri, World.EACH
	local function uv(v: number, axis: number): number
		local k = v * 3 + axis
		local id = us[k]
		if not id then
			local p = pos[v]
			id = em:AddUV(if axis == 0 then Vector2.new(p.X / e, p.Z / e) elseif axis == 1 then Vector2.new(p.Z / e, -p.Y / e) else Vector2.new(p.X / e, -p.Y / e))
			us[k] = id
		end
		return id
	end
	for n = 1, #T, 3 do
		local a, b, c = T[n], T[n + 1], T[n + 2]
		local across = (pos[b] - pos[a]):Cross(pos[c] - pos[a])
		if across.Magnitude > 1e-6 then
			local u = across.Unit
			local ax, ay, az = math.abs(u.X), math.abs(u.Y), math.abs(u.Z)
			local axis = if ay >= ax and ay >= az then 0 elseif ax >= az then 1 else 2
			local f = em:AddTriangle(vs[a], vs[b], vs[c])
			if s.nrm then
				em:SetFaceNormals(f, { ns[a], ns[b], ns[c] })
			else
				local id = em:AddNormal(u)
				em:SetFaceNormals(f, { id, id, id })
			end
			em:SetFaceColors(f, { cs[a], cs[b], cs[c] })
			em:SetFaceUVs(f, { uv(a, axis), uv(b, axis), uv(c, axis) })
		end
		if n % 60 == 1 then
			rest()
		end
	end
	return mid
end
local worked, refused = 0, 0
function World.make(s: any, mat: Enum.Material): any
	if #s.tri == 0 then
		return nil
	end
	local Assets = game:GetService("AssetService")
	local MeshTry = require(HunterShared:WaitForChild("MeshTry")) :: any
	local em, no, msg = MeshTry.make(function()
		return Assets:CreateEditableMesh()
	end, { worked = worked > 0, tries = if worked > 0 then 6 else 9 })
	if not em then
		refused += if no ~= "short" then 1 else 0
		World.state.why = if no == "short" then "no room for a mesh just now" else tostring(msg)
		return nil
	end
	local mid
	local ok, part = pcall(function()
		mid = World.fill(em, s)
		local content = Content.fromObject(em)
		local okB, result, baked = pcall(function()
			return Assets:CreateDataModelContentAsync(content)
		end)
		local good = okB and baked ~= nil and result == Enum.CreateContentResult.Success
		return Assets:CreateMeshPartAsync(if good then baked else content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	end)
	pcall(function()
		em:Destroy()
	end)
	if not ok or not part then
		refused += 1
		World.state.why = tostring(part)
		return nil
	end
	worked += 1
	part:SetAttribute("Mid", mid)
	part.Material = mat
	return part
end
local function mesh(s: any, mat: Enum.Material, shadow: boolean?): any
	local p = World.make(s, mat)
	if p then
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CastShadow = shadow == true
		p.Color = Color3.new(1, 1, 1)
		p.Material = mat
		World.state.meshes += 1
	end
	return p
end

-- ── the server's blocks go unseen where the shapes lie ────────────────────────
local HIDES = { SteppeGround = true, SteppeRock = true, SteppeWild = true }
local g: any = nil
local function hide(p: any)
	if g and g.covers and HIDES[p.Name] and p:IsA("BasePart") then
		p.LocalTransparencyModifier = 1
		p.CastShadow = false
	end
end

-- a copy of a thing's mesh at a place: turned, scaled, its foot on the ground
local function stand(from: any, x: number, y: number, z: number, turn: CFrame, s: number): any
	local p = from:Clone()
	local mid = from:GetAttribute("Mid") or Vector3.zero
	p.Size = from.Size * s
	p.CFrame = CFrame.new(Land.ORIGIN + V(x, y, z)) * turn * CFrame.new(mid * s)
	p.Parent = g.things
	return p
end
World.stand = stand

World.RIBBON = rgb(58, 138, 255) -- art: the riders' blue
World.LEAF = { rgb(222, 146, 66), rgb(198, 104, 58), rgb(232, 178, 86) } -- art: leaves of late summer
local WAY = {
	stone = function(L, t, y)
		local n = 1 + math.floor(hash(t.x, t.z, 8) * 2)
		return { { L("stone" .. n), 0, A(0, t.turn, 0), t.s } }
	end,
	slab = function(L, t)
		return { { L("slab" .. (1 + math.floor(hash(t.x, t.z, 8) * 2))), 0, A(0, t.turn, 0), t.s } }
	end,
	spire = function(L, t)
		return { { L("spire1"), 0, A(0, t.turn, 0), t.s } }
	end,
	marker = function(L, t)
		return { { L("marker"), 0, A(0, t.turn, 0), t.s }, { L("ribbon"), 12.6 * t.s, A(0, 0.4 + 0.3 * hash(t.x, t.z, 9), 0), t.s, World.RIBBON } }
	end,
	tree = function(L, t)
		local n = 1 + math.floor(hash(t.x, t.z, 8) * 2)
		return { { L("tree" .. n), 0, A(0, -t.turn * 0.5, 0), t.s }, { L("leaves" .. n), 0, A(0, -t.turn * 0.5, 0), t.s, World.LEAF[1 + math.floor(hash(t.x, t.z, 7) * 3)] } }
	end,
	rib = function(L, t)
		return { { L("rib"), 0, A(0, t.turn, 0), t.s } }
	end,
} :: { [string]: (any, any, number?) -> { any } }
World.WAY = WAY

-- ── all of it ─────────────────────────────────────────────────────────────────
local KINDS = { "short", "deep", "far" }
function World.dress(eye: Vector3, haste: boolean?)
	if g then
		return
	end
	local Look = require(HunterShared:WaitForChild("SteppeLook")) :: any
	local folder = Instance.new("Folder")
	folder.Name = "SteppeWorld"
	folder.Parent = Workspace
	local things = Instance.new("Folder")
	things.Name = "Things"
	things.Parent = folder
	g = { folder = folder, things = things, cons = {}, lib = {}, flip = {}, tiles = {}, clouds = {}, ribbons = {}, covers = false }
	local G = g
	local function gone(): boolean
		return g ~= G
	end
	World.state.on, World.state.tiles, World.state.meshes, World.state.why = true, 0, 0, nil
	budget = if haste then World.HASTE else World.BUDGET
	slice = os.clock()
	local poor = low()
	local ex, ez = Land.of(eye)

	-- the shapes of things, each made once
	local MAKE = {
		stone1 = { function() return Look.rock("stone", 1) end, M.Slate }, stone2 = { function() return Look.rock("stone", 2) end, M.Slate },
		slab1 = { function() return Look.rock("slab", 3) end, M.Slate }, slab2 = { function() return Look.rock("slab", 4) end, M.Slate },
		spire1 = { function() return Look.rock("spire", 5) end, M.Slate }, marker = { Look.marker, M.Slate }, ribbon = { function() return Look.ribbon(1) end, M.Fabric },
		tree1 = { function() return Look.tree(1) end, M.Wood }, tree2 = { function() return Look.tree(2) end, M.Wood },
		leaves1 = { function() return Look.leaves(1) end, M.LeafyGrass }, leaves2 = { function() return Look.leaves(2) end, M.LeafyGrass },
		rib = { Look.rib, M.Limestone },
	} :: any
	local function lib(k: string): any
		if G.lib[k] == nil then
			G.lib[k] = mesh(MAKE[k][1](), MAKE[k][2], not poor) or false
		end
		return G.lib[k]
	end
	local function flipped(k: string): any
		if G.flip[k] == nil then
			G.flip[k] = mesh(Look.flip(MAKE[k][1]()), MAKE[k][2]) or false
		end
		return G.flip[k]
	end

	-- the ground, the tiles you stand on first
	local list = {}
	for ti = 0, Land.TILES.x - 1 do
		for tj = 0, Land.TILES.z - 1 do
			local x0, z0, x1, z1 = Land.tileBox(ti, tj)
			local d = math.sqrt(((x0 + x1) / 2 - ex) ^ 2 + ((z0 + z1) / 2 - ez) ^ 2)
			table.insert(list, { ti = ti, tj = tj, d = d })
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	local LIFT = 0.35 -- (just over the server's blocks)
	for n, t in list do
		local p = mesh(Look.ground(t.ti, t.tj, World.rest, not poor), M.Grass)
		if gone() then
			return
		end
		if p then
			p.Name = "Ground"
			p.CFrame = CFrame.new(Land.ORIGIN + p:GetAttribute("Mid") + V(0, LIFT, 0))
			p.Parent = folder
			World.state.tiles += 1
			G.covers = true
		elseif n == 1 then
			-- (no meshes here: big plain blocks for the far hills, the server's near ones stay seen)
			World.plain(G, list)
			break
		end
		local r = mesh(Look.rim(t.ti, t.tj, World.rest), M.Slate)
		if r then
			r.Name = "Rim"
			r.CFrame = CFrame.new(Land.ORIGIN + r:GetAttribute("Mid") + V(0, LIFT, 0))
			r.Parent = folder
		end
		for _, q in Land.things(t.ti, t.tj) do
			local y = Land.y(q.x, q.z)
			for _, w in WAY[q.k](lib, q, y) do
				if w[1] then
					local s = stand(w[1], q.x, y + w[2], q.z, w[3], w[4])
					if w[5] then
						s.Color = w[5]
					end
				end
			end
			-- (what stands round the lake stands in it once more, on its head)
			if G.covers and not poor and Land.offLake(q.x, q.z) < 330 and q.z < -500 then
				for _, w in WAY[q.k](flipped, q, y) do
					if w[1] then
						local s = stand(w[1], q.x, 2 * Land.LAKE.y - y - w[2] - 0.6, q.z, w[3], w[4])
						s.Color = (w[5] or Color3.new(1, 1, 1)):Lerp(rgb(196, 222, 250), 0.25)
						s.CastShadow = false
					end
				end
			end
		end
		if n == 1 then
			-- (the first tile lies: now the server's blocks under it can go unseen)
			local root = Workspace:FindFirstChild("HollowSteppe")
			if root then
				for _, p2 in root:GetDescendants() do
					hide(p2)
				end
			end
		end
		rest()
		if gone() then
			return
		end
		if n == 4 then
			World.deep(G, Look, mesh)
		elseif n == 6 then
			World.grass(G, Look, mesh, poor)
		end
	end
	budget = World.BUDGET
	World.lake(G, Look, mesh, poor)
	World.state.done = true
end

-- the clouds under the land, and pieces of it that hang out there
function World.deep(G: any, Look: any, make: any)
	local sea = make(Look.deep(), M.SmoothPlastic)
	if sea then
		sea.Name = "SkyFloor"
		sea.CFrame = CFrame.new(Land.ORIGIN + V(0, -1250, 0) + sea:GetAttribute("Mid"))
		sea.Parent = G.folder
	end
	local kinds = {}
	for n = 1, 3 do
		kinds[n] = make(Look.cloud(n), M.SmoothPlastic)
		if g ~= G then
			return
		end
	end
	if not kinds[1] then
		return
	end
	local i = 0
	for a = -5, 5 do
		for b = -4, 4 do
			i += 1
			local p = (kinds[1 + i % 3] or kinds[1]):Clone()
			local s = 3.4 + hash(a, b, 1) * 3.4
			local far = math.max(math.abs(a) / 5, math.abs(b) / 4)
			p.Name = "Cloud"
			p.Size *= V(s, s * 0.62, s)
			local at = V(a * 860 + (hash(a, b, 2) - 0.5) * 620, -430 - hash(a, b, 3) * 420 + (if far >= 1 then 190 else 0), b * 860 + (hash(a, b, 4) - 0.5) * 620)
			p.CFrame = CFrame.new(Land.ORIGIN + at) * A(0, hash(a, b, 5) * 6, 0)
			p.Parent = G.folder
			table.insert(G.clouds, { part = p, cf = p.CFrame, s = 3 + hash(a, b, 6) * 4 })
		end
	end
	for n = 1, 2 do
		local isle = make(Look.isle(n), M.Slate)
		if isle and g == G then
			for k = 1, 5 do
				local t = (k + n * 0.5) / 5 * math.pi * 2 + hash(n, k) * 0.7
				local p = isle:Clone()
				local s = 0.8 + hash(n, k, 2) * 1.7
				p.Name = "Isle"
				p.Size *= s
				p.CFrame = CFrame.new(Land.ORIGIN + V(math.cos(t) * (3300 + hash(n, k, 3) * 900), -150 + hash(n, k, 4) * 260, math.sin(t) * (2550 + hash(n, k, 5) * 800))) * A(0, t * 3, 0) * CFrame.new(isle:GetAttribute("Mid") * s)
				p.Parent = G.folder
			end
		end
	end
end

function World.grass(G: any, Look: any, make: any, poor: boolean)
	local kinds = {}
	for _, k in KINDS do
		local p = make(Look.tuft(k), M.SmoothPlastic)
		if not p then
			return
		end
		p.Name = "Grass"
		kinds[k] = p
	end
	if g ~= G then
		return
	end
	local field = Instance.new("Folder")
	field.Name = "Grass"
	field.Parent = G.folder
	G.grass = (require((script.Parent :: any):WaitForChild("SteppeGrass")) :: any).new(field, kinds, poor)
end

-- the Salt Mirror: an inch of water with the hills and the sky in it
function World.lake(G: any, Look: any, make: any, poor: boolean)
	local L = Land.LAKE
	local w = make(Look.water(), M.SmoothPlastic)
	if not w or g ~= G then
		return
	end
	w.Name = "SaltWater"
	w.Color = rgb(206, 228, 252) -- art: the sky in the lake
	w.Reflectance = 0.3
	w.Transparency = if poor then 0 else 0.42
	w.Size = V(w.Size.X, 0.05, w.Size.Z)
	w.CFrame = CFrame.new(Land.ORIGIN + V(L.x, L.y + 0.42, L.z) + w:GetAttribute("Mid"))
	w.Parent = G.folder
	G.water = w
	local s = make(Look.salt(), M.Sand)
	if s then
		s.Name = "Salt"
		s.Color = rgb(250, 252, 255) -- art: salt
		s.CFrame = CFrame.new(Land.ORIGIN + V(L.x, L.y + 0.5, L.z) + s:GetAttribute("Mid"))
		s.Parent = G.folder
	end
	if poor then
		return
	end
	local m = make(Look.mirror(), M.Grass)
	if m then
		m.Name = "Mirrored"
		m.CFrame = CFrame.new(Land.ORIGIN + m:GetAttribute("Mid"))
		m.Parent = G.folder
	end
end

-- no meshes: one plain block for every two cells of the far land, sunk a little under the server's
function World.plain(G: any, list: { any })
	local e = Land.CELL * 2
	for _, t in list do
		local x0, z0, x1, z1 = Land.tileBox(t.ti, t.tj)
		for x = x0, x1 - 1, e do
			for z = z0, z1 - 1, e do
				local mx, mz = x + e / 2, z + e / 2
				if Land.inside(mx, mz) > 40 then
					local y, sx, sz = Land.y(mx, mz)
					local p = Instance.new("Part")
					p.Name = "FarHill"
					p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
					p.Size = V(e, 12, e)
					p.Color, p.Material = if Land.offLake(mx, mz) < 0 then Land.C.salt else Land.tint(mx, mz), M.Grass
					p.CFrame = CFrame.new(Land.ORIGIN + V(mx, y - 14, mz)) * CFrame.fromMatrix(Vector3.zero, V(1, sx, 0).Unit, V(-sx, 1, -sz).Unit)
					p.Parent = G.folder
				end
			end
		end
		rest()
	end
end

function World.undress()
	local G = g
	if not G then
		return
	end
	g = nil
	for _, c in G.cons do
		c:Disconnect()
	end
	if G.grass then
		G.grass.close()
	end
	local root = Workspace:FindFirstChild("HollowSteppe")
	if root and G.covers then
		for _, p in root:GetDescendants() do
			if HIDES[p.Name] and p:IsA("BasePart") then
				p.LocalTransparencyModifier = 0
			end
		end
	end
	for _, k in { G.lib, G.flip } do
		for _, p in k do
			if p then
				p:Destroy()
			end
		end
	end
	G.folder:Destroy()
	World.state.on, World.state.done = false, nil
end

-- each picture: the grass, the clouds
function World.step(eye: Vector3, now: number, dt: number, me: Vector3?)
	local G = g
	if not G then
		return
	end
	if G.grass then
		G.grass.step(eye, now, dt, nil, me)
	end
	-- (three clouds a picture: they drift so slowly nobody sees it)
	local n = #G.clouds
	if n > 0 and not low() then
		for _ = 1, 3 do
			G.at = (G.at or 0) % n + 1
			local c = G.clouds[G.at]
			c.part.CFrame = c.cf + V(((now * c.s) % 900) - 450, 0, 0)
		end
	end
end
function World.parts(): any
	return g
end

return World
