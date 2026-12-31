--[[
	THE HOLLOW STEPPE, AS IT LOOKS (BitLeveling, client). The server stands up plain tilted blocks round whoever
	rides there (server/HunterLive/SteppeTiles); this lays the land's own shapes (Hunter/SteppeLook) over ALL of it
	on this device: hills round to the eye with their colors, broken rims, rocks, bent trees, the giant's bones, the
	white lake with the sky in it, and far under everything the clouds. The whole land is there from the first second,
	so nothing ever pops up before a galloping beast: what the server streams in lies hidden just under it.

	Nothing of it can be touched. Where meshes can't be made the blocks stay as they are, and plain blocks stand for
	the far hills.

		SteppeWorld.start()        it lives from now until this player has been gone for a while (the server says when:
		                           { fx = "steppe", come = true })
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
-- (another land that is made here too: hurry while the screen is covered)
World.haste = function(on: boolean?)
	budget = if on then World.HASTE else World.BUDGET
	slice = os.clock()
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
	MeshTry.both(part)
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
World.LAMP = { gold = rgb(255, 196, 112), blue = rgb(96, 176, 255), out = rgb(52, 58, 78) } -- art: lantern light, and a lantern that is out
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
	vertebra = function(L, t)
		return { { L("vertebra"), t.up, A(0, t.turn, 0) * A(0, 0, t.roll), t.s } }
	end,
	skull = function(L, t)
		return { { L("skull"), 0, A(0, t.turn, 0), t.s } }
	end,
	ledge = function(L, t)
		return { { L("ledge" .. t.long .. "x" .. t.wide), 0, A(0, t.turn, 0) * A(t.pitch, 0, 0), 1 } }
	end,
	post = function(L, t)
		return { { L("post"), 0, A(0, t.turn, 0), t.s }, { L("postlight"), 0, A(0, t.turn, 0), t.s, if t.blue then World.LAMP.blue else World.LAMP.gold } }
	end,
	arm = function(L, t)
		return { { L("arm"), 0, A(0, t.turn, 0), t.s } }
	end,
	string = function(L, t)
		return { { L("string"), 0, A(0, t.turn, 0), t.s }, { L("stringlight"), 0, A(0, t.turn, 0), t.s, World.LAMP.gold } }
	end,
	horse = function(L, t)
		return { { L("horse" .. t.n), -0.3, A(0, t.turn, 0), t.s } }
	end,
} :: { [string]: (any, any, number?) -> { any } }
World.WAY = WAY

-- ── what people made (Hunter/SteppeCraft): laid where the server says it stands ──
local function shadeOff(stand: any, off: boolean)
	for _, p in stand:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if off then 1 else 0
		end
	end
end
function World.fit(host: any): any
	local G = g
	local kind = host:GetAttribute("SteppeShape")
	if not G or G.fits[host] or type(kind) ~= "string" then
		return nil
	end
	local Craft = require(HunterShared:WaitForChild("SteppeCraft")) :: any
	if not Craft.SHAPES[kind] then
		return nil
	end
	if G.craft[kind] == nil then
		G.craft[kind] = mesh(Craft.SHAPES[kind](), (Enum.Material :: any)[Craft.MAT[kind]], not low()) or false
	end
	local from = G.craft[kind]
	if g ~= G or not from or not host.Parent then
		return nil
	end
	local s = tonumber(host:GetAttribute("SteppeScale")) or 1
	local p = from:Clone()
	p.Name = "Made"
	p.Size = from.Size * s
	p.CFrame = host.CFrame * CFrame.new((from:GetAttribute("Mid") or Vector3.zero) * s)
	if kind == "gust" then
		p.CastShadow = false
		p.Transparency = 0.45
		table.insert(G.gusts, { part = p, cf = p.CFrame, turn = hash(host.CFrame.Position.X, 3) * 6 })
	elseif kind == "lampfire" then
		-- (it burns in the color the server gives it: out, blue, gold)
		p.CastShadow = false
		p.Color = host.Color
		host.LocalTransparencyModifier = 1
		pcall(function()
			table.insert(G.cons, host:GetPropertyChangedSignal("Color"):Connect(function()
				p.Color = host.Color
			end))
		end)
	elseif not host.Anchored then
		-- (a wagon that rolls: its shape rides on it; the wheels are turned here)
		p.Massless = true
		p.Anchored = kind == "wheel"
		if kind == "wheel" then
			table.insert(G.wheels, { host = host, part = p, mid = CFrame.new((from:GetAttribute("Mid") or Vector3.zero) * s), at = nil, turn = 0 })
		else
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = host, p
			w.Parent = p
		end
	end
	p.Parent = G.things
	G.fits[host] = p
	local model = host.Parent
	local stand = model and model:FindFirstChild("Stand")
	if stand then
		shadeOff(stand, true)
	end
	return p
end
-- something of this land has come in from the server
local function came(p: any)
	if not g or not p:IsA("BasePart") then
		return
	end
	if HIDES[p.Name] then
		hide(p)
	elseif p.Name == "SteppeShape" then
		table.insert(g.want, p)
	else
		local stand = p.Parent
		if stand and stand.Name == "Stand" and stand.Parent then
			for _, h in stand.Parent:GetChildren() do
				if h.Name == "SteppeShape" and g.fits[h] then
					p.LocalTransparencyModifier = 1
					break
				end
			end
		end
	end
end
World.came = came
function World.watch(root: any)
	local G = g
	if not G or G.root == root or not root then
		return
	end
	G.root = root
	for _, p in root:GetDescendants() do
		came(p)
	end
	pcall(function()
		table.insert(G.cons, root.DescendantAdded:Connect(came))
	end)
end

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
	g = { folder = folder, things = things, cons = {}, lib = {}, flip = {}, craft = {}, fits = {}, want = {}, wheels = {}, gusts = {}, clouds = {}, covers = false }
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
		rib = { Look.rib, M.Limestone }, vertebra = { Look.vertebra, M.Limestone }, skull = { Look.skull, M.Limestone },
		post = { Look.post, M.Slate }, postlight = { Look.postlight, M.Neon }, arm = { Look.arm, M.Slate }, string = { Look.string, M.Metal }, stringlight = { Look.stringlight, M.Neon },
	} :: any
	for _, all in { Land.CANYON.things, Land.EDGE.things } do
		for n, t in all do
			if t.k == "ledge" then
				MAKE["ledge" .. t.long .. "x" .. t.wide] = MAKE["ledge" .. t.long .. "x" .. t.wide] or { function() return Look.ledge(t.long, t.wide, n) end, M.Slate }
			end
		end
	end
	for n = 1, 4 do
		MAKE["horse" .. n] = { function() return Look.carved("horse" .. n) end, M.Slate }
	end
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
			local y = q.y or Land.y(q.x, q.z)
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
			World.watch(Workspace:FindFirstChild("HollowSteppe"))
			World.fits(99)
		end
		rest()
		if gone() then
			return
		end
		if n == 4 then
			World.deep(G, Look, mesh)
		elseif n == 6 then
			World.grass(G, Look, mesh, poor)
		elseif n == 9 then
			World.lights(G, Look, mesh, poor)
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

-- the lights far down in the canyon: three sheets of them, each drifting by itself
function World.lights(G: any, Look: any, make: any, poor: boolean)
	G.lights = {}
	for n = 1, if poor then 1 else 3 do
		local p = make(Look.lights(n), M.Neon)
		if not p or g ~= G then
			return
		end
		p.Name = "DeepLights"
		p.CFrame = CFrame.new(Land.ORIGIN + p:GetAttribute("Mid"))
		p.Parent = G.folder
		G.lights[n] = { part = p, cf = p.CFrame, go = 9 }
	end
	for n = 1, 2 do
		local p = make(Look.risen(n), M.Neon)
		if not p or g ~= G then
			return
		end
		p.Name = "RisenLights"
		p.Color = if n == 1 then World.LAMP.gold else rgb(255, 214, 150)
		p.CFrame = CFrame.new(Land.ORIGIN + p:GetAttribute("Mid"))
		p.Parent = G.folder
		table.insert(G.lights, { part = p, cf = p.CFrame, go = 5 })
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
			if p:IsA("BasePart") and (HIDES[p.Name] or (p.Parent and p.Parent.Name == "Stand")) then
				p.LocalTransparencyModifier = 0
			end
		end
	end
	for _, k in { G.lib, G.flip, G.craft } do
		for _, p in k do
			if p then
				p:Destroy()
			end
		end
	end
	G.folder:Destroy()
	World.state.on, World.state.done = false, nil
end

-- the shapes still to be laid: a few each time, and those whose place is gone go too
function World.fits(most: number)
	local G = g
	if not G or not G.covers then
		return
	end
	for _ = 1, math.min(most, #G.want) do
		local h = table.remove(G.want, 1)
		if h and h.Parent then
			World.fit(h)
			if g ~= G then
				return
			end
		end
	end
	for h, p in G.fits do
		if not h:IsDescendantOf(Workspace) then
			G.fits[h] = nil
			p:Destroy()
		end
	end
	for i = #G.wheels, 1, -1 do
		if not G.wheels[i].part.Parent then
			table.remove(G.wheels, i)
		end
	end
end

-- each picture: the grass, the clouds, the wheels
function World.step(eye: Vector3, now: number, dt: number, me: Vector3?)
	local G = g
	if not G then
		return
	end
	if G.grass then
		G.grass.step(eye, now, dt, nil, me)
	end
	for _, w in G.wheels do
		if w.host.Parent then
			local cf = w.host.CFrame
			local at = cf.Position
			if w.at then
				w.turn -= (at - w.at):Dot(cf.LookVector) / 4
			end
			w.at = at
			w.part.CFrame = cf * A(w.turn, 0, 0) * w.mid
		end
	end
	for i = #G.gusts, 1, -1 do
		local q = G.gusts[i]
		if not q.part.Parent then
			table.remove(G.gusts, i)
		elseif (q.cf.Position - eye).Magnitude < 900 then
			q.turn += dt * (1.1 + 4 * (q.hot or 0))
			q.hot = math.max(0, (q.hot or 0) - dt)
			q.part.CFrame = q.cf * A(0, 0, q.turn)
		end
	end
	for n, q in G.lights or {} do
		if (eye - q.cf.Position).Magnitude < 1900 then
			local t = now * 0.21 + n * 2.1
			q.part.CFrame = q.cf + V(math.sin(t * 0.7), math.sin(t) * 0.8, math.cos(t * 0.6)) * q.go
		end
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
-- a shape of Hunter/SteppeCraft as a part of its own, not laid anywhere (kept: ask as often as you like). nil: none here
function World.shape(kind: string): any
	local G = g
	local Craft = require(HunterShared:WaitForChild("SteppeCraft")) :: any
	if not G or not Craft.SHAPES[kind] then
		return nil
	end
	if G.craft[kind] == nil then
		-- (it takes some pictures' time: whoever asks meanwhile gets nothing, not a second one)
		G.making = G.making or {}
		if G.making[kind] then
			return nil
		end
		G.making[kind] = true
		G.craft[kind] = mesh(Craft.SHAPES[kind](), (Enum.Material :: any)[Craft.MAT[kind]], false) or false
		G.making[kind] = nil
	end
	return if g == G and G.craft[kind] then G.craft[kind] else nil
end
-- only if it is made already: for whoever may not wait (a scene, each picture)
function World.ready(kind: string): any
	return g and g.craft[kind] or nil
end
-- shapes that will be needed soon: made one after the other, beside everything else
function World.want(kinds: { string })
	task.spawn(function()
		for _, kind in kinds do
			World.shape(kind)
		end
	end)
end

-- ── it runs by itself while somebody is there ─────────────────────────────────
local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
local function v3(t: any): Vector3?
	return if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then V(t[1], t[2], t[3]) else nil
end
local function rootOf(): any
	local p = game:GetService("Players").LocalPlayer
	local ch = p and p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end
-- how high a flyer gets over a place: the wind over the grass presses down (Hunter/SteppeRules.WIND)
function World.ceiling(at: Vector3): number?
	local Rules = require(HunterShared:WaitForChild("SteppeRules")) :: any
	local x, z = Land.of(at)
	local most = Rules.WIND[Land.region(x, z)]
	return if most then (Land.y(x, z)) + most + Land.ORIGIN.Y else nil
end
local windy = -99
local function wind()
	local Edge = client("SkyEdge")
	if not Edge or Edge.steppe then
		return
	end
	Edge.steppe = true
	local was = Edge.turn
	Edge.turn = function(pos: Vector3, v: Vector3, speed: number): Vector3
		v = was(pos, v, speed)
		if World.state.live and Land.over(pos) then
			local top = World.ceiling(pos)
			local over = if top then pos.Y - top else -1
			if over > 0 then
				-- (soft: the further over it, the harder it presses)
				v = V(v.X, math.min(v.Y * math.max(0, 1 - over / 14), v.Y) - math.min(speed * 0.8, over * 1.6), v.Z)
				if over > 8 and os.clock() - windy > 40 then
					windy = os.clock()
					pcall(function()
						client("CityHud").banner("The low wind", "It keeps every flyer close to the grass")
					end)
				end
			end
		end
		return v
	end
end
local stirs: { [number]: any } = {}
-- the grass bends over whatever runs in it: a pack nobody sees yet, and other riders
local function stir(now: number, me: Vector3?)
	local list = {}
	for k, s in stirs do
		if now > s.till then
			stirs[k] = nil
		else
			local t = (now - s.at)
			for _, q in s.pts do
				table.insert(list, { q[1] + (q[3] or 0) * t, q[2] + (q[4] or 0) * t, s.r })
			end
		end
	end
	local _ = me
	local G = g
	if G and G.grass and G.grass.stir then
		G.grass.stir(list)
	end
end
local function puff(x: number, z: number, big: number, n: number)
	pcall(function()
		client("CombatFx").dust(Land.at(x, z, 1.5), big, n, Land.tint(x, z, true):Lerp(Land.C.tip, 0.35))
	end)
end
local place: string? = nil
local seen: { [string]: boolean } = {}
local function step(now: number, dt: number)
	local cam = Workspace.CurrentCamera
	local root = rootOf()
	if not cam then
		return
	end
	local eye = cam.CFrame.Position
	local me = root and root.Position
	World.fits(2)
	stir(now, me)
	World.step(eye, now, dt, me)
	local Line = client("SteppeHud")
	if Line then
		local Storm = client("SteppeStormView")
		Line.step(eye, cam.CFrame.LookVector, now, if Storm then Storm.marks(me) else nil)
	end
	local Other = client("SteppeRiderView")
	if Other then
		Other.step(now, dt, eye)
	end
	local Storm = client("SteppeStormView")
	if Storm then
		Storm.step(now, dt, eye, me)
	end
	local Bones = client("SteppeBonesView")
	if Bones then
		Bones.step(now, dt, eye)
	end
	for _, name in { "SteppeDroverView", "SteppeHerdView" } do
		local W = client(name)
		if W then
			W.step(now, dt, eye)
		end
	end
	local Canyon = client("SteppeCanyonView")
	if Canyon then
		Canyon.step(now, dt, eye)
	end
	local Light = client("SteppeLight")
	if Light then
		Light.step(now, me, Storm and Storm.state.dark == true)
	end
	if me then
		local where = Land.region(Land.of(me))
		if where ~= place then
			place = where
			-- (a place with nothing in it yet keeps its name to itself)
			local Rules = require(HunterShared:WaitForChild("SteppeRules")) :: any
			if not seen[where] and Rules.OPEN[where] then
				seen[where] = true
				pcall(function()
					client("CityHud").banner(Land.PLACES[where].name, Land.PLACES[where].line)
				end)
			end
		end
	end
end
-- it goes up and comes down by itself: up when they are there (or on the way), down when they have been gone a while
function World.start(soon: boolean?)
	if World.state.live then
		return
	end
	World.state.live = true
	pcall(function()
		(require(HunterShared:WaitForChild("SteppeMood")) :: any).tell(require(HunterShared:WaitForChild("WorldMoods")))
	end)
	wind()
	place = nil
	local RunService = game:GetService("RunService")
	local gone = 0
	task.spawn(function()
		local Rules = require(HunterShared:WaitForChild("SteppeRules")) :: any
		local e = Rules.CAMP.entry
		local root = rootOf()
		local at = if root and Land.over(root.Position) then root.Position else Land.at(e[1], e[2], 6)
		local ok, err = pcall(World.dress, at, soon)
		if not ok then
			warn("[Steppe] " .. tostring(err))
		end
	end)
	local Line = client("SteppeHud")
	local con
	con = RunService.RenderStepped:Connect(function(dt)
		local root = rootOf()
		local here = root ~= nil and Land.over(root.Position)
		gone = if here then 0 else gone + dt
		if Line then
			if here then
				Line.show()
			else
				Line.hide()
			end
		end
		if gone > World.LEAVE then
			con:Disconnect()
			World.state.live = false
			local Other = client("SteppeRiderView")
			if Other then
				Other.away()
			end
			local Storm = client("SteppeStormView")
			if Storm then
				Storm.away()
			end
			local Bones = client("SteppeBonesView")
			if Bones then
				Bones.away()
			end
			for _, name in { "SteppeDroverView", "SteppeHerdView" } do
				local W = client(name)
				if W then
					W.away()
				end
			end
			local Canyon = client("SteppeCanyonView")
			if Canyon then
				Canyon.away()
			end
			local Light = client("SteppeLight")
			if Light then
				Light.away()
			end
			World.undress()
			return
		end
		local ok, err = pcall(step, os.clock(), dt)
		if not ok and os.clock() - (World.state.told or -99) > 20 then
			World.state.told = os.clock()
			warn("[Steppe] " .. tostring(err))
		end
	end)
end
-- the server's word about this land
function World.fx(d: any)
	if type(d) ~= "table" then
		return
	end
	local Line = client("SteppeHud")
	local now = os.clock()
	if d.come then
		World.start(true)
	elseif d.gone then
		if Line then
			Line.goal(nil)
		end
		stirs = {}
	elseif d.goal ~= nil then
		local at = type(d.goal) == "table" and v3(d.goal.at)
		if Line then
			Line.goal(at or nil, at and tostring(d.goal.name) or nil)
		end
	elseif type(d.stir) == "table" then
		-- (told five times a second: between two words each runs on the way it ran)
		local k = tonumber(d.pack) or 1
		local before = stirs[k]
		local pts = {}
		for i, q in d.stir do
			if type(q) == "table" and tonumber(q[1]) and tonumber(q[2]) then
				local b = before and before.pts[i]
				local t = before and math.max(0.1, now - before.at) or 1
				pts[i] = { q[1], q[2], if b then math.clamp((q[1] - b[1]) / t, -110, 110) else 0, if b then math.clamp((q[2] - b[2]) / t, -110, 110) else 0 }
				if (i + math.floor(now * 5)) % 3 == 0 then
					puff(q[1], q[2], 1.4, 2)
				end
			end
		end
		stirs[k] = { pts = pts, at = now, till = now + 0.6, r = 10 }
		if pts[1] and now > (World.state.rustle or 0) then
			World.state.rustle = now + 0.55
			sound("plant.rustle", Land.at(pts[1][1], pts[1][2], 2), { volume = 1.3, pitch = 0.9 + math.random() * 0.25 })
		end
	elseif type(d.leap) == "table" then
		local pts = {}
		for i, q in d.leap do
			if type(q) == "table" and tonumber(q[1]) and tonumber(q[3]) then
				pts[i] = { q[1], q[3], 0, 0 }
				puff(q[1], q[3], 3.2, 9)
			end
		end
		stirs[90] = { pts = pts, at = now, till = now + 0.9, r = 17 }
		if d.leap[1] then
			sound("beast.growl", V(d.leap[1][1], d.leap[1][2], d.leap[1][3]) + Land.ORIGIN, { volume = 1.5 })
		end
	elseif d.gust then
		local root = rootOf()
		if root then
			sound("wind.burst", root.Position, { volume = 1.1 })
			if g then
				for _, q in g.gusts do
					if (q.cf.Position - root.Position).Magnitude < 40 then
						q.hot = 1.4
					end
				end
			end
		end
	elseif d.ring then
		local at = v3(d.at)
		if at then
			-- (each stone a little higher than the one before)
			sound("bell.ring", at, { volume = 1.3, pitch = 0.8 + 0.07 * (tonumber(d.n) or 1) })
			pcall(function()
				client("CombatFx").flash(at, World.RIBBON, 9)
				client("CombatFx").groundRing(at - V(0, 13, 0), World.RIBBON, 30)
			end)
		end
	elseif d.got then
		local at = v3(d.at)
		if at then
			sound("equip.gear", at, { volume = 1 })
		end
	elseif d.caught then
		sound("wind.big", nil, { volume = 0.9 })
	end
	if type(d.bones) == "table" then
		local Bones = client("SteppeBonesView")
		if Bones then
			Bones.fx(d.bones)
		end
	end
	if type(d.canyon) == "table" then
		local Canyon = client("SteppeCanyonView")
		if Canyon then
			Canyon.fx(d.canyon)
		end
	end
	if type(d.storm) == "table" then
		local Storm = client("SteppeStormView")
		if Storm then
			Storm.fx(d.storm)
		end
	end
	if type(d.rider) == "table" then
		local R = client("SteppeRiderView")
		if R then
			R.fx(d.rider)
		end
	end
	if type(d.herd) == "table" then
		local R = client("SteppeHerdView")
		if R then
			R.fx(d.herd)
		end
	end
	if type(d.drover) == "table" then
		local R = client("SteppeDroverView")
		if R then
			R.fx(d.drover)
		end
	end
end

return World
