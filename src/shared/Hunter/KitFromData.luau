--[[
	THE KITS, BUILT ON EACH CLIENT FROM THE DATA THE PLACE CARRIES (BitLeveling). Nothing is
	uploaded and nobody imports anything: tools/blender/pack_kit.py packs every Blender mesh into
	Hunter/KitPack, and at start each client unpacks them (Hunter/KitCodec) and builds each into an
	EditableMesh, then a MeshPart (AssetService:CreateMeshPartAsync), named by its role, in a kit
	of its own that it hands to Hunter/MeshLibrary (the characters, monsters, weapons and gear) and
	Hunter/WorldKit (the city and the dungeons). client/KitDresser dresses what's in the world.

	A FEW AT A TIME, WHAT SHOWS FIRST, FIRST. It builds for a few milliseconds a frame (BUDGET),
	and a few MeshParts are being made at once (AT_ONCE), in the index's order: the body, shoes and
	hair (tier 1: the kit is handed over once they're done), then clothes, gear and weapons (2),
	creatures and bosses (3), then the world (4, handed over when it's all built). While a kit is
	being built, a part whose mesh is still to come waits for it (MeshLibrary.coming); each tier
	done, KitDresser dresses everything again.

	WHEN IT CAN'T, EVERYTHING STAYS PARTS (as it always could), and nothing errors:
	  - the experience doesn't allow EditableMesh (Game Settings > Security, "Allow Mesh / Image
	    APIs", off) or the device can't: the first CreateEditableMesh fails, and nothing is built
	  - the device's memory budget for editable meshes runs out (CreateEditableMesh gives nil):
	    it asks again for some seconds (Hunter/MeshTry); then what's built stays, and the rest
	    are tried again every so often (REFILL), as are single meshes that failed
	  - MeshParts can't be made from them (the first few all fail): the build stops
	A slow device just takes longer: the parts show until their meshes arrive.

	A PUBLISHED KIT WINS. If ReplicatedStorage has the kit (the plugin's "Register mesh kit", or
	the server made it from Hunter/MeshIds or MeshAssets), it's used and nothing is built here; if
	ids are listed (so the server will make it), the client waits a while for it (WAIT) first. One
	arriving later takes over (setKit(nil): MeshLibrary finds it), and the build stops.

		KitFromData.start()                 -- client: build both kits (once; returns at once)
		KitFromData.state(kitName)          -- "idle", "waiting", "building", "ready", "published", "failed", "none"
		KitFromData.source()                -- "data" (built here), "published", or nil (parts)
		KitFromData.why(kitName)            -- why it fell back to parts, or nil
		KitFromData.progress(kitName)       -- built, failed, total
		KitFromData.onChange(fn)            -- fn(kitName, what): "tier1".."tier4", "ready", "published", "failed", "arms"
		KitFromData.build(kitName, opts?)   -- the build itself -> kit (Model) or nil, report (tests: opts)
		KitFromData.fill(em, mesh, entry)   -- one unpacked mesh into an EditableMesh -> triangles
]]

local KitCodec = require(script.Parent:WaitForChild("KitCodec"))
local MeshTry = require(script.Parent:WaitForChild("MeshTry"))
local Purse = require(script.Parent:WaitForChild("FramePurse"))

local KitFromData = {}

KitFromData.KITS = { kit = "BitLevelingMeshKit", world = "BitLevelingWorldKit" }
KitFromData.BUDGET = 0.004 -- seconds of building a frame
KitFromData.AT_ONCE = 3 -- MeshParts being made at once
KitFromData.WAIT = 12 -- seconds to wait for a kit the server is making from ids
KitFromData.GIVE_UP = 3 -- the first this many MeshParts all failing stops the build
KitFromData.FIRST_TIER = 1 -- the character kit is handed over once this tier is built

local PART_OPTS: { [string]: any } = {}
local function partOpts(kitName: string): any
	if PART_OPTS[kitName] == nil then
		PART_OPTS[kitName] = {}
		pcall(function()
			-- (the world's are only laid near the camera and are a few hundred triangles each: drawn as they
			-- are. The engine's own thinning drops a building's loose blocks: gaps in its walls)
			PART_OPTS[kitName] = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = if kitName == "world" then Enum.RenderFidelity.Precise else Enum.RenderFidelity.Automatic }
		end)
	end
	return PART_OPTS[kitName]
end

-- ── one mesh into an EditableMesh ─────────────────────────────────────────────
-- vertices; each corner's normal; UVs (the world's: worked out again from the box projection
-- world.py gave them, or carried); a skinned cloth's bones and weights. With the batch calls
-- (EditableMesh:BatchAdd, BatchSetFaceAttributes) each of those is one call; without them, one a
-- vertex and one a face. Optional parts that fail are left out (the mesh still draws: a normal
-- left out is worked out by the engine, a UV is 0, 0). -> the triangles made
local function batchCalls(em: any): any
	local ok, E = pcall(function()
		if em.BatchAdd == nil or em.BatchSetFaceAttributes == nil then
			return nil
		end
		local attr = Enum.MeshAttribute
		-- (each one the batch calls take must be there)
		if attr.Vertex == nil or attr.Face == nil or attr.Normal == nil or attr.UV == nil then
			return nil
		end
		return attr
	end)
	return if ok and E then E else nil
end

-- (rest: called between its steps and every few hundred corners, so a big mesh is spread over frames)
function KitFromData.fill(em: any, mesh: KitCodec.Mesh, entry: any?, rest: (() -> ())?): number
	local function breathe(i: number)
		if rest and i % 400 == 0 then
			rest()
		end
	end
	local nv, nt = mesh.nv, mesh.nt
	local pos, nrm = KitCodec.position, KitCodec.normal
	local V3 = Vector3.new
	local E = batchCalls(em)
	-- (a weapon's mesh is built at its size in studs: the engine then has nothing to stretch)
	local scale = mesh.scale
	if scale then
		local sx, sy, sz = scale[1], scale[2], scale[3]
		local unit = pos
		pos = function(m, i)
			local x, y, z = unit(m, i)
			return x * sx, y * sy, z * sz
		end
	end
	-- the vertices
	local vids
	if E then
		local positions = table.create(nv)
		for i = 0, nv - 1 do
			positions[i + 1] = V3(pos(mesh, i))
			breathe(i + 1)
		end
		vids = em:BatchAdd(E.Vertex, positions)
	else
		vids = table.create(nv)
		for i = 0, nv - 1 do
			vids[i + 1] = em:AddVertex(V3(pos(mesh, i)))
			breathe(i + 1)
		end
	end
	-- the triangles (one with no area is left out)
	local tb = KitCodec.triangles(mesh)
	local readu32 = buffer.readu32
	local corners = table.create(nt * 3) -- (0-based vertex indices of each face's corners)
	local made = 0
	local source = table.create(nt) -- (which packed triangle each face is: its painted colour)
	for t = 0, nt - 1 do
		local a, b, c = readu32(tb, t * 12), readu32(tb, t * 12 + 4), readu32(tb, t * 12 + 8)
		if a ~= b and b ~= c and a ~= c then
			made += 1
			source[made] = t
			corners[made * 3 - 2], corners[made * 3 - 1], corners[made * 3] = a, b, c
			breathe(made)
		end
	end
	local faces
	if E then
		local list = table.create(made)
		for k = 1, made do
			list[k] = { vids[corners[k * 3 - 2] + 1], vids[corners[k * 3 - 1] + 1], vids[corners[k * 3] + 1] }
			breathe(k)
		end
		faces = em:BatchAdd(E.Face, list)
	else
		faces = table.create(made)
		for k = 1, made do
			faces[k] = em:AddTriangle(vids[corners[k * 3 - 2] + 1], vids[corners[k * 3 - 1] + 1], vids[corners[k * 3] + 1])
			breathe(k)
		end
	end
	-- per-corner attributes: ids (one a vertex, or made as asked) set on every face
	local function setCorners(ids: { number })
		local triples = table.create(made)
		for k = 1, made do
			triples[k] = { ids[corners[k * 3 - 2] + 1], ids[corners[k * 3 - 1] + 1], ids[corners[k * 3] + 1] }
		end
		em:BatchSetFaceAttributes(faces, triples)
	end
	-- one id for all three corners of a face (a flat face's normal, its painted colour)
	local function setFaces(ids: { number }, one: string)
		if E then
			local triples = table.create(made)
			for k = 1, made do
				local id = ids[k]
				triples[k] = { id, id, id }
				breathe(k)
			end
			em:BatchSetFaceAttributes(faces, triples)
		else
			for k = 1, made do
				local id = ids[k]
				em[one](em, faces[k], { id, id, id })
				breathe(k)
			end
		end
	end
	local flat = bit32.band(mesh.flags, KitCodec.FLAG_FLAT) ~= 0
	if flat then
		-- a faceted mesh: each face lights by its own normal
		pcall(function()
			local normals = table.create(made)
			for k = 1, made do
				normals[k] = V3(KitCodec.faceNormal(mesh, corners[k * 3 - 2], corners[k * 3 - 1], corners[k * 3]))
				breathe(k)
			end
			local nids
			if E then
				nids = em:BatchAdd(E.Normal, normals)
			else
				nids = table.create(made)
				for k = 1, made do
					nids[k] = em:AddNormal(normals[k])
					breathe(k)
				end
			end
			setFaces(nids, "SetFaceNormals")
		end)
	end
	-- a painted mesh: each face one of its few tones, over the MeshPart's own colour
	if bit32.band(mesh.flags, KitCodec.FLAG_PAINT) ~= 0 then
		pcall(function()
			local colours, which = KitCodec.paint(mesh)
			if not (colours and which) then
				return
			end
			local cids = table.create(#colours)
			for i, c in colours do
				cids[i] = em:AddColor(Color3.fromRGB(c[1], c[2], c[3]), 1)
			end
			local ids = table.create(made)
			for k = 1, made do
				ids[k] = cids[buffer.readu8(which, source[k]) + 1]
			end
			setFaces(ids, "SetFaceColors")
		end)
	end
	-- the normals: one a vertex (the packer split a vertex where its normal turns)
	if not flat then
	pcall(function()
		local normals = table.create(nv)
		for i = 0, nv - 1 do
			normals[i + 1] = V3(nrm(mesh, i))
		end
		local nids
		if E then
			nids = em:BatchAdd(E.Normal, normals)
			setCorners(nids)
		else
			nids = table.create(nv)
			for i = 1, nv do
				nids[i] = em:AddNormal(normals[i])
			end
			for k = 1, made do
				em:SetFaceNormals(faces[k], { nids[corners[k * 3 - 2] + 1], nids[corners[k * 3 - 1] + 1], nids[corners[k * 3] + 1] })
			end
		end
	end)
	end
	-- the paint: a colour for each vertex, which multiplies the part's (one id for each colour)
	local flags = mesh.flags
	if bit32.band(flags, KitCodec.FLAG_COLORS) ~= 0 then
		pcall(function()
			local seen: { [string]: number } = {}
			local cids = table.create(nv)
			for i = 0, nv - 1 do
				local r, g, b = KitCodec.color(mesh, i)
				local key = r .. "," .. g .. "," .. b
				local id = seen[key]
				if not id then
					id = em:AddColor(Color3.new(r, g, b), 1)
					seen[key] = id
				end
				cids[i + 1] = id
			end
			for k = 1, made do
				em:SetFaceColors(faces[k], { cids[corners[k * 3 - 2] + 1], cids[corners[k * 3 - 1] + 1], cids[corners[k * 3] + 1] })
			end
		end)
	end
	-- the UVs
	local V2 = Vector2.new
	if bit32.band(flags, KitCodec.FLAG_UV) ~= 0 then
		pcall(function()
			local uvs = table.create(nv)
			for i = 0, nv - 1 do
				uvs[i + 1] = V2(KitCodec.storedUV(mesh, i))
			end
			if E then
				setCorners(em:BatchAdd(E.UV, uvs))
			else
				local uids = table.create(nv)
				for i = 1, nv do
					uids[i] = em:AddUV(uvs[i])
				end
				for k = 1, made do
					em:SetFaceUVs(faces[k], { uids[corners[k * 3 - 2] + 1], uids[corners[k * 3 - 1] + 1], uids[corners[k * 3] + 1] })
				end
			end
		end)
	elseif bit32.band(flags, KitCodec.FLAG_PROJECTED) ~= 0 then
		pcall(function()
			-- (a vertex has a UV for each way a face round it is projected: one for each it's used with)
			local slot: { [number]: number } = {}
			local uvs = {}
			local axes = table.create(made)
			local cornerSlots = table.create(made * 3)
			for k = 1, made do
				local a, b, c = corners[k * 3 - 2], corners[k * 3 - 1], corners[k * 3]
				local axis = KitCodec.faceAxis(mesh, a, b, c)
				axes[k] = axis
				for j, v in { a, b, c } do
					local key = axis * nv + v
					local at = slot[key]
					if at == nil then
						table.insert(uvs, V2(KitCodec.uv(mesh, v, axis)))
						at = #uvs
						slot[key] = at
					end
					cornerSlots[k * 3 - 3 + j] = at
				end
			end
			local uids
			if E then
				uids = em:BatchAdd(E.UV, uvs)
				local triples = table.create(made)
				for k = 1, made do
					triples[k] = { uids[cornerSlots[k * 3 - 2]], uids[cornerSlots[k * 3 - 1]], uids[cornerSlots[k * 3]] }
				end
				em:BatchSetFaceAttributes(faces, triples)
			else
				uids = table.create(#uvs)
				for i, uv in uvs do
					uids[i] = em:AddUV(uv)
				end
				for k = 1, made do
					em:SetFaceUVs(faces[k], { uids[cornerSlots[k * 3 - 2]], uids[cornerSlots[k * 3 - 1]], uids[cornerSlots[k * 3]] })
				end
			end
		end)
	end
	-- a skinned cloth's bones (their places in the unit box, the mesh's own space) and each
	-- vertex's two weights
	local bones = entry and entry.bones
	if type(bones) == "table" and #bones > 0 and bit32.band(flags, KitCodec.FLAG_BONES) ~= 0 then
		pcall(function()
			local bids = table.create(#bones)
			for i, b in bones do
				local props: any = { Name = b[1], CFrame = CFrame.new(b[3], b[4], b[5]) }
				if b[2] > 0 then
					props.ParentId = bids[b[2]]
				end
				bids[i] = em:AddBone(props)
			end
			for i = 0, nv - 1 do
				local b1, w1, b2, w2 = KitCodec.weights(mesh, i)
				if w2 > 0 and bids[b2] then
					em:SetVertexBones(vids[i + 1], { bids[b1], bids[b2] })
					em:SetVertexBoneWeights(vids[i + 1], { w1, w2 })
				elseif bids[b1] then
					em:SetVertexBones(vids[i + 1], { bids[b1] })
					em:SetVertexBoneWeights(vids[i + 1], { 1 })
				end
			end
		end)
	end
	return made
end

-- a skinned cloth's Bone instances in its MeshPart (its bones' heads, in the part's size):
-- ClothPhysics swings them, MeshLibrary.fitBones moves them with the part's size
local function addBones(part: any, bones: { any })
	local size = part.Size
	local made = {}
	for i, b in bones do
		local parent = b[2]
		local head = Vector3.new(b[3] * size.X, b[4] * size.Y, b[5] * size.Z)
		local bone = Instance.new("Bone")
		bone.Name = b[1]
		if parent > 0 and made[parent] then
			local ph = bones[parent]
			bone.CFrame = CFrame.new(head - Vector3.new(ph[3] * size.X, ph[4] * size.Y, ph[5] * size.Z))
			bone.Parent = made[parent]
		else
			bone.CFrame = CFrame.new(head)
			bone.Parent = part
		end
		made[i] = bone
	end
end
KitFromData.addBones = addBones -- (the Studio plugin bakes the published cloth meshes the same way)

-- ── a kit ───────────────────────────────────────────────────────────────────
--[[ opts (all optional; the tests hand them in):
	assets      AssetService (CreateEditableMesh, CreateMeshPartAsync, CreateDataModelContentAsync)
	content     fn(em) -> the Content a MeshPart is made from (Content.fromObject)
	wait        fn() yields a frame (task.wait)
	spawn       fn(f) runs f, which may yield (task.spawn)
	clock       fn() -> seconds (os.clock)
	entries     the meshes to build (KitCodec.entries(kitName))
	stop        fn() -> true to stop (a published kit has come)
	healthy     fn() -> ok, why: false stops the build (the client's memory is high, safe mode)
	urgent      fn() -> a mesh name to build next, or nil (what's on screen and near goes first)
	onPart      fn(name, part, entry)       each MeshPart made
	onTier      fn(tier)                    every mesh of a tier made (or failed)
	opaque      false: never turn a mesh into opaque content (keep every EditableMesh)
	keepTris    the most triangles kept alive in EditableMeshes (when they can't be let go)
	kept        { tris } shared by builds, counting what's kept alive across them
	budgetFn    fn() -> the budget a frame now (two builds side by side share one)
	budget, atOnce
   report: { made, failed, total, tris, why?, failures = { [name] = why }, meshes = { em... },
             freed (EditableMeshes let go once their MeshPart was made from opaque content),
             kept (alive: their MeshPart draws them), keptTris, shared (identical meshes made once),
             opaque (true/false: whether opaque content worked here; nil: never tried) } ]]

-- Roblox's docs (EditableMesh, "Memory limits"): editable meshes have a strict client budget; one
-- that no longer changes can be made opaque content with AssetService:CreateDataModelContentAsync,
-- used in its place, and the EditableMesh destroyed to give its memory back. A MeshPart made
-- from that content keeps the geometry, so only AT_ONCE editable meshes are alive at a time.
-- Where that isn't there (an older engine, the storage budget spent) the MeshPart is made from
-- the EditableMesh itself, which then stays alive (report.meshes), up to keepTris triangles.
KitFromData.KEEP_TRIS = 300000 -- (PC; a phone keeps 110,000: start sets it)
local function opaqueOf(assets: any, content: any): any
	local ok, a, b = pcall(function()
		return assets:CreateDataModelContentAsync(content)
	end)
	if not ok then
		return nil, tostring(a)
	end
	-- (a CreateContentResult and the Content; a plain Content from a stand-in)
	local result, made = a, b
	if made == nil and typeof(a) ~= "EnumItem" then
		made, result = a, nil
	end
	local good = result == nil
	if not good then
		local okE, success = pcall(function()
			return Enum.CreateContentResult.Success
		end)
		good = (okE and result == success) or tostring(result) == "Enum.CreateContentResult.Success" or result == true
	end
	if good and made ~= nil then
		return made, nil
	end
	return nil, "CreateDataModelContentAsync: " .. tostring(result)
end

function KitFromData.build(kitName: string, opts: any?): (any, any)
	opts = opts or {}
	local report = { made = 0, failed = 0, total = 0, tris = 0, why = nil :: string?, failures = {}, meshes = {}, meshOf = {}, freed = 0, kept = 0, keptTris = 0, shared = 0, opaque = nil :: boolean? }
	local entries = opts.entries or KitCodec.entries(kitName)
	if kitName == "kit" and not opts.entries then
		local first, rest = {}, {}
		for _, e in entries do
			local name = e[1]
			local core = e[7] == 1 or e[2] == "Tailor" or (e[7] == 3 and
				(e[2] == "Kit04" or name:match("^leg") or name:match("^arm") or name:match("^head_")
				or name:match("^torso_") or name:match("^body_") or name:match("^wing") or name:match("^tail")
				or name == "paw" or name == "claw" or name == "fang" or name == "jaw_beast"))
			table.insert(if core then first else rest, e)
		end
		for _, e in rest do table.insert(first, e) end
		entries = first
	end
	report.total = #entries
	if #entries == 0 then
		report.why = "the place carries no " .. kitName .. " data (Hunter/KitPack)"
		return nil, report
	end
	local assets = opts.assets or game:GetService("AssetService")
	local content = opts.content or function(em)
		return Content.fromObject(em)
	end
	local wait = opts.wait or task.wait
	local spawn = opts.spawn or task.spawn
	local clock = opts.clock or os.clock
	local budget = opts.budget or KitFromData.BUDGET
	local atOnce = opts.atOnce or KitFromData.AT_ONCE
	local keepTris = opts.keepTris or KitFromData.KEEP_TRIS
	local useOpaque = opts.opaque ~= false
	local kit = Instance.new("Model")
	kit.Name = KitFromData.KITS[kitName] or kitName
	kit:SetAttribute("FromData", true)

	-- each tier's count, to say when one is done
	local tierLeft: { [number]: number } = {}
	local tierOf: { [string]: number } = {}
	local byName: { [string]: any } = {}
	for _, e in entries do
		local tier = e[7] or 0
		tierOf[e[1]] = tier
		tierLeft[tier] = (tierLeft[tier] or 0) + 1
		byName[e[1]] = e
	end
	local function finished(entry: any)
		local tier = tierOf[entry[1]]
		tierLeft[tier] -= 1
		if tierLeft[tier] == 0 and opts.onTier then
			-- (a tier is done once every tier before it is)
			local earlier = 0
			for t, left in tierLeft do
				if t < tier and left > 0 then
					earlier += left
				end
			end
			if earlier == 0 then
				pcall(opts.onTier, tier)
				-- (and any later one that finished first)
				local ts = {}
				for t in tierLeft do
					table.insert(ts, t)
				end
				table.sort(ts)
				for _, t in ts do
					if t > tier then
						if tierLeft[t] == 0 then
							pcall(opts.onTier, t)
						else
							break
						end
					end
				end
			end
		end
	end

	-- identical meshes (the same packed data under two names: a car's trims, lamps and tails) are
	-- built once and the MeshPart copied for the others
	local copiesOf: { [string]: { any } } = {}
	local copyOf: { [string]: string } = {}
	do
		local first: { [string]: string } = {}
		for _, e in entries do
			local ok, text = pcall(KitCodec.text, e)
			if ok and type(text) == "string" and type(e.bones) ~= "table" then
				local f = first[text]
				if f then
					copyOf[e[1]] = f
					copiesOf[f] = copiesOf[f] or {}
					table.insert(copiesOf[f], e)
				else
					first[text] = e[1]
				end
			end
		end
	end

	local running = 0
	local tried, okParts = 0, 0
	-- (opaque content is given up after three misses in a row with none that worked between: one
	-- miss while a player joins isn't the engine saying no)
	local misses = 0
	local function missed(why: string?)
		misses += 1
		report.opaqueWhy = why
		if misses >= 3 then
			report.opaque = false
		end
	end
	local stopped = false
	local frameStart = clock()
	-- (inside one mesh too: a big one takes several frames' share)
	local function rest()
		-- (what is built at the same time shares one frame: Hunter/FramePurse)
		if clock() - frameStart > (if opts.clock then budget else Purse.share(opts.who or kitName, if opts.budgetFn then opts.budgetFn() else budget)) then
			wait()
			frameStart = clock()
		end
	end
	local done: { [string]: boolean } = {}
	local function fail(entry: any, why: string)
		report.failed += 1
		report.failures[entry[1]] = why
	end
	local function place(entry: any, part: any, tris: number)
		MeshTry.both(part)
		part.Name = entry[1]
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part:SetAttribute("KitData", true)
		if type(entry.bones) == "table" and #entry.bones > 0 then
			pcall(addBones, part, entry.bones)
		end
		part.Parent = kit
		report.made += 1
		report.tris += tris
		if opts.onPart then
			pcall(opts.onPart, entry[1], part, entry)
		end
	end
	local function makePart(entry: any, em: any, mesh: any)
		local part, err = nil, nil
		-- opaque content first: the EditableMesh can go once its MeshPart is made
		if useOpaque and report.opaque ~= false then
			local opaque, why = opaqueOf(assets, content(em))
			if opaque ~= nil then
				local ok, p = pcall(function()
					return assets:CreateMeshPartAsync(opaque, partOpts(kitName))
				end)
				if ok and p then
					part = p
					misses = 0
					report.opaque = true
					report.freed += 1
					pcall(function()
						em:Destroy()
					end)
				else
					err = tostring(p)
					missed("a MeshPart from opaque content: " .. tostring(p))
				end
			else
				missed(why)
			end
		end
		if part == nil then
			-- from the EditableMesh itself, which the MeshPart then draws (kept alive)
			local ok, p = nil, nil
			for try = 1, 3 do
				ok, p = pcall(function()
					return assets:CreateMeshPartAsync(content(em), partOpts(kitName))
				end)
				if (ok and p) or okParts == 0 then
					break
				end
				-- (others were made: this one is worth a second try)
				for _ = 1, 15 * try do
					wait()
				end
			end
			if ok and p then
				part = p
				table.insert(report.meshes, em)
				report.meshOf[entry[1]] = em
				report.kept += 1
				report.keptTris += mesh.nt
				if opts.kept then
					opts.kept.tris += mesh.nt
				end
			else
				err = tostring(p)
				pcall(function()
					em:Destroy()
				end)
			end
		end
		tried += 1
		if part then
			okParts += 1
			place(entry, part, mesh.nt)
			-- (and the same mesh under its other names)
			for _, c in copiesOf[entry[1]] or {} do
				if not done[c[1]] then
					done[c[1]] = true
					local okC, copy = pcall(function()
						return part:Clone()
					end)
					if okC and copy then
						for _, b in copy:GetChildren() do
							b:Destroy()
						end
						report.shared += 1
						place(c, copy, 0)
					else
						fail(c, "couldn't copy " .. entry[1] .. "'s MeshPart: " .. tostring(copy))
					end
					finished(c)
				end
			end
		else
			fail(entry, "couldn't make its MeshPart: " .. tostring(err))
			for _, c in copiesOf[entry[1]] or {} do
				if not done[c[1]] then
					done[c[1]] = true
					fail(c, "its twin " .. entry[1] .. " failed")
					finished(c)
				end
			end
			if okParts == 0 and tried >= KitFromData.GIVE_UP then
				stopped = true
				report.why = report.why or ("MeshParts can't be made from editable meshes here: " .. tostring(err))
			end
		end
		finished(entry)
		running -= 1
	end

	-- the next to build: an urgent one (on screen, near), else the next in the index's order
	local at = 1
	local function nextEntry(): any
		if opts.urgent then
			for _ = 1, 8 do
				local ok, name = pcall(opts.urgent)
				if not ok or name == nil then
					break
				end
				local e = byName[name]
				local first = e and copyOf[name]
				if first then
					e = byName[first]
				end
				if e and not done[e[1]] then
					return e
				end
			end
		end
		while at <= #entries do
			local e = entries[at]
			at += 1
			if not done[e[1]] and not copyOf[e[1]] then
				return e
			end
		end
		return nil
	end

	while true do
		local entry = nextEntry()
		if entry == nil then
			break
		end
		done[entry[1]] = true
		local why = nil
		if not stopped and opts.stop and opts.stop() then
			stopped = true
		end
		if not stopped and opts.healthy then
			local okH, fine, msg = pcall(opts.healthy)
			if okH and fine == false then
				stopped = true
				why = tostring(msg or "the client's memory is high")
				report.why = report.why or why
			end
		end
		if stopped then
			fail(entry, why or report.why or "stopped")
			finished(entry)
			for _, c in copiesOf[entry[1]] or {} do
				if not done[c[1]] then
					done[c[1]] = true
					fail(c, "stopped")
					finished(c)
				end
			end
			continue
		end
		rest()
		while running >= atOnce do
			wait()
			frameStart = clock()
		end
		local okMesh, mesh = pcall(KitCodec.load, entry, rest)
		if not okMesh then
			fail(entry, "its data didn't unpack: " .. tostring(mesh))
			finished(entry)
			continue
		end
		if report.opaque == false and (if opts.kept then opts.kept.tris else report.keptTris) + mesh.nt > keepTris then
			-- (each one kept alive costs the device's editable budget: past the measured cap, the
			-- rest stay parts rather than run it dry)
			stopped = true
			report.why = string.format("%d triangles are kept in editable meshes (the cap; opaque content isn't available here: %s)", report.keptTris, tostring(report.opaqueWhy))
			fail(entry, report.why :: string)
			finished(entry)
			continue
		end
		local em, no, msg = MeshTry.make(function()
			return assets:CreateEditableMesh()
		end, { wait = wait, worked = okParts > 0 or opts.worked, tries = opts.tries })
		frameStart = clock()
		if em == nil then
			-- not allowed here (the first one), or the device's budget for them is spent and stayed
			-- spent: the rest stay parts for now
			stopped = true
			report.refused = no == "refused"
			KitFromData.notAllowed = KitFromData.notAllowed or no == "refused" -- (client/UI/MeshNotice says it on the screen)
			report.short = no == "short"
			report.why = if no == "refused"
				then "EditableMesh isn't allowed here (Game Settings > Security: Allow Mesh / Image APIs): " .. tostring(msg)
				else "the device's memory budget for editable meshes ran out after " .. report.made .. " meshes"
			fail(entry, report.why :: string)
			finished(entry)
			continue
		end
		local okFill, err = pcall(KitFromData.fill, em, mesh, entry, rest)
		if not okFill then
			pcall(function()
				em:Destroy()
			end)
			fail(entry, "couldn't build it: " .. tostring(err))
			finished(entry)
			continue
		end
		running += 1
		spawn(makePart, entry, em, mesh)
	end
	while running > 0 do
		wait()
	end
	-- (any copy whose twin never came: counted, so every tier ends)
	for _, e in entries do
		if not done[e[1]] then
			done[e[1]] = true
			fail(e, "stopped")
			finished(e)
		end
	end
	report.stopped = stopped
	if not (entries[1] and entries[1].make) then
		KitCodec.forget()
	end
	if report.made == 0 then
		kit:Destroy()
		report.why = report.why or "no mesh could be built"
		return nil, report
	end
	return kit, report
end

-- ── at start, on the client ─────────────────────────────────────────────────
local states = { kit = "idle", world = "idle" }
local reasons: { [string]: string? } = {}
local counts = { kit = { 0, 0, 0 }, world = { 0, 0, 0 } }
local listeners: { (string, string) -> () } = {}
local built: { [string]: any } = {}
local started = false

function KitFromData.state(kitName: string): string
	return states[kitName] or "none"
end
function KitFromData.why(kitName: string): string?
	return reasons[kitName]
end
function KitFromData.progress(kitName: string): (number, number, number)
	local c = counts[kitName] or { 0, 0, 0 }
	return c[1], c[2], c[3]
end
function KitFromData.source(): string?
	if states.kit == "published" then
		return "published"
	elseif states.kit == "ready" or states.kit == "building" then
		return "data"
	end
	return nil
end
function KitFromData.onChange(fn: (string, string) -> ())
	table.insert(listeners, fn)
end
local function emit(kitName: string, what: string)
	for _, fn in listeners do
		task.spawn(function()
			local ok, err = pcall(fn, kitName, what)
			if not ok then
				warn("[BitLeveling] kit listener: " .. tostring(err))
			end
		end)
	end
end

-- (the kit the client finds in ReplicatedStorage, and whether one is coming from published ids)
local function published(kitName: string): Instance?
	local rs = game:GetService("ReplicatedStorage")
	local k = rs:FindFirstChild(KitFromData.KITS[kitName])
	return if k and not k:GetAttribute("FromData") then k else nil
end
local function listed(kitName: string): boolean
	local hunter = script.Parent
	local ok, any = pcall(function()
		local ids = require(hunter:FindFirstChild("MeshIds") :: any)
		if type(ids) == "table" and type(ids[kitName]) == "table" and next(ids[kitName]) ~= nil then
			return true
		end
		local assets = require(hunter:FindFirstChild("MeshAssets") :: any)
		return type(assets) == "table" and (tonumber(assets[kitName]) or 0) > 0
	end)
	return ok and any == true
end

local function hand(kitName: string, kit: any)
	local Lib = if kitName == "kit" then require(script.Parent:WaitForChild("MeshLibrary")) else require(script.Parent:WaitForChild("WorldKit"))
	Lib.setKit(kit)
	if kitName == "world" and kit then
		pcall(Lib.refresh)
	end
end

-- what's wanted now (on screen, near the camera): built ahead of the index's order
local asked: { [string]: { string } } = { kit = {}, world = {} }
local askedSet: { [string]: { [string]: boolean } } = { kit = {}, world = {} }
function KitFromData.ask(kitName: string, name: string)
	local set = askedSet[kitName]
	if set and not set[name] and states[kitName] == "building" then
		set[name] = true
		table.insert(asked[kitName], name)
	end
end
local function nextAsked(kitName: string): string?
	local q = asked[kitName]
	if q and #q > 0 then
		return table.remove(q, 1)
	end
	return nil
end

-- stop building (client/KitDresser's safe mode): what's built stays, the rest stay parts
local halted: string? = nil
function KitFromData.halt(reason: string?) -- (nil: there is room again)
	halted = reason
end

local function log(line: string)
	print("[BitLeveling] kit: " .. line)
end

-- the client's memory, to stop before it's too much (the play-test: "walk the city crashes")
-- (all of the client's memory: the city, its textures and sounds are in it, so it's far above what
-- the kits take themselves. 900 stopped the weapons for good on a PC that had just loaded the city)
KitFromData.MEM_GROWTH = 2600 -- MB the client may grow by while the kits build
local memBase: number? = nil
local function memNow(): number?
	local ok, mb = pcall(function()
		return game:GetService("Stats"):GetTotalMemoryUsageMb()
	end)
	return if ok and type(mb) == "number" then mb else nil
end
local checks = 0
local function healthy(): (boolean, string?)
	if halted then
		return false, "stopped: " .. halted
	end
	checks += 1
	if checks % 16 == 0 and memBase then
		local now = memNow()
		if now and now - memBase > KitFromData.MEM_GROWTH then
			return false, string.format("the client's memory grew %d MB while building (to %d MB)", now - memBase, now)
		end
	end
	return true, nil
end

local extraKept = { tris = 0 } -- (the monsters')
local kept = { tris = 0 } -- (both kits' triangles kept alive in EditableMeshes)
local shares = { kit = 1, world = 0.5 } -- (each build's share of the budget a frame)

-- THE WEAPONS, AS THEY'RE SEEN (Hunter/WeaponPack, about three thousand small meshes: nobody needs
-- them all). MeshLibrary asks for a weapon's meshes when it dresses that weapon; they're built a
-- few at a time, apart from the character kit (with a published kit too: it hasn't these), your own
-- first, and what was waiting for them is dressed again ("arms" to onChange). Until then, and if
-- they can't be, the weapon's plain blocks show.
-- WHAT IT COSTS: at most ARMS_BUDGET of a frame, a big mesh spread over several; and at most
-- ARMS_TRIS triangles kept, the ones no one has worn for longest let go first (built again if seen).
KitFromData.ARMS_BUDGET = 0.0025 -- seconds a frame
KitFromData.ARMS_TRIS = 180000 -- (PC: over a hundred weapons; a phone 60,000: start sets it)
local armsQueue: { string } = {}
local armsAsked: { [string]: boolean } = {}
local armsHeld: { [string]: any } = {} -- mesh name -> { tris, em? }
local armsKept = { tris = 0 }
local armsBusy, armsOff = false, false
local armsFails: { [string]: number } = {}
local armsFirst: { [string]: boolean } = {} -- (asked for by your own weapon or a menu)
KitFromData.ARMS_OVER = 1.5 -- (those may go this far over ARMS_TRIS: never a block in your own hand)
KitFromData.ARMS_TRIES = 6 -- (a weapon's mesh is asked for this often before it waits to be asked again)
KitFromData.armsMade, KitFromData.armsTris, KitFromData.armsDropped, KitFromData.armsAgain, KitFromData.armsShort = 0, 0, 0, 0, 0
-- (safe mode stops the city's meshes, not the weapons: they're few, and counted. It keeps fewer)
local function armsCap(first: boolean?): number
	return KitFromData.ARMS_TRIS * (if halted then 0.5 else 1) * (if first then KitFromData.ARMS_OVER else 1)
end
local function always(): (boolean, string?)
	return true, nil
end
function KitFromData.arms(): boolean
	return (not armsOff or KitFromData.solid) and next(KitCodec.arms()) ~= nil
end
-- Roblox said no to meshes in this place: everything is drawn with its own shapes instead (Hunter/SolidKit)
KitFromData.solid = false
local function useSolids()
	if KitFromData.solid or not KitFromData.notAllowed then
		return
	end
	local ok, err = pcall(function()
		(require(script.Parent:WaitForChild("SolidKit")) :: any).start()
	end)
	KitFromData.solid = ok
	if ok then
		log("no meshes may be built here (Game Settings > Security > Allow Mesh / Image APIs): weapons, monsters, the city and the dungeons are drawn with plain shapes fitted to them")
	else
		warn("[BitLeveling] kit: the plain shapes didn't start: " .. tostring(err))
	end
end
KitFromData.useSolids = useSolids
-- let go of what no one wears, the longest unworn first, until `room` more triangles fit -> do they?
function KitFromData.armsTrim(room: number, first: boolean?): boolean
	if KitFromData.armsTris + room <= armsCap() then
		return true
	end
	local MeshLibrary = require(script.Parent:WaitForChild("MeshLibrary"))
	local idle = {}
	for name in armsHeld do
		if (MeshLibrary.worn[name] or 0) <= 0 then
			table.insert(idle, name)
		end
	end
	table.sort(idle, function(a, b)
		return (MeshLibrary.wornAt[a] or 0) < (MeshLibrary.wornAt[b] or 0)
	end)
	for _, name in idle do
		if KitFromData.armsTris + room <= armsCap() * 0.9 then
			break
		end
		local h = armsHeld[name]
		armsHeld[name], armsAsked[name], armsFirst[name] = nil, nil, nil
		MeshLibrary.forget(name)
		KitFromData.armsTris -= h.tris
		KitFromData.armsDropped += 1
		if h.em then
			armsKept.tris -= h.tris
			pcall(function()
				h.em:Destroy()
			end)
		end
	end
	return KitFromData.armsTris + room <= armsCap(first)
end
-- A weapon put together (Hunter/ArmJoin) waits in the same line, is counted in the same keep and let go the same way
local joins: { [string]: any } = {} -- name -> its row, as KitCodec.arms() has them
local function armRow(name: string): any
	return joins[name] or KitCodec.arms()[name]
end
function KitFromData.armJoin(name: string, nv: number, nt: number, make: (any) -> any)
	if not joins[name] then
		joins[name] = { name, "", 0, 0, nv, nt, 2, make = make }
	end
	KitFromData.arm(name)
end
function KitFromData.joinFailed(name: string): boolean
	return armsOff or (armsFails[name] or 0) >= 2 -- (then it is drawn in its pieces)
end
-- first: ahead of what's waiting (your own weapon, a menu's)
function KitFromData.arm(name: string, first: boolean?)
	if armsOff then
		return
	end
	if first then
		armsFirst[name] = true
	end
	if armsAsked[name] then
		if first and not armsHeld[name] then
			local at = table.find(armsQueue, name)
			if at and at > 8 then
				table.remove(armsQueue, at)
				table.insert(armsQueue, 1, name)
			end
		end
		return
	end
	local row = armRow(name)
	if not row then
		return
	end
	armsAsked[name] = true
	if first then
		table.insert(armsQueue, 1, name)
	else
		table.insert(armsQueue, name)
	end
	if armsBusy then
		return
	end
	armsBusy = true
	task.spawn(function()
		local MeshLibrary = require(script.Parent:WaitForChild("MeshLibrary"))
		if not MeshLibrary.arms then
			local box = Instance.new("Folder")
			box.Name = "WeaponMeshes"
			MeshLibrary.arms = box
		end
		task.wait() -- (a whole rig asks at once: one batch)
		while #armsQueue > 0 and not armsOff do
			local batch, tris, mine = {}, 0, false
			while #armsQueue > 0 and #batch < 8 do
				local r = armRow(table.remove(armsQueue, 1) :: string)
				-- (yours, then the others': a batch is one or the other, so yours never waits on theirs)
				local own = armsFirst[r[1]] == true
				if #batch > 0 and own ~= mine then
					table.insert(armsQueue, 1, r[1])
					break
				end
				mine = own
				table.insert(batch, r)
				tris += r[6]
			end
			if not KitFromData.armsTrim(tris, mine) then
				-- (everything kept is being worn: these stay blocks for now, and whoever lacks them
				-- asks again in a while, when others have gone or put theirs away)
				for _, r in batch do
					armsAsked[r[1]] = nil
				end
				KitFromData.armsShort += 1
				if #armsQueue == 0 or not armsFirst[armsQueue[1]] then
					task.wait(2)
					emit("kit", "arms")
				end
				continue
			end
			local ok, model, rep = pcall(KitFromData.build, "kit", {
				-- (not stopped by the client's memory: what's kept is counted in triangles, ARMS_TRIS)
				who = "arms", entries = batch, healthy = always, kept = armsKept, atOnce = 2, budget = KitFromData.ARMS_BUDGET, keepTris = math.huge,
				worked = KitFromData.armsMade > 0,
			})
			if ok and model then
				for _, p in model:GetChildren() do
					local r = armRow(p.Name)
					armsHeld[p.Name] = { tris = r and r[6] or 0, em = rep.meshOf[p.Name] }
					KitFromData.armsTris += r and r[6] or 0
					MeshLibrary.wornAt[p.Name] = os.clock()
					p.Parent = MeshLibrary.arms
					KitFromData.armsMade += 1
				end
				model:Destroy()
			end
			-- what didn't come goes to the back of the line, a few times; after that it waits until
			-- the weapon is dressed again. Only "not allowed here" ends it for good
			local again = 0
			for _, r in batch do
				local name = r[1]
				if not armsHeld[name] then
					armsFails[name] = (armsFails[name] or 0) + 1
					if armsFails[name] % KitFromData.ARMS_TRIES ~= 0 then
						again += 1
						table.insert(armsQueue, name)
					else
						armsAsked[name] = nil
					end
				end
			end
			if KitFromData.armsMade == 0 and rep and rep.refused then
				armsOff = true
				useSolids() -- (says so, once for everything)
				if not KitFromData.solid then
					warn("[BitLeveling] kit: no weapon meshes: " .. tostring(rep.why))
				end
			elseif again > 0 then
				KitFromData.armsAgain += again
				if again == #batch then
					task.wait(math.min(1 + (armsFails[batch[1][1]] or 0) * 2, 10))
				end
			end
			if batch[1].make then
				KitCodec.forget() -- (the pack's texts it was made from)
			end
			emit("kit", "arms")
			task.wait()
		end
		armsBusy = false
	end)
end

-- (a kind nobody wears any more: its editable meshes' memory, where they had to be kept)
function KitFromData.letGo(held: any)
	extraKept.tris -= held.tris
	for _, em in held.meshes do
		pcall(function()
			em:Destroy()
		end)
	end
end
-- (Hunter/MonsterKit's meshes, a kind at a time. Not stopped by the client's memory or by what the clothes and the city
-- keep: a Gate's dozen kinds are little, and a monster without its model is the first thing anybody sees)
KitFromData.EXTRA_TRIS = 260000
function KitFromData.extra(entries: { any }): (any, any)
	return KitFromData.build("kit", { who = "monsters", entries = entries, healthy = always, kept = extraKept, atOnce = 2, keepTris = KitFromData.EXTRA_TRIS, worked = KitFromData.armsMade > 0 })
end

KitFromData.WORDS = { kit = "character, clothes, monster and weapon", world = "city and dungeon" }
-- a published kit's count against what the game carries: made, missing, total
local refill: (string, any, any) -> ()
local function publishedCount(kitName: string): (number, number, number)
	local k = published(kitName)
	local want: { [string]: boolean } = {}
	local total = 0
	for _, e in KitCodec.entries(kitName) do
		want[e[1]] = true
		total += 1
	end
	local have = 0
	if k then
		for _, d in k:GetDescendants() do
			if d:IsA("MeshPart") and want[d.Name] then
				want[d.Name] = nil
				have += 1
			end
		end
	end
	return have, total - have, total
end
local function usePublished(kitName: string, how: string)
	states[kitName] = "published"
	local have, missing, total = publishedCount(kitName)
	counts[kitName] = { have, missing, total }
	if total > 0 and missing > 0 then
		reasons[kitName] = string.format("the models in the place are %d of %d: press the plugin's PUT THE 3D MODELS IN again to finish (the rest are blocks)", have, total)
		warn(string.format("[BitLeveling] kit: the place has %d of %d %s models; the other %d are blocks. Press the plugin's PUT THE 3D MODELS IN again, then save.", have, total, KitFromData.WORDS[kitName] or kitName, missing))
	end
	log(string.format("the %s models are in the place (%d of %d, %s): nothing is built here", KitFromData.WORDS[kitName] or kitName, have, total, how))
	emit(kitName, "published")
end

KitFromData.REFILL = { 10, 20, 40, 80, 160 } -- (seconds between the tries for what's missing)
function refill(kitName: string, kit: any, first: any)
	local gone = first.failures
	for _, seconds in KitFromData.REFILL do
		if next(gone) == nil or first.refused then
			return
		end
		task.wait(seconds)
		if halted or published(kitName) or built[kitName] ~= kit then
			return
		end
		local rows = {}
		for _, e in KitCodec.entries(kitName) do
			if gone[e[1]] then
				table.insert(rows, e)
			end
		end
		local ok, more, rep = pcall(KitFromData.build, kitName, {
			who = "late " .. kitName, entries = rows, healthy = healthy, kept = kept, atOnce = 2, budget = KitFromData.ARMS_BUDGET, worked = true,
		})
		if not ok then
			return
		end
		if more then
			for _, p in more:GetChildren() do
				p.Parent = kit
			end
			more:Destroy()
			counts[kitName][1] += rep.made
			counts[kitName][2] = rep.failed
			reasons[kitName] = rep.why
			hand(kitName, kit)
			emit(kitName, "tier4")
			log(string.format("%d more %s meshes came on a later try (%d still parts)", rep.made, kitName, rep.failed))
		end
		gone = rep.failures
	end
end

local function buildOne(kitName: string, share: number?)
	-- a published kit wins: here already, or coming from ids the server makes it from
	if published(kitName) then
		usePublished(kitName, "saved in the place")
		return
	end
	if listed(kitName) then
		states[kitName] = "waiting"
		log("the " .. kitName .. " kit has published ids: waiting for the server to make it")
		local t0 = os.clock()
		while os.clock() - t0 < KitFromData.WAIT and not published(kitName) do
			task.wait(0.25)
		end
		if published(kitName) then
			usePublished(kitName, "made from MeshIds")
			return
		end
		log("the published " .. kitName .. " kit didn't come in " .. KitFromData.WAIT .. " s: building it here instead")
	end
	states[kitName] = "building"
	local MeshLibrary = require(script.Parent:WaitForChild("MeshLibrary"))
	local pending: { [string]: boolean } = {}
	local tris = 0
	for _, e in KitCodec.entries(kitName) do
		pending[e[1]] = true
		tris += e[6] or 0
	end
	counts[kitName] = { 0, 0, #KitCodec.entries(kitName) }
	local t0 = os.clock()
	log(string.format("building the %s kit on this client: %d meshes, %d triangles (no published kit)", kitName, #KitCodec.entries(kitName), tris))
	local handed = false
	local kitModel: any = nil
	local yielded = false
	local sinceHand = 0
	local function stop(): boolean
		if published(kitName) then
			yielded = true
			return true
		end
		return false
	end
	if kitName == "kit" then
		-- (a part whose mesh is still to come waits for it, and asks for it first)
		MeshLibrary.coming = function(role: string): boolean
			if pending[role] == true then
				KitFromData.ask("kit", role)
				return true
			end
			return false
		end
	end
	local report: any = nil
	local kit, rep = KitFromData.build(kitName, {
		stop = stop,
		healthy = healthy,
		urgent = function()
			return nextAsked(kitName)
		end,
		budgetFn = function()
			local dt=KitFromData.BUDGET
   return dt*(shares[kitName] or 1)
		end,
		atOnce = math.max(2, math.floor(KitFromData.AT_ONCE * (share or 1))),
		kept = kept,
		onPart = function(name: string, part: any)
			pending[name] = nil
			counts[kitName][1] += 1
			kitModel = part.Parent
			-- (what's built so far is used as it comes: the world's meshes near the camera, a
			-- boss's that were asked for, don't wait for the whole tier)
			sinceHand += 1
			if sinceHand >= 24 and handed and not published(kitName) then
				sinceHand = 0
				if kitName == "world" then
					pcall(function()
						require(script.Parent:WaitForChild("WorldKit")).setKit(kitModel)
					end)
				end
				emit(kitName, "progress")
			elseif kitName == "world" and not handed and kitModel and not published(kitName) then
				handed = true
				sinceHand = 0
				pcall(function()
					require(script.Parent:WaitForChild("WorldKit")).setKit(kitModel)
				end)
			end
		end,
		onTier = function(tier: number)
			local made = counts[kitName][1]
			log(string.format("%s tier %d done (%s): %d of %d meshes so far, %.1f s", kitName, tier, KitFromData.TIER_NAMES[tier] or "?", made, counts[kitName][3], os.clock() - t0))
			if kitName == "kit" and not handed and tier >= KitFromData.FIRST_TIER and kitModel and not published(kitName) then
				handed = true
				hand("kit", kitModel)
			end
			emit(kitName, "tier" .. tier)
		end,
	})
	report = rep
	if kitName == "kit" then
		MeshLibrary.coming = nil
	end
	counts[kitName][2] = report.failed
	if yielded or published(kitName) then
		-- a published kit came while this one was built: it's the one used
		if handed then
			hand(kitName, nil)
		end
		states[kitName] = "published"
		log("a published " .. kitName .. " kit arrived while building: it's the one used")
		emit(kitName, "published")
		return
	end
	if not kit then
		states[kitName] = "failed"
		reasons[kitName] = report.why
		if handed then
			hand(kitName, nil)
		end
		warn("[BitLeveling] kit: the " .. kitName .. " meshes stay parts: " .. tostring(report.why))
		useSolids()
		emit(kitName, "failed")
		return
	end
	built[kitName] = kit
	local how = if report.opaque == true
		then string.format("%d EditableMeshes let go once their MeshPart was made (opaque content)", report.freed)
		else string.format("opaque content isn't available here (%s): %d EditableMeshes kept alive, %d triangles", tostring(report.opaqueWhy or "not tried"), report.kept, report.keptTris)
	log(string.format("the %s kit is ready: %d of %d meshes built (%d triangles, %d shared with an identical twin) in %.1f s; %s", kitName, report.made, report.total, report.tris, report.shared, os.clock() - t0, how))
	if report.why then
		reasons[kitName] = report.why
		warn(string.format("[BitLeveling] kit: %d of %d %s meshes built; the rest stay parts: %s", report.made, report.total, kitName, report.why))
	end
	hand(kitName, kit)
	states[kitName] = "ready"
	emit(kitName, "ready")
	-- what's missing (no room at that moment, one that failed): tried again, a few times over
	-- the next minutes, and what comes is worn like the rest
	task.spawn(refill, kitName, kit, report)
	-- one published later still wins
	pcall(function()
		local rs = game:GetService("ReplicatedStorage")
		rs.ChildAdded:Connect(function(c)
			if c.Name == KitFromData.KITS[kitName] and not c:GetAttribute("FromData") and states[kitName] == "ready" then
				hand(kitName, nil)
				states[kitName] = "published"
				log("a published " .. kitName .. " kit arrived: it's the one used now")
				emit(kitName, "published")
			end
		end)
	end)
end

KitFromData.TIER_NAMES = { "the body and hair", "clothes, gear and weapons", "creatures and bosses", "the world" }

local function run(kitName: string, share: number?)
	local ok, err = pcall(buildOne, kitName, share)
	if not ok then
		states[kitName] = "failed"
		reasons[kitName] = tostring(err)
		pcall(function()
			require(script.Parent:WaitForChild("MeshLibrary")).coming = nil
		end)
		warn("[BitLeveling] kit: the " .. kitName .. " meshes stay parts: " .. tostring(err))
		emit(kitName, "failed")
	end
end

function KitFromData.start()
	if started then
		return
	end
	started = true
	memBase = memNow()
	if KitFromData.arms() then
		local MeshLibrary = require(script.Parent:WaitForChild("MeshLibrary"))
		MeshLibrary.arm = KitFromData.arm
		MeshLibrary.armJoin, MeshLibrary.joinFailed = KitFromData.armJoin, KitFromData.joinFailed
	end
	pcall(function()
		local UIS = game:GetService("UserInputService")
		if UIS.TouchEnabled and not UIS.KeyboardEnabled then
			KitFromData.KEEP_TRIS = 110000
			KitFromData.ARMS_TRIS = 60000
			KitFromData.MEM_GROWTH = 700
		end
	end)
	-- the characters first (the opening and the menus show them); once their clothes and weapons
	-- are in, the world builds beside the creatures, each at half the pace, so what's near the
	-- camera in the city (asked for by client/KitDresser) doesn't wait for every monster
	task.spawn(function()
		local worldStarted = false
		local function startWorld()
			if not worldStarted then
				worldStarted = true
				-- (side by side: half the budget each while both build)
				shares.kit = if states.kit == "building" then 0.5 else 1
				shares.world = if states.kit == "building" then 0.5 else 1
				task.spawn(run, "world", shares.world)
			end
		end
		KitFromData.onChange(function(kitName: string, what: string)
			if kitName == "kit" and (what == "tier1" or what == "tier2" or what == "tier3" or what == "ready" or what == "failed" or what == "published") then
				startWorld()
			end
		end)
		run("kit", 1)
		shares.world = 1
		startWorld()
	end)
end

-- (tests) the kits built here
function KitFromData.built(kitName: string): any
	return built[kitName]
end

return KitFromData
