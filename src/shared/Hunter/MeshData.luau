--[[
	THE MESH KIT AS DATA (BitLeveling): tools/blender/kit.py writes every role mesh it puts in
	tools/blender/out/kit.fbx also as plain numbers, in tools/blender/out/kit_mesh.json (and
	gzipped, kit_mesh.json.gz, what the Studio bridge reads), so Studio can rebuild each one with
	an EditableMesh. A MeshPart made from an in-memory EditableMesh is not saved with a place, so
	each mesh must then be published (AssetService:CreateAssetAsync) and the kit remade from the
	ids: docs/STUDIO_AND_BLENDER.md, "Getting the meshes and textures into the game". The kit is
	a Model named BitLevelingMeshKit of MeshParts named by role (Hunter/MeshLibrary).

	kit_mesh.json = { format = 1, roles = { [role] = entry } }, an entry:
		v   positions, flat (x, y, z, x, y, z...), in the role's unit box ([-0.5, 0.5] each way),
		    Roblox axes: X right, Y up, -Z forward
		n   a normal per vertex, flat, the same order (a flat-shaded role's vertices are already
		    split per triangle, so each corner carries its face's normal)
		t   triangles, flat, 0-based vertex indices, counter-clockwise seen from outside
		bones, w   (the two cloth roles only) bones { name, parent, head, tail } in the unit box,
		    and per vertex { { bone index (0-based), weight }... }
	There are no UVs: the kit's meshes take their part's colour and material.

	Nothing here touches a Roblox global when the module loads: arrays() is pure (plain tables,
	1-based indices), and fill() uses Vector3 and the EditableMesh it is given only when called.

		local MeshData = require(Hunter.MeshData)
		local data = HttpService:JSONDecode(text)                 -- kit_mesh.json
		local a = MeshData.arrays(data.roles.hand_beast)          -- { positions, normals, triangles }
		local em = AssetService:CreateEditableMesh()
		MeshData.fill(em, data.roles.hand_beast)                  -- vertices, triangles, normals
		-- then publish it (AssetService:CreateAssetAsync) and make the kit's MeshPart from the
		-- id, named by its role ("hand_beast"): MeshLibrary finds it by name
]]

local MeshData = {}

export type Entry = { v: { number }, n: { number }?, t: { number }, bones: { any }?, w: { any }? }
export type Arrays = {
	positions: { { number } }, -- { x, y, z } per vertex
	normals: { { number } }?, -- { x, y, z } per vertex (nil if the entry has none)
	triangles: { { number } }, -- { a, b, c }: 1-based indices into positions
}

-- the problems with an entry, or nil if it is sound (counts match, every index in range)
function MeshData.check(entry: Entry): string?
	if type(entry) ~= "table" or type(entry.v) ~= "table" or type(entry.t) ~= "table" then
		return "not a mesh entry"
	end
	local nv = #entry.v
	if nv == 0 or nv % 3 ~= 0 then
		return "positions are not whole (x, y, z)s"
	end
	local verts = nv // 3
	if entry.n and #entry.n ~= nv then
		return "normals don't match the positions"
	end
	if #entry.t == 0 or #entry.t % 3 ~= 0 then
		return "triangles are not whole (a, b, c)s"
	end
	for i, k in entry.t do
		if type(k) ~= "number" or k < 0 or k >= verts or k % 1 ~= 0 then
			return string.format("triangle index %d (%s) is out of range (%d vertices)", i, tostring(k), verts)
		end
	end
	return nil
end

-- one role's entry as plain arrays: positions, normals (if it has them), 1-based triangles.
-- `scale` (a number, or { x, y, z }) stretches the unit box: a part's size, say.
function MeshData.arrays(entry: Entry, scale: (number | { number })?): Arrays
	local sx, sy, sz = 1, 1, 1
	if type(scale) == "number" then
		sx, sy, sz = scale, scale, scale
	elseif type(scale) == "table" then
		sx, sy, sz = scale[1] or 1, scale[2] or 1, scale[3] or 1
	end
	local positions = table.create(#entry.v // 3)
	for i = 1, #entry.v, 3 do
		table.insert(positions, { entry.v[i] * sx, entry.v[i + 1] * sy, entry.v[i + 2] * sz })
	end
	local normals = nil
	if entry.n then
		normals = table.create(#entry.n // 3)
		for i = 1, #entry.n, 3 do
			local x, y, z = entry.n[i] / sx, entry.n[i + 1] / sy, entry.n[i + 2] / sz
			local l = math.sqrt(x * x + y * y + z * z)
			if l > 1e-9 then
				x, y, z = x / l, y / l, z / l
			end
			table.insert(normals, { x, y, z })
		end
	end
	local triangles = table.create(#entry.t // 3)
	for i = 1, #entry.t, 3 do
		table.insert(triangles, { entry.t[i] + 1, entry.t[i + 1] + 1, entry.t[i + 2] + 1 })
	end
	return { positions = positions, normals = normals, triangles = triangles }
end

-- build the entry into an EditableMesh (Studio: AssetService:CreateEditableMesh()). Vertices,
-- triangles, and each triangle's corner normals where the mesh API has them. Returns the number
-- of triangles made. `flip` reverses the winding (if a build ever shows its inside).
function MeshData.fill(em: any, entry: Entry, scale: (number | { number })?, flip: boolean?): number
	local a = MeshData.arrays(entry, scale)
	local ids = table.create(#a.positions)
	for i, p in a.positions do
		ids[i] = em:AddVertex(Vector3.new(p[1], p[2], p[3]))
	end
	local normalIds = nil
	if a.normals then
		local ok = pcall(function()
			normalIds = table.create(#a.normals)
			for i, n in a.normals do
				normalIds[i] = em:AddNormal(Vector3.new(n[1], n[2], n[3]))
			end
		end)
		if not ok then
			normalIds = nil
		end
	end
	local made = 0
	for _, tri in a.triangles do
		local i1, i2, i3 = tri[1], tri[2], tri[3]
		if flip then
			i2, i3 = i3, i2
		end
		local face = em:AddTriangle(ids[i1], ids[i2], ids[i3])
		made += 1
		if normalIds then
			pcall(function()
				em:SetFaceNormals(face, { normalIds[i1], normalIds[i2], normalIds[i3] })
			end)
		end
	end
	return made
end

return MeshData
