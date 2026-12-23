--[[
	THE MESH KIT AS DATA (tools/blender/out/kit_mesh.json, Hunter/MeshData), for Studio to build
	each role mesh with an EditableMesh:
		lune run tests/kit_mesh_check
	  1. the file is there (and its gzipped copy, the same) and reads as JSON
	  2. every role in it is one MeshLibrary.ROLES knows, and every role MeshLibrary knows is in it
	  3. every entry is sound: whole positions and normals, every triangle index in range, no
	     triangle that uses a vertex twice, positions in the unit box, unit-length normals
	  4. MeshData.arrays turns an entry into 1-based arrays; MeshData.fill builds it into a mesh
	     (a stand-in EditableMesh that records the calls)
	  5. it stays a size Studio can read (under 15 MB)
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")

Loader.globals = {
	Instance = roblox.Instance, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
}
local failures = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then "\n        " .. detail else ""))
	if not ok then
		failures += 1
	end
end

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local MeshData = Loader.require(shared.Hunter.MeshData)

local PATH = "tools/blender/out/kit_mesh.json"
local present = fs.isFile(PATH)
check(present, PATH .. " is there (tools/blender/run.sh kit.py writes it)")
if not present then
	process.exit(1)
end
local text = fs.readFile(PATH)
-- (the gzipped copy the Studio bridge reads holds the same text)
local gzPresent = fs.isFile(PATH .. ".gz")
local gzSame = false
if gzPresent then
	local okGz, plain = pcall(serde.decompress, "gzip", fs.readFile(PATH .. ".gz"))
	gzSame = okGz and plain == text
end
check(gzPresent and gzSame, PATH .. ".gz is there and holds the same meshes")
local ok, data = pcall(serde.decode, "json", text)
check(ok and type(data) == "table" and type(data.roles) == "table", "it reads as JSON with a roles table")
if not ok then
	process.exit(1)
end

local known = {}
for _, r in MeshLibrary.ROLES do
	known[r] = true
end
local unknown, missing = {}, {}
local count = 0
for role in data.roles do
	count += 1
	if not known[role] then
		table.insert(unknown, role)
	end
end
for _, r in MeshLibrary.ROLES do
	if data.roles[r] == nil then
		table.insert(missing, r)
	end
end
check(#unknown == 0, string.format("every role in it (%d) is in MeshLibrary.ROLES", count), table.concat(unknown, ", "))
check(#missing == 0, string.format("every role MeshLibrary.ROLES knows (%d) is in it", #MeshLibrary.ROLES), table.concat(missing, ", "))

local bad, tris, verts, worst, worstRole = {}, 0, 0, 0, ""
for role, e in data.roles do
	local problem = MeshData.check(e)
	if problem then
		table.insert(bad, role .. ": " .. problem)
		continue
	end
	local nv = #e.v // 3
	verts += nv
	local nt = #e.t // 3
	tris += nt
	if nt > worst then
		worst, worstRole = nt, role
	end
	for i = 1, #e.t, 3 do
		local a, b, c = e.t[i], e.t[i + 1], e.t[i + 2]
		if a == b or b == c or a == c then
			table.insert(bad, string.format("%s: triangle %d uses a vertex twice", role, (i + 2) // 3))
			break
		end
	end
	for i = 1, #e.v do
		if math.abs(e.v[i]) > 0.5001 then
			table.insert(bad, string.format("%s: a position (%g) is outside the unit box", role, e.v[i]))
			break
		end
	end
	if e.n then
		for i = 1, #e.n, 3 do
			local l = math.sqrt(e.n[i] ^ 2 + e.n[i + 1] ^ 2 + e.n[i + 2] ^ 2)
			if math.abs(l - 1) > 0.01 then
				table.insert(bad, string.format("%s: normal %d has length %.3f", role, (i + 2) // 3, l))
				break
			end
		end
	end
end
check(#bad == 0, string.format("every entry is sound: %d vertices, %d triangles, every index in range (largest: %s, %d triangles)", verts, tris, worstRole, worst), table.concat(bad, "; ", 1, math.min(#bad, 6)))
-- (the longest sculpted haircuts are written whole and thinned to 3,600 when they are packed:
-- tools/blender/pack_kit.py; what the game loads is the pack)
check(worst <= 5000, "no role mesh has more than 5,000 triangles (Roblox allows 20,000)")

-- arrays and fill on a real entry
local any = data.roles.hand_beast or data.roles.body_head or (next(data.roles) and data.roles[next(data.roles)])
local a = MeshData.arrays(any, { 2, 3, 4 })
local inRange = true
for _, t in a.triangles do
	for _, k in t do
		if k < 1 or k > #a.positions then
			inRange = false
		end
	end
end
check(#a.positions == #any.v // 3 and #a.triangles == #any.t // 3 and inRange and a.normals ~= nil and #a.normals == #a.positions,
	"MeshData.arrays gives 1-based triangles over its positions, a normal for each")
local maxY = 0
for _, p in a.positions do
	maxY = math.max(maxY, math.abs(p[2]))
end
check(math.abs(maxY - 1.5) < 0.01, "MeshData.arrays stretches the unit box by a scale (y 3: up to 1.5)")
local fake = { verts = 0, tris = 0, normals = 0, faceNormals = 0 }
function fake:AddVertex(_p)
	self.verts += 1
	return self.verts
end
function fake:AddNormal(_n)
	self.normals += 1
	return self.normals
end
function fake:AddTriangle(a1, b1, c1)
	assert(a1 >= 1 and a1 <= self.verts and b1 >= 1 and b1 <= self.verts and c1 >= 1 and c1 <= self.verts, "a triangle's vertex id was never made")
	self.tris += 1
	return self.tris
end
function fake:SetFaceNormals(face, ids)
	assert(face >= 1 and face <= self.tris and #ids == 3, "bad face normals")
	self.faceNormals += 1
end
local okFill, made = pcall(MeshData.fill, fake, any)
check(okFill and made == #any.t // 3 and fake.verts == #any.v // 3 and fake.faceNormals == made,
	"MeshData.fill builds every vertex, triangle and corner normal into an EditableMesh" .. (if okFill then "" else ": " .. tostring(made)))

local mb = #text / 1e6
check(mb < 15, string.format("it is %.1f MB (under 15)", mb))

print("")
if failures > 0 then
	print(string.format("%d check(s) failed.", failures))
	process.exit(1)
end
print("The kit's meshes are there as data, sound, and build into an EditableMesh.")
