--[[
	THE BITLEVELING STUDIO PLUGIN, CHECKED ON REAL ROBLOX INSTANCE TYPES (src/plugin).
		bash tools/build_plugin.sh && lune run tests/plugin_check
	  1. the built plugin carries the game with every script switched off (nothing runs inside
	     Studio's plugin host) and its code at the top
	  2. Install puts the game in a place's ServerScriptService with those scripts back on, the
	     place settings the game expects, and Update replaces it (one copy, never two)
	  3. the mesh kit registers from an imported model (role names, importer suffixes) and goes
	  4. the preview galleries build every monster, outfit, weapon and Gate, standing on the floor
	  5. validate and a few simulated lives run on the game's own modules
	  6. the panel builds, and its Install button installs
]]

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local task = require("@lune/task")
local I = roblox.Instance

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end

-- (a copy nobody has built in yet: a sweep of all the tests runs on one)
if not fs.isFile("build/BitLevelingStudio.rbxmx") then
	process.exec("bash", { "tools/build_plugin.sh" })
end
if not fs.isFile("build/BitLevelingStudio.rbxmx") then
	print("the plugin couldn't be built: bash tools/build_plugin.sh")
	process.exit(1)
end
local pluginRoot = roblox.deserializeModel(fs.readFile("build/BitLevelingStudio.rbxmx"))[1]
local bundled = pluginRoot:FindFirstChild("LifeSimKit")

-- 1. what the plugin carries
local running = {}
for _, d in pluginRoot:GetDescendants() do
	if d:IsA("Script") and not d.Disabled and d.Name ~= "Main" then
		table.insert(running, d:GetFullName())
	end
end
check(pluginRoot:FindFirstChild("Main") ~= nil and pluginRoot:FindFirstChild("Lib") ~= nil, "the plugin has its Main script and Lib")
check(bundled ~= nil and bundled:FindFirstChild("Shared") ~= nil and bundled:FindFirstChild("Server") ~= nil and bundled:FindFirstChild("Client") ~= nil, "the plugin carries the whole game")
check(#running == 0, "no game script runs inside the plugin" .. (if #running > 0 then ": " .. table.concat(running, ", ") else ""))
check(type(bundled and bundled:GetAttribute("BitLevelingVersion")) == "string", "the copy is stamped with its version")

-- the game's modules through the loader, with real instances
local RandomStub = { new = function()
	return {
		NextInteger = function(_, a, b)
			return math.random(a, b)
		end,
		NextNumber = function(_, a, b)
			return (a or 0) + math.random() * ((b or 1) - (a or 0))
		end,
	}
end }
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local dm = I.new("DataModel")
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local svcStubs = {
	RunService = { RenderStepped = signal, Heartbeat = signal, IsStudio = function()
		return true
	end, IsRunning = function()
		return false
	end, IsServer = function()
		return false
	end },
	TweenService = { Create = function()
		return { Play = function() end, Cancel = function() end, Completed = signal }
	end },
	ChangeHistoryService = { TryBeginRecording = function()
		return "rec"
	end, FinishRecording = function() end },
	Selection = { Get = function()
		return {}
	end },
	HttpService = { JSONEncode = function()
		return "{}"
	end },
	LogService = { MessageOut = signal },
	InsertService = {},
}
-- ReplicatedStorage: the real one, except that LifeSim is the loader's copy of the game
local rsReal = dm:GetService("ReplicatedStorage")
local rsStub = setmetatable({}, { __index = function(_, k)
	if k == "WaitForChild" then
		return function(_, name)
			return if name == "LifeSim" then shared else rsReal:WaitForChild(name)
		end
	end
	local v = rsReal[k]
	if type(v) == "function" then
		return function(_, ...)
			return v(rsReal, ...)
		end
	end
	return v
end })
-- Workspace with BulkMoveTo (GateVfx moves its parts in one call; @lune/roblox lacks it)
local wsReal = dm:GetService("Workspace")
local wsStub = setmetatable({ BulkMoveTo = function(_, parts, cfs)
	for i, p in parts do
		p.CFrame = cfs[i]
	end
end }, { __index = function(_, k)
	local v = wsReal[k]
	if type(v) == "function" then
		return function(_, ...)
			return v(wsReal, ...)
		end
	end
	return v
end })
local gameStub = { GetService = function(_, name)
	if svcStubs[name] then
		return svcStubs[name]
	elseif name == "ReplicatedStorage" then
		return rsStub
	elseif name == "Workspace" then
		return wsStub
	end
	return dm:GetService(name)
end }
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	game = gameStub, workspace = wsStub,
	task = { spawn = function(f, ...)
		return f(...)
	end, wait = function() end, delay = function() end },
}
local plug = Loader.preload(Loader.node("src/plugin", "Plugin", nil))
local Install = Loader.require(plug.Lib.Install)
local Kit = Loader.require(plug.Lib.Kit)
local Previews = Loader.require(plug.Lib.Previews)
local Checks = Loader.require(plug.Lib.Checks)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)

-- 2. install / update
check(not Install.status(dm).installed, "a fresh place has no game")
local r1 = Install.install(dm, bundled)
local kit1 = dm:GetService("ServerScriptService"):FindFirstChild("LifeSimKit")
local inst = kit1 and kit1:FindFirstChild("Install")
local cl = kit1 and kit1:FindFirstChild("Client")
check(r1.ok and not r1.replaced and Install.status(dm).installed, "Install puts the game in ServerScriptService")
check(inst ~= nil and not inst.Disabled and inst:GetAttribute("PluginDisabled") == nil, "its installer runs on Play")
check(cl ~= nil and not cl.Disabled, "its client script is on (Install hands it to every player)")
check(dm:GetService("Players").CharacterAutoLoads == false, "the place gets the settings the game expects")
local r2 = Install.install(dm, bundled)
local copies = 0
for _, c in dm:GetService("ServerScriptService"):GetChildren() do
	if c.Name == "LifeSimKit" then
		copies += 1
	end
end
check(r2.replaced and copies == 1, "Update replaces the game (one copy, never two)")

-- 3. the mesh kit
local imported = I.new("Model")
for i, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = if i % 3 == 0 then role .. ".001" elseif i % 3 == 1 then role else role .. "_2"
	m.Parent = if i % 2 == 0 then imported else (function()
		local sub = imported:FindFirstChild("Nested") or I.new("Model")
		sub.Name = "Nested"
		sub.Parent = imported
		return sub
	end)()
end
-- the cloth mesh comes with bones (and the importer's welds, which go)
local capeT = imported:FindFirstChild("cape_skinned", true) or imported:FindFirstChild("cape_skinned_2", true) or imported:FindFirstChild("cape_skinned.001", true)
if capeT then
	local b = I.new("Bone")
	b.Name = "root"
	b.Parent = capeT
	I.new("WeldConstraint").Parent = capeT
end
local reg = Kit.register(dm, { imported }, MeshLibrary.ROLES)
local kitCape = dm:GetService("ReplicatedStorage"):FindFirstChild("BitLevelingMeshKit")
kitCape = kitCape and kitCape:FindFirstChild("cape_skinned")
check(capeT == nil or (kitCape ~= nil and kitCape:FindFirstChildOfClass("Bone") ~= nil and kitCape:FindFirstChildOfClass("WeldConstraint") == nil), "a cloth mesh keeps its bones when registered (and loses the importer's welds)")
check(reg.found == #MeshLibrary.ROLES and #reg.missing == 0, string.format("the kit registers from an imported model (%d of %d roles, importer suffixes and nesting)", reg.found, #MeshLibrary.ROLES))
local st = Kit.status(dm, MeshLibrary.ROLES)
check(st.present and dm:GetService("ReplicatedStorage"):FindFirstChild("BitLevelingMeshKit") ~= nil, "the kit is saved in the place (ReplicatedStorage.BitLevelingMeshKit)")
Kit.remove(dm)
check(not Kit.status(dm, MeshLibrary.ROLES).present, "and it can be removed")

-- 3b. the kits as data (MeshImport): built into EditableMeshes, published, kept in the place by
-- name with their ids; MeshIds.luau from them; and the game making them again from the ids
do
	local serde = require("@lune/serde")
	Loader.globals.Content = {
		fromUri = function(u)
			return { uri = u }
		end,
		fromObject = function(o)
			return { object = o }
		end,
	}
	local MeshImport = Loader.require(plug.Lib.MeshImport)
	local KitFromIds = Loader.require(shared.Hunter.KitFromIds)
	local http = { JSONDecode = function(_, t)
		return serde.decode("json", t)
	end }
	local function cube(scale: number, uv: boolean): any
		local v = { -0.5, -0.5, -0.5, 0.5, -0.5, -0.5, 0.5, 0.5, -0.5, -0.5, 0.5, -0.5 }
		for i, x in v do
			v[i] = x * scale
		end
		local e: any = { v = v, n = { 0, 0, -1, 0, 0, -1, 0, 0, -1, 0, 0, -1 }, t = { 0, 2, 1, 0, 3, 2 } }
		if uv then
			e.uv = { 0, 0, 1000, 0, 1000, 1000, 0, 1000 }
		end
		return e
	end
	local worldText = serde.encode("json", { format = "v/10000", meshes = {
		facade_office = cube(10000, true), lamp_street = cube(10000, true), arch_rock = cube(10000, true),
		broken = { v = { 0, 0, 0 }, t = { 0, 1, 2 } },
	}, roles = {} })
	local kitText = serde.encode("json", { format = 1, roles = { hand_beast = cube(1, false), cape_skinned = (function()
		local c = cube(1, false)
		c.bones = { { name = "root" } }
		return c
	end)() } })
	local kitName, entries, order = MeshImport.decode(worldText, http)
	check(kitName == "world" and #order == 4 and math.abs(entries.facade_office.v[1] + 0.5) < 1e-9 and math.abs(entries.facade_office.uv[3] - 1) < 1e-9, "world_mesh.json decodes (its packed numbers unpacked)")
	local made, fails, built = 0, 0, {}
	local assets = {
		CreateEditableMesh = function()
			local em = { verts = 0, tris = 0, normals = 0, uvs = 0 }
			function em:AddVertex(_p)
				self.verts += 1
				return self.verts
			end
			function em:AddNormal(_n)
				self.normals += 1
				return self.normals
			end
			function em:AddUV(_u)
				self.uvs += 1
				return self.uvs
			end
			function em:AddTriangle(a, b, c)
				assert(a and b and c, "a triangle with a missing corner")
				self.tris += 1
				return self.tris
			end
			function em:SetFaceNormals() end
			function em:SetFaceUVs() end
			function em:Destroy() end
			table.insert(built, em)
			return em
		end,
		CreateAssetAsync = function(_, em, assetType, params)
			assert(assetType == roblox.Enum.AssetType.Mesh and em.tris > 0 and params.CreatorId == 99, "published as a mesh, by its creator")
			if params.Name == "BitLeveling lamp_street" and fails == 0 then
				fails += 1
				error("too many requests")
			end
			made += 1
			return roblox.Enum.CreateAssetResult.Success, 5000 + made
		end,
		CreateMeshPartAsync = function(_, content, _opts)
			assert(type(content) == "table" and (content.uri or content.object), "a MeshPart from a mesh's content")
			return I.new("MeshPart")
		end,
	}
	local noWait = function() end
	local r1 = MeshImport.build(dm, kitName, entries, { order = order, limit = 2, assets = assets, creatorId = 99, wait = noWait })
	local wkit = dm:GetService("ReplicatedStorage"):FindFirstChild("BitLevelingWorldKit")
	check(r1.made == 2 and r1.left == 1 and r1.failed.broken ~= nil and wkit ~= nil and #wkit:GetChildren() == 2, string.format("a run builds and publishes up to its limit (%d made, %d left) and names what it can't build", r1.made, r1.left))
	local r2 = MeshImport.build(dm, kitName, entries, { order = order, assets = assets, creatorId = 99, wait = noWait })
	check(fails == 1 and r2.ids.lamp_street ~= nil, "a publish that fails a moment is tried again")
	check(r2.made == 1 and r2.skipped == 2 and r2.left == 0 and made == 3, "the next run picks up where it left off (nothing published twice)")
	local fo = wkit:FindFirstChild("facade_office")
	check(fo ~= nil and fo:IsA("MeshPart") and type(fo:GetAttribute("MeshAsset")) == "number" and fo.Anchored and not fo.CanCollide, "each mesh is a MeshPart named by its role, with its id")
	check(built[1].verts == 4 and built[1].tris == 2 and built[1].uvs == 4 and built[1].normals == 4, "built with its vertices, triangles, normals and uvs")
	local kName, kEntries, kOrder = MeshImport.decode(kitText, http)
	local r3 = MeshImport.build(dm, kName, kEntries, { order = kOrder, assets = assets, creatorId = 99, wait = noWait })
	check(kName == "kit" and r3.made == 1 and r3.failed.cape_skinned ~= nil and dm:GetService("ReplicatedStorage"):FindFirstChild("BitLevelingMeshKit"):FindFirstChild("hand_beast") ~= nil, "kit_mesh.json goes to the character kit (a skinned cloth mesh is left to kit.fbx)")
	local src = MeshImport.idsSource(dm)
	local okSrc, ids = pcall(function()
		return (require("@lune/luau").load(src))()
	end)
	check(okSrc and type(ids) == "table" and ids.world.facade_office == fo:GetAttribute("MeshAsset") and ids.kit.hand_beast ~= nil, "MeshIds.luau is written from the place's kits, and loads")
	local preview = MeshImport.build(dm, "world", { extra = cube(1, false) }, { assets = assets, upload = false, wait = noWait })
	check(preview.preview == 1 and preview.published == 0 and wkit:FindFirstChild("extra"):GetAttribute("Preview") == true, "a preview builds without publishing")
	-- the game, from ids: a place without the kit makes it at start
	local rs = dm:GetService("ReplicatedStorage")
	local had = rs:FindFirstChild("BitLevelingWorldKit")
	if had then
		had.Parent = nil
	end
	local m1, f1 = KitFromIds.ensure("world", { ids = ids.world, assets = assets, storage = rs })
	local back = rs:FindFirstChild("BitLevelingWorldKit")
	check(m1 == 3 and f1 == 0 and back ~= nil and back:FindFirstChild("lamp_street") ~= nil, "the server makes the kit again from MeshIds when the place doesn't have it")
	local m2 = KitFromIds.ensure("world", { ids = ids.world, assets = assets, storage = rs })
	check(m2 == 0, "and leaves a kit that's already there alone")
	if back then
		back.Parent = nil
	end
	if had then
		had.Parent = rs
	end
	check(KitFromIds.ensure("kit", { ids = {}, assets = assets, storage = rs }) == 0, "no ids: nothing happens (parts)")

	-- the ONE BUTTON (MeshImport.putIn): the meshes the game carries (Hunter/KitPack), no file to
	-- pick, published a few at once, kept in the place by role with their ids; twins share an id;
	-- a cloth mesh keeps its bones; a second press publishes nothing again; refused from the
	-- start, it stops and says why
	do
		local hunter = shared.Hunter
		local KitCodec = Loader.require(hunter.KitCodec)
		local kitE, worldE = KitCodec.entries("kit"), KitCodec.entries("world")
		local only: { [string]: boolean } = {}
		for i = 1, 3 do
			only[kitE[i][1]] = true
		end
		local cape = nil
		for _, e in kitE do
			if type(e.bones) == "table" and #e.bones > 0 then
				cape = e[1]
				only[cape] = true
				break
			end
		end
		local twinA, twinB = nil, nil
		do
			local seen = {}
			for _, e in worldE do
				local text = KitCodec.text(e)
				if seen[text] then
					twinA, twinB = seen[text], e[1]
					break
				end
				seen[text] = e[1]
			end
		end
		if twinA then
			only[twinA], only[twinB] = true, true
		end
		only[worldE[1][1]] = true
		local fakeT = 0
		local inFlight, most, ups, refusedOnce = 0, 0, 0, false
		local refuse = false
		local function newEm()
			local em: any = { verts = 0, tris = 0, bones = 0 }
			function em:AddVertex()
				self.verts += 1
				return self.verts
			end
			function em:AddTriangle()
				self.tris += 1
				return self.tris
			end
			function em:AddNormal()
				return 1
			end
			function em:AddUV()
				return 1
			end
			function em:SetFaceNormals() end
			function em:SetFaceUVs() end
			function em:AddBone()
				self.bones += 1
				return self.bones
			end
			function em:SetVertexBones() end
			function em:SetVertexBoneWeights() end
			function em:Destroy() end
			return em
		end
		local oneAssets = {
			CreateEditableMesh = function()
				return newEm()
			end,
			CreateAssetAsync = function(_, em, assetType, params)
				assert(assetType == roblox.Enum.AssetType.Mesh and em.tris > 0 and params.CreatorId == 99 and string.find(params.Name, "BitLeveling ", 1, true) == 1, "each mesh published as a Mesh, by its creator")
				inFlight += 1
				most = math.max(most, inFlight)
				task.wait()
				inFlight -= 1
				if refuse then
					return roblox.Enum.CreateAssetResult.PermissionDenied, "You don't have permission"
				end
				if not refusedOnce then
					refusedOnce = true
					error("Too many requests", 0)
				end
				ups += 1
				return roblox.Enum.CreateAssetResult.Success, 80000 + ups
			end,
			CreateMeshPartAsync = function(_, content)
				assert(type(content) == "table" and content.uri and string.find(content.uri, "rbxassetid://8", 1, true), "a MeshPart from the published id")
				return I.new("MeshPart")
			end,
		}
		local o = {
			assets = oneAssets, creatorId = 99, only = only, atOnce = 3,
			clock = function()
				return fakeT
			end,
			wait = function(s)
				fakeT += (s or 0.03)
				task.wait()
			end,
			spawn = function(f, ...)
				task.spawn(f, ...)
			end,
		}
		local rs1 = dm:GetService("ReplicatedStorage")
		for _, n in { "BitLevelingMeshKit", "BitLevelingWorldKit" } do
			local k = rs1:FindFirstChild(n)
			if k then
				k:Destroy()
			end
		end
		local want = 0
		for _ in only do
			want += 1
		end
		local r = MeshImport.putIn(dm, hunter, o)
		local mk, wk = rs1:FindFirstChild("BitLevelingMeshKit"), rs1:FindFirstChild("BitLevelingWorldKit")
		local inPlace = 0
		for _, k in { mk, wk } do
			for _, d in (k and k:GetChildren()) or {} do
				if d:IsA("MeshPart") and type(d:GetAttribute("MeshAsset")) == "number" and only[d.Name] then
					inPlace += 1
				end
			end
		end
		check(r.why == nil and inPlace == want and r.made == want, string.format("one press puts every mesh in the place, from the data the game carries (%d of %d, %s)", inPlace, want, tostring(r.why)))
		check(most > 1 and most <= 3, string.format("a few are published at once (at most %d at a time)", most))
		check(refusedOnce and next(r.failed) == nil, "a mesh refused a moment (too many requests) is tried again")
		if twinA then
			local a, b = wk and wk:FindFirstChild(twinA), wk and wk:FindFirstChild(twinB)
			check(a ~= nil and b ~= nil and a:GetAttribute("MeshAsset") == b:GetAttribute("MeshAsset") and r.shared >= 1 and ups == want - r.shared, "identical meshes are published once and share the id")
		end
		local capePart = cape and mk and mk:FindFirstChild(cape)
		check(capePart ~= nil and capePart:FindFirstChildOfClass("Bone") ~= nil, "a cloth mesh is kept with its bones")
		local k1, k2 = MeshImport.count(dm, hunter, "kit")
		check(k1 == 4 and k2 == #kitE, string.format("the panel counts what's in (%d of %d characters)", k1, k2))
		local before = ups
		local r2 = MeshImport.putIn(dm, hunter, o)
		check(ups == before and r2.skipped == want and r2.made == 0, "pressed again, nothing is published twice")
		for _, k in { mk, wk } do
			if k then
				k:Destroy()
			end
		end
		refuse = true
		local r3 = MeshImport.putIn(dm, hunter, o)
		check(r3.why ~= nil and string.find(r3.why, "permission", 1, true) ~= nil and r3.made == 0, "refused from the start, it stops and says Roblox's own words: " .. tostring(r3.why))
		for _, n in { "BitLevelingMeshKit", "BitLevelingWorldKit" } do
			local k = rs1:FindFirstChild(n)
			if k then
				k:Destroy()
			end
		end
	end

	-- the effect textures: pictures into EditableImages, published as Images, ids into VfxAssets
	local wrote, published = {}, 0
	local imgAssets = {
		CreateEditableImage = function(_, o)
			local img = { size = o.Size }
			function img:WritePixelsBuffer(_at, size, buf)
				assert(buffer.len(buf) == size.X * size.Y * 4, "four bytes a pixel")
				table.insert(wrote, size)
			end
			function img:Destroy() end
			return img
		end,
		CreateEditableImageAsync = function(_, content)
			assert(type(content) == "table" and content.uri == "rbxtemp://7", "a picked file by its temporary id")
			return { Destroy = function() end }
		end,
		CreateAssetAsync = function(_, _img, assetType, params)
			assert(assetType == roblox.Enum.AssetType.Image and params.CreatorId == 99, "published as an Image (not a Decal)")
			published += 1
			return roblox.Enum.CreateAssetResult.Success, 8000 + published
		end,
	}
	local pics = MeshImport.publishImages(dm, {
		{ name = "glow", src = { w = 2, h = 2, raw = string.rep("\255", 16) } },
		{ name = "smoke", src = { temp = "rbxtemp://7" } },
		{ name = "ring", src = { w = 1, h = 1, raw = "\0\0\0\0" } },
	}, { assets = imgAssets, creatorId = 99, wait = noWait, done = { ring = 4242 } })
	check(published == 2 and pics.ids.glow == 8001 and pics.ids.smoke == 8002 and pics.ids.ring == 4242 and #wrote == 1, "effect textures publish as Images (a raw picture, a picked file), skipping ones already done")
	local vsrc = MeshImport.vfxSource({ "glow", "smoke", "ring", "dot" }, { dot = 77, ring = 4242 }, pics.ids)
	local okV, vfx = pcall(function()
		return (require("@lune/luau").load(vsrc))()
	end)
	check(okV and vfx.textures.glow == 8001 and vfx.textures.dot == 77 and vfx.textures.ring == 4242 and string.find(vsrc, "glow = 8001,\n\t\tsmoke", 1, true) ~= nil, "VfxAssets.luau is written in its own order, keeping ids already there")
end

-- 4. galleries
-- (as many as the game has: every monster kind, preset, weapon and accessory, and the Gates)
local function countOf(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local G_Monsters = Loader.require(server.HunterLive.Monsters)
local nMon = 0
for r = 1, 6 do
	nMon += #(G_Monsters.KINDS[r] or {})
end
local G_Looks = Loader.require(shared.Hunter.Looks)
local G_Weapons = Loader.require(shared.Hunter.Weapons)
local G_Acc = Loader.require(shared.Hunter.Accessories)
local expect = { monsters = nMon, outfits = #G_Looks.PRESETS, weapons = #G_Weapons.list, accessories = #G_Acc.list, gates = 7 }
local _ = countOf
-- (the Gates use Workspace:BulkMoveTo, which @lune/roblox lacks: they're built in a plain folder
-- standing in for the workspace, so GateVfx moves them through the stub above)
local gateWorld = I.new("Folder")
local gateGame = { GetService = function(_, name)
	return if name == "Workspace" then gateWorld else dm:GetService(name)
end }
for what, n in expect do
	local g = if what == "gates" then gateGame else dm
	local ok, res = pcall(Previews.build, g, what, shared, server, client, roblox.Vector3.new(0, 0, 0))
	local into = g:GetService("Workspace"):FindFirstChild("BitLevelingPreview")
	into = into and into:FindFirstChild(what)
	local floorOk = true
	local offFloor = {}
	if ok and into and what ~= "gates" then
		for _, m in into:GetChildren() do
			local lowest = math.huge
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 1 then
					lowest = math.min(lowest, d.CFrame.Position.Y - math.max(d.Size.X, d.Size.Y, d.Size.Z))
				end
			end
			-- (lowest is rough: a part's centre less its longest side; the biggest S-rank monsters have parts 16 studs long)
			if lowest > 1 or lowest < -16 then
				floorOk = false
				table.insert(offFloor, m.Name .. string.format(" %.1f", lowest))
			end
		end
	end
	check(ok and res == n and into ~= nil and #into:GetChildren() == n and floorOk, string.format("the %s gallery builds %d, standing on the floor", what, n) .. (if not ok then ": " .. tostring(res) elseif res ~= n then string.format(" (built %s)", tostring(res)) elseif not floorOk then " (some float or sink: " .. table.concat(offFloor, ", ", 1, math.min(#offFloor, 5)) .. ")" else ""))
end
Previews.clear(dm)
check(dm:GetService("Workspace"):FindFirstChild("BitLevelingPreview") == nil, "Clear previews clears them")

-- 5. checks on the game's own modules
local okV, v = pcall(Checks.validate, shared)
check(okV and #v.errors == 0 and v.events > 200, "Validate runs in Studio and the content is clean" .. (if okV then string.format(" (%d cards)", v.events) else ": " .. tostring(v)))
local okS, sres = pcall(Checks.simulate, shared, 4, nil)
check(okS and sres.lives == 4 and #sres.crashes == 0 and #sres.fates > 0, "Simulate runs lives and every one ends in a fate" .. (if okS then "" else ": " .. tostring(sres)))

-- 6. the panel, on proxies that record what each button does
local handlers = {}
local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(x)
	return REAL[x] or x
end
local EVENTS = { Activated = true, MouseButton1Click = true, FocusLost = true }
local function wrap(real)
	local proxy = {}
	REAL[proxy] = real
	return setmetatable(proxy, {
		__index = function(_, k)
			if EVENTS[k] then
				return { Connect = function(_, fn)
					-- (@lune/roblox hands back a new userdata for the same instance on every
					-- lookup, so the handlers are keyed by a tag on the instance itself)
					local tag = real:GetAttribute("_h")
					if not tag then
						tag = tostring(math.random(1, 1e9))
						real:SetAttribute("_h", tag)
					end
					handlers[tag] = handlers[tag] or {}
					table.insert(handlers[tag], fn)
					return { Disconnect = function() end }
				end }
			end
			local val = real[k]
			if type(val) == "function" then
				return function(_, ...)
					local args = table.pack(...)
					for i = 1, args.n do
						args[i] = unwrap(args[i])
					end
					return val(real, table.unpack(args, 1, args.n))
				end
			end
			return val
		end,
		__newindex = function(_, k, val)
			real[k] = unwrap(val)
		end,
	})
end
local globalsB = table.clone(Loader.globals)
globalsB.Instance = { new = function(className)
	return wrap(I.new(className))
end }
local dm2 = I.new("DataModel")
globalsB.game = { GetService = function(_, name)
	return svcStubs[name] or dm2:GetService(name)
end }
Loader.globals = globalsB
local plug2 = Loader.preload(Loader.node("src/plugin", "Plugin2", nil))
local okApp, App = pcall(Loader.require, plug2.Lib.App)
check(okApp, "the panel's module loads" .. (if okApp then "" else ": " .. tostring(App)))
if okApp then
	local screen = I.new("ScreenGui")
	local okB, ui = pcall(App.build, wrap(screen), nil, bundled)
	check(okB and ui and ui.log, "the panel builds" .. (if okB then "" else ": " .. tostring(ui)))
	local buttons, installBtn = 0, nil
	for _, d in screen:GetDescendants() do
		if d:IsA("TextButton") then
			buttons += 1
			if d.Text == "Install / Update game" then
				installBtn = d
			end
		end
	end
	check(buttons >= 12, string.format("it has its buttons (%d)", buttons))
	local fired = 0
	for _, fn in (installBtn and handlers[installBtn:GetAttribute("_h")]) or {} do
		fn()
		fired += 1
	end
	check(fired > 0 and dm2:GetService("ServerScriptService"):FindFirstChild("LifeSimKit") ~= nil, "pressing Install installs the game")
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nThe plugin installs, previews, checks and builds its panel.")
