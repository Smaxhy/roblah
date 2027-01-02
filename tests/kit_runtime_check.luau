--[[
	THE BLENDER KITS BUILT ON THE CLIENT FROM THE PLACE'S OWN DATA (Hunter/KitPack, KitCodec,
	KitFromData; client/KitDresser), on @lune/roblox instances with a stand-in EditableMesh and
	AssetService (no upload, no Studio):
		lune run tests/kit_runtime_check
	  1. every mesh unpacks: its vertices and triangles as the index says, its bounds those of
	     tools/blender/out/kit_mesh.json and world_mesh.json.gz within the packing's precision,
	     every triangle in range; meshes kept whole match the source corner for corner (and the
	     world's UVs worked out again match the ones world.py gave them)
	  2. the kits build (both ways the mesh API offers: batch calls, one call each), tier by tier;
	     cloth gets its bones; the time the client spends is printed
	  3. when it can't: EditableMesh not allowed, the memory budget spent, MeshParts refused, no
	     data: nothing errors, what's built stays, the rest stay parts
	  4. dressed with it: R6 Hunters of every class, preset and outfit (and townsfolk), a weapon of
	     every family, a monster of every family, bosses (with BossLooks, and the server's Boss mark
	     with no look), and every world role: every visible part with a role in the kit wears its
	     mesh, both as the client builds them and as the server does (dressed here, live)
	  5. live dressing keeps in step with the server: the part's own Transparency stays, it's hidden
	     on this client only, its mesh follows a fade, a flash, a re-colour, a resize, the camera's
	     fade, and goes when the part goes; a viewport's copy is hidden too; a published kit is left
	     to the server
	  6. the opening (kit there from the start, arriving late, or never), the title's party and the
	     menu's podium, a cutscene's extras and a viewport (the creator's, an item preview): every
	     visible part with a role wears its mesh once the kit is here, and nothing errors
	With KIT_SCENES=<folder> it also writes the scenes it built, before the kit and after, as JSON
	for pictures (tools/gui_render/kit_scenes.js draws them): the opening's street, its party and the
	warlord, the title's party, the menu's podium, a boss's intro in its dungeon room (the camera
	where client/Cinematics puts it) and a line-up of every monster family.
		KIT_SCENES=out lune run tests/kit_runtime_check && node tools/gui_render/kit_scenes.js out
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local I = roblox.Instance
local V3 = roblox.Vector3

local failures = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then "\n        " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local function list(t, n)
	local out = {}
	for i = 1, math.min(#t, n or 6) do
		out[i] = tostring(t[i])
	end
	return table.concat(out, "; ") .. (if #t > (n or 6) then string.format(" (+%d more)", #t - (n or 6)) else "")
end

-- ── what @lune/roblox lacks, done the way Roblox does it ──
roblox.implementMethod("Model", "GetPivot", function(self)
	local pp = self.PrimaryPart
	if pp then
		return pp.CFrame
	end
	local first = self:FindFirstChildWhichIsA("BasePart", true)
	return if first then first.CFrame else roblox.CFrame.new()
end)
roblox.implementMethod("Model", "PivotTo", function(self, cf)
	local pivot = self:GetPivot()
	local delta = cf * pivot:Inverse()
	for _, d in self:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = delta * d.CFrame
		end
	end
end)
roblox.implementMethod("WorldModel", "BulkMoveTo", function(_, parts, cfs)
	for i, p in parts do
		p.CFrame = cfs[i]
	end
end)
for _, cls in { "Part", "MeshPart", "WedgePart" } do
	roblox.implementProperty(cls, "Position", function(self)
		return self.CFrame.Position
	end, function(self, v)
		self.CFrame = roblox.CFrame.new(v) * self.CFrame.Rotation
	end)
end
roblox.implementMethod("ParticleEmitter", "Emit", function() end)
roblox.implementMethod("Instance", "GetAttributeChangedSignal", function()
	return { Connect = function()
		return { Disconnect = function() end }
	end }
end)
-- buttons' events: recorded, so the menu's PLAY can be pressed
local handlers = {}
for _, cls in { "TextButton", "ImageButton" } do
	for _, ev in { "Activated", "MouseEnter", "MouseLeave", "MouseButton1Click" } do
		roblox.implementProperty(cls, ev, function(self)
			return { Wait = function() end, Connect = function(_, fn)
				local tag = self:GetAttribute("_h")
				if not tag then
					tag = tostring(math.random(1, 1e9))
					self:SetAttribute("_h", tag)
				end
				handlers[tag] = handlers[tag] or {}
				table.insert(handlers[tag], { event = ev, fn = fn })
				return { Disconnect = function() end }
			end }
		end)
	end
end

-- (an instance's key: @lune/roblox hands back a new value for the same instance on each lookup)
local nextKey = 0
local function keyOf(inst)
	local k = inst:GetAttribute("_k")
	if not k then
		nextKey += 1
		k = "k" .. nextKey
		inst:SetAttribute("_k", k)
	end
	return k
end

-- ── the fake clock (the opening and the title run on it) ──
local now = 0
local delayed = {}
local renderFns = {}
local function schedule(at, fn, ...)
	table.insert(delayed, { at = at, fn = fn, args = table.pack(...) })
end
local function runDue()
	local ran = true
	while ran do
		ran = false
		table.sort(delayed, function(a, b)
			return a.at < b.at
		end)
		if delayed[1] and delayed[1].at <= now then
			local d = table.remove(delayed, 1)
			d.fn(table.unpack(d.args, 1, d.args.n))
			ran = true
		end
	end
end
local function frame(dt)
	now += dt
	for _, fn in table.clone(renderFns) do
		fn(dt)
	end
	runDue()
end
local function signalOf(fns)
	return { Wait = function() end, Connect = function(_, fn)
		table.insert(fns, fn)
		return { Disconnect = function()
			local i = table.find(fns, fn)
			if i then
				table.remove(fns, i)
			end
		end, Connected = true }
	end }
end
local taskStub = {
	wait = function(t)
		local target = now + (t or 1 / 30)
		repeat
			frame(1 / 30)
		until now >= target
		return t or 1 / 30
	end,
	delay = function(t, fn, ...)
		schedule(now + (t or 0), fn, ...)
	end,
	spawn = function(fn, ...)
		fn(...)
	end,
	defer = function(fn, ...)
		schedule(now, fn, ...)
	end,
}
local TweenService = { Create = function(_, obj, info, goal)
	local done = {}
	return {
		Play = function()
			schedule(now + (info.Time or 0), function()
				for k, v in goal do
					pcall(function()
						obj[k] = v
					end)
				end
				for _, fn in done do
					fn()
				end
			end)
		end,
		Cancel = function() end,
		Completed = signalOf(done),
	}
end }
local Debris = { AddItem = function(_, obj, t)
	schedule(now + (t or 10), function()
		obj:Destroy()
	end)
end }
local RandomStub = { new = function(seed)
	local s = seed or 1
	local function nxt()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
	return {
		NextInteger = function(_, a, b)
			return a + math.floor(nxt() * (b - a + 1))
		end,
		NextNumber = function(_, a, b)
			return (a or 0) + nxt() * ((b or 1) - (a or 0))
		end,
		NextUnitVector = function()
			local v = V3.new(nxt() - 0.5, nxt() - 0.5, nxt() - 0.5)
			return if v.Magnitude > 1e-6 then v.Unit else V3.new(0, 1, 0)
		end,
	}
end }

local dm = I.new("DataModel")
local workspace = dm:GetService("Workspace")
local cam = I.new("Camera")
cam.Parent = workspace
workspace.CurrentCamera = cam
local lighting = dm:GetService("Lighting")
lighting.ClockTime = 14
lighting.Brightness = 2
lighting.FogEnd = 100000
local playerGui = I.new("Folder")
playerGui.Name = "PlayerGui"
local player = { Name = "Tester", WaitForChild = function()
	return playerGui
end }
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local rsStub = { WaitForChild = function(_, name)
	return if name == "LifeSim" then shared else nil
end, FindFirstChild = function()
	return nil
end }

-- ── the stand-in mesh API (what Roblox documents: AssetService:CreateEditableMesh, the
-- EditableMesh's Add* / Set* / Batch* calls, AssetService:CreateMeshPartAsync) ──
local MESH_ATTR = { Vertex = "Vertex", Normal = "Normal", UV = "UV", Face = "Face", Color = "Color" }
local SCENES = process.env.KIT_SCENES
local geoById, geoCount = {}, 0 -- (KIT_SCENES) every mesh made, as it was given
local function fakeAssets(o)
	o = o or {}
	local a = { ems = {}, parts = 0, partCalls = 0, destroyed = 0, opaqueCalls = 0 }
	if o.opaque then
		-- (AssetService:CreateDataModelContentAsync: a result and opaque content for the mesh)
		function a:CreateDataModelContentAsync(content)
			a.opaqueCalls += 1
			if o.opaque == "full" then
				return "StorageLimitExceeded", nil
			end
			return true, { object = content.object, opaque = true }
		end
	end
	function a:CreateEditableMesh()
		if o.disallow then
			error("EditableMesh is not enabled for this experience", 0)
		end
		if o.budget and (#a.ems - a.destroyed) >= o.budget then
			return nil
		end
		local em = { v = 0, n = 0, uv = 0, t = 0, faceN = 0, faceUV = 0, bones = {}, weighted = 0, bad = {}, batch = 0 }
		function em:Destroy()
			if not em.destroyed then
				em.destroyed = true
				a.destroyed += 1
			end
		end
		geoCount += 1
		em.id = geoCount
		if SCENES then
			em.pos, em.nrm, em.idx = {}, {}, {}
			geoById[em.id] = em
		end
		local function bad(msg)
			if #em.bad < 4 then
				table.insert(em.bad, msg)
			end
		end
		local function tri(x, y, z)
			if not (x and y and z) or x < 1 or y < 1 or z < 1 or x > em.v or y > em.v or z > em.v or x == y or y == z or x == z then
				bad(string.format("a triangle %s %s %s (of %d vertices)", tostring(x), tostring(y), tostring(z), em.v))
			end
			em.t += 1
			if em.idx then
				table.insert(em.idx, x - 1)
				table.insert(em.idx, y - 1)
				table.insert(em.idx, z - 1)
			end
			return em.t
		end
		local function corners(face, ids, limit, what)
			if type(face) ~= "number" or face < 1 or face > em.t or #ids ~= 3 then
				bad(what .. " on a bad face")
			end
			for _, id in ids do
				if type(id) ~= "number" or id < 1 or id > limit then
					bad(what .. " id " .. tostring(id) .. " out of range " .. limit)
				end
			end
		end
		function em:AddVertex(p)
			assert(typeof(p) == "Vector3", "a vertex is a Vector3")
			em.v += 1
			if em.pos then
				table.insert(em.pos, p.X)
				table.insert(em.pos, p.Y)
				table.insert(em.pos, p.Z)
			end
			return em.v
		end
		function em:AddNormal(n)
			if n and math.abs(n.Magnitude - 1) > 0.02 then
				bad("a normal of length " .. n.Magnitude)
			end
			em.n += 1
			if em.nrm then
				local v = n or V3.new(0, 1, 0)
				table.insert(em.nrm, v.X)
				table.insert(em.nrm, v.Y)
				table.insert(em.nrm, v.Z)
			end
			return em.n
		end
		function em:AddUV(u)
			assert(typeof(u) == "Vector2", "a UV is a Vector2")
			em.uv += 1
			return em.uv
		end
		function em:AddTriangle(x, y, z)
			return tri(x, y, z)
		end
		function em:SetFaceNormals(f, ids)
			corners(f, ids, em.n, "normals")
			em.faceN += 1
		end
		-- (painted meshes, the weapons: a colour a face, each a Color3 and an alpha)
		em.colours, em.faceColour = 0, 0
		function em:AddColor(c, alpha)
			assert(typeof(c) == "Color3" and type(alpha) == "number", "a color is a Color3 and an alpha")
			em.colours += 1
			em.pendingKind = "colour"
			return em.colours
		end
		function em:SetFaceColors(f, ids)
			corners(f, ids, em.colours, "colours")
			em.faceColour += 1
		end
		function em:SetFaceUVs(f, ids)
			corners(f, ids, em.uv, "uvs")
			em.faceUV += 1
		end
		function em:AddBone(props)
			assert(type(props.Name) == "string" and typeof(props.CFrame) == "CFrame", "a bone has a name and a CFrame")
			if props.ParentId ~= nil and (props.ParentId < 1 or props.ParentId > #em.bones) then
				bad("a bone's parent " .. tostring(props.ParentId))
			end
			table.insert(em.bones, props)
			return #em.bones
		end
		function em:SetVertexBones(vid, ids)
			if vid < 1 or vid > em.v then
				bad("bones on vertex " .. vid)
			end
			for _, b in ids do
				if b < 1 or b > #em.bones then
					bad("bone id " .. b)
				end
			end
			em.lastBones = #ids
		end
		function em:SetVertexBoneWeights(vid, ws)
			local sum = 0
			for _, w in ws do
				sum += w
			end
			if #ws ~= em.lastBones or math.abs(sum - 1) > 0.02 then
				bad(string.format("weights %d (sum %.3f) on vertex %d", #ws, sum, vid))
			end
			em.weighted += 1
		end
		if o.batch then
			em.BatchAdd = function(_, attr, data)
				em.batch += 1
				local ids = table.create(#data)
				for i, d in data do
					if attr == "Vertex" then
						ids[i] = em:AddVertex(d)
					elseif attr == "Normal" then
						ids[i] = em:AddNormal(d)
					elseif attr == "UV" then
						ids[i] = em:AddUV(d)
					elseif attr == "Face" then
						ids[i] = tri(d[1], d[2], d[3])
					else
						error("BatchAdd: an attribute it doesn't know: " .. tostring(attr))
					end
				end
				return ids
			end
			em.BatchSetFaceAttributes = function(_, faces, arrays)
				em.batch += 1
				if #faces ~= #arrays then
					bad("BatchSetFaceAttributes: " .. #faces .. " faces, " .. #arrays .. " corners")
				end
				-- (the ids say which attribute: the last made decides, as the stand-in's are plain numbers)
				local kind = em.pendingKind
				for i, f in faces do
					corners(f, arrays[i], if kind == "uv" then em.uv else em.n, kind or "?")
				end
				if kind == "uv" then
					em.faceUV += #faces
				else
					em.faceN += #faces
				end
			end
			local add = em.BatchAdd
			em.BatchAdd = function(self, attr, data)
				if attr == "Normal" then
					em.pendingKind = "normal"
				elseif attr == "UV" then
					em.pendingKind = "uv"
				end
				return add(self, attr, data)
			end
		end
		table.insert(a.ems, em)
		return em
	end
	function a:CreateMeshPartAsync(content, opts)
		a.partCalls += 1
		if o.noParts then
			error("this place can't make a MeshPart from that", 0)
		end
		assert(type(content) == "table" and content.object ~= nil, "a MeshPart from an EditableMesh's Content")
		assert(type(opts) == "table", "with its fidelity options")
		local p = I.new("MeshPart")
		p.Size = V3.new(1, 1, 1)
		if type(content.object) == "table" and content.object.id then
			p:SetAttribute("_geo", content.object.id)
		end
		a.parts += 1
		return p
	end
	return a
end

local assetsInUse = fakeAssets({ batch = true })
local SERVER_SIDE = false
local services = {
	Players = { LocalPlayer = player }, ReplicatedStorage = rsStub, TweenService = TweenService, Lighting = lighting,
	Workspace = workspace, Debris = Debris, UserInputService = { InputBegan = signalOf({}) },
	-- (a client: Hunter/MonsterKit makes a monster's own meshes on one; the server's builds are asServer's)
	RunService = { RenderStepped = signalOf(renderFns), Heartbeat = signalOf({}), IsStudio = function()
		return false
	end, IsClient = function()
		return not SERVER_SIDE
	end },
}
local warnings = {}
local EnumWithMesh = setmetatable({ MeshAttribute = MESH_ATTR }, { __index = roblox.Enum })
-- (Lune's CFrame.lookAt can face the wrong way: this one is Roblox's, built from its axes, as
-- tests/harness has it; the opening's and the cutscenes' cameras face where they do in the game)
local function lookAt(at, target, up)
	up = up or V3.new(0, 1, 0)
	local d = target - at
	if d.Magnitude < 1e-6 then
		return roblox.CFrame.new(at)
	end
	local look = d.Unit
	local right = look:Cross(up)
	if right.Magnitude < 1e-6 then
		right = look:Cross(V3.new(0, 0, 1))
	end
	right = right.Unit
	return roblox.CFrame.fromMatrix(at, right, right:Cross(look), -look)
end
local CFrameFixed = setmetatable({ lookAt = lookAt }, { __index = roblox.CFrame })
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = CFrameFixed,
	Color3 = roblox.Color3, Enum = EnumWithMesh, Font = roblox.Font, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(t)
		return { Time = t }
	end },
	Random = RandomStub, task = taskStub,
	Content = { fromObject = function(obj)
		return { object = obj }
	end, fromUri = function(u)
		return { uri = u }
	end },
	game = { GetService = function(_, name)
		if name == "AssetService" then
			return assetsInUse
		end
		return services[name] or dm:GetService(name)
	end },
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	debug = setmetatable({ profilebegin = function() end, profileend = function() end }, { __index = debug }),
}

local KitCodec = Loader.require(shared.Hunter.KitCodec)
local KitFromData = Loader.require(shared.Hunter.KitFromData)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local WorldKit = Loader.require(shared.Hunter.WorldKit)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Looks = Loader.require(shared.Hunter.Looks)
local Monsters = Loader.require(shared.Hunter.Monsters)
local Weapons = Loader.require(shared.Hunter.Weapons)
local BossLooks = Loader.require(shared.Hunter.BossLooks)

-- ══ 1. every mesh unpacks ══════════════════════════════════════════════════
print("1. every mesh unpacks as the source has it")
local kitSrc = serde.decode("json", fs.readFile("tools/blender/out/kit_mesh.json")).roles
local worldSrc = serde.decode("json", serde.decompress("gzip", fs.readFile("tools/blender/out/world_mesh.json.gz"))).meshes
local idx = KitCodec.index()
check(idx ~= nil and idx.format == 1 and #idx.kit > 0 and #idx.world > 0, string.format("the place carries the index (Hunter/KitPack: %d character meshes, %d world meshes in %d modules)", idx and #idx.kit or 0, idx and #idx.world or 0, idx and #idx.modules or 0))
do
	local names = {}
	for name in kitSrc do
		table.insert(names, name)
	end
	local inPack = {}
	for _, e in idx.kit do
		inPack[e[1]] = true
	end
	local missing = {}
	for _, n in names do
		if not inPack[n] then
			table.insert(missing, n)
		end
	end
	local wMissing = {}
	local wIn = {}
	for _, e in idx.world do
		wIn[e[1]] = true
	end
	for n in worldSrc do
		if not wIn[n] then
			table.insert(wMissing, n)
		end
	end
	check(#missing == 0 and #wMissing == 0, "every mesh of both kits is packed", list(missing) .. " " .. list(wMissing))
end
local unpackBad, boundsBad, rangeBad, degenerate, wholeBad, uvBad, normalBad = {}, {}, {}, 0, {}, {}, {}
local wholeCount, uvCount = 0, 0
local triStats = { kit = { 0, 0, 0 }, world = { 0, 0, 0 } } -- packed tris, source tris, vertices
local tUnpack = os.clock()
for _, kitName in { "kit", "world" } do
	local src = if kitName == "kit" then kitSrc else worldSrc
	local q = if kitName == "kit" then 1 else 1 / 10000
	for _, e in KitCodec.entries(kitName) do
		local ok, m = pcall(KitCodec.load, e)
		if not ok then
			table.insert(unpackBad, e[1] .. ": " .. tostring(m))
			continue
		end
		-- (a far version is made from the same mesh as its full one)
		local s = src[e[1]] or src[(string.gsub(e[1], "_lite$", ""))]
		if m.nv ~= e[5] or m.nt ~= e[6] then
			table.insert(unpackBad, string.format("%s: %d/%d vertices, %d/%d triangles", e[1], m.nv, e[5], m.nt, e[6]))
		end
		triStats[kitName][1] += m.nt
		triStats[kitName][2] += #s.t // 3
		triStats[kitName][3] += m.nv
		-- the bounds
		local lo, hi = { 9, 9, 9 }, { -9, -9, -9 }
		for i = 0, m.nv - 1 do
			local p = { KitCodec.position(m, i) }
			for k = 1, 3 do
				lo[k] = math.min(lo[k], p[k])
				hi[k] = math.max(hi[k], p[k])
			end
			local nx, ny, nz = KitCodec.normal(m, i)
			if math.abs(nx * nx + ny * ny + nz * nz - 1) > 1e-3 and #normalBad < 4 then
				table.insert(normalBad, e[1])
			end
		end
		local slo, shi = { 9, 9, 9 }, { -9, -9, -9 }
		for i = 1, #s.v, 3 do
			for k = 1, 3 do
				local v = s.v[i + k - 1] * q
				slo[k] = math.min(slo[k], v)
				shi[k] = math.max(shi[k], v)
			end
		end
		for k = 1, 3 do
			if math.abs(lo[k] - slo[k]) > 2e-3 or math.abs(hi[k] - shi[k]) > 2e-3 then
				table.insert(boundsBad, string.format("%s axis %d: %.4f..%.4f, source %.4f..%.4f", e[1], k, lo[k], hi[k], slo[k], shi[k]))
				break
			end
		end
		-- every triangle in range (and how many have no area: the client leaves those out)
		local tb = KitCodec.triangles(m)
		local inRange = true
		for t = 0, m.nt - 1 do
			local a, b, c = buffer.readu32(tb, t * 12), buffer.readu32(tb, t * 12 + 4), buffer.readu32(tb, t * 12 + 8)
			if a >= m.nv or b >= m.nv or c >= m.nv then
				inRange = false
			end
			if a == b or b == c or a == c then
				degenerate += 1
			end
		end
		if not inRange then
			table.insert(rangeBad, e[1])
		end
		-- kept whole: corner for corner as the source (positions within the packing's step)
		if m.nt == #s.t // 3 then
			wholeCount += 1
			local worst = 0
			local projected = bit32.band(m.flags, KitCodec.FLAG_PROJECTED) ~= 0
			local uvMatch, uvTotal = 0, 0
			for t = 0, m.nt - 1 do
				local axis = if projected then KitCodec.faceAxis(m, buffer.readu32(tb, t * 12), buffer.readu32(tb, t * 12 + 4), buffer.readu32(tb, t * 12 + 8)) else 0
				for k = 0, 2 do
					local vi = buffer.readu32(tb, (t * 3 + k) * 4)
					local si = s.t[t * 3 + k + 1]
					local x, y, z = KitCodec.position(m, vi)
					worst = math.max(worst, math.abs(x - s.v[si * 3 + 1] * q), math.abs(y - s.v[si * 3 + 2] * q), math.abs(z - s.v[si * 3 + 3] * q))
					if projected and s.uv then
						local u, v = KitCodec.uv(m, vi, axis)
						uvTotal += 1
						if math.abs(u - s.uv[si * 2 + 1] / 1000) < 0.01 and math.abs(v - s.uv[si * 2 + 2] / 1000) < 0.01 then
							uvMatch += 1
						end
					end
				end
			end
			if worst > 2 / 65535 + (if kitName == "world" then 1e-4 else 1e-6) then
				table.insert(wholeBad, string.format("%s (off by %.6f)", e[1], worst))
			end
			if uvTotal > 0 then
				uvCount += 1
				if uvMatch / uvTotal < 0.95 then
					table.insert(uvBad, string.format("%s (%.0f%%)", e[1], uvMatch / uvTotal * 100))
				end
			end
		end
	end
end
tUnpack = os.clock() - tUnpack
check(#unpackBad == 0, string.format("all %d meshes unpack (%.2f s here), with the vertices and triangles the index says", #idx.kit + #idx.world, tUnpack), list(unpackBad))
check(#boundsBad == 0, "each spans the same box as its source mesh (to 0.002 of the unit box)", list(boundsBad))
check(#rangeBad == 0, "every triangle's corners are vertices of its mesh", list(rangeBad))
check(#normalBad == 0, "every normal is unit length", list(normalBad))
check(#wholeBad == 0, string.format("the %d meshes kept whole match their source corner for corner (to 2 steps of 1/65535)", wholeCount), list(wholeBad))
check(#uvBad == 0 and uvCount > 300, string.format("the world's UVs worked out again match world.py's (%d meshes; the rest carry theirs)", uvCount), list(uvBad))
print(string.format("        character kit: %d triangles (from %d in kit_mesh.json), %d vertices; world kit: %d triangles (from %d), %d vertices; %d with no area (left out)",
	triStats.kit[1], triStats.kit[2], triStats.kit[3], triStats.world[1], triStats.world[2], triStats.world[3], degenerate))
do
	local bytes = 0
	for _, f in fs.readDir("src/shared/Hunter/KitPack") do
		bytes += #fs.readFile("src/shared/Hunter/KitPack/" .. f)
	end
	local arms = 0
	for _, f in fs.readDir("src/shared/Hunter/WeaponPack") do
		arms += #fs.readFile("src/shared/Hunter/WeaponPack/" .. f)
	end
	print(string.format("        the place carries %.2f MB of packed meshes (Hunter/KitPack), and %.2f MB of weapons (WeaponPack)", bytes / 1e6, arms / 1e6))
	-- (each weapon its own model, about 8 KB of text each. The limit was written as 3.8 MB for the 425 there were:
	-- the same for each of them now that there are more, so one may never be heavier than those were)
	local most = 3.8e6 / 425
	check(arms / #Weapons.list < most, string.format("the weapons' pack stays small enough to carry (%d weapons, %.2f KB each < %.2f KB)", #Weapons.list, arms / #Weapons.list / 1e3, most / 1e3))
	check(bytes < 4e6, string.format("the packed meshes stay a size the place can carry (%.2f MB < 4 MB)", bytes / 1e6))
end

-- ══ 2. the kits build ══════════════════════════════════════════════════════
print("2. the kits build on the client")
local noWait = function() end
local function build(kitName, assets, extra)
	local opts = { assets = assets, wait = noWait, spawn = function(f, ...)
		f(...)
	end, content = function(em)
		return { object = em }
	end }
	for k, v in extra or {} do
		opts[k] = v
	end
	return KitFromData.build(kitName, opts)
end
local tiers = {}
-- (the frames it takes, at its budget a frame, and the longest any frame was held)
local frames, longest, lastYield, tierAt = 0, 0, 0, {}
local function counted()
	local nowC = os.clock()
	longest = math.max(longest, nowC - lastYield)
	frames += 1
	lastYield = os.clock()
end
local t0 = os.clock()
lastYield = t0
local kit, kitReport = build("kit", assetsInUse, { wait = counted, onTier = function(t)
	table.insert(tiers, t)
	tierAt[t] = { os.clock() - t0, frames }
end })
local tKit = os.clock() - t0
t0 = os.clock()
lastYield = t0
local kitFrames = frames
local world, worldReport = build("world", assetsInUse, { wait = counted, onTier = function(t)
	table.insert(tiers, t)
	tierAt[t] = { os.clock() - t0, frames - kitFrames }
end })
local tWorld = os.clock() - t0
for t = 1, 4 do
	if tierAt[t] then
		print(string.format("        tier %d done: %.2f s of script, %d frames into its kit's build", t, tierAt[t][1], tierAt[t][2]))
	end
end
print(string.format("        %d frames in all (%d for the character kit), the longest held %.0f ms (here, a slower Luau than a client's)", frames, kitFrames, longest * 1000))
check(kit ~= nil and kitReport.made == #idx.kit and kitReport.failed == 0, string.format("the character kit builds: %d of %d meshes, %d triangles (%.2f s of script here)", kitReport.made, #idx.kit, kitReport.tris, tKit), kitReport.why)
check(world ~= nil and worldReport.made == #idx.world and worldReport.failed == 0, string.format("the world kit builds: %d of %d meshes, %d triangles (%.2f s of script here)", worldReport.made, #idx.world, worldReport.tris, tWorld), worldReport.why)
check(table.concat(tiers, ",") == "1,2,3,4", "tier by tier: the body and hair, then clothes and weapons, creatures, the world (" .. table.concat(tiers, ",") .. ")")
local emBad, batchUsed = {}, true
local vSum, nSum, tSum, fnSum, uvFaces = 0, 0, 0, 0, 0
for _, em in assetsInUse.ems do
	for _, b in em.bad do
		table.insert(emBad, b)
	end
	batchUsed = batchUsed and em.batch > 0
	vSum += em.v
	nSum += em.n
	tSum += em.t
	fnSum += em.faceN
	uvFaces += em.faceUV
end
check(#emBad == 0, "each mesh is built only with ids it was given (triangles, normals, UVs, bones)", list(emBad))
check(batchUsed and nSum == vSum and fnSum == tSum, string.format("with the batch calls: %d vertices, a normal each, %d triangles with their corners' normals", vSum, tSum))
check(uvFaces > 80000, string.format("the world's triangles get their UVs (%d faces)", uvFaces))
do
	local names = {}
	for _, c in kit:GetChildren() do
		names[c.Name] = c
	end
	local missing = {}
	for _, r in MeshLibrary.ROLES do
		if not names[r] then
			table.insert(missing, r)
		end
	end
	check(#missing == 0, string.format("every role MeshLibrary knows is a MeshPart in the kit, named by its role (%d)", #MeshLibrary.ROLES), list(missing))
	local cape = names.cape_skinned
	local bones = 0
	if cape then
		for _, d in cape:GetDescendants() do
			if d:IsA("Bone") then
				bones += 1
			end
		end
	end
	local skinnedEm = nil
	for _, em in assetsInUse.ems do
		if #em.bones == 12 then
			skinnedEm = em
		end
	end
	check(cape ~= nil and bones == 12 and skinnedEm ~= nil and skinnedEm.weighted == skinnedEm.v, string.format("cloth gets its bones (cape: %d Bones in the part, %d in the mesh, every vertex weighted)", bones, skinnedEm and #skinnedEm.bones or 0))
	local anchored = true
	for _, c in kit:GetChildren() do
		anchored = anchored and c.Anchored and not c.CanCollide and c:GetAttribute("KitData") == true
	end
	check(anchored, "each is an anchored MeshPart with no collision, marked KitData")
end
-- (one call each: the same meshes, the older way)
do
	local plain = fakeAssets({})
	local some = {}
	for i, e in idx.kit do
		if i <= 12 or e[1] == "cape_skinned" then
			table.insert(some, e)
		end
	end
	for i, e in idx.world do
		if i <= 30 then
			table.insert(some, e)
		end
	end
	local k2, r2 = build("kit", plain, { entries = some })
	local bad, v, t, fn = {}, 0, 0, 0
	for _, em in plain.ems do
		for _, b in em.bad do
			table.insert(bad, b)
		end
		v += em.v
		t += em.t
		fn += em.faceN
	end
	check(k2 ~= nil and r2.made == #some and #bad == 0 and fn == t, string.format("without the batch calls, one call a vertex and a face (%d meshes, %d vertices, %d triangles)", r2.made, v, t), list(bad))
end
print(string.format("        building on a client: about %.1f s of script for both kits here (%d meshes), spread over frames %.0f ms at a time", tKit + tWorld, #idx.kit + #idx.world, KitFromData.BUDGET * 1000))

-- ══ 3. when it can't ═══════════════════════════════════════════════════════
print("3. when the client can't build it, everything stays parts")
do
	local okA, kA, rA = pcall(build, "kit", fakeAssets({ disallow = true }))
	check(okA and kA == nil and rA.made == 0 and string.find(rA.why or "", "Allow Mesh / Image APIs", 1, true) ~= nil, "EditableMesh not allowed: no kit, nothing errors, and why is said", rA and rA.why)
	local okB, kB, rB = pcall(build, "kit", fakeAssets({ budget = 25 }))
	check(okB and kB ~= nil and rB.made == 25 and string.find(rB.why or "", "memory budget", 1, true) ~= nil, string.format("the memory budget spent: the %d built stay, the rest stay parts", rB and rB.made or -1), rB and rB.why)
	local noParts = fakeAssets({ noParts = true })
	local okC, kC, rC = pcall(build, "kit", noParts)
	check(okC and kC == nil and noParts.partCalls <= KitFromData.GIVE_UP + KitFromData.AT_ONCE, string.format("MeshParts refused: it stops after the first few (%d tried)", noParts.partCalls), rC and rC.why)
	-- opaque content (Roblox's docs: an EditableMesh that no longer changes made opaque content,
	-- then destroyed): each is let go once its MeshPart is made, so a budget of 25 alive builds all
	local op = fakeAssets({ opaque = true, budget = 25 })
	local okO, kO, rO = pcall(build, "kit", op)
	local alive = #op.ems - op.destroyed
	check(okO and kO ~= nil and rO.made == #idx.kit and rO.opaque == true and rO.freed == #idx.kit and alive == 0 and #rO.meshes == 0, string.format("opaque content: each EditableMesh is let go once its MeshPart is made, so a budget of 25 alive builds all %d (%d freed, %d alive)", rO and rO.made or -1, rO and rO.freed or -1, alive), rO and rO.why)
	local opw = fakeAssets({ opaque = true, budget = 25 })
	local okOW, kOW, rOW = pcall(build, "world", opw)
	check(okOW and kOW ~= nil and rOW.made == #idx.world and rOW.freed + rOW.shared == #idx.world, string.format("the world kit the same way: %d of %d (%d built, %d identical twins copied)", rOW and rOW.made or -1, #idx.world, rOW and rOW.freed or -1, rOW and rOW.shared or -1), rOW and rOW.why)
	-- where opaque content is refused (its storage spent), the meshes are kept, up to a cap
	local full = fakeAssets({ opaque = "full" })
	local okK, kK, rK = pcall(build, "kit", full, { keepTris = 60000 })
	check(okK and kK ~= nil and rK.opaque == false and rK.kept == rK.made and rK.keptTris <= 60000 and rK.made < #idx.kit and string.find(rK.why or "", "kept", 1, true) ~= nil, string.format("opaque content refused: the meshes are kept alive, up to a cap (%d meshes, %d triangles kept; the rest stay parts)", rK and rK.kept or -1, rK and rK.keptTris or -1), rK and rK.why)
	-- identical meshes are built once
	local twins = 0
	for _, c in (kOW and kOW:GetChildren() or {}) do
		if c.Name == "car_hatch__trim" or c.Name == "car_police__lamps" then
			twins += 1
		end
	end
	check(rOW and rOW.shared >= 6 and twins == 2 and #opw.ems == #idx.world - rOW.shared, string.format("identical meshes (a car's trims, lamps and tails) are built once and copied: %d copies, %d EditableMeshes for %d meshes", rOW and rOW.shared or -1, #opw.ems, #idx.world))
	-- what's asked for (on screen, near) is built first, whatever its tier
	local order = {}
	local want = idx.world[#idx.world][1]
	local asked = false
	local okU = pcall(build, "world", fakeAssets({ opaque = true }), { urgent = function()
		if not asked then
			asked = true
			return want
		end
		return nil
	end, onPart = function(name)
		table.insert(order, name)
	end })
	check(okU and order[1] == want, string.format("what's asked for is built first, whatever its place in the order (%s first, asked for %s)", tostring(order[1]), want))
	-- the client's memory too high (or safe mode): it stops, what's built stays
	local n2 = 0
	local okH, kH, rH = pcall(build, "kit", fakeAssets({ opaque = true }), { healthy = function()
		n2 += 1
		if n2 > 30 then
			return false, "the client's memory is high"
		end
		return true
	end })
	check(okH and kH ~= nil and rH.made == 30 and string.find(rH.why or "", "memory", 1, true) ~= nil, string.format("the memory too high: it stops, the %d built stay, the rest stay parts", rH and rH.made or -1), rH and rH.why)
	local okD, kD, rD = pcall(build, "kit", fakeAssets({}), { entries = {} })
	check(okD and kD == nil and rD.why ~= nil, "no data in the place: no kit, nothing errors")
	local okE, kE = pcall(build, "kit", fakeAssets({}), { entries = { idx.kit[1], { "not_a_mesh", idx.kit[1][2], 10, 20, 3, 1, 1 } } })
	check(okE and kE ~= nil and #kE:GetChildren() == 1, "a mesh whose data is missing is left out; the rest build")
	-- a published kit arriving stops the build
	local n = 0
	local okF, kF, rF = pcall(build, "kit", fakeAssets({}), { stop = function()
		n += 1
		return n > 20
	end })
	check(okF and kF ~= nil and rF.made == 20 and rF.stopped, string.format("a published kit arriving stops the build (%d made)", rF and rF.made or -1))
end

-- ══ 4. dressed with it ═════════════════════════════════════════════════════
print("4. everything dressed with the built kit")
local KitDresser = Loader.require(Loader.preload(Loader.node("src/client", "Client", nil)).KitDresser)
local dataSource = { source = function()
	return "data"
end }
KitDresser.use({ MeshLibrary = MeshLibrary, WorldKit = WorldKit, Monsters = Monsters, KitFromData = dataSource, Workspace = workspace, keyOf = keyOf })
-- (sections 4-6 check that everything CAN wear its mesh: no radius, no cap. Section 5b checks the
-- limits the live city is dressed with on a real client)
KitDresser.limits = false
local kitHas = {}
for _, c in kit:GetChildren() do
	kitHas[c.Name] = true
end
local worldHas = {}
for _, c in world:GetChildren() do
	worldHas[c.Name] = true
end

-- every visible part with a role in the kit wears its mesh (and is hidden the way it should be)
-- (@lune/roblox has no default for LocalTransparencyModifier on some part classes: 0 until set)
local function ltm(p)
	local ok, v = pcall(function()
		return p.LocalTransparencyModifier
	end)
	return if ok then v else 0
end
local function undressed(root, mode)
	local bad, seen = {}, {}
	local function isShown(p)
		return p.Transparency < 0.95 and ltm(p) < 1
	end
	for _, p in root:GetDescendants() do
		if not p:IsA("BasePart") or p:IsA("MeshPart") or p.Name == "HumanoidRootPart" then
			continue
		end
		local wr = p:GetAttribute("WorldRole")
		if wr then
			local pieces = WorldKit.pieces(p)
			if pieces and #pieces > 0 and worldHas[pieces[1].mesh] then
				local laid = p:FindFirstChild(pieces[1].mesh)
				if not p:GetAttribute("WorldDressed") or not laid then
					table.insert(bad, p:GetFullName() .. " (" .. wr .. ") has no mesh")
				end
			end
			continue
		end
		-- (the kit dresses Hunters, monsters and weapons, MeshLibrary.dress; a scene's loose parts,
		-- a WorldModel's floor, a city's kerb, are no one's to dress, published kit or not)
		local unit, kind = KitDresser.unitOf(p)
		if kind ~= "model" then
			continue
		end
		-- (a monster with a model of its own: it is wearing it, and no block of it shows through)
		if unit:GetAttribute("MonsterDesign") ~= nil and not p:GetAttribute("KitWeapon") and not p:GetAttribute("KitBlock") and not p:GetAttribute("BossPiece") then
			if not unit:GetAttribute("MonsterDressed") then
				if not seen[keyOf(unit)] then
					seen[keyOf(unit)] = true
					table.insert(bad, unit:GetFullName() .. " doesn't wear its own model (" .. tostring(unit:GetAttribute("MonsterDesign")) .. ")")
				end
			elseif isShown(p) and p.Parent == unit then
				table.insert(bad, p:GetFullName() .. " shows through its own model")
			end
			continue
		end
		local gait = unit and unit:GetAttribute("Gait")
		local role = MeshLibrary.roleOf(p, gait)
		local has = role and (kitHas[role] or kitHas[MeshLibrary.FALLBACK[role] or ""])
		if not has then
			continue
		end
		local dressed = p:GetAttribute("Dressed")
		-- (its own mesh: the one welded to it, as MeshLibrary.dress lays it; a boss's look can
		-- have pieces of one name, one dressed and one drawn as a part on purpose)
		local laid = nil
		for _, c in (p.Parent and p.Parent:GetChildren()) or {} do
			if c:IsA("MeshPart") and c.Name == p.Name .. "Mesh" then
				local w = c:FindFirstChildOfClass("WeldConstraint")
				if w == nil or w.Part0 == p then
					laid = c
					break
				end
			end
		end
		local covered = p:GetAttribute("CoveredBy") ~= nil or p:GetAttribute("MeshCover") ~= nil
		if dressed and not laid and not covered then
			-- (a piece its builder drew as a part on purpose: BossLooks without the kit)
			continue
		end
		if isShown(p) and not dressed then
			table.insert(bad, p:GetFullName() .. " (" .. role .. ") shows as a part")
		elseif p:GetAttribute("KitOnly") and not dressed and not covered then
			table.insert(bad, p:GetFullName() .. " (kit-only, " .. role .. ") isn't drawn")
		elseif dressed then
			if isShown(p) then
				table.insert(bad, p:GetFullName() .. " wears a mesh but still shows")
			end
			if mode == "live" and p.Transparency < 0.95 and (ltm(p) ~= 1 or not p:GetAttribute("KitHidden")) then
				table.insert(bad, p:GetFullName() .. " isn't hidden on this client alone")
			end
		end
	end
	return bad
end
local function meshCount(root)
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("MeshPart") then
			n += 1
		end
	end
	return n
end
-- a part dressed twice (two meshes welded to it: dressed again as each tier came, or by the
-- dresser and its builder both)
-- (KIT_SCENES) a scene as JSON: every part that shows (its shape, size, place, colour,
-- material, how see-through it is on this client), every mesh by the mesh it was made from, and
-- the camera
local geoUsed = {}
local function sceneParts(roots)
	local parts = {}
	local function c3(c)
		return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
	end
	for _, root in roots do
		for _, p in root:GetDescendants() do
			if not p:IsA("BasePart") or p.Name == "HumanoidRootPart" then
				continue
			end
			local t = 1 - (1 - p.Transparency) * (1 - ltm(p))
			if t >= 0.98 then
				continue
			end
			local rec = { cf = { p.CFrame:GetComponents() }, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = c3(p.Color), m = p.Material.Name, t = t }
			if p:IsA("MeshPart") then
				local g = p:GetAttribute("_geo")
				if not g then
					continue
				end
				rec.g = g
				geoUsed[g] = true
			elseif p:IsA("WedgePart") then
				rec.sh = "Wedge"
			elseif p:IsA("CornerWedgePart") then
				rec.sh = "CornerWedge"
			elseif p:IsA("Part") then
				local sm = p:FindFirstChildWhichIsA("SpecialMesh")
				if sm and sm.MeshType.Name == "Head" then
					rec.sh = "Head"
				elseif sm and sm.MeshType.Name == "Sphere" then
					rec.sh = "Ball"
				else
					rec.sh = p.Shape.Name
				end
			else
				rec.sh = "Block"
			end
			table.insert(parts, rec)
		end
	end
	return parts
end
-- (@lune/roblox keeps a part's Position apart from its CFrame, and a script can't join them: a
-- part placed by Position stays at the origin. Before what's built is dressed or drawn, a part
-- whose Position was set since it was last looked at is moved there, as Roblox would have)
local lastPos = {}
local function settle(root)
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			local k = keyOf(p)
			local cf = p.CFrame
			-- (a class with no default for it: never set, so where its CFrame is)
			local okP, pos = pcall(function()
				return p.Position
			end)
			if not okP then
				pos = cf.Position
			end
			local last = lastPos[k]
			if (last == nil and cf.Position.Magnitude < 1e-6 and pos.Magnitude > 1e-6) or (last ~= nil and (pos - last).Magnitude > 1e-6) then
				p.CFrame = roblox.CFrame.new(pos) * cf.Rotation
			end
			local here = p.CFrame.Position
			pcall(function()
				p.Position = here
			end)
			lastPos[k] = here
		end
	end
end
local function dumpScene(name, roots, camera, extra)
	if not SCENES then
		return
	end
	local scene = {
		name = name,
		camera = { cf = { camera.CFrame:GetComponents() }, fov = camera.FieldOfView },
		clock = lighting.ClockTime,
		parts = sceneParts(roots),
	}
	for k, v in extra or {} do
		scene[k] = v
	end
	fs.writeDir(SCENES)
	fs.writeFile(SCENES .. "/" .. name .. ".json", serde.encode("json", scene))
	print(string.format("        (wrote %s/%s.json: %d parts)", SCENES, name, #scene.parts))
end
local function dumpGeo()
	if not SCENES then
		return
	end
	local out = {}
	local function r(x)
		return math.floor(x * 10000 + 0.5) / 10000
	end
	for id in geoUsed do
		local em = geoById[id]
		if em then
			local v, n = table.create(#em.pos), table.create(#em.nrm)
			for i, x in em.pos do
				v[i] = r(x)
			end
			for i, x in em.nrm do
				n[i] = r(x)
			end
			out[tostring(id)] = { v = v, n = n, t = em.idx }
		end
	end
	fs.writeFile(SCENES .. "/geo.json", serde.encode("json", out))
	print(string.format("        (wrote %s/geo.json)", SCENES))
end

local function doubled(root)
	local count, bad = {}, {}
	for _, d in root:GetDescendants() do
		if d:IsA("MeshPart") and d:GetAttribute("KitRole") then
			local w = d:FindFirstChildWhichIsA("WeldConstraint")
			local host = w and w.Part0
			if host then
				local k = keyOf(host)
				count[k] = (count[k] or 0) + 1
				if count[k] == 2 then
					table.insert(bad, host:GetFullName() .. " wears two meshes")
				end
			end
		end
	end
	return bad
end

local liveRoot = I.new("Folder")
liveRoot.Name = "Live"
liveRoot.Parent = workspace
local sceneRoot = I.new("Folder")
sceneRoot.Name = "Scene"
sceneRoot:SetAttribute("ClientScene", true)
sceneRoot.Parent = workspace

-- a model as the server builds it (no kit there), dressed here
local function asServer(fn)
	MeshLibrary.setKit(nil)
	WorldKit.setKit(nil)
	SERVER_SIDE = true
	local ok, m = pcall(fn)
	SERVER_SIDE = false
	MeshLibrary.setKit(kit)
	WorldKit.setKit(world)
	return ok, m
end
MeshLibrary.setKit(kit)
WorldKit.setKit(world)

-- (the monsters' own meshes, which a client builds as it sees each kind, Hunter/MonsterKit: the real
-- unpacking, joining and dressing, the stand-in mesh API making the MeshParts)
local MonsterKit = Loader.require(shared.Hunter.MonsterKit)
local monsterMeshes = 0
KitFromData.extra = function(entries)
	local made, rep = build("kit", fakeAssets({ opaque = true }), { entries = entries })
	monsterMeshes += rep and rep.made or 0
	return made, rep
end
-- (the weapons' own meshes, which a client builds as it sees each weapon: Hunter/KitFromData.arm;
-- all of them here at once. tests/weapon_kit_check has them on their own)
do
	local rows = {}
	for _, e in KitCodec.arms() do
		table.insert(rows, e)
	end
	local arms, rep = build("kit", fakeAssets({ opaque = true }), { entries = rows })
	check(arms ~= nil and rep.made == #rows, string.format("the weapons' meshes build too (%d of %d)", rep.made, #rows), rep.why)
	MeshLibrary.arms = arms
end

-- R6 Hunters: every preset, every class with a weapon of every family, townsfolk
local looks = {}
for _, pr in Looks.PRESETS do
	table.insert(looks, { name = pr.id, look = Looks.applyPreset(Looks.DEFAULT, pr.id) })
end
local families = {}
for _, w in Weapons.list do
	if not families[w.family] then
		families[w.family] = w.id
	end
end
local famNames = {}
for f in families do
	table.insert(famNames, f)
end
table.sort(famNames)
for i = 1, 12 do
	if Looks.forPerson then
		table.insert(looks, { name = "townsfolk" .. i, look = (Looks.forPerson("kitcheck:" .. i, nil, { civilian = true, crowd = true, mixed = true })), civilian = true })
	end
end
local rigBad, rigLiveBad, rigs, liveMeshes, sceneMeshes = {}, {}, 0, 0, 0
for i, entry in looks do
	local fam = famNames[(i - 1) % #famNames + 1]
	local opts = { name = entry.name, rank = 3 + i % 3, weapon = if entry.civilian then nil else { base = families[fam], stars = 1 + i % 3 }, civilian = entry.civilian, npc = entry.civilian }
	-- as the client builds it (the kit there)
	local okS, m = pcall(R6Rig.build, entry.look, opts)
	if not okS then
		table.insert(rigBad, entry.name .. ": " .. tostring(m))
		continue
	end
	m.Parent = sceneRoot
	for _, b in undressed(m, "scene") do
		table.insert(rigBad, b)
	end
	sceneMeshes += meshCount(m)
	-- as the server builds it, dressed live here
	local okL, live = asServer(function()
		return R6Rig.build(entry.look, opts)
	end)
	if not okL then
		table.insert(rigLiveBad, entry.name .. ": " .. tostring(live))
		continue
	end
	live.Parent = liveRoot
	if meshCount(live) ~= 0 then
		table.insert(rigLiveBad, entry.name .. ": the server's build has meshes before this client dresses it")
	end
	KitDresser.dress(live)
	for _, b in undressed(live, "live") do
		table.insert(rigLiveBad, b)
	end
	liveMeshes += meshCount(live)
	rigs += 1
end
-- every weapon family at least once on its own rig
local famBad = {}
for _, fam in famNames do
	local okW, m = pcall(R6Rig.build, Looks.DEFAULT, { name = fam, rank = 4, weapon = { base = families[fam], stars = 3 } })
	if okW then
		m.Parent = sceneRoot
		for _, b in undressed(m, "scene") do
			table.insert(famBad, b)
		end
	else
		table.insert(famBad, fam .. ": " .. tostring(m))
	end
end
check(#rigBad == 0, string.format("R6 Hunters built with the kit wear it whole (%d looks: every preset, townsfolk; %d meshes)", #looks, sceneMeshes), list(rigBad))
check(#rigLiveBad == 0 and rigs == #looks, string.format("the same Hunters as the server builds them, dressed here (%d rigs, %d meshes)", rigs, liveMeshes), list(rigLiveBad))
check(#famBad == 0, string.format("a weapon of every family (%d) wears its meshes", #famNames), list(famBad))

-- monsters: every family, as the client builds them and as the server does
-- (one with a model of its own is dressed by Hunter/MonsterKit: tests/monster_models_check)
local monBad, monLiveBad, monCount, designed = {}, {}, 0, 0
local famList = {}
for fam, ids in Monsters.FAMILIES do
	table.insert(famList, { fam, ids[1] })
end
table.sort(famList, function(a, b)
	return a[1] < b[1]
end)
for _, f in famList do
	local okM, m = pcall(Monsters.build, f[2])
	if not okM then
		table.insert(monBad, f[2] .. ": " .. tostring(m))
		continue
	end
	monCount += 1
	if m:GetAttribute("MonsterDesign") then
		designed += 1
	end
	m.Parent = sceneRoot
	if m:GetAttribute("MonsterDesign") then
		KitDresser.dress(m)
	end
	for _, b in undressed(m, "scene") do
		table.insert(monBad, b)
	end
	local okL, live = asServer(function()
		return (Monsters.build(f[2]))
	end)
	if okL then
		live.Parent = liveRoot
		KitDresser.dress(live)
		for _, b in undressed(live, "live") do
			table.insert(monLiveBad, b)
		end
	else
		table.insert(monLiveBad, f[2] .. ": " .. tostring(live))
	end
end
check(#monBad == 0, string.format("a monster of every family (%d) has a model of its own (%d), or wears the kit whole", monCount, designed), list(monBad))
check(#monLiveBad == 0, "the same monsters as the server builds them, dressed here", list(monLiveBad))

-- bosses: the server's looks (BossLooks), and the server's Boss mark on a plain kind (its detail here)
local bossBad, bossCount, detailAdded, ownBosses = {}, 0, 0, 0
local ids = BossLooks.ids()
for i = 1, #ids, math.max(1, #ids // 14) do
	local id = ids[i]
	local info = BossLooks.info(id)
	local okB, m = asServer(function()
		local model = Monsters.build(info and info.kind or "warlord")
		BossLooks.apply(model, id, { rank = info and info.rank or 4 })
		model:SetAttribute("Boss", true)
		return model
	end)
	if not okB then
		table.insert(bossBad, id .. ": " .. tostring(m))
		continue
	end
	bossCount += 1
	if m:GetAttribute("MonsterDesign") then
		ownBosses += 1
	end
	m.Parent = liveRoot
	KitDresser.dress(m)
	for _, b in undressed(m, "live") do
		table.insert(bossBad, id .. ": " .. b)
	end
end
for _, kind in { "warlord", "goblin", "dire_wolf", "lich" } do
	if Monsters.DEFS[kind] then
		local okB, m = asServer(function()
			local model = Monsters.build(kind)
			model:SetAttribute("Boss", true)
			return model
		end)
		if okB then
			ownBosses += if m:GetAttribute("MonsterDesign") then 1 else 0
			local before = #m:GetDescendants()
			m.Parent = liveRoot
			KitDresser.dress(m)
			if m:GetAttribute("BossDetail") and #m:GetDescendants() > before then
				detailAdded += 1
			end
			for _, b in undressed(m, "live") do
				table.insert(bossBad, kind .. " (marked): " .. b)
			end
			bossCount += 1
		end
	end
end
check(#bossBad == 0, string.format("bosses (%d: their looks, and kinds the server marked) wear the kit whole", bossCount), list(bossBad))
check(detailAdded >= 2 or ownBosses >= 4, string.format("a boss the server marked has a model of its own (%d), or gets its kit detail here (%d)", ownBosses, detailAdded))

-- every world role, as the server builds the places (dressed here, live)
do
	local place = I.new("Model")
	place.Name = "EveryRole"
	place.Parent = liveRoot
	local missing, x = {}, 0
	for _, r in WorldKit.ROLES do
		local holder = I.new("Model")
		holder.Name = r
		local p = I.new("Part")
		p.Name = "Piece"
		p.Size = V3.new(8, 8, 8)
		p.Anchored = true
		p.CFrame = roblox.CFrame.new(x, 4, 0)
		x += 12
		p:SetAttribute("WorldRole", r)
		p.Parent = holder
		holder.Parent = place
		local pieces = WorldKit.pieces(p)
		if not pieces or not worldHas[pieces[1].mesh] then
			table.insert(missing, r)
		end
	end
	for _, holder in place:GetChildren() do
		KitDresser.dress(holder, "world")
	end
	local bad = undressed(place, "live")
	local hiddenOk = true
	for _, d in place:GetDescendants() do
		if d:IsA("Part") and d:GetAttribute("WorldDressed") and d:GetAttribute("KitHidden") then
			hiddenOk = hiddenOk and ltm(d) == 1 and d.Transparency < 1
		end
	end
	check(#missing == 0 and #bad == 0, string.format("every world role (%d) is in the world kit and laid over its part", #WorldKit.ROLES), list(missing) .. " " .. list(bad))
	check(hiddenOk, "  a part the server built keeps its Transparency, hidden on this client alone")
end

-- the live city, as the server builds it
do
	local svc = Loader.globals.game
	local okMap, city, tMap, laid = false, nil, 0, 0
	local server = Loader.preload(Loader.node("src/server", "Server", nil))
	local okLoad, Map = pcall(Loader.require, server.HunterLive.Map)
	if okLoad then
		okMap, city = asServer(function()
			local root = I.new("Folder")
			root.Name = "City"
			root.Parent = liveRoot
			return Map.build(root)
		end)
	end
	if okMap and city then
		local t1 = os.clock()
		local units = {}
		for _, d in city:GetDescendants() do
			KitDresser.consider(d)
		end
		laid = KitDresser.flush()
		tMap = os.clock() - t1
		local bad = undressed(city, "live")
		check(#bad == 0 and laid > 500, string.format("the live city as the server builds it: %d meshes laid here (%.2f s here)", laid, tMap), list(bad))
		-- (the kit's next tier arriving: everything seen, dressed again, lays nothing twice)
		local before = meshCount(liveRoot)
		KitDresser.again()
		local again = KitDresser.flush()
		check(again == 0 and meshCount(liveRoot) == before and #doubled(liveRoot) == 0, string.format("dressed again (a tier arriving), nothing is laid twice (%d meshes in the live world)", before), list(doubled(liveRoot)))
		local _ = units
	else
		check(false, "the live city builds for the check", tostring(city or Map))
	end
	local _ = svc
end

-- (people wear Hunter/Garb's pieces now, none of this kit's: a horn put on one, to follow it)
local function horned(rig: any)
	local p = I.new("Part")
	p.Name = "TestHorn"
	p.Size = V3.new(0.4, 0.4, 0.4)
	p.Transparency = 1
	p:SetAttribute("KitOnly", true)
	p:SetAttribute("MeshRole", "horn_x")
	p.Parent = rig
	return rig
end

local function plainMonster(kind: string): any
	local m = Monsters.build(kind)
	m:SetAttribute("MonsterDesign", nil)
	return m
end

-- ══ 5. live dressing keeps in step with the server ═════════════════════════
print("5. live dressing keeps in step with the server")
do
	local okL, rig = asServer(function()
		-- (a monster: a person's body and clothes are Hunter/Garb's pieces, not this kit's. Every kind has
		-- a model of its own now, Hunter/MonsterKit's to lay: taken off, so this one wears the kit)
		return plainMonster(Monsters.FAMILIES.goblins[1])
	end)
	rig.Parent = liveRoot
	local okW, who = asServer(function()
		return horned(R6Rig.build(Looks.applyPreset(Looks.DEFAULT, "mage_a"), { name = "Server", rank = 4 }))
	end)
	who.Parent = liveRoot
	KitDresser.dress(who)
	local torso = rig:FindFirstChild("Torso")
	local tBefore = torso.Transparency
	KitDresser.dress(rig)
	local mesh = rig:FindFirstChild("TorsoMesh")
	local rec = KitDresser.record(torso)
	check(okL and okW and mesh ~= nil and rec ~= nil and torso.Transparency == tBefore and torso.LocalTransparencyModifier == 1 and torso:GetAttribute("KitHidden") and mesh:GetAttribute("KitClient"),
		"a server part keeps its own Transparency; it's hidden here (LocalTransparencyModifier) and its mesh is this client's")
	torso.Transparency = 0.6
	KitDresser.changed(torso, "Transparency")
	local fade = math.abs(mesh.Transparency - 0.6) < 1e-6
	torso.Transparency = 0
	KitDresser.changed(torso, "Transparency")
	torso.Color = roblox.Color3.fromRGB(200, 20, 20)
	KitDresser.changed(torso, "Color")
	torso.Material = roblox.Enum.Material.Neon
	KitDresser.changed(torso, "Material")
	check(fade and mesh.Transparency == 0 and mesh.Color == torso.Color and mesh.Material == roblox.Enum.Material.Neon, "its mesh follows the server's fade, a flash back, a re-color, a material")
	torso.Size = V3.new(2.2, 2.2, 1.1)
	KitDresser.changed(torso, "Size")
	check(mesh.Size == torso.Size, "and a resize")
	torso.LocalTransparencyModifier = 0.7
	KitDresser.changed(torso, "LocalTransparencyModifier")
	check(torso.LocalTransparencyModifier == 1 and math.abs(mesh.LocalTransparencyModifier - 0.7) < 1e-6, "the camera's fade of your own character fades the mesh; the part stays unseen")
	torso.LocalTransparencyModifier = 0
	KitDresser.sweep()
	check(torso.LocalTransparencyModifier == 1, "  (and the once-a-second sweep hides a part something showed again)")
	-- a kit-only part (unseen as a part): its mesh shows unless the part is made to show
	local kitOnly = nil
	for _, d in who:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("KitOnly") and KitDresser.record(d) and KitDresser.record(d).mesh then
			kitOnly = d
			break
		end
	end
	if kitOnly then
		local km = KitDresser.record(kitOnly).mesh
		check(kitOnly.Transparency == 1 and km.Transparency == 0, "a kit-only part stays 1 as the server made it; its mesh shows", string.format("%s: part %.2f, mesh %.2f", kitOnly.Name, kitOnly.Transparency, km.Transparency))
		kitOnly.Transparency = 0.5
		KitDresser.changed(kitOnly, "Transparency")
		check(math.abs(km.Transparency - 0.5) < 1e-6, "  and fades with it")
	else
		check(false, "a kit-only part in the rig to follow")
	end
	-- a part the server takes away: its mesh goes with it
	local arm, armMesh = nil, nil
	for _, d in rig:GetChildren() do
		if d:IsA("BasePart") and d ~= torso and not d:IsA("MeshPart") and KitDresser.record(d) and rig:FindFirstChild(d.Name .. "Mesh") then
			arm, armMesh = d, KitDresser.record(d).mesh
			break
		end
	end
	arm.Parent = nil
	KitDresser.sweep()
	check(armMesh ~= nil and armMesh.Parent == nil and KitDresser.record(arm) == nil, "a part the server removes (gear changed, a rig rebuilt) takes its mesh with it")
	-- new gear the server adds is dressed as it comes
	local okP, extra = asServer(function()
		return plainMonster(Monsters.FAMILIES.wasps[1])
	end)
	local moved = 0
	if okP then
		for _, d in extra:GetChildren() do
			if d:IsA("BasePart") and (d:GetAttribute("MeshRole") ~= nil or MeshLibrary.roleOf(d, nil) ~= nil) and not rig:FindFirstChild(d.Name) then
				d.Parent = rig
				moved += 1
				KitDresser.consider(d)
				if moved >= 3 then
					break
				end
			end
		end
	end
	KitDresser.flush()
	check(moved > 0 and #undressed(rig, "live") == 0, string.format("new pieces the server adds are dressed as they come (%d)", moved), list(undressed(rig, "live")))
	-- a viewport's copy of a live-dressed character is hidden there the plain way
	local vp = I.new("ViewportFrame")
	local wm = I.new("WorldModel")
	wm.Parent = vp
	local copy = rig:Clone()
	copy.Parent = wm
	KitDresser.dress(copy)
	local showing = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("KitHidden") and d.Transparency < 1 then
			table.insert(showing, d.Name)
		end
	end
	check(KitDresser.modeOf(copy) == "scene" and #showing == 0, "a viewport's copy of a dressed character is hidden there too", list(showing))
	-- a published kit: live units are the server's to dress
	KitDresser.use({ KitFromData = { source = function()
		return "published"
	end } })
	local okS2, other = asServer(function()
		return R6Rig.build(Looks.DEFAULT, { name = "Other", rank = 2 })
	end)
	other.Parent = liveRoot
	check(okS2 and KitDresser.dress(other) == 0 and meshCount(other) == 0, "with a published kit, the server's models are left to the server")
	KitDresser.use({ KitFromData = dataSource })
	check(KitDresser.unitOf(torso) == rig and KitDresser.modeOf(rig) == "live" and KitDresser.modeOf(sceneRoot:FindFirstChildWhichIsA("Model")) == "scene", "units and how they're hidden: the server's live, the client's own scenes plain")
end

-- ══ 5b. the live city near the camera only: a radius, a cap, undressing, safe mode ═══════
print("5b. the live city is dressed near the camera only, within a cap, and taken off again far away")
do
	KitDresser.reset()
	KitDresser.limits = true
	local focus = V3.new(0, 4, 0)
	KitDresser.use({ focus = function()
		return focus
	end })
	local server = Loader.preload(Loader.node("src/server", "Server", nil))
	local Map = Loader.require(server.HunterLive.Map)
	-- (the city section 4 built steps aside: Map.build hands back a city that's still standing)
	local oldRoot = liveRoot:FindFirstChild("City")
	local oldCity = oldRoot and oldRoot:FindFirstChild("BitLevelingCity")
	if oldCity then
		oldCity.Parent = nil
	end
	local okMap, city = asServer(function()
		local root = I.new("Folder")
		root.Name = "City2"
		root.Parent = liveRoot
		return Map.build(root)
	end)
	if not (okMap and city) then
		check(false, "the live city builds for the limits check", tostring(city))
	else
		settle(city)
		local roled = 0
		for _, d in city:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("WorldRole") ~= nil then
				roled += 1
			end
			KitDresser.consider(d)
		end
		KitDresser.flush()
		local spawnAt = Map.spawns[1] or V3.new(0, 2, 0)
		focus = spawnAt
		local function run()
			local frames, worst = 0, 0
			for _ = 1, 4000 do
				frames += 1
				local f0 = os.clock()
				local laidNow = KitDresser.stepWorld(KitDresser.BUDGET)
				worst = math.max(worst, os.clock() - f0)
				if laidNow == 0 then
					break
				end
			end
			return frames, worst
		end
		KitDresser.tick(1)
		local t1 = os.clock()
		local frames, worst = run()
		local tAll = os.clock() - t1
		local st = KitDresser.stats()
		-- what's dressed is all near, and everything near (with a mesh) is dressed
		local farDressed, nearBare, meshes = {}, {}, 0
		for _, d in city:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("WorldRole") ~= nil then
				local dist = (d.CFrame.Position - focus).Magnitude
				local dressed = d:GetAttribute("WorldDressed") == true
				if dressed and dist > KitDresser.RADIUS then
					table.insert(farDressed, d:GetFullName())
				end
				local pieces = WorldKit.pieces(d)
				if not dressed and dist <= KitDresser.RADIUS and pieces and #pieces > 0 and worldHas[pieces[1].mesh] and ltm(d) < 1 and d.Transparency < 0.95 then
					table.insert(nearBare, d:GetFullName())
				end
			elseif d:IsA("MeshPart") and d:GetAttribute("WorldPiece") then
				meshes += 1
			end
		end
		print(string.format("        %d parts with a WorldRole filed; %d dressed within %d studs: %d meshes (the whole city: about 38,000); %d frames, the longest %.1f ms here, %.2f s in all", st.worldParts, st.worldDressed, KitDresser.RADIUS, st.worldMeshes, frames, worst * 1000, tAll))
		check(st.worldParts == roled, string.format("every live part with a WorldRole is filed (%d of %d)", st.worldParts, roled))
		check(#farDressed == 0, "nothing past the radius is dressed", list(farDressed))
		check(#nearBare == 0, "everything within the radius is dressed (under the cap)", list(nearBare))
		check(meshes == st.worldMeshes and meshes > 100 and meshes <= KitDresser.CAP, string.format("the meshes laid are the ones counted, and under the cap (%d, cap %d)", meshes, KitDresser.CAP))
		-- the camera moves away: what's left behind is undressed, the parts shown again
		local before = st.worldDressed
		focus = spawnAt + V3.new(900, 0, 0)
		KitDresser.tick(2)
		run()
		local stillOld, hiddenBare = {}, {}
		local meshes2 = 0
		for _, d in city:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("WorldRole") ~= nil then
				local dist = (d.CFrame.Position - spawnAt).Magnitude
				if dist <= KitDresser.RADIUS and (d.CFrame.Position - focus).Magnitude > KitDresser.RADIUS * KitDresser.FAR then
					if d:GetAttribute("WorldDressed") then
						table.insert(stillOld, d:GetFullName())
					elseif ltm(d) >= 1 then
						table.insert(hiddenBare, d:GetFullName())
					end
				end
			elseif d:IsA("MeshPart") and d:GetAttribute("WorldPiece") then
				meshes2 += 1
			end
		end
		local st2 = KitDresser.stats()
		check(#stillOld == 0 and #hiddenBare == 0 and before > 0, string.format("walked 900 studs away: the %d parts left behind are undressed and shown again", before), list(stillOld) .. list(hiddenBare))
		check(meshes2 == st2.worldMeshes and st2.worldMeshes <= KitDresser.CAP and st2.worldMeshes > 100, string.format("the new street is dressed instead (%d meshes, cap %d)", st2.worldMeshes, KitDresser.CAP))
		-- a small cap: never more than it, nearest first
		KitDresser.CAP = 150
		focus = spawnAt
		KitDresser.tick(3)
		run()
		KitDresser.tick(4)
		run()
		local st3 = KitDresser.stats()
		local maxNear, minBare = 0, math.huge
		for _, d in city:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("WorldRole") ~= nil and (WorldKit.pieces(d) or {})[1] then
				local dist = (d.CFrame.Position - focus).Magnitude
				if d:GetAttribute("WorldDressed") then
					maxNear = math.max(maxNear, dist)
				elseif dist <= KitDresser.RADIUS then
					minBare = math.min(minBare, dist)
				end
			end
		end
		check(st3.worldMeshes <= 150 + 12, string.format("a cap of 150: %d meshes laid", st3.worldMeshes))
		check(maxNear <= minBare + 1, string.format("at the cap, the nearest are the ones dressed (furthest dressed %.0f studs, nearest bare %.0f)", maxNear, minBare))
		KitDresser.CAP = 2600
		-- units: a far Hunter waits, a near one is dressed, and it's undressed when it's far again
		local okR, rig = asServer(function()
			return horned(R6Rig.build(Looks.DEFAULT, { name = "Walker", rank = 2 }))
		end)
		if okR and rig then
			rig.Parent = liveRoot
			settle(rig)
			local at = rig:GetPivot().Position
			focus = at + V3.new(600, 0, 0)
			KitDresser.dress(rig)
			local farMeshes = meshCount(rig)
			focus = at + V3.new(10, 0, 0)
			KitDresser.tick(5)
			KitDresser.flush()
			local nearMeshes = meshCount(rig)
			focus = at + V3.new(800, 0, 0)
			KitDresser.tick(6)
			local backMeshes = meshCount(rig)
			local hiddenParts = 0
			for _, d in rig:GetDescendants() do
				if d:IsA("BasePart") and not d:IsA("MeshPart") and ltm(d) >= 1 then
					hiddenParts += 1
				end
			end
			-- (this kit gives a person the hair; the body and clothes are Hunter/Garb's, built apart)
			check(farMeshes == 0 and nearMeshes >= 1 and backMeshes == 0 and hiddenParts == 0, string.format("a Hunter far off waits (%d meshes), is dressed near (%d), and undressed far again (%d left, %d parts still hidden)", farMeshes, nearMeshes, backMeshes, hiddenParts))
		else
			check(false, "a Hunter builds for the units check", tostring(rig))
		end
		-- a boss the server placed is dressed further out than a Hunter (its arena is big)
		local okB, boss = asServer(function()
			local ids = BossLooks.ids()
			local info = BossLooks.info(ids[1])
			local model = Monsters.build(info and info.kind or "warlord")
			BossLooks.apply(model, ids[1], { rank = info and info.rank or 4 })
			model:SetAttribute("Boss", true)
			return model
		end)
		if okB and boss then
			boss.Parent = liveRoot
			local at = boss:GetPivot().Position
			local mid = (KitDresser.UNIT_RADIUS + KitDresser.BOSS_RADIUS) / 2
			focus = at + V3.new(mid, 0, 0)
			KitDresser.tick(6.5)
			KitDresser.dress(boss)
			local bossMeshes = meshCount(boss)
			check(bossMeshes > 5, string.format("a boss %d studs off (past a Hunter's %d) is dressed: %d meshes", mid, KitDresser.UNIT_RADIUS, bossMeshes))
			boss:Destroy()
		else
			check(false, "a boss builds for the units check", tostring(boss))
		end
		-- safe mode: everything comes off, nothing more is laid, and the city is the server's parts
		focus = spawnAt
		KitDresser.tick(7)
		run()
		local halted = nil
		KitDresser.use({ KitFromData = { source = dataSource.source, halt = function(why)
			halted = why
		end } })
		KitDresser.safe("a test")
		local left, hidden = 0, 0
		for _, d in city:GetDescendants() do
			if d:IsA("MeshPart") and d:GetAttribute("WorldPiece") then
				left += 1
			elseif d:IsA("BasePart") and d:GetAttribute("WorldRole") ~= nil and ltm(d) >= 1 then
				hidden += 1
			end
		end
		KitDresser.tick(8)
		local after = KitDresser.stepWorld(nil)
		check(left == 0 and hidden == 0 and after == 0 and halted == "a test" and KitDresser.isSafe(), string.format("safe mode: the city's meshes come off (%d left, %d parts hidden), nothing more is laid, the kit build is halted", left, hidden))
		local collide = 0
		for _, d in city:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "Asphalt" and d.CanCollide then
				collide += 1
			end
		end
		check(collide > 0, "the ground still collides in safe mode: the city is walkable")
		check(KitDresser.stillDressed(city, "model", "live") and not KitDresser.stillDressed(city, "world", "live"), "safe mode is for the city: monsters, people and bosses keep their models")
		local G = KitDresser.MEM_GROWTH
		KitDresser.memory(1000 + G * 1.2, 1000)
		check(KitDresser.isSafe(), "it stays while memory is short")
		KitDresser.memory(1000 + G * 0.5, 1000)
		check(not KitDresser.isSafe() and halted == nil, "and ends by itself once there is room")
		KitDresser.memory(1000 + G * 1.2, 1000)
		check(not KitDresser.isSafe(), "a little too much memory only thins the city")
		KitDresser.memory(1000 + G * 2, 1000)
		check(KitDresser.isSafe(), "far too much is safe mode")
		KitDresser.use({ KitFromData = dataSource })
		city:Destroy()
	end
	if oldCity then
		oldCity.Parent = oldRoot
	end
	KitDresser.reset()
	KitDresser.limits = false
end

-- ══ 6. the opening, the title, a cutscene's extras, viewports ══════════════
print("6. the opening, the title and the menus wear it")
Loader.overrides["src/client/GateVfx.luau"] = {
	new = function()
		local g = {}
		return setmetatable(g, { __index = function()
			return function() end
		end })
	end,
	flash = function() end,
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Opening = Loader.require(client.OpeningCutscene)
local Actors = Loader.require(client.Actors)

-- the opening's people and its beast, the title's Hunter (client/Actors: how both are built), with
-- the kit there from the start, arriving after them, and not at all
for _, when in { "there from the start", "arriving after them", "never there" } do
	local late = when ~= "there from the start"
	MeshLibrary.setKit(if late then nil else kit)
	WorldKit.setKit(if late then nil else world)
	local folder = I.new("Folder")
	folder.Name = "OpeningCutscene"
	folder:SetAttribute("ClientScene", true)
	folder.Parent = workspace
	local n = 0
	for _, p in Opening.PARTY do
		if Actors.person(folder, { name = p.id, preset = p.id, look = p.look, weapon = { base = p.weapon, stars = 3 }, rank = 6, class = p.class }) then
			n += 1
		end
	end
	local G = Opening.GROWN
	for _, o in { { name = "Child", look = Opening.CHILD.look, civilian = true }, { name = "You", preset = G.preset, look = G.look, weapon = { base = G.weapon, stars = 3 }, rank = G.rank, class = G.class } } do
		if Actors.person(folder, o) then
			n += 1
		end
	end
	if Actors.monster(folder, "ice_bear_alpha") then
		n += 1
	end
	if when == "arriving after them" then
		MeshLibrary.setKit(kit)
		WorldKit.setKit(world)
		KitDresser.again()
	end
	settle(folder)
	KitDresser.scan(folder)
	KitDresser.flush()
	local bad = if when == "never there" then {} else undressed(folder, "scene")
	for _, b in doubled(folder) do
		table.insert(bad, b)
	end
	local meshes = meshCount(folder)
	if when == "never there" then
		-- (the beast's model is not this kit's: its own is counted apart)
		for _, m in folder:GetChildren() do
			meshes -= if m:GetAttribute("MonsterDressed") then meshCount(m) else 0
		end
	end
	check(n == 9 and #bad == 0 and (if when == "never there" then meshes == 0 else meshes > 60), string.format("the opening's people and beast (%d), the kit %s: %d meshes", n, when, meshes), list(bad))
	folder:Destroy()
end

-- a cutscene's extras (built in its ClientScene folder before the kit came), a viewport of the
-- creator's or an item preview's, dressed when the kit arrives
do
	MeshLibrary.setKit(nil)
	WorldKit.setKit(nil)
	local folder = I.new("Folder")
	folder.Name = "Cinematic_gateOpen"
	folder:SetAttribute("ClientScene", true)
	folder.Parent = workspace
	for i = 1, 4 do
		local m = R6Rig.build(Looks.forPerson("runner:" .. i, nil, { civilian = true, crowd = true, mixed = true }), { name = "Civilian", npc = true, civilian = true })
		m.Parent = folder
	end
	local gui = I.new("ScreenGui")
	local vp = I.new("ViewportFrame")
	vp.Parent = gui
	local wm = I.new("WorldModel")
	wm.Parent = vp
	local preview = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, "assassin_a"), { name = "You", rank = 5, weapon = { base = families.dagger or families.sword, stars = 4 } })
	preview.Parent = wm
	local boss = Monsters.build("warlord")
	boss.Parent = wm
	MeshLibrary.setKit(kit)
	WorldKit.setKit(world)
	KitDresser.scan(folder)
	KitDresser.scan(gui)
	KitDresser.flush()
	local bad = undressed(folder, "scene")
	for _, b in undressed(vp, "scene") do
		table.insert(bad, b)
	end
	check(#bad == 0 and boss:GetAttribute("MonsterDressed") and meshCount(boss) >= 4 and meshCount(preview) >= 1, string.format("a cutscene's extras and a viewport's Hunter and monster, built before the kit, wear it once it's here (%d + %d meshes)", meshCount(folder), meshCount(vp)), list(bad))
	MeshLibrary.setKit(nil)
	WorldKit.setKit(nil)
end

-- a monster that is there before the monsters' pack is (a client is asked while the place still comes
-- down), and one whose own parts come late: both wear their model as soon as they can
do
	local hidden, half = true, false
	local some = Loader.node("src/shared/./Hunter/MonsterPack", "MonsterPack", nil) -- (its books not all there yet)
	rawset(some, "FindFirstChild", function()
		return nil
	end)
	local parent = { FindFirstChild = function(_, name)
		if name ~= "MonsterPack" then
			return shared.Hunter:FindFirstChild(name)
		elseif hidden then
			return nil
		end
		local pack = shared.Hunter:FindFirstChild("MonsterPack")
		return if half then some else pack
	end }
	local MK = Loader.require(Loader.node("src/shared/./Hunter/MonsterKit.luau", "MonsterKit", parent))
	local function pass(seconds)
		-- (this clock and the real one side by side: MonsterKit asks for the pack by the real one)
		local from, k = os.clock(), 0
		while os.clock() < from + seconds do
			if os.clock() - from >= k / 30 then
				k += 1
				frame(1 / 30)
			end
		end
	end
	local okM, m = asServer(function()
		return Monsters.build("grey_wolf")
	end)
	m.Parent = liveRoot
	local n0 = MK.dress(m)
	pass(0.1)
	check(okM and not MK.has("grey_wolf") and n0 == 0 and not m:GetAttribute("MonsterDressed"), "a monster before the pack is there: its blocks, no error")
	hidden, half = false, true
	pass(0.7)
	local halfway = m:GetAttribute("MonsterDressed")
	half = false
	pass(1.3)
	check(not halfway and MK.has("grey_wolf") and m:GetAttribute("MonsterDressed") == true and meshCount(m) > 3, string.format("the pack arrives after it: it wears its model (%d meshes)", meshCount(m)))
	m:Destroy()
	local okL, late = asServer(function()
		return Monsters.build("grey_wolf")
	end)
	late.Parent = liveRoot
	local head = late:FindFirstChild("Head")
	head.Parent = nil
	MK.dress(late)
	pass(0.1)
	local before = late:GetAttribute("MonsterDressed")
	head.Parent = late
	for _ = 1, 40 do
		frame(1 / 30)
	end
	check(okL and not before and late:GetAttribute("MonsterDressed") == true, "one whose head streams in after the rest: it wears its model once it's whole")
	late:Destroy()
end

-- ══ 7. (KIT_SCENES) a boss's intro and every monster family, as the server builds them ═══
if SCENES then
	print("7. the pictures' scenes: a boss's intro in its room, the monsters in a line")
	local function boxOf(m)
		local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
				local h = p.Size / 2
				for _, sx in { -1, 1 } do
					for _, sy in { -1, 1 } do
						for _, sz in { -1, 1 } do
							local w = p.CFrame:PointToWorldSpace(V3.new(h.X * sx, h.Y * sy, h.Z * sz))
							lo = { math.min(lo[1], w.X), math.min(lo[2], w.Y), math.min(lo[3], w.Z) }
							hi = { math.max(hi[1], w.X), math.max(hi[2], w.Y), math.max(hi[3], w.Z) }
						end
					end
				end
			end
		end
		return roblox.CFrame.new((lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2), V3.new(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3])
	end
	KitDresser.use({ KitFromData = dataSource })
	local server = Loader.preload(Loader.node("src/server", "Server", nil))
	local DungeonBuilder = Loader.require(server.HunterLive.DungeonBuilder)
	local Cinematics = Loader.require(client.Cinematics)
	-- the boss: the first with an orc's or a knight's build, its own look, in its own room
	local bossId = nil
	for _, id in BossLooks.ids() do
		local info = BossLooks.info(id)
		if info and (info.kind == "warlord" or info.kind == "high_orc") and string.match(id, "^tb_") then
			bossId = id
			break
		end
	end
	bossId = bossId or BossLooks.ids()[1]
	local info = BossLooks.info(bossId) or { kind = "warlord", rank = 3 }
	local stage = I.new("Folder")
	stage.Name = "BossRoom"
	stage.Parent = workspace
	local okD, layout = asServer(function()
		return DungeonBuilder.build({ theme = DungeonBuilder.themeFor({ boss = bossId, rank = info.rank or 3, kind = "raid" }), rank = info.rank or 3, seed = 7,
			origin = V3.new(0, 0, 0), parent = stage, stages = { { kind = "boss", boss = bossId } } })
	end)
	local room = okD and layout and layout.rooms and layout.rooms[#layout.rooms]
	local spot = (room and room.bossSpot) or V3.new(0, 0, -60)
	local okB, boss = asServer(function()
		local m = Monsters.build(info.kind or "warlord")
		BossLooks.apply(m, bossId, { rank = info.rank or 3 })
		m:SetAttribute("Boss", true)
		m:PivotTo(roblox.CFrame.new(spot + V3.new(0, 3, 0)) * roblox.CFrame.Angles(0, math.pi, 0))
		return m
	end)
	local okH, hunter = asServer(function()
		local m = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, "fighter_a"), { name = "You", rank = 4, weapon = { base = families.greatsword or families.sword, stars = 3 } })
		m:PivotTo(roblox.CFrame.new(spot + V3.new(0, 3, 26)))
		return m
	end)
	if okD and okB and okH then
		boss.Parent = stage
		hunter.Parent = stage
		settle(stage)
		local floorY = if room then room.floorY else 0
		-- (each stood on the floor, as the dungeon spawns them)
		for _, m in { boss, hunter } do
			local cf, size = boxOf(m)
			m:PivotTo(roblox.CFrame.new(0, floorY - (cf.Position.Y - size.Y / 2), 0) * m:GetPivot())
		end
		Cinematics.configure({
			clock = function()
				return now
			end,
			models = function()
				return { [boss] = true }
			end,
			cast = function(from, dir)
				-- (the room's floor; walls left to the shot's own clearance)
				if dir.Y < -1e-6 then
					local t = (floorY - from.Y) / dir.Y
					if t >= 0 and t <= 1 then
						return t * dir.Magnitude
					end
				end
				return nil
			end,
		})
		local okP, plan = pcall(Cinematics.plan, { kind = "bossIntro", at = { spot.X, spot.Y + 3, spot.Z }, look = { spot.X, spot.Y + 3, spot.Z + 26 }, title = info.name or "Boss", rank = info.rank or 3, hold = 3.5 })
		local function camAt(t)
			local sh = plan.shots[#plan.shots]
			for _, x in plan.shots do
				if t < x.t0 + x.dur then
					sh = x
					break
				end
			end
			local k = math.clamp((t - sh.t0) / math.max(1e-3, sh.dur), 0, 1)
			local e = (Cinematics.EASE[sh.ease or "smooth"] or Cinematics.EASE.smooth)(k)
			local eye, at = sh.move(e)
			local fov = if sh.fov then sh.fov[1] + ((sh.fov[2] or sh.fov[1]) - sh.fov[1]) * e else 60
			local c = I.new("Camera")
			c.CFrame = lookAt(eye, at)
			c.FieldOfView = fov
			return c
		end
		if okP and plan and #plan.shots >= 4 then
			-- (the intro's beats: low on its feet, the crane up it, the pull back, held wide)
			local frames = {
				{ "boss_1_feet", plan.shots[1], 0.9 },
				{ "boss_2_crane", plan.shots[2], 0.45 },
				{ "boss_3_pullback", plan.shots[3], 0.3 },
				{ "boss_4_wide", plan.shots[4], 0.3 },
			}
			for _, f in frames do
				f[4] = camAt(f[2].t0 + f[2].dur * f[3])
				dumpScene(f[1] .. "_before", { stage }, f[4], { clock = 0, inside = true })
			end
			KitDresser.scan(stage)
			KitDresser.flush()
			for _, f in frames do
				dumpScene(f[1] .. "_after", { stage }, f[4], { clock = 0, inside = true })
			end
			print("        boss: " .. bossId .. " (" .. tostring(info.kind) .. "), its room's theme: " .. tostring(layout.model and layout.model.Name))
		else
			print("        (the boss's intro didn't plan: " .. tostring(plan) .. ")")
		end
	else
		print("        (the boss's room didn't build: " .. tostring(layout) .. " " .. tostring(boss) .. " " .. tostring(hunter) .. ")")
	end
	stage:Destroy()

	-- every monster family in a line, as the server builds them (and a floor to stand on)
	local line = I.new("Folder")
	line.Name = "LineUp"
	line.Parent = workspace
	local floor = I.new("Part")
	floor.Name = "Floor"
	floor.Anchored = true
	floor.Color = roblox.Color3.fromRGB(70, 74, 84)
	floor.Material = roblox.Enum.Material.Concrete
	floor.Parent = line
	local x, z, rowDepth, widest = 0, 0, 0, 0
	local ROW = 120
	for _, f in famList do
		local okM, m = asServer(function()
			return (Monsters.build(f[2]))
		end)
		if okM then
			local cf, size = boxOf(m)
			if x + size.X > ROW then
				x = 0
				z -= rowDepth + 6
				rowDepth = 0
			end
			local bottom = cf.Position.Y - size.Y / 2
			m:PivotTo(roblox.CFrame.new(x + size.X / 2 - cf.Position.X, -bottom, z - size.Z / 2 - cf.Position.Z) * m:GetPivot())
			m.Parent = line
			x += size.X + 4
			widest = math.max(widest, x)
			rowDepth = math.max(rowDepth, size.Z)
		end
	end
	floor.Size = V3.new(widest + 20, 1, -z + rowDepth + 30)
	floor.CFrame = roblox.CFrame.new(widest / 2, -0.5, (z - rowDepth) / 2)
	local cam = I.new("Camera")
	local mid = V3.new(widest / 2, 4, (z - rowDepth) / 2)
	cam.CFrame = lookAt(mid + V3.new(0, 26, 62), mid + V3.new(0, 2, -4))
	cam.FieldOfView = 50
	settle(line)
	dumpScene("monsters_before", { line }, cam, { clock = 14 })
	KitDresser.scan(line)
	KitDresser.flush()
	dumpScene("monsters_after", { line }, cam, { clock = 14 })
	line:Destroy()

	-- (the outfit pass) each class's lines of rank sets, E to S in a row, as the city builds a
	-- Hunter: hunters_<class>_<line>_before / _after. KIT_HUNTERS=fighter,mage picks the classes
	local onlyHunters = process.env.KIT_HUNTERS
	for _, cls in Looks.CLASSES do
		if onlyHunters and not string.find("," .. onlyHunters .. ",", "," .. cls.id .. ",", 1, true) then
			continue
		end
		for style = 1, #(Looks.GEAR_LINES[cls.id] or { 1 }) do
			local row = I.new("Folder")
			row.Name = "Hunters"
			row.Parent = workspace
			local ground = I.new("Part")
			ground.Name = "Floor"
			ground.Anchored = true
			ground.Size = V3.new(34, 1, 14)
			ground.CFrame = roblox.CFrame.new(0, -0.5, 0)
			ground.Color = roblox.Color3.fromRGB(58, 62, 72)
			ground.Material = roblox.Enum.Material.Concrete
			ground.Parent = row
			for r = 1, 6 do
				local g = Looks.gearSet(cls.id, r, style)
				local okR, m = asServer(function()
					local look = Looks.wearSet({ skin = "light", hair = 0, hairDye = "jet", face = "calm", eyes = "brown" }, g)
					return R6Rig.build(look, { name = "Hunter", class = cls.id, rank = r, weapon = false, npc = true })
				end)
				if okR then
					m:PivotTo(roblox.CFrame.new((r - 3.5) * 4.6, 0, 0) * roblox.CFrame.Angles(0, math.pi, 0) * m:GetPivot())
					m.Parent = row
				end
			end
			settle(row)
			local camH = I.new("Camera")
			camH.CFrame = lookAt(V3.new(0, 3.6, 19.5), V3.new(0, 2.6, 0))
			camH.FieldOfView = 46
			local name = "hunters_" .. cls.id .. "_" .. style
			dumpScene(name .. "_before", { row }, camH, { clock = 14 })
			KitDresser.scan(row)
			KitDresser.flush()
			dumpScene(name .. "_after", { row }, camH, { clock = 14 })
			row:Destroy()
		end
	end
	dumpGeo()
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nThe Blender kits build on the client from the place's own data and dress everything it shows.")
