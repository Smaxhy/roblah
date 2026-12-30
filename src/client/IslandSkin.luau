--[[
	AN ISLAND'S GROUND, SHAPED (BitLeveling, client). The server lays an island out of level blocks
	(server/HunterLive/IslandLand): everybody stands on those. This lays the shapes of Hunter/LandSkin over them on
	this device alone: broken rock, columns of basalt, ragged turf, pines and boulders, and from further off one
	mountain in place of its ledges. Near tiles in full (NEAR), all others in a light version of a few hundred
	triangles, so the whole island has its outline from the first second ashore.

	Nothing of it can be touched and the server knows nothing of it. The blocks stay where they are; only the plain
	trees and rocks a tile draws itself go unseen here (LocalTransparencyModifier), and come back with it gone. Where
	meshes can't be made (the game doesn't allow it, a device without room) the island looks as it did before.

		IslandSkin.start()         waits for an island (a model Island_* with SkinCount, server/HunterLive/IslandArcs)
		IslandSkin.state()         { island, tiles, near, far, triangles, why }
		IslandSkin.step(eye)       one look round from there (start does this; checks call it)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Skin: any = {}
Skin.NEAR = 420 -- studs from the eye to a tile's edge within which it is drawn in full
Skin.HIGH_NEAR = 150 -- the same for a tile of high ground (further off it is one slope)
Skin.LOW = { NEAR = 240, HIGH_NEAR = 110 }
Skin.SLACK = 50 -- (so far beyond that before it goes back to the light one)
Skin.BUDGET = 0.003 -- seconds of building a frame
Skin.EACH = 8 -- studs of ground for one repeat of a material (as the world kit has it)
Skin.TRIES = 3 -- (refused this often before anything worked: meshes can't be made here)

local V2, V3 = Vector2.new, Vector3.new
local g: any = nil -- (the island that is dressed now)
local worked, refused = 0, 0
local why: string? = nil

local function low(): boolean
	local ok, G = pcall(function()
		return require((script.Parent :: any):FindFirstChild("Graphics"))
	end)
	return ok and G ~= nil and (G :: any).applied == "low"
end

-- ── one mesh ──────────────────────────────────────────────────────────────────
local slice = 0
local function rest()
	if os.clock() - slice > Skin.BUDGET then
		task.wait()
		slice = os.clock()
	end
end
-- new snow (JejuFilm.whiten lays the same over the blocks): only high up, thick at the top, thin at its line
local SNOW = Color3.fromRGB(236, 242, 250) -- art: new snow
function Skin.snow(p: Vector3): number
	local high = math.clamp((p.Y - 96) / 130, 0, 1)
	local x = math.sin(math.floor(p.X / 5) * 127.1 + math.floor(p.Z / 5) * 311.7) * 43758.5453
	local keen = 0.62 + 0.38 * (x - math.floor(x))
	local u = math.clamp((high - 0.36) / 0.2 + 0.5 * (keen - 0.62), 0, 1)
	return u * u * (3 - 2 * u) * (0.86 + 0.14 * keen)
end
-- b = { pos, col, tri } in the island's own frame -> the middle of it; the mesh is laid round that.
-- snow: it lies on whatever faces up
function Skin.fill(em: any, b: any, snow: boolean?): Vector3
	local lo, hi = b.pos[1], b.pos[1]
	for _, p in b.pos do
		lo = V3(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
		hi = V3(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
	end
	local mid = (lo + hi) / 2
	local vs, cs, us, ws = table.create(#b.pos), table.create(#b.pos), {}, {}
	for n, p in b.pos do
		vs[n] = em:AddVertex(p - mid)
		cs[n] = em:AddColor(b.col[n], 1)
		local k = if snow then Skin.snow(p) else 0
		ws[n] = if k > 0.02 then em:AddColor(b.col[n]:Lerp(SNOW, k), 1) else cs[n]
		if n % 64 == 0 then
			rest()
		end
	end
	local pos, T, e = b.pos, b.tri, Skin.EACH
	local function uv(v: number, axis: number): number
		local k = v * 3 + axis
		local id = us[k]
		if not id then
			local p = pos[v]
			id = em:AddUV(if axis == 0 then V2(p.X / e, p.Z / e) elseif axis == 1 then V2(p.Z / e, -p.Y / e) else V2(p.X / e, -p.Y / e))
			us[k] = id
		end
		return id
	end
	for n = 1, #T, 3 do
		local a, c, d = T[n], T[n + 1], T[n + 2]
		local across = (pos[c] - pos[a]):Cross(pos[d] - pos[a])
		if across.Magnitude > 1e-5 then
			local u = across.Unit
			local ax, ay, az = math.abs(u.X), math.abs(u.Y), math.abs(u.Z)
			local axis = if ay >= ax and ay >= az then 0 elseif ax >= az then 1 else 2
			local f = em:AddTriangle(vs[a], vs[c], vs[d])
			local id = em:AddNormal(u)
			em:SetFaceNormals(f, { id, id, id })
			local cols = if u.Y > 0.32 then ws else cs
			em:SetFaceColors(f, { cols[a], cols[c], cols[d] })
			em:SetFaceUVs(f, { uv(a, axis), uv(c, axis), uv(d, axis) })
		end
		if n % 63 == 1 then
			rest()
		end
	end
	return mid
end
local function mesh(b: any): (any, Vector3?)
	local Assets = game:GetService("AssetService")
	local MeshTry = require(((ReplicatedStorage:WaitForChild("LifeSim") :: any):WaitForChild("Hunter") :: any):WaitForChild("MeshTry")) :: any
	local em, no, msg = MeshTry.make(function()
		return Assets:CreateEditableMesh()
	end, { worked = worked > 0, tries = if worked > 0 then 6 else 9 })
	if not em then
		if no ~= "short" then
			refused += 1
		end
		why = if no == "short" then "no room for a mesh just now" else tostring(msg)
		return nil, nil
	end
	local mid
	local ok, part = pcall(function()
		mid = Skin.fill(em, b, g ~= nil and g.snow)
		local content = Content.fromObject(em)
		-- (baked, so that the mesh being made can be let go: all of them share a small room)
		local okB, result, baked = pcall(function()
			return Assets:CreateDataModelContentAsync(content)
		end)
		local good = okB and baked ~= nil and result == Enum.CreateContentResult.Success
		return Assets:CreateMeshPartAsync(if good then baked else content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	end)
	if not ok or not part then
		refused += 1
		why = tostring(part)
		pcall(function()
			em:Destroy()
		end)
		return nil, nil
	end
	worked += 1
	pcall(function()
		em:Destroy()
	end)
	return MeshTry.both(part), mid
end

-- ── a tile ────────────────────────────────────────────────────────────────────
-- the blocks it draws itself: unseen while it stands (level "near": only those in the wild; "far": all)
local function cover(t: any)
	local L = g.lib
	for _, p in t.wild do
		local worn = p:GetAttribute("WorldRole") ~= nil
		local gone = t.level ~= nil and (not worn or (t.level == "far" and not t.high))
		if gone ~= (p:GetAttribute("SkinHides") == true) then
			p:SetAttribute("SkinHides", if gone then true else nil)
			p.LocalTransparencyModifier = if gone then 1 else 0
		end
	end
	for _, p in t.chunks do
		p.LocalTransparencyModifier = if t.level then 1 else 0
	end
	return L
end
local function build(t: any, fine: boolean): any
	local G = g
	local shapes = G.lib.tile(G.land, t.i, t.j, fine, rest)
	local model = Instance.new("Folder")
	model.Name = (if fine then "Near_" else "Far_") .. t.i .. "_" .. t.j
	local count = 0
	for mat, b in shapes do
		local part, mid = mesh(b)
		if g ~= G then
			return nil
		end
		if not part then
			model:Destroy()
			return nil
		end
		part.Name = mat
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part.CastShadow = fine and not low() and mat ~= "Neon"
		part.Color = Color3.new(1, 1, 1)
		part.Material = (Enum.Material :: any)[mat]
		part.CFrame = CFrame.new(G.origin + mid)
		part.Parent = model
		count += #b.tri / 3
		rest()
	end
	return { model = model, triangles = count, snow = G.snow }
end
local function show(t: any, level: string)
	local made = t[level]
	local was = if t.level and t.level ~= level then t[t.level] else nil
	t.level = level
	made.model.Parent = g.folder
	cover(t)
	if was and was ~= made then
		if level == "far" then
			-- (a full tile is let go: it is made again when you come back)
			was.model:Destroy()
			t.near = nil
		else
			was.model.Parent = nil
		end
	end
end

-- how far from the eye to the edge of a tile
local function away(t: any, eye: Vector3): number
	local d = eye - g.origin
	return math.max(math.abs(d.X - t.x) - g.half, math.abs(d.Z - t.z) - g.half, 0)
end
-- the next thing to do from here: the nearest tile that isn't what it should be
function Skin.wants(eye: Vector3): (any, string?)
	local L = if low() then Skin.LOW else Skin
	local best, level, at = nil, nil, 1e9
	for _, t in g.tiles do
		local d = away(t, eye)
		-- (it snowed since, or the snow is gone: high ground is made again, what stands there stays till then)
		local stale = t.level ~= nil and t.high and t[t.level].snow ~= g.snow
		local reach = if t.high then L.HIGH_NEAR else L.NEAR
		local want = if d < reach or (t.level == "near" and d < reach + Skin.SLACK) then "near" else "far"
		-- (the light one first where there is nothing at all: it takes a moment, a full one longer)
		if t.level == nil then
			want = if d < 60 and t.far then "near" else "far"
			d -= 2000
		end
		if (want ~= t.level or stale) and d < at and (t.again or 0) < os.clock() then
			best, level, at = t, want, d
		end
	end
	return best, level
end
function Skin.step(eye: Vector3): boolean
	g.snow = g.root:GetAttribute("Snow") == true
	local t, level = Skin.wants(eye)
	if not t then
		return false
	end
	local G = g
	if t.high and t[level :: string] and t[level :: string].snow ~= G.snow then
		t.old, t[level :: string] = t[level :: string], nil
	end
	if not t[level :: string] then
		slice = os.clock()
		local made = build(t, level == "near")
		if g ~= G then
			return false
		end
		if not made then
			t[level :: string], t.old = t.old, nil
			t.again = os.clock() + 12
			return true
		end
		t[level :: string] = made
		if t.old then
			t.old.model:Destroy()
			t.old = nil
		end
	end
	show(t, level :: string)
	return true
end

-- ── an island ─────────────────────────────────────────────────────────────────
function Skin.stop()
	if not g then
		return
	end
	local G = g
	for _, c in G.cons do
		c:Disconnect()
	end
	for _, t in G.tiles or {} do
		t.level = nil
		pcall(cover, t)
		for _, k in { "near", "far" } do
			if t[k] then
				t[k].model:Destroy()
			end
		end
		if t.old then
			t.old.model:Destroy()
		end
	end
	G.folder:Destroy()
	g = nil
end
function Skin.watch(root: any, came: (any) -> (), went: (any) -> ()): { any }
	return { root.DescendantAdded:Connect(came), root.DescendantRemoving:Connect(went) }
end
-- root: the island's model; every part of its ground must be here (SkinCount says in how many of its groups, SkinParts on each how many)
function Skin.dress(root: any): boolean
	local lib = require(((ReplicatedStorage:WaitForChild("LifeSim") :: any):WaitForChild("Hunter") :: any):WaitForChild("LandSkin")) :: any
	local count = root:GetAttribute("SkinCount")
	-- (each of its groups says how much of the ground it holds)
	local whole = 0
	for _, m in root:GetChildren() do
		local n = m:GetAttribute("SkinParts")
		if n then
			for _, p in m:GetDescendants() do
				if lib.GROUND[p.Name] then
					n -= 1
				end
			end
			whole += if n <= 0 then 1 else 0
		end
	end
	local parts, wild = {}, {}
	for _, p in root:GetDescendants() do
		if lib.GROUND[p.Name] and p:IsA("BasePart") then
			table.insert(parts, p)
		elseif lib.hides(p.Name) and p:IsA("BasePart") then
			table.insert(wild, p)
		end
	end
	local text = root:FindFirstChild("SkinWild", true)
	if not count or whole < count or not text then
		return false
	end
	local origin = root:GetAttribute("SkinAt")
	local folder = Instance.new("Folder")
	folder.Name = "IslandSkin"
	folder.Parent = Workspace
	g = { root = root, lib = lib, origin = origin, folder = folder, cons = {}, tiles = {}, by = {}, snow = root:GetAttribute("Snow") == true }
	local G = g
	slice = os.clock()
	local land = lib.read(parts, origin, root:GetAttribute("SkinCell"), root:GetAttribute("SkinShore"), root:GetAttribute("SkinStep"), rest)
	land.scored = root:GetAttribute("SkinScored")
	lib.grow(land, lib.unpack(text.Value))
	if g ~= G then
		return false
	end
	G.land, G.half = land, lib.TILE * land.cell / 2
	for _, ij in lib.tiles(land) do
		local t = { i = ij[1], j = ij[2], x = (ij[1] + 0.5) * G.half * 2, z = (ij[2] + 0.5) * G.half * 2, wild = {}, chunks = {}, high = lib.high(land, ij[1], ij[2]) }
		table.insert(G.tiles, t)
		G.by[ij[1] .. "," .. ij[2]] = t
	end
	local function tileOf(p: any): any
		local d = p.CFrame.Position - origin
		return G.by[math.floor(d.X / G.half / 2) .. "," .. math.floor(d.Z / G.half / 2)]
	end
	local function take(p: any)
		local t = tileOf(p)
		if t then
			table.insert(t.wild, p)
			if t.level then
				cover(t)
			end
		end
	end
	for _, p in wild do
		take(p)
	end
	for _, p in parts do
		if lib.chunks[p.Name] then
			local t = tileOf(p)
			if t then
				table.insert(t.chunks, p)
			end
		end
	end
	-- (trees and rocks come and go with streaming; the ground is always there)
	G.cons = Skin.watch(root, function(p: any)
		if lib.hides(p.Name) and p:IsA("BasePart") then
			take(p)
		end
	end, function(p: any)
		if lib.hides(p.Name) and p:IsA("BasePart") then
			local t = tileOf(p)
			local at = t and table.find(t.wild, p)
			if at then
				table.remove(t.wild, at)
			end
		end
	end)
	return true
end

function Skin.state(): any
	local s = { island = g and g.root.Name or nil, tiles = g and #g.tiles or 0, near = 0, far = 0, triangles = 0, made = worked, refused = refused, why = why }
	for _, t in g and g.tiles or {} do
		if t.level then
			(s :: any)[t.level] += 1
			s.triangles += (t[t.level] or t.old).triangles
		end
	end
	return s
end

-- the island the camera is on: two can be up at once on a quiet day (server/HunterLive/IslandDay)
local function away(root: any): number
	local cam, o = Workspace.CurrentCamera, root:GetAttribute("Origin")
	if not cam or typeof(o) ~= "Vector3" then
		return 0
	end
	local p = cam.CFrame.Position
	return math.max(math.abs(p.X - o.X), math.abs(p.Z - o.Z))
end
local function find(): any
	local best, far = nil, math.huge
	for _, c in Workspace:GetChildren() do
		if c:IsA("Model") or c:IsA("Folder") then
			for _, r in c:GetChildren() do
				if r:GetAttribute("SkinCount") and away(r) < far then
					best, far = r, away(r)
				end
			end
		end
	end
	return best
end
local started = false
function Skin.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			local pause = 1
			local ok, err = pcall(function()
				if g and not g.root:IsDescendantOf(Workspace) then
					Skin.stop()
				elseif g and away(g.root) > 2600 then
					local other = find()
					if other and other ~= g.root and away(other) < 2000 then
						Skin.stop()
					end
				end
				if worked == 0 and refused >= Skin.TRIES then
					-- (meshes can't be made here: the blocks it is)
					Skin.stop()
					pause = 30
					refused = Skin.TRIES - 1
					return
				end
				if not g then
					local root = find()
					if root then
						Skin.dress(root)
					end
				end
				local cam = Workspace.CurrentCamera
				if g and g.land and cam and Skin.step(cam.CFrame.Position) then
					pause = 0
				elseif g then
					pause = 0.25
				end
			end)
			if not ok then
				why = tostring(err)
				warn("[BitLeveling] island skin: " .. tostring(err))
				pcall(Skin.stop)
				pause = 20
			end
			task.wait(pause)
		end
	end)
end

function Skin.running(): any -- (what it has read of the island: root, land)
	return g
end
Skin.mesh = mesh -- (one mesh from { pos, col, tri }: client/LavaWorld builds its lava with it)
return Skin
