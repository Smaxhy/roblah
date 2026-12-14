--[[
	THE BLENDER KITS, REBUILT IN STUDIO FROM DATA (BitLeveling Studio plugin).

	tools/blender writes every mesh it makes twice: as FBX (kit.fbx, world.fbx: Studio's 3D Importer
	takes those, see Kit.luau) and as plain numbers (out/kit_mesh.json, out/world_mesh.json). This
	takes the numbers: each mesh is built into an EditableMesh, published to Roblox from Studio
	(AssetService:CreateAssetAsync, as the person signed in to Studio, or a group), and put in the
	place as a MeshPart named by its role, where the game looks for it:
		kit_mesh.json    ->  ReplicatedStorage.BitLevelingMeshKit    (Hunter/MeshLibrary)
		world_mesh.json  ->  ReplicatedStorage.BitLevelingWorldKit   (Hunter/WorldKit)
	Each MeshPart keeps its asset id in a "MeshAsset" attribute; idsSource() turns them into
	src/shared/Hunter/MeshIds.luau, so a place built fresh from the repo (Rojo) gets the same meshes
	back at start (Hunter/KitFromIds) without importing again.

	It picks up where it left off: a mesh already in the kit with an id is never published twice, so a
	run can be cut short (`limit`) and started again. If publishing isn't allowed here, `upload =
	false` builds the meshes for this Studio session only (good for a play test; they aren't saved).

	It needs nothing but Roblox's own services, so its source can also be run whole (the bridge, or
	an AI tool's "run code" in Studio):
		local MeshImport = (function() <this file> end)()
		local kitName, entries, order = MeshImport.decode(jsonText)
		local report = MeshImport.build(game, kitName, entries, { order = order, limit = 40, log = print })
		print(MeshImport.idsSource(game))
]]

local MeshImport = {}

MeshImport.KITS = {
	kit = "BitLevelingMeshKit",
	world = "BitLevelingWorldKit",
}

-- a mesh entry, as the importer uses it: positions, normals and uvs flat, triangles 0-based
export type Entry = { v: { number }, n: { number }?, uv: { number }?, t: { number }, bones: any? }

local function scaled(list: { number }?, by: number): { number }?
	if type(list) ~= "table" then
		return nil
	end
	if by == 1 then
		return list
	end
	local out = table.create(#list)
	for i, x in list do
		out[i] = x / by
	end
	return out
end

-- the text of kit_mesh.json or world_mesh.json -> which kit, its entries by name, and an order
-- (the names sorted, so runs go the same way each time)
function MeshImport.decode(text: string, http: any?): (string, { [string]: Entry }, { string })
	local HttpService = http or game:GetService("HttpService")
	local data = HttpService:JSONDecode(text)
	local kitName, raw, vs, ns, us
	if type(data.meshes) == "table" then
		-- world.py: positions as v/10000, normals and uvs as n/1000
		kitName, raw, vs, ns, us = "world", data.meshes, 10000, 1000, 1000
	elseif type(data.roles) == "table" then
		-- kit.py: plain numbers
		kitName, raw, vs, ns, us = "kit", data.roles, 1, 1, 1
	else
		error("not a BitLeveling mesh kit (no meshes, no roles)", 0)
	end
	local entries, order = {}, {}
	for name, e in raw do
		if type(e) == "table" and type(e.v) == "table" and type(e.t) == "table" then
			entries[name] = { v = scaled(e.v, vs) :: any, n = scaled(e.n, ns), uv = scaled(e.uv, us), t = e.t, bones = e.bones }
			table.insert(order, name)
		end
	end
	table.sort(order)
	return kitName, entries, order
end

-- what is wrong with an entry, or nil
function MeshImport.check(e: Entry): string?
	local nv = #e.v
	if nv == 0 or nv % 3 ~= 0 then
		return "positions aren't whole vertices"
	end
	if #e.t == 0 or #e.t % 3 ~= 0 then
		return "triangles aren't whole"
	end
	local count = nv // 3
	for _, i in e.t do
		if type(i) ~= "number" or i < 0 or i >= count then
			return "a triangle points past the vertices"
		end
	end
	if e.n and #e.n ~= nv then
		return "normals don't match the vertices"
	end
	if e.uv and #e.uv // 2 ~= count then
		return "uvs don't match the vertices"
	end
	return nil
end

-- the entry into an EditableMesh; the number of triangles made
function MeshImport.fill(em: any, e: Entry): number
	local count = #e.v // 3
	local ids = table.create(count)
	for i = 1, count do
		local k = (i - 1) * 3
		ids[i] = em:AddVertex(Vector3.new(e.v[k + 1], e.v[k + 2], e.v[k + 3]))
	end
	local nids, uids = nil, nil
	if e.n then
		local ok = pcall(function()
			nids = table.create(count)
			for i = 1, count do
				local k = (i - 1) * 3
				nids[i] = em:AddNormal(Vector3.new(e.n[k + 1], e.n[k + 2], e.n[k + 3]))
			end
		end)
		if not ok then
			nids = nil
		end
	end
	if e.uv then
		local ok = pcall(function()
			uids = table.create(count)
			for i = 1, count do
				local k = (i - 1) * 2
				uids[i] = em:AddUV(Vector2.new(e.uv[k + 1], e.uv[k + 2]))
			end
		end)
		if not ok then
			uids = nil
		end
	end
	local made = 0
	for j = 1, #e.t, 3 do
		local a, b, c = e.t[j] + 1, e.t[j + 1] + 1, e.t[j + 2] + 1
		local face = em:AddTriangle(ids[a], ids[b], ids[c])
		made += 1
		if nids then
			pcall(em.SetFaceNormals, em, face, { nids[a], nids[b], nids[c] })
		end
		if uids then
			pcall(em.SetFaceUVs, em, face, { uids[a], uids[b], uids[c] })
		end
	end
	return made
end

-- the kit's container in ReplicatedStorage (made if `make`)
function MeshImport.container(game_: any, kitName: string, make: boolean?): Instance?
	local rs = game_:GetService("ReplicatedStorage")
	local name = MeshImport.KITS[kitName]
	assert(name, "no kit called " .. tostring(kitName))
	local kit = rs:FindFirstChild(name)
	if not kit and make then
		kit = Instance.new("Model")
		kit.Name = name
		kit.Parent = rs
	end
	return kit
end

local function idOf(part: Instance): number?
	local id = part:GetAttribute("MeshAsset")
	if type(id) == "number" and id > 0 then
		return id
	end
	return nil
end

local function meshPartFrom(AssetService: any, content: any, uri: string?): any
	local opts = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic }
	local ok, part = pcall(AssetService.CreateMeshPartAsync, AssetService, content, opts)
	if (not ok or not part) and uri then
		-- (an older Studio takes the mesh's id as a string)
		ok, part = pcall(AssetService.CreateMeshPartAsync, AssetService, uri, opts)
	end
	if not ok then
		error(part, 0)
	end
	return part
end

local function wait_(s: number, opts: any)
	if opts.wait then
		opts.wait(s)
	else
		task.wait(s)
	end
end

--[[ build (and publish) the kit's meshes into the place. opts:
	order       names to go through, in order (default: sorted)
	only        { name = true }: just these
	limit       publish at most this many this run (the rest are `left`)
	upload      false: build for this session only, don't publish
	creatorId, creatorType ("User" or "Group"): who owns the published meshes (default: the person
	            signed in to Studio)
	prefix      the published meshes' names (default "BitLeveling ")
	log         function(message), progress
	assets      AssetService to use (tests)
  -> { kit, made, published, skipped, failed = { [name] = why }, left, ids = { [name] = id }, preview }
]]
function MeshImport.build(game_: any, kitName: string, entries: { [string]: Entry }, opts: any?): any
	opts = opts or {}
	local AssetService = opts.assets or game_:GetService("AssetService")
	local log = opts.log or function(_m) end
	local order = opts.order
	if not order then
		order = {}
		for name in entries do
			table.insert(order, name)
		end
		table.sort(order)
	end
	local upload = opts.upload ~= false
	local kit = MeshImport.container(game_, kitName, true) :: Instance
	local report = { kit = kitName, made = 0, published = 0, skipped = 0, failed = {}, left = 0, ids = {}, preview = 0 }

	local creatorId, creatorType = opts.creatorId, opts.creatorType
	if upload and not creatorId then
		local ok, uid = pcall(function()
			return game_:GetService("StudioService"):GetUserId()
		end)
		if ok and type(uid) == "number" and uid > 0 then
			creatorId, creatorType = uid, "User"
		end
	end
	local params = nil
	if upload then
		params = { Name = "", Description = "BitLeveling " .. kitName .. " kit mesh (tools/blender)" }
		if creatorId then
			params.CreatorId = creatorId
			params.CreatorType = if creatorType == "Group" then Enum.AssetCreatorType.Group else Enum.AssetCreatorType.User
		end
	end

	local done = 0
	local i = 0
	for _, name in order do
		local e = entries[name]
		if not e or (opts.only and not opts.only[name]) then
			continue
		end
		local have = kit:FindFirstChild(name)
		if have and have:IsA("MeshPart") and (idOf(have) or (not upload and have:GetAttribute("Preview"))) then
			report.skipped += 1
			report.ids[name] = idOf(have)
			continue
		end
		if e.bones then
			-- a skinned cloth mesh swings on its Bones: those come in with kit.fbx (Kit.luau)
			report.failed[name] = "skinned: import kit.fbx for this one"
			continue
		end
		local why = MeshImport.check(e)
		if why then
			report.failed[name] = why
			continue
		end
		if opts.limit and done >= opts.limit then
			report.left += 1
			continue
		end
		done += 1
		i += 1
		local em
		local ok, err = pcall(function()
			em = AssetService:CreateEditableMesh()
			MeshImport.fill(em, e)
		end)
		if not ok then
			report.failed[name] = "couldn't build: " .. tostring(err)
			if em then
				pcall(em.Destroy, em)
			end
			continue
		end
		local part, id = nil, nil
		if upload then
			params.Name = (opts.prefix or "BitLeveling ") .. name
			local tries = 0
			while true do
				tries += 1
				local okUp, result, assetId = pcall(AssetService.CreateAssetAsync, AssetService, em, Enum.AssetType.Mesh, params)
				if okUp and result == Enum.CreateAssetResult.Success and type(assetId) == "number" then
					id = assetId
					break
				end
				local msg = tostring(result)
				if tries >= 4 then
					report.failed[name] = "couldn't publish: " .. msg
					break
				end
				-- (published too fast, or a moment's trouble: wait and go again)
				log(string.format("  %s: %s, trying again", name, msg))
				wait_(3 * tries * tries, opts)
			end
			if id then
				local okPart, made = pcall(meshPartFrom, AssetService, Content.fromUri("rbxassetid://" .. id), "rbxassetid://" .. id)
				if okPart then
					part = made
				else
					report.failed[name] = "published as " .. id .. ", but the MeshPart couldn't be made: " .. tostring(made)
					report.ids[name] = id
				end
			end
		else
			local okPart, made = pcall(meshPartFrom, AssetService, Content.fromObject(em), nil)
			if okPart then
				part = made
				part:SetAttribute("Preview", true)
				report.preview += 1
			else
				report.failed[name] = "couldn't make the MeshPart: " .. tostring(made)
			end
		end
		if upload then
			-- (a published mesh no longer needs its editable copy)
			pcall(em.Destroy, em)
		end
		if part then
			if have then
				have:Destroy()
			end
			part.Name = name
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CFrame = CFrame.new((report.made % 20) * 4, 0, (report.made // 20) * 4)
			if id then
				part:SetAttribute("MeshAsset", id)
				report.ids[name] = id
				report.published += 1
			end
			part.Parent = kit
			report.made += 1
		end
		if i % 10 == 0 then
			log(string.format("  %s kit: %d made, %d to go this run", kitName, report.made, (opts.limit or #order) - done))
		end
		if upload then
			wait_(opts.gap or 0.4, opts)
		end
	end
	local nf = 0
	for _ in report.failed do
		nf += 1
	end
	log(string.format("%s kit: %d made (%d published), %d already here, %d failed, %d left for another run", kitName, report.made, report.published, report.skipped, nf, report.left))
	return report
end

-- ── ONE BUTTON: EVERY MESH THE GAME CARRIES, PUBLISHED AND KEPT IN THE PLACE ──
--[[
	MeshImport.putIn(game_, hunter, opts) -> report

	hunter: the game's Shared.Hunter folder (KitCodec, KitFromData and KitPack in it: the installed
	game's, or the plugin's own copy). No file to pick: the meshes come from the data the game
	already carries (tools/blender/pack_kit.py), the same ones each client would build.

	For each kit (the characters, clothes, monsters and weapons first, then the city and dungeons):
	  - a mesh already in the place with its id is skipped, so pressing again after a stop goes on
	    where it stopped and nothing is published twice
	  - identical meshes (the same data under two names) are published once and share the id
	  - AT_ONCE meshes are published at the same time, each with AssetService:CreateAssetAsync as a
	    Mesh. (Roblox's docs, Dec 2026: until CreatePlatformContentAsync is released, CreateAssetAsync
	    in Studio refuses a Model whose tree holds an EditableMesh, so the meshes can't go up as one
	    Model; this is the fastest way that works.)
	  - each published mesh becomes a MeshPart made from its id (CreateMeshPartAsync), named by its
	    role, with MeshAsset = its id, in ReplicatedStorage.BitLevelingMeshKit / BitLevelingWorldKit.
	    They save with the place, and the game uses them over the meshes it would build at run time.
	  - Roblox refusing the first GIVE_UP meshes (not signed in, no permission, a Studio beta
	    feature off) stops it with Roblox's own words; a mesh refused a moment (too many at once) is
	    tried again after a pause for every worker
	opts: kits ({ "kit", "world" }), only ({ [name] = true }), atOnce, log(msg), assets, wait(s), spawn(f, ...), clock(),
	      creatorId, creatorType ("User" / "Group"; default: the place's owner if it's a group, else
	      the person signed in to Studio), stop() -> true to stop, gap (seconds between starts)
	report: { published, made, skipped, shared, total, failed = { [name] = why }, stopped, why?,
	          seconds, kits = { [kitName] = { total, made, skipped, failed } } }
]]
MeshImport.AT_ONCE = 6
MeshImport.GIVE_UP = 4 -- the first this many refused, with none taken: stop and say why
MeshImport.TRIES = 4

-- who owns what's published: the place's group when it's a group's place, else the Studio user
function MeshImport.creator(game_: any, opts: any?): (number?, string?)
	opts = opts or {}
	if opts.creatorId then
		return opts.creatorId, opts.creatorType or "User"
	end
	local okG, gid, isGroup = pcall(function()
		return game_.CreatorId, game_.CreatorType == Enum.CreatorType.Group
	end)
	if okG and isGroup and type(gid) == "number" and gid > 0 then
		return gid, "Group"
	end
	local ok, uid = pcall(function()
		return game_:GetService("StudioService"):GetUserId()
	end)
	if ok and type(uid) == "number" and uid > 0 then
		return uid, "User"
	end
	return nil, nil
end

-- how many of a kit's meshes the place has (with ids), of how many the game carries
function MeshImport.count(game_: any, hunter: Instance, kitName: string): (number, number)
	local okC, KitCodec = pcall(require, hunter:FindFirstChild("KitCodec") :: any)
	local entries = if okC then KitCodec.entries(kitName) else {}
	local kit = MeshImport.container(game_, kitName, false)
	local have = 0
	if kit then
		local want = {}
		for _, e in entries do
			want[e[1]] = true
		end
		for _, d in kit:GetDescendants() do
			if d:IsA("MeshPart") and idOf(d) and want[d.Name] then
				want[d.Name] = nil
				have += 1
			end
		end
	end
	return have, #entries
end

function MeshImport.putIn(game_: any, hunter: Instance, opts: any?): any
	opts = opts or {}
	local AssetService = opts.assets or game_:GetService("AssetService")
	local log = opts.log or function(_m) end
	local wait = opts.wait or task.wait
	local spawn = opts.spawn or task.spawn
	local clock = opts.clock or os.clock
	local atOnce = opts.atOnce or MeshImport.AT_ONCE
	local KitCodec = require(hunter:FindFirstChild("KitCodec") :: any)
	local KitFromData = require(hunter:FindFirstChild("KitFromData") :: any)
	local creatorId, creatorType = MeshImport.creator(game_, opts)
	local report = { published = 0, made = 0, skipped = 0, shared = 0, total = 0, failed = {}, stopped = false, why = nil :: string?, seconds = 0, kits = {} }
	local t0 = clock()
	local tried, taken = 0, 0
	local pauseUntil = 0
	local lastErr: string? = nil

	local function params(name: string): any
		local p: any = { Name = "BitLeveling " .. name, Description = "BitLeveling Blender mesh (tools/blender), published by the BitLeveling Studio plugin" }
		if creatorId then
			p.CreatorId = creatorId
			p.CreatorType = if creatorType == "Group" then Enum.AssetCreatorType.Group else Enum.AssetCreatorType.User
		end
		return p
	end
	local function stopNow(): boolean
		if report.why then
			return true
		end
		if opts.stop then
			local ok, yes = pcall(opts.stop)
			if ok and yes then
				report.stopped = true
				report.why = "stopped"
				return true
			end
		end
		return false
	end
	-- one mesh: built into an EditableMesh and published -> its id, or nil and why
	local function publish(e: any): (number?, string?)
		local okMesh, mesh = pcall(KitCodec.load, e)
		if not okMesh then
			return nil, "its data didn't unpack: " .. tostring(mesh)
		end
		local okEm, em = pcall(function()
			return AssetService:CreateEditableMesh()
		end)
		if not okEm or em == nil then
			return nil, "EditableMesh can't be made in this Studio: " .. tostring(em)
		end
		local okFill, err = pcall(KitFromData.fill, em, mesh, e)
		if not okFill then
			pcall(em.Destroy, em)
			return nil, "couldn't build it: " .. tostring(err)
		end
		local id, why = nil, nil
		for t = 1, MeshImport.TRIES do
			while clock() < pauseUntil and not report.why do
				wait(0.25)
			end
			if report.why then
				why = why or report.why
				break
			end
			tried += 1
			local okUp, result, extra = pcall(AssetService.CreateAssetAsync, AssetService, em, Enum.AssetType.Mesh, params(e[1]))
			if okUp and result == Enum.CreateAssetResult.Success and type(extra) == "number" and extra > 0 then
				id = extra
				taken += 1
				break
			end
			why = if okUp then tostring(result) .. (if extra ~= nil then ": " .. tostring(extra) else "") else tostring(result)
			lastErr = why
			if taken == 0 and tried >= MeshImport.GIVE_UP then
				report.why = "Roblox didn't take the first " .. tried .. " meshes: " .. tostring(why)
				break
			end
			-- (too many at once, or a moment's trouble: every worker waits, then it goes again)
			pauseUntil = math.max(pauseUntil, clock() + 2 * t * t)
		end
		pcall(em.Destroy, em)
		return id, if id then nil else ("couldn't publish: " .. tostring(why))
	end
	local function meshPart(id: number): (any, string?)
		local ok, part = pcall(meshPartFrom, AssetService, Content.fromUri("rbxassetid://" .. id), "rbxassetid://" .. id)
		if ok and part then
			return part, nil
		end
		return nil, tostring(part)
	end
	local function place(kit: Instance, e: any, part: any, id: number, n: number)
		local name = e[1]
		local old = kit:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CFrame = CFrame.new((n % 24) * 4, 0, (n // 24) * 4)
		part:SetAttribute("MeshAsset", id)
		part:SetAttribute("KitBaked", true)
		if type(e.bones) == "table" and #e.bones > 0 and KitFromData.addBones then
			pcall(KitFromData.addBones, part, e.bones)
		end
		part.Parent = kit
	end

	for _, kitName in opts.kits or { "kit", "world" } do
		if stopNow() then
			break
		end
		local entries = KitCodec.entries(kitName)
		if opts.only then
			-- (just these: the tests, or a retry of a few)
			local some = {}
			for _, e in entries do
				if opts.only[e[1]] then
					table.insert(some, e)
				end
			end
			entries = some
		end
		local kr = { total = #entries, made = 0, skipped = 0, failed = 0 }
		report.kits[kitName] = kr
		report.total += #entries
		if #entries == 0 then
			continue
		end
		local kit = MeshImport.container(game_, kitName, true) :: Instance
		local have: { [string]: number } = {}
		for _, d in kit:GetDescendants() do
			local id = d:IsA("MeshPart") and idOf(d)
			if id then
				have[d.Name] = id
			end
		end
		-- identical meshes: the first of each is published, the rest share its id
		local twinsOf: { [string]: { any } } = {}
		local isTwin: { [string]: boolean } = {}
		do
			local first: { [string]: string } = {}
			for _, e in entries do
				local ok, text = pcall(KitCodec.text, e)
				if ok and type(text) == "string" and type(e.bones) ~= "table" then
					local f = first[text]
					if f then
						isTwin[e[1]] = true
						twinsOf[f] = twinsOf[f] or {}
						table.insert(twinsOf[f], e)
					else
						first[text] = e[1]
					end
				end
			end
		end
		local n = 0
		for _ in have do
			n += 1
		end
		local function copies(e: any, part: any, id: number)
			for _, c in twinsOf[e[1]] or {} do
				if not have[c[1]] then
					local okC, copy = pcall(function()
						return part:Clone()
					end)
					if okC and copy then
						place(kit, c, copy, id, n)
						n += 1
						have[c[1]] = id
						kr.made += 1
						report.made += 1
						report.shared += 1
					end
				end
			end
		end
		local queue = {}
		for _, e in entries do
			if have[e[1]] then
				kr.skipped += 1
				report.skipped += 1
				-- (a twin whose first is here but it isn't: copied below)
			elseif not isTwin[e[1]] then
				table.insert(queue, e)
			end
		end
		for _, e in entries do
			local id = have[e[1]]
			if id and twinsOf[e[1]] then
				local part = kit:FindFirstChild(e[1])
				if part then
					copies(e, part, id)
				end
			end
		end
		log(string.format("%s: %d meshes, %d already in the place, %d to publish (%d at once)", if kitName == "kit" then "Characters, clothes, monsters, weapons" else "City and dungeons", #entries, kr.skipped, #queue, atOnce))
		local running = 0
		local function one(e: any)
			local id, why = publish(e)
			if id then
				local part, perr = meshPart(id)
				if part then
					place(kit, e, part, id, n)
					n += 1
					have[e[1]] = id
					kr.made += 1
					report.made += 1
					report.published += 1
					copies(e, part, id)
				else
					report.failed[e[1]] = "published as " .. id .. ", but its MeshPart couldn't be made: " .. tostring(perr)
					kr.failed += 1
				end
			else
				report.failed[e[1]] = why or "?"
				kr.failed += 1
			end
			if not have[e[1]] then
				for _, c in twinsOf[e[1]] or {} do
					report.failed[c[1]] = "its twin " .. e[1] .. " wasn't published"
					kr.failed += 1
				end
			end
			running -= 1
		end
		for i, e in queue do
			if stopNow() then
				break
			end
			while running >= atOnce do
				wait(0.05)
			end
			if stopNow() then
				break
			end
			running += 1
			spawn(one, e)
			if i % 25 == 0 then
				log(string.format("  %d of %d published so far (%d s)", report.published, #queue, math.floor(clock() - t0)))
			end
			if opts.gap then
				wait(opts.gap)
			end
		end
		while running > 0 do
			wait(0.1)
		end
		log(string.format("%s kit: %d of %d in the place now (%d failed)", kitName, kr.skipped + kr.made, kr.total, kr.failed))
	end
	pcall(KitCodec.forget)
	report.seconds = clock() - t0
	report.lastError = lastErr
	return report
end

-- ── EFFECT TEXTURES (tools/vfx/out/*.png -> Hunter/VfxAssets.luau) ──
-- one picture into an EditableImage: src = { w, h, raw = RGBA bytes as a string } (the bridge
-- decodes the PNG), or { temp = "rbxtemp://..." } (a file picked in Studio: File:GetTemporaryId())
function MeshImport.imageFrom(AssetService: any, src: any): any
	if src.raw then
		local size = Vector2.new(src.w, src.h)
		local img = AssetService:CreateEditableImage({ Size = size })
		img:WritePixelsBuffer(Vector2.zero, size, buffer.fromstring(src.raw))
		return img
	end
	local ok, img = pcall(function()
		return AssetService:CreateEditableImageAsync(Content.fromUri(src.temp))
	end)
	if not ok or not img then
		ok, img = pcall(function()
			return AssetService:CreateEditableImageAsync(src.temp)
		end)
	end
	if not ok then
		error(img, 0)
	end
	return img
end

-- publish pictures as Images (an Image's id is what a ParticleEmitter or Beam takes, unlike a
-- Decal's). list = { { name, src } }; opts as build() (creatorId, creatorType, log, assets, wait,
-- done = { [name] = id } already published: skipped), and prefix / description (the published
-- images' names and description) and what (the log's word for them: the UI art uses all three)
-- -> { ids = { [name] = id }, failed = {} }
function MeshImport.publishImages(game_: any, list: { any }, opts: any?): any
	opts = opts or {}
	local AssetService = opts.assets or game_:GetService("AssetService")
	local log = opts.log or function(_m) end
	local out = { ids = {}, failed = {}, published = 0 }
	local creatorId, creatorType = opts.creatorId, opts.creatorType
	if not creatorId then
		local ok, uid = pcall(function()
			return game_:GetService("StudioService"):GetUserId()
		end)
		if ok and type(uid) == "number" and uid > 0 then
			creatorId, creatorType = uid, "User"
		end
	end
	for _, item in list do
		local name = item.name
		if opts.done and type(opts.done[name]) == "number" and opts.done[name] > 0 then
			out.ids[name] = opts.done[name]
			continue
		end
		local okImg, img = pcall(MeshImport.imageFrom, AssetService, item.src)
		if not okImg then
			out.failed[name] = "couldn't read the picture: " .. tostring(img)
			continue
		end
		local params: any = { Name = (opts.prefix or "BitLeveling fx ") .. name, Description = opts.description or "BitLeveling effect texture (tools/vfx)" }
		if creatorId then
			params.CreatorId = creatorId
			params.CreatorType = if creatorType == "Group" then Enum.AssetCreatorType.Group else Enum.AssetCreatorType.User
		end
		local tries = 0
		while true do
			tries += 1
			local okUp, result, assetId = pcall(AssetService.CreateAssetAsync, AssetService, img, Enum.AssetType.Image, params)
			if okUp and result == Enum.CreateAssetResult.Success and type(assetId) == "number" then
				out.ids[name] = assetId
				out.published += 1
				break
			end
			if tries >= 4 then
				out.failed[name] = "couldn't publish: " .. tostring(result)
				break
			end
			log(string.format("  %s: %s, trying again", name, tostring(result)))
			wait_(3 * tries * tries, opts)
		end
		pcall(img.Destroy, img)
		wait_(opts.gap or 0.4, opts)
	end
	log(string.format("%s: %d published", opts.what or "effect textures", out.published))
	return out
end

-- ── UI ART (tools/ui/art/*.png -> Hunter/UiArt.luau) ──
-- Hunter/UiArt.luau's source with these image ids written in, each in its piece's own block
-- (`\t\t<name> = {\n\t\t\tid = <id>,`, as tools/ui/art/uiart.py writes it). Names it doesn't
-- have are left out: -> (source, { names written }, { names it doesn't have })
function MeshImport.uiArtSource(source: string, ids: { [string]: number }): (string, { string }, { string })
	local wrote, missing = {}, {}
	local names = {}
	for name in ids do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local id = ids[name]
		local n
		if type(id) == "number" and id > 0 and string.match(name, "^[%a_][%w_]*$") then
			source, n = string.gsub(source, "(\n\t\t" .. name .. " = {\n\t\t\tid = )%d+,", "%1" .. string.format("%d", id) .. ",", 1)
		end
		table.insert(if n == 1 then wrote else missing, name)
	end
	return source, wrote, missing
end

-- Hunter/VfxAssets.luau with these ids filled in: `names` in order (the module's own), keeping
-- every id already there that isn't replaced
function MeshImport.vfxSource(names: { string }, old: { [string]: number }?, ids: { [string]: number }): string
	local lines = {
		"--[[",
		"\tEFFECT TEXTURE IDS (BitLeveling): the image asset id of each combat effect texture drawn by",
		"\ttools/vfx/make_textures.py (tools/vfx/out/<name>.png). 0 = not published yet: the game then",
		"\tdraws that effect with Roblox's own built-in particle textures, beams and parts instead (see",
		"\tclient/CombatFx.luau, TEX). Written by the Studio plugin (MESH KIT > Effect textures), the",
		"\tbridge (tools/studio_bridge/bridge.py import vfx) or tools/vfx/upload_textures.py.",
		"\tA Decal's own asset id does NOT work as a texture at run time: it must be the image's id.",
		"]]",
		"return {",
		"\ttextures = {",
	}
	for _, name in names do
		local id = ids[name] or (old and old[name]) or 0
		table.insert(lines, string.format("\t\t%s = %d,", name, id))
	end
	table.insert(lines, "\t},")
	table.insert(lines, "\tdecals = {},")
	table.insert(lines, "}")
	return table.concat(lines, "\n") .. "\n"
end

-- every published mesh's id in the place's kits: { kit = { [name] = id }, world = { ... } }
function MeshImport.ids(game_: any): { [string]: { [string]: number } }
	local out = {}
	for kitName in MeshImport.KITS do
		out[kitName] = {}
		local kit = MeshImport.container(game_, kitName, false)
		if kit then
			for _, d in kit:GetDescendants() do
				if d:IsA("MeshPart") then
					local id = idOf(d)
					if id then
						out[kitName][d.Name] = id
					end
				end
			end
		end
	end
	return out
end

-- src/shared/Hunter/MeshIds.luau, from the place's kits
function MeshImport.idsSource(game_: any): string
	local ids = MeshImport.ids(game_)
	local lines = {
		"--[[",
		"\tTHE BLENDER KITS' PUBLISHED MESHES (written by the Studio plugin's MeshImport: MESH KIT >",
		"\tBuild from data). Hunter/KitFromIds puts them in ReplicatedStorage at start, so a place built",
		"\tfresh from the repo has its meshes without importing again. Empty: the game uses parts.",
		"]]",
		"return {",
	}
	for _, kitName in { "kit", "world" } do
		local names = {}
		for name in ids[kitName] do
			table.insert(names, name)
		end
		table.sort(names)
		table.insert(lines, "\t" .. kitName .. " = {")
		for _, name in names do
			table.insert(lines, string.format("\t\t[%q] = %d,", name, ids[kitName][name]))
		end
		table.insert(lines, "\t},")
	end
	table.insert(lines, "}")
	return table.concat(lines, "\n") .. "\n"
end

return MeshImport
