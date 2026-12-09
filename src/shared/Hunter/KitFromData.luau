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
	    what's built stays, the rest stay parts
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
		KitFromData.onChange(fn)            -- fn(kitName, what): "tier1".."tier4", "ready", "published", "failed"
		KitFromData.build(kitName, opts?)   -- the build itself -> kit (Model) or nil, report (tests: opts)
		KitFromData.fill(em, mesh, entry)   -- one unpacked mesh into an EditableMesh -> triangles
]]

local KitCodec = require(script.Parent:WaitForChild("KitCodec"))

local KitFromData = {}

KitFromData.KITS = { kit = "BitLevelingMeshKit", world = "BitLevelingWorldKit" }
KitFromData.BUDGET = 0.004 -- seconds of building a frame
KitFromData.AT_ONCE = 8 -- MeshParts being made at once
KitFromData.WAIT = 12 -- seconds to wait for a kit the server is making from ids
KitFromData.GIVE_UP = 3 -- the first this many MeshParts all failing stops the build
KitFromData.FIRST_TIER = 1 -- the character kit is handed over once this tier is built

local PART_OPTS: any = nil
local function partOpts(): any
	if PART_OPTS == nil then
		PART_OPTS = {}
		pcall(function()
			PART_OPTS = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic }
		end)
	end
	return PART_OPTS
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

function KitFromData.fill(em: any, mesh: KitCodec.Mesh, entry: any?): number
	local nv, nt = mesh.nv, mesh.nt
	local pos, nrm = KitCodec.position, KitCodec.normal
	local V3 = Vector3.new
	local E = batchCalls(em)
	-- the vertices
	local vids
	if E then
		local positions = table.create(nv)
		for i = 0, nv - 1 do
			positions[i + 1] = V3(pos(mesh, i))
		end
		vids = em:BatchAdd(E.Vertex, positions)
	else
		vids = table.create(nv)
		for i = 0, nv - 1 do
			vids[i + 1] = em:AddVertex(V3(pos(mesh, i)))
		end
	end
	-- the triangles (one with no area is left out)
	local tb = KitCodec.triangles(mesh)
	local readu32 = buffer.readu32
	local corners = table.create(nt * 3) -- (0-based vertex indices of each face's corners)
	local made = 0
	for t = 0, nt - 1 do
		local a, b, c = readu32(tb, t * 12), readu32(tb, t * 12 + 4), readu32(tb, t * 12 + 8)
		if a ~= b and b ~= c and a ~= c then
			made += 1
			corners[made * 3 - 2], corners[made * 3 - 1], corners[made * 3] = a, b, c
		end
	end
	local faces
	if E then
		local list = table.create(made)
		for k = 1, made do
			list[k] = { vids[corners[k * 3 - 2] + 1], vids[corners[k * 3 - 1] + 1], vids[corners[k * 3] + 1] }
		end
		faces = em:BatchAdd(E.Face, list)
	else
		faces = table.create(made)
		for k = 1, made do
			faces[k] = em:AddTriangle(vids[corners[k * 3 - 2] + 1], vids[corners[k * 3 - 1] + 1], vids[corners[k * 3] + 1])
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
	-- the normals: one a vertex (the packer split a vertex where its normal turns)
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
	-- the UVs
	local flags = mesh.flags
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

-- ── a kit ───────────────────────────────────────────────────────────────────
--[[ opts (all optional; the tests hand them in):
	assets      AssetService (CreateEditableMesh, CreateMeshPartAsync)
	content     fn(em) -> the Content a MeshPart is made from (Content.fromObject)
	wait        fn() yields a frame (task.wait)
	spawn       fn(f) runs f, which may yield (task.spawn)
	clock       fn() -> seconds (os.clock)
	entries     the meshes to build (KitCodec.entries(kitName))
	stop        fn() -> true to stop (a published kit has come)
	onPart      fn(name, part, entry)       each MeshPart made
	onTier      fn(tier)                    every mesh of a tier made (or failed)
	budget, atOnce
   report: { made, failed, total, tris, why?, failures = { [name] = why }, meshes = { em... } } ]]
function KitFromData.build(kitName: string, opts: any?): (any, any)
	opts = opts or {}
	local report = { made = 0, failed = 0, total = 0, tris = 0, why = nil :: string?, failures = {}, meshes = {} }
	local entries = opts.entries or KitCodec.entries(kitName)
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
	local kit = Instance.new("Model")
	kit.Name = KitFromData.KITS[kitName] or kitName
	kit:SetAttribute("FromData", true)

	-- each tier's count, to say when one is done
	local tierLeft: { [number]: number } = {}
	local tierOf: { [string]: number } = {}
	for _, e in entries do
		local tier = e[7] or 0
		tierOf[e[1]] = tier
		tierLeft[tier] = (tierLeft[tier] or 0) + 1
	end
	local function finished(entry: any)
		local tier = tierOf[entry[1]]
		tierLeft[tier] -= 1
		if tierLeft[tier] == 0 and opts.onTier then
			-- (a tier is done once every tier before it is: they're built in order)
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

	local running = 0
	local tried, okParts = 0, 0
	local stopped = false
	local frameStart = clock()
	local function fail(entry: any, why: string)
		report.failed += 1
		report.failures[entry[1]] = why
	end
	local function makePart(entry: any, em: any, mesh: any)
		local ok, part = pcall(function()
			return assets:CreateMeshPartAsync(content(em), partOpts())
		end)
		tried += 1
		if ok and part then
			okParts += 1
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
			report.tris += mesh.nt
			if opts.onPart then
				pcall(opts.onPart, entry[1], part, entry)
			end
		else
			fail(entry, "couldn't make its MeshPart: " .. tostring(part))
			if okParts == 0 and tried >= KitFromData.GIVE_UP then
				stopped = true
				report.why = report.why or ("MeshParts can't be made from editable meshes here: " .. tostring(part))
			end
		end
		finished(entry)
		running -= 1
	end

	for _, entry in entries do
		if stopped or (opts.stop and opts.stop()) then
			stopped = true
			fail(entry, "stopped")
			finished(entry)
			continue
		end
		if clock() - frameStart > budget then
			wait()
			frameStart = clock()
		end
		while running >= atOnce do
			wait()
			frameStart = clock()
		end
		local okMesh, mesh = pcall(KitCodec.load, entry)
		if not okMesh then
			fail(entry, "its data didn't unpack: " .. tostring(mesh))
			finished(entry)
			continue
		end
		local okEm, em = pcall(function()
			return assets:CreateEditableMesh()
		end)
		if not okEm or em == nil then
			-- not allowed here (the first one), or the device's budget for them is spent: the rest
			-- stay parts
			stopped = true
			report.why = if not okEm
				then "EditableMesh isn't allowed here (Game Settings > Security: Allow Mesh / Image APIs): " .. tostring(em)
				else "the device's memory budget for editable meshes ran out after " .. report.made .. " meshes"
			fail(entry, report.why :: string)
			finished(entry)
			continue
		end
		local okFill, err = pcall(KitFromData.fill, em, mesh, entry)
		if not okFill then
			pcall(function()
				em:Destroy()
			end)
			fail(entry, "couldn't build it: " .. tostring(err))
			finished(entry)
			continue
		end
		table.insert(report.meshes, em)
		running += 1
		spawn(makePart, entry, em, mesh)
	end
	while running > 0 do
		wait()
	end
	report.stopped = stopped
	KitCodec.forget()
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

local function buildOne(kitName: string)
	-- a published kit wins: here already, or coming from ids the server makes it from
	if published(kitName) then
		states[kitName] = "published"
		emit(kitName, "published")
		return
	end
	if listed(kitName) then
		states[kitName] = "waiting"
		local t0 = os.clock()
		while os.clock() - t0 < KitFromData.WAIT and not published(kitName) do
			task.wait(0.25)
		end
		if published(kitName) then
			states[kitName] = "published"
			emit(kitName, "published")
			return
		end
	end
	states[kitName] = "building"
	local MeshLibrary = require(script.Parent:WaitForChild("MeshLibrary"))
	local pending: { [string]: boolean } = {}
	for _, e in KitCodec.entries(kitName) do
		pending[e[1]] = true
	end
	counts[kitName] = { 0, 0, #KitCodec.entries(kitName) }
	local handed = false
	local kitModel: any = nil
	local yielded = false
	local function stop(): boolean
		if published(kitName) then
			yielded = true
			return true
		end
		return false
	end
	if kitName == "kit" then
		-- (a part whose mesh is still to come waits for it)
		MeshLibrary.coming = function(role: string): boolean
			return pending[role] == true
		end
	end
	local kit, report = KitFromData.build(kitName, {
		stop = stop,
		onPart = function(name: string, part: any)
			pending[name] = nil
			counts[kitName][1] += 1
			kitModel = part.Parent
		end,
		onTier = function(tier: number)
			if kitName == "kit" and not handed and tier >= KitFromData.FIRST_TIER and kitModel and not published(kitName) then
				handed = true
				hand("kit", kitModel)
			end
			emit(kitName, "tier" .. tier)
		end,
	})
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
		emit(kitName, "published")
		return
	end
	if not kit then
		states[kitName] = "failed"
		reasons[kitName] = report.why
		if handed then
			hand(kitName, nil)
		end
		warn("[BitLeveling] the " .. kitName .. " meshes stay parts: " .. tostring(report.why))
		emit(kitName, "failed")
		return
	end
	built[kitName] = kit
	if report.why then
		reasons[kitName] = report.why
		warn(string.format("[BitLeveling] %d of %d %s meshes built; the rest stay parts: %s", report.made, report.total, kitName, report.why))
	end
	hand(kitName, kit)
	states[kitName] = "ready"
	emit(kitName, "ready")
	-- one published later still wins
	pcall(function()
		local rs = game:GetService("ReplicatedStorage")
		rs.ChildAdded:Connect(function(c)
			if c.Name == KitFromData.KITS[kitName] and not c:GetAttribute("FromData") and states[kitName] == "ready" then
				hand(kitName, nil)
				states[kitName] = "published"
				emit(kitName, "published")
			end
		end)
	end)
end

function KitFromData.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		for _, kitName in { "kit", "world" } do
			local ok, err = pcall(buildOne, kitName)
			if not ok then
				states[kitName] = "failed"
				reasons[kitName] = tostring(err)
				pcall(function()
					require(script.Parent:WaitForChild("MeshLibrary")).coming = nil
				end)
				warn("[BitLeveling] the " .. kitName .. " meshes stay parts: " .. tostring(err))
				emit(kitName, "failed")
			end
		end
	end)
end

-- (tests) the kits built here
function KitFromData.built(kitName: string): any
	return built[kitName]
end

return KitFromData
