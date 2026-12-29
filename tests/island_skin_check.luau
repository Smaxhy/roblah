--[[
	THE SHAPES OVER AN ISLAND'S BLOCKS (Hunter/LandSkin, client/IslandSkin): on the real island, as the server
	lays it, with a stand-in for Roblox's mesh maker.
		lune run tests/island_skin_check [jeju|saltwind|kettlehorn]
	What it looks at: nothing stands in a Hunter's way or swallows their feet, every face looks outwards, each
	mesh is within Roblox's limits; the client builds the light tiles first, the full ones round the eye, hides
	only what it draws, takes everything back when the island goes, and leaves the blocks alone where no mesh can
	be made.
]]
local process = require("@lune/process")
local Loader = require("./loader")
local roblox: any = require("@lune/roblox")
local task = require("@lune/task")
local I, V3 = roblox.Instance, roblox.Vector3
process.env.LIFESIM_PACK = "BitLeveling"
local which = process.args[1] or "jeju"

local fails, checks = 0, 0
local function check(ok: any, what: string)
	checks += 1
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
	end
end

-- ── the mesh maker's stand-in ─────────────────────────────────────────────────
local mode = "yes" -- "yes", "no" (not allowed), "full" (no room)
local made, alive = 0, 0
local worst = 0
local white = 0 -- (points under new snow)
local function mesh(): any
	local em: any = { v = 0, t = 0 }
	alive += 1
	local n = 0
	local function id()
		n += 1
		return n
	end
	function em:AddVertex(p)
		assert(p.X == p.X and p.Y == p.Y and p.Z == p.Z, "a point that is no number")
		em.v += 1
		return id()
	end
	function em:AddTriangle()
		em.t += 1
		return id()
	end
	function em:AddColor(c, a)
		assert(typeof(c) == "Color3" and a == 1)
		white += if c.R > 0.8 and c.G > 0.82 and c.B > 0.86 then 1 else 0
		return id()
	end
	em.AddNormal, em.AddUV = id, id
	function em:SetFaceNormals(_, l)
		assert(#l == 3)
	end
	em.SetFaceColors, em.SetFaceUVs = em.SetFaceNormals, em.SetFaceNormals
	function em:Destroy()
		if not em.gone then
			em.gone = true
			alive -= 1
		end
	end
	return em
end
local assets = {}
function assets:CreateEditableMesh()
	if mode == "no" then
		error("EditableMesh is not enabled", 0)
	end
	return if mode == "full" then nil else mesh()
end
function assets:CreateDataModelContentAsync(c)
	return roblox.Enum.CreateContentResult and roblox.Enum.CreateContentResult.Success or 0, c
end
function assets:CreateMeshPartAsync(c)
	made += 1
	worst = math.max(worst, c.em.t)
	return I.new("MeshPart")
end

local world = I.new("Folder")
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum,
	Content = { fromObject = function(em)
		return { em = em }
	end },
	task = task, warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local storage = { WaitForChild = function(_, n)
	return shared
end }
Loader.globals.game = { GetService = function(_, name)
	if name == "AssetService" then
		return assets
	elseif name == "ReplicatedStorage" then
		return storage
	elseif name == "Workspace" then
		return world
	end
	return {}
end }

local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
-- ── the island ────────────────────────────────────────────────────────────────
local HL = server.HunterLive
local Land = Loader.require(HL.IslandLand)
local Island = Loader.require(HL[({ jeju = "Jeju", kettlehorn = "Kettlehorn" })[which] or "SaltwindIsland"])
local Lib = Loader.require(shared.Hunter.LandSkin)
local origin = V3.new(-4300, 0, 4900)
local root = I.new("Model")
root.Name = "Island_" .. which
local land = Island.land()
local B = Land.builder(root, origin)
Island.build(B, nil)
local text = Lib.pack(root, origin)
print(string.format("  %s: %d things in the wild, %.1f KB sent once", which, #text / Lib.EACH, #text / 1024))
check(#text > 200 * Lib.EACH and #text < 60000, "what grows in the wild fits into one small message")
check(not text:find("[^\35-\125]"), "only plain signs in it")
local things = Lib.unpack(text)
do
	local n, off = 0, 0
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Boulder" then
			n += 1
			local at = p.CFrame.Position - origin
			local best = 1e9
			for _, g in things do
				if g.kind == "r" then
					best = math.min(best, (g.at - at).Magnitude)
				end
			end
			off = math.max(off, best)
		end
	end
	check(n > 0 and off < 0.5, string.format("each comes out where it stands (%d boulders, %.2f studs off at most)", n, off))
end
local ground = {}
for _, p in root:GetDescendants() do
	if p:IsA("BasePart") and Lib.GROUND[p.Name] then
		table.insert(ground, p)
	end
end
local L = Lib.read(ground, origin, root:GetAttribute("SkinCell"), root:GetAttribute("SkinShore"), root:GetAttribute("SkinStep"))
L.scored = root:GetAttribute("SkinScored")
Lib.grow(L, things)
do
	-- the heights it read are the island's own
	local bad, n = 0, 0
	local c = L.cell
	for i = L.i0, L.i1 do
		for j = L.j0, L.j1 do
			local x, z = (i + 0.5) * c, (j + 0.5) * c
			local cell = L.cells[(i + 512) * 1024 + (j + 512)]
			if cell and cell.y and land.isLand(x, z) then
				n += 1
				if math.abs(cell.y - land.ledge(x, z)) > 0.6 then
					bad += 1
				end
			end
		end
	end
	check(n > 800 and bad / n < 0.02, string.format("it knows every ledge's height (%d of %d differ)", bad, n))
end
local tiles = Lib.tiles(L)
-- (the ground alone, from close by and from afar: do its faces look outwards?)
do
	local bare = table.clone(L)
	bare.wild, bare.chunk = {}, {}
	local cell = L.cell
	for _, fine in { true, false } do
		local inward, faces = 0, 0
		for _, t in tiles do
			for _, b in Lib.tile(bare, t[1], t[2], fine) do
				for q = 1, #b.tri, 3 do
					local p1, p2, p3 = b.pos[b.tri[q]], b.pos[b.tri[q + 1]], b.pos[b.tri[q + 2]]
					local norm = (p2 - p1):Cross(p3 - p1)
					local mid = (p1 + p2 + p3) / 3
					if norm.Magnitude > 0.01 then
						-- (which way is the earth from here: a little in front of the face, a little behind it)
						local function earth(p): boolean
							local ce = L.cells[(math.floor(p.X / cell) + 512) * 1024 + math.floor(p.Z / cell) + 512]
							return ce ~= nil and ce.y ~= nil and ce.y > p.Y
						end
						local d = norm.Unit * (if fine then 4 else 12)
						local a, z = earth(mid + d), earth(mid - d)
						if a ~= z then
							faces += 1
							inward += if a then 1 else 0
						end
					end
				end
			end
		end
		check(faces > 3000 and inward / faces < 0.03, string.format("%s, the ground's faces look outwards (%d of %d don't)", if fine then "close by" else "from afar", inward, faces))
	end
end
do
	local near, far, most, mesh, meshOf = 0, 0, 0, 0, ""
	local over, out3, n = 0, 0, 0
	local cell = L.cell
	for _, t in tiles do
		for k, fine in { true, false } do
			local sum = 0
			for mat, b in Lib.tile(L, t[1], t[2], fine) do
				assert((roblox.Enum.Material :: any)[mat], "no such material: " .. mat)
				sum += #b.tri / 3
				-- (Roblox's limit is on one mesh, and every material of a tile is a mesh of its own)
				if #b.tri / 3 > mesh then
					mesh, meshOf = #b.tri / 3, string.format("%s of %d %d", mat, t[1], t[2])
				end
				for _, v in b.tri do
					assert(b.pos[v], "a corner that isn't there")
				end
				-- how high it stands over the flat of a ledge, well inside its edges
				if fine and (mat == "Grass" or mat == "Slate" or mat == "Sand") then
					for q, p in b.pos do
						local i, j = math.floor(p.X / cell), math.floor(p.Z / cell)
						local ce = L.cells[(i + 512) * 1024 + (j + 512)]
						local ix, iz = p.X - i * cell, p.Z - j * cell
						if ce and ce.y and ce.mat == mat and math.abs(ix - cell / 2) < 0.01 and math.abs(iz - cell / 2) < 0.01 then
							n += 1
							over = math.max(over, p.Y - ce.y)
						end
					end
				end
			end
			if fine then
				near += sum
				most = math.max(most, sum)
			else
				far += sum
			end
		end
	end
	print(string.format("  %d tiles: %d triangles in full (%d the fullest), %d in the light version", #tiles, near, most, far))
	check(n > 100 and over < 0.35, string.format("nobody's feet sink in: the flat lies %.2f studs over the block at most", over))
	check(mesh < 16000, string.format("no mesh near the most one may have (20,000): the fullest has %d (%s)", mesh, meshOf))
	check(far < 120000, "the whole island from afar is light")
end

-- each thing on its own: a closed shape with its faces outwards
for _, k in { "p", "l", "t", "b", "g", "r", "h", "w" } do
	local empty = { cell = 28, shore = 2, step = 8, cells = {}, banks = {}, chunk = {}, covered = {}, i0 = 0, i1 = 7, j0 = 0, j1 = 7 }
	Lib.grow(empty, { { kind = k, at = V3.new(50, 20, 50), size = V3.new(10, 12, 9), yaw = 0.7, color = roblox.Color3.new(0.4, 0.5, 0.4) } })
	local good, bad = 0, 0
	for _, b in Lib.tile(empty, 0, 0, true) do
		-- (a bundle is judged column by column: by which way the volume adds up)
		local volume = 0
		for q = 1, #b.tri, 3 do
			local o = V3.new(50, 14, 50)
			local p1, p2, p3 = b.pos[b.tri[q]] - o, b.pos[b.tri[q + 1]] - o, b.pos[b.tri[q + 2]] - o
			local v = p1:Dot(p2:Cross(p3)) / 6
			volume += v
			if v > 0 then
				good += 1
			else
				bad += 1
			end
		end
		check(volume > 0, string.format("%s: outside out (%.0f studs cubed, %d faces, %d turned away)", k, volume, good + bad, bad))
	end
end

-- ── the client ────────────────────────────────────────────────────────────────
for _, m in root:GetChildren() do
	local n = 0
	for _, p in m:GetDescendants() do
		if Lib.GROUND[p.Name] and p:IsA("BasePart") then
			n += 1
		end
	end
	if n > 0 then
		m:SetAttribute("SkinParts", n)
		root:SetAttribute("SkinCount", (root:GetAttribute("SkinCount") or 0) + 1)
	end
end
local wild = I.new("StringValue")
wild.Name, wild.Value = "SkinWild", text
wild.Parent = root:FindFirstChild("Land")
local live = I.new("Folder")
live.Name = "LiveCity"
live.Parent = world
root.Parent = live
local Skin = Loader.require(client.IslandSkin)
Skin.BUDGET = 1e9
local came, went
Skin.watch = function(_, a, b)
	came, went = a, b
	return {}
end
local eye = origin + V3.new(0, 30, 640)
do
	-- (one block of the ground isn't here yet)
	local g0 = root:FindFirstChild("Land")
	local one
	for _, p in g0:GetDescendants() do
		if p.Name == "Rock" then
			one = p
			break
		end
	end
	local home = one.Parent
	one.Parent = nil
	check(Skin.dress(root) == false, "it waits until the whole ground has arrived")
	one.Parent = home
	check(Skin.dress(root) == true, "and starts when it has")
end
local first = {}
local steps = 0
while Skin.step(eye) and steps < 900 do
	steps += 1
	if steps <= 5 then
		table.insert(first, Skin.state().far)
	end
end
local s = Skin.state()
print(string.format("  from the landing: %d tiles near, %d far, %d triangles, %d meshes made", s.near, s.far, s.triangles, s.made))
check(first[5] and first[5] >= 4, "the light tiles come first")
check(s.near + s.far == s.tiles and s.near >= 4, "every tile stands, those round the eye in full")
check(s.triangles < 170000, "and all of it together stays under 170,000 triangles")
check(alive == 0, "every mesh being made is let go again")
local function hidden(): (number, number, number)
	local a, b, wrong = 0, 0, 0
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			local ltm = p:GetAttribute("SkinHides") == true
			if ltm then
				a += 1
				if not Lib.hides(p.Name) then
					wrong += 1
				end
			elseif Lib.hides(p.Name) then
				b += 1
			end
		end
	end
	return a, b, wrong
end
local a, b, wrong = hidden()
check(a > 300 and wrong == 0, string.format("%d plain trees and rocks are out of sight, %d beside the ways keep their own models, nothing else is touched", a, b))
-- a tree that streams in where the ground already has its shape
do
	local t = I.new("Part")
	t.Name, t.Size = "Pine", V3.new(6, 9, 6)
	t.CFrame = require("./cframe").new(origin + V3.new(200, 20, 300))
	t.Parent = root
	came(t)
	check(t:GetAttribute("SkinHides") == true, "a tree that arrives later goes out of sight too")
	went(t)
	t.Parent = nil
end
-- walking to the mountain: tiles change places, and nothing is ever missing
do
	local least = 1e9
	for k = 0, 10 do
		local at = origin + V3.new(0, 60 + k * 20, 640 - k * 70)
		local n = 0
		while Skin.step(at) and n < 60 do
			n += 1
			local q = Skin.state()
			least = math.min(least, q.near + q.far)
		end
	end
	check(least == Skin.state().tiles, "walking inland, no tile is ever without a shape")
end
-- the mountain is won: it snows (server/HunterLive/IslandLast sets it on the island)
do
	local at = origin + V3.new(0, 260, -60)
	local function settle(): number
		local n, least = 0, 1e9
		while Skin.step(at) and n < 200 do
			n += 1
			local q = Skin.state()
			least = math.min(least, q.near + q.far)
		end
		return least
	end
	settle()
	white = 0
	root:SetAttribute("Snow", true)
	local least = settle()
	local snowy = white
	check(which ~= "jeju" or white > 5000, "it snows, and the high ground turns white (" .. white .. " points)")
	check(least == Skin.state().tiles and not Skin.step(at), "each tile keeps its old shape till the white one is there, and then it is done")
	local pm = Skin.snow(V3.new(0, 60, 400))
	check(pm == 0 and Skin.snow(V3.new(0, 236, -150)) > 0.8, "none of it lies on the village")
	white = 0
	root:SetAttribute("Snow", nil)
	settle()
	check(white < snowy / 5 or which ~= "jeju", "and it can go again (" .. white .. ": pale stone and the old snow on the rim)")
end
Skin.stop()
a = hidden()
check(a == 0 and world:FindFirstChild("IslandSkin") == nil, "gone with the island, and everything shows again")
-- no room for a while, and never allowed
mode = "full"
local MeshTry = Loader.require(shared.Hunter.MeshTry)
local make = MeshTry.make
MeshTry.make = function(fn, o)
	return make(fn, { tries = 1, worked = o.worked, wait = function() end })
end
Skin.dress(root)
for _ = 1, 4 do
	Skin.step(eye)
end
a = hidden()
check(a == 0 and Skin.state().far == 0, "without room for a mesh the blocks stay as they are")
Skin.stop()
mode = "no"
Skin.dress(root)
for _ = 1, 4 do
	Skin.step(eye)
end
a = hidden()
check(a == 0 and Skin.state().refused >= 3, "and where meshes aren't allowed too")
Skin.stop()

print(string.format("island_skin_check %s: %d checks, %d FAILED", which, checks, fails))
process.exit(if fails > 0 then 1 else 0)
