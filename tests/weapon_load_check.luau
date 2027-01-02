--[[
	WHAT THE WEAPONS' MODELS COST A CLIENT (Hunter/KitFromData.arm, MeshLibrary, client/KitDresser),
	on @lune/roblox with a stand-in EditableMesh (so the engine's own share of the time isn't in it):
		lune run tests/weapon_load_check
	  1. every weapon's meshes built: the time, and the longest the client goes without looking at
	     the clock (a big mesh is spread over frames)
	  2. a crowd: 16 players and 30 armed NPCs, each with a weapon of their own: the triangles and
	     parts with each at its budget, how many frames until all are drawn, and roughly the memory
	  3. your own weapon's meshes come before what others are waiting for
	  4. someone else's weapon: its lighter meshes near, its plain blocks far off, and back
	  5. what no one wears any more is let go once the keep is full, and built again when seen
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
process.env.LIFESIM_PACK = "BitLeveling"
local waiting = {}
local onWait = function() end
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = setmetatable({ MeshAttribute = { Vertex = 1, Face = 2, Normal = 3, UV = 4 } }, { __index = function(_, k)
		return roblox.Enum[k]
	end }), Font = roblox.Font, Content = { fromObject = function(o)
		return { object = o }
	end },
	task = { wait = function()
		onWait()
	end, spawn = function(f, ...)
		f(...)
	end, defer = function(f)
		table.insert(waiting, f)
	end },
	warn = print,
}
local made = 0
local function mesh()
	local em = { v = 0, t = 0, n = 0, c = 0, fn = 0, fc = 0 }
	function em:AddVertex()
		em.v += 1
		return em.v
	end
	function em:AddTriangle()
		em.t += 1
		return em.t
	end
	function em:AddNormal(q)
		assert(math.abs(q.Magnitude - 1) < 0.02, "a normal is a unit long")
		em.n += 1
		return em.n
	end
	function em:AddColor(c, a)
		assert(typeof(c) == "Color3" and type(a) == "number")
		em.c += 1
		return em.c
	end
	function em:SetFaceNormals(_, ids)
		assert(ids[3] <= em.n)
		em.fn += 1
	end
	function em:SetFaceColors(_, ids)
		assert(ids[3] <= em.c)
		em.fc += 1
	end
	function em:Destroy() end
	return em
end
local unpainted = {}
local assets = {
	CreateEditableMesh = function()
		return mesh()
	end,
	CreateDataModelContentAsync = function(_, c)
		return true, c
	end,
	CreateMeshPartAsync = function(_, c)
		made += 1
		if c.object.fn ~= c.object.t or c.object.fc ~= c.object.t then
			table.insert(unpainted, made)
		end
		return I.new("MeshPart")
	end,
}
Loader.globals.game = { GetService = function(_, name)
	return if name == "AssetService" then assets else { FindFirstChild = function() end, IsClient = function()
		return false
	end }
end }
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local KitCodec = Loader.require(shared.Hunter.KitCodec)
local KitFromData = Loader.require(shared.Hunter.KitFromData)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local WeaponKit = Loader.require(shared.Hunter.WeaponKit)
local WeaponModels = Loader.require(shared.Hunter.WeaponModels)
local Weapons = Loader.require(shared.Hunter.Weapons)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local WeaponIdle = Loader.require(client.WeaponIdle)

local KitDresser = Loader.require(client.KitDresser)

local fails = 0
local function check(ok, what, list)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
		for i = 1, math.min(#(list or {}), 12) do
			print("          " .. tostring(list[i]))
		end
	end
end
local rows = KitCodec.arms()
local FAR = 4000 -- (tools/blender/wk_pack.py FAR_TRIS)
-- (the batch calls, as Roblox has them)
local function batchMesh()
	local em = {}
	function em:BatchAdd(_, l)
		return table.create(#l, 1)
	end
	function em:BatchSetFaceAttributes() end
	function em:AddColor()
		return 1
	end
	function em:Destroy() end
	return em
end

print("1. the time")
local cost = {}
do
	local gap, last, worstName = 0, 0, ""
	local now = ""
	local function rest()
		local t = os.clock()
		if t - last > gap then
			gap, worstName = t - last, now
		end
		last = t
	end
	local total, big, bigName = 0, 0, ""
	local held = {}
	for name, row in rows do
		KitCodec.text(row)
	end
	for name, row in rows do
		now = name
		-- (twice: what another program on this machine took from one of them isn't the mesh's)
		local best, short = math.huge, math.huge
		for k = 1, 8 do
			if k > 2 and short < 0.004 then
				break
			end
			gap = 0
			local t0 = os.clock()
			last = t0
			local m = KitCodec.load(row, rest)
			KitFromData.fill(batchMesh(), m, row, rest)
			rest()
			best, short = math.min(best, os.clock() - t0), math.min(short, gap)
		end
		cost[name] = best
		table.insert(held, { short, name })
		total += cost[name]
		if cost[name] > big then
			big, bigName = cost[name], name
		end
	end
	local n, most, mostId, sum = 0, 0, "", 0
	for _, w in Weapons.list do
		local c = 0
		for _, m in WeaponKit.of(w).meshes do
			c += cost[m.mesh]
		end
		n += 1
		sum += c
		if c > most then
			most, mostId = c, w.id
		end
	end
	print(string.format("        a weapon: %.1f ms on average, the longest %.1f (%s); the biggest single mesh %.1f (%s)", sum / n * 1000, most * 1000, mostId, big * 1000, bigName))
	table.sort(held, function(a, b)
		return a[1] > b[1]
	end)
	-- (the slowest few once more, now that the moment has passed: a mesh that really holds a frame does it
	-- again, a busy machine picks another one each time)
	for i = 1, math.min(12, #held) do
		local h = held[i]
		for _ = 1, 4 do
			if h[1] < 0.004 then
				break
			end
			gap = 0
			last = os.clock()
			KitFromData.fill(batchMesh(), KitCodec.load(rows[h[2]], rest), rows[h[2]], rest)
			rest()
			h[1] = math.min(h[1], gap)
		end
	end
	table.sort(held, function(a, b)
		return a[1] > b[1]
	end)
	gap, worstName = held[1][1], held[1][2]
	check(gap < 0.006, string.format("no mesh holds a frame: the longest between looks at the clock %.1f ms (%s)", gap * 1000, worstName))
end

print("2. a crowd")
do
	local rng = Random and Random.new(7) or nil
	local function pick(n)
		return if rng then rng:NextInteger(1, n) else math.random(1, n)
	end
	local seen, tris, full, parts, time, over = {}, 0, 0, 0, 0, {}
	local uniq = 0
	local others = 0
	for i = 1, 46 do
		local w = Weapons.list[pick(#Weapons.list)]
		local d = WeaponKit.of(w)
		local k = if d.both then 2 else 1
		local mine, whole = 0, 0
		for _, m in d.meshes do
			local use = if i > 1 and m.lite then m.lite else m.mesh
			mine += rows[use][6] * k
			whole += rows[m.mesh][6] * k
			parts += k
			if not seen[use] then
				seen[use] = true
				uniq += rows[use][6]
				time += cost[use]
			end
		end
		tris += mine
		full += whole
	end
	for _, w in Weapons.list do
		local d = WeaponKit.of(w)
		local n = 0
		for _, m in d.meshes do
			n += rows[m.lite or m.mesh][6] * (if d.both then 2 else 1)
		end
		if n > FAR * 1.1 then
			table.insert(over, string.format("%s: %d", w.id, n))
		end
	end
	check(#over == 0, string.format("no one else's weapon is drawn with more than about %d triangles", FAR), over)
	print(string.format("        46 different weapons near you: %d triangles drawn (%d without the lighter ones), %d MeshParts, all built in about %d frames (%.0f ms of work at %.1f ms a frame)", tris, full, parts, math.ceil(time / KitFromData.ARMS_BUDGET), time * 1000, KitFromData.ARMS_BUDGET * 1000))
	-- (an estimate: 3 corners a triangle at 40 bytes, 3 indices at 4, kept once for the screen and once by the engine)
	print(string.format("        their meshes: %d triangles, about %.0f MB; the most kept at once (%d) about %.0f MB", uniq, uniq * 264 / 1e6, KitFromData.ARMS_TRIS, KitFromData.ARMS_TRIS * 264 / 1e6))
	check(tris < 100000 and uniq < KitFromData.ARMS_TRIS, "the crowd fits the keep")
end

-- ── the queue, near and far, letting go ──
local boxes = I.new("Folder")
boxes.Name = "Workspace"
MeshLibrary.setKit(I.new("Model"))
MeshLibrary.arm = KitFromData.arm
local function carrier(id)
	-- (as the server builds it: no kit there, all plain parts)
	MeshLibrary.setKit(nil)
	local rig = R6Rig.build({}, { name = "K", weapon = { base = id, stars = 1 } })
	MeshLibrary.setKit(I.new("Model"))
	rig.Parent = boxes
	return rig
end
local function look(rig)
	local worn, blocks, roles = 0, 0, {}
	for _, p in rig:GetChildren() do
		if p:IsA("MeshPart") and string.match(tostring(p:GetAttribute("KitRole")), "^w%d+$") then
			worn += 1
			roles[p:GetAttribute("KitRole")] = true
		elseif p:GetAttribute("KitBlock") and p.Transparency < 1 and not p:GetAttribute("KitHidden") then
			blocks += 1
		end
	end
	return worn, blocks, roles
end

print("3. yours first")
do
	local order = {}
	local put = KitFromData.build
	KitFromData.build = function(k, o)
		for _, e in o.entries do
			table.insert(order, e[1])
		end
		return put(k, o)
	end
	local queued = {}
	local held = true
	local n = 0
	onWait = function()
		-- (the first wait: everyone else has asked; then you do)
		if held then
			held = false
			for _, id in { "iron_vow", "bastion", "kiln", "sunder", "eclipse" } do
				for _, m in WeaponKit.design(id).meshes do
					KitFromData.arm(m.mesh)
					n += 1
				end
			end
			for _, m in WeaponKit.design("redline").meshes do
				KitFromData.arm(m.mesh, true)
				queued[m.mesh] = true
			end
		end
	end
	KitFromData.arm(WeaponKit.design("seraph").meshes[1].mesh)
	onWait = function() end
	KitFromData.build = put
	local late = {}
	local k = 0
	for i, name in order do
		if queued[name] then
			k = math.max(k, i)
		end
	end
	check(k > 0 and k <= 12, string.format("your weapon's meshes are built first, though %d others were asked for before (all yours by the %dth)", n, k), late)
end

print("4. near and far")
do
	local tags, nextTag = {}, 0
	local function keyOf(inst)
		local t = inst:GetAttribute("TestKey")
		if not t then
			nextTag += 1
			t = nextTag
			inst:SetAttribute("TestKey", t)
		end
		return t
	end
	local focus = Vector3.new(0, 4, 0)
	KitDresser.use({ MeshLibrary = MeshLibrary, WorldKit = { ready = function()
		return false
	end }, KitFromData = KitFromData, Workspace = boxes, keyOf = keyOf, focus = function()
		return focus
	end })
	-- (drawn from the client's own data: KitFromData.source says so once the kit's begun)
	local rig = carrier("iron_vow")
	local d = WeaponKit.of(Weapons.byId.iron_vow)
	local lites, whole = {}, 0
	for _, m in d.meshes do
		whole += 1
		if m.lite then
			lites[m.lite] = true
		end
	end
	local function pass()
		KitDresser.tick(os.clock())
		KitDresser.flush()
		KitDresser.flush()
	end
	KitDresser.want(rig, "model")
	pass()
	KitDresser.want(rig, "model")
	pass()
	local worn, blocks, roles = look(rig)
	local light = 0
	for r in roles do
		light += if lites[r] then 1 else 0
	end
	check(worn == whole and blocks == 0 and light > 0, string.format("near: someone else's Iron Vow wears its %d meshes, %d of them the lighter ones", worn, light), { worn .. " worn, " .. blocks .. " blocks, " .. light .. " light" })
	focus = Vector3.new(KitDresser.ARM_RADIUS * 1.4, 4, 0)
	pass()
	local w2, b2 = look(rig)
	check(w2 == 0 and b2 > 0, string.format("%d studs off: its plain blocks (%d)", KitDresser.ARM_RADIUS * 1.4, b2), { w2 .. " worn, " .. b2 .. " blocks" })
	focus = Vector3.new(KitDresser.ARM_RADIUS * 1.15, 4, 0)
	pass()
	check(look(rig) == 0, "a step back isn't enough to swap it again (no flicker at the line)")
	focus = Vector3.new(20, 4, 0)
	pass()
	local w3, b3 = look(rig)
	check(w3 == whole and b3 == 0, "near again: its meshes again", { w3 .. " worn, " .. b3 .. " blocks" })
	rig:Destroy()
end

print("4b. put together (Hunter/ArmJoin)")
do
	local ArmJoin = Loader.require(shared.Hunter.ArmJoin)
	-- every weapon, near and far: the same corners at the same places, in the same colors, in fewer meshes
	local V3 = Vector3.new
	local off, pieces, lanes, many, left = {}, 0, 0, {}, {}
	for _, w in Weapons.list do
		local rig = carrier(w.id)
		local d = WeaponKit.of(w)
		for _, way in { "lite", "box" } do
			local sets = ArmJoin.sets(rig, way)
			if ArmJoin.may(d.id) and #sets == 0 then
				table.insert(left, w.id .. " " .. way)
			end
			for _, h in sets do
				if #h.parts ~= h.all then
					table.insert(left, w.id .. " " .. way .. " " .. h.hand)
				end
				lanes += #h.lanes
				pieces += #h.parts
				if #h.lanes > 12 then
					table.insert(many, w.id .. " " .. #h.lanes)
				end
				for _, lane in h.lanes do
					local lead = lane.lead
					local k = lead.p.Size.Magnitude / lead.row.size.Magnitude
					local cf = lead.p.CFrame * CFrame.new((lane.at - V3(lead.row.at[1], lead.row.at[2], lead.row.at[3])) * k)
					local m = ArmJoin.make(lane)
					local v, t, worst, shade = 0, 0, 0, 0
					local corner = function(mesh, i, size)
						return V3(buffer.readu16(mesh.buf, mesh.offX + i * 2) / 65535 - 0.5, buffer.readu16(mesh.buf, mesh.offY + i * 2) / 65535 - 0.5, buffer.readu16(mesh.buf, mesh.offZ + i * 2) / 65535 - 0.5) * size
					end
					for _, e in lane.list do
						if not e.role then
							-- (a block: its eight corners)
							for i = 0, 7 do
								local own = e.p.CFrame * V3((i % 2 - 0.5) * e.p.Size.X, (i // 2 % 2 - 0.5) * e.p.Size.Y, (i // 4 - 0.5) * e.p.Size.Z)
								worst = math.max(worst, (own - cf * corner(m, v + i, lane.size * k)).Magnitude)
							end
							v, t = v + 8, t + 12
							continue
						end
						local o = KitCodec.load(rows[e.role])
						for i = 0, o.nv - 1, 7 do
							worst = math.max(worst, (e.p.CFrame * corner(o, i, e.p.Size) - cf * corner(m, v + i, lane.size * k)).Magnitude)
						end
						for i = 0, o.nt - 1, 5 do
							local a = o.colours[buffer.readu8(o.which, i) + 1]
							local b = m.colours[buffer.readu8(m.which, t + i) + 1]
							shade = math.max(shade, math.abs(a[1] * e.p.Color.R - b[1]), math.abs(a[2] * e.p.Color.G - b[2]), math.abs(a[3] * e.p.Color.B - b[3]))
						end
						v, t = v + o.nv, t + o.nt
					end
					if worst > 0.01 or shade > 6 or v ~= m.nv or t ~= m.nt or m.nt ~= ArmJoin.tris(lane) then
						table.insert(off, string.format("%s %s: %.3f studs, %d shades, %d of %d corners", w.id, way, worst, shade, v, m.nv))
					end
				end
			end
		end
		rig:Destroy()
	end
	check(#off == 0, "every corner and every color is where its piece has it, near and far", off)
	check(#left == 0, "every weapon that stays whole in use is put together", left)
	check(#many == 0 and lanes < pieces * 0.35, string.format("%d pieces and blocks are %d meshes", pieces, lanes), many)
	KitCodec.forget()

	-- on a client: others', near, far and back
	MeshLibrary.armJoin, MeshLibrary.joinFailed = KitFromData.armJoin, KitFromData.joinFailed
	local tags = 0
	local focus = V3(0, 4, 0)
	KitDresser.use({ MeshLibrary = MeshLibrary, WorldKit = { ready = function() return false end }, KitFromData = KitFromData, Workspace = boxes, keyOf = function(i)
		if not i:GetAttribute("TestKey") then
			tags += 1
			i:SetAttribute("TestKey", "j" .. tags)
		end
		return i:GetAttribute("TestKey")
	end, focus = function() return focus end })
	local function see(rig)
		local n = { lite = 0, box = 0, pieces = 0, blocks = 0 }
		for _, p in rig:GetChildren() do
			local way = p:GetAttribute("ArmJoin")
			if way then
				n[way] += 1
			elseif p:IsA("MeshPart") and string.match(tostring(p:GetAttribute("KitRole")), "^w%d+$") then
				n.pieces += 1
			elseif p:GetAttribute("KitBlock") and p.Transparency < 1 and not p:GetAttribute("KitHidden") then
				n.blocks += 1
			end
		end
		return n
	end
	local function pass(rig)
		KitDresser.tick(os.clock())
		KitDresser.flush()
		KitDresser.want(rig, "model")
		KitDresser.flush()
	end
	local function says(n)
		return string.format("%d near, %d far, %d pieces, %d blocks", n.lite, n.box, n.pieces, n.blocks)
	end
	local rig = carrier("iron_vow")
	local twin = carrier("iron_vow")
	KitDresser.want(rig, "model")
	KitDresser.flush()
	pass(rig)
	local n = see(rig)
	check(n.lite >= 1 and n.lite <= 4 and n.box + n.pieces + n.blocks == 0, "near: put together, and nothing else of it shows (" .. says(n) .. ")")
	local built = made
	pass(twin)
	local a, b = {}, {}
	for _, p in rig:GetChildren() do if p:GetAttribute("ArmJoin") then a[p:GetAttribute("KitRole")] = true end end
	for _, p in twin:GetChildren() do if p:GetAttribute("ArmJoin") then b[p:GetAttribute("KitRole")] = true end end
	local same = next(b) ~= nil and made == built
	for k in b do same = same and a[k] end
	check(same, "another who carries the same one wears the same meshes: none is built again")
	focus = V3(KitDresser.ARM_RADIUS * 1.4, 4, 0)
	pass(rig)
	pass(rig)
	n = see(rig)
	check(n.box >= 1 and n.box <= 4 and n.lite + n.pieces + n.blocks == 0, "far: its blocks as one (" .. says(n) .. ")")
	focus = V3(20, 4, 0)
	pass(rig)
	n = see(rig)
	check(n.lite >= 1 and n.box + n.pieces + n.blocks == 0, "near again (" .. says(n) .. ")")
	local marks = 0
	for _, x in rig:GetDescendants() do
		marks += if x:IsA("Attachment") and (x.Name == "Tip" or x.Name == "Grip" or x.Name == "EdgeTip") and x.Parent:GetAttribute("KitPiece") then 1 else 0
	end
	check(marks >= 3, "its marks are on its own sockets, where trails and light look for them")
	-- one piece given another color: it comes apart, each piece in its own
	for _, p in rig:GetChildren() do
		if p:GetAttribute("KitPiece") then
			p.Color = roblox.Color3.new(1, 0, 0)
			KitDresser.changed(p, "Color")
			break
		end
	end
	KitDresser.flush()
	pass(rig)
	n = see(rig)
	check(n.pieces >= 3 and n.lite + n.box + n.blocks == 0, "recolored while it is worn: in its pieces (" .. says(n) .. ")")
	-- what the engine won't make: its pieces
	local put = KitFromData.build
	KitFromData.build = function(k, o)
		local list = {}
		for _, e in o.entries do
			if not e.make then table.insert(list, e) end
		end
		if #list == 0 then
			return nil, { why = "no room", meshOf = {} }
		end
		o.entries = list
		return put(k, o)
	end
	local poor = carrier(Weapons.list[20].id)
	KitDresser.want(poor, "model")
	KitDresser.flush()
	local first = see(poor)
	pass(poor)
	pass(poor)
	n = see(poor)
	check(first.blocks + first.pieces > 0 and n.pieces >= 3 and n.lite + n.box + n.blocks == 0, "one that can't be put together is drawn in its pieces (" .. says(n) .. ")")
	KitFromData.build = put
	local own = carrier(Weapons.list[30].id)
	MeshLibrary.dress(own)
	MeshLibrary.dress(own)
	n = see(own)
	check(n.pieces >= 3 and n.lite + n.box == 0, "your own, a menu's and a film's keep their pieces (" .. says(n) .. ")")
	MeshLibrary.armJoin = nil
	for _, r in { rig, twin, poor, own } do r:Destroy() end
end

print("5. letting go")
do
	KitFromData.ARMS_TRIS = 30000
	MeshLibrary.worn = {}
	local before = KitFromData.armsDropped
	local most = 0
	for i, w in Weapons.list do
		if i > 80 then
			break
		end
		for _, m in WeaponKit.of(w).meshes do
			KitFromData.arm(m.mesh)
		end
		most = math.max(most, KitFromData.armsTris)
	end
	local first = WeaponKit.of(Weapons.list[1]).meshes[1].mesh
	local gone = MeshLibrary.arms:FindFirstChild(first) == nil
	KitFromData.arm(first)
	check(KitFromData.armsDropped > before and most <= 30000 and gone and MeshLibrary.arms:FindFirstChild(first) ~= nil, string.format("eighty weapons through a keep of 30,000 triangles: never over it (%d), %d meshes let go, one of them built again when asked for", most, KitFromData.armsDropped - before))
end
print("6. a piece that never comes")
do
	-- (the device has no memory left for one of its meshes: the plain blocks stay, so nothing's missing)
	local ask, box = MeshLibrary.arm, MeshLibrary.arms
	MeshLibrary.arm = function() end
	local bare, hidden, tried = {}, {}, 0
	for i = 1, #Weapons.list, 9 do
		local id = Weapons.list[i].id
		local d = WeaponKit.of(Weapons.list[i])
		local big = {}
		for _, m in d.meshes do
			if not m.fine then table.insert(big, m.mesh) end
		end
		if #big < 2 then continue end
		tried += 1
		MeshLibrary.arms = I.new("Folder")
		for _, m in d.meshes do
			if m.mesh ~= big[#big] and not MeshLibrary.arms:FindFirstChild(m.mesh) then
				local p = I.new("MeshPart")
				p.Name = m.mesh
				p.Parent = MeshLibrary.arms
			end
		end
		local rig = carrier(id)
		MeshLibrary.dress(rig)
		local _, blocks = look(rig)
		if blocks == 0 then table.insert(bare, id) end
		local p = I.new("MeshPart")
		p.Name = big[#big]
		p.Parent = MeshLibrary.arms
		MeshLibrary.dress(rig)
		_, blocks = look(rig)
		if blocks > 0 then table.insert(hidden, id .. ": " .. blocks) end
		rig:Destroy()
	end
	MeshLibrary.arm, MeshLibrary.arms = ask, box
	check(#bare == 0, string.format("%d weapons with one big mesh missing keep their blocks", tried), bare)
	check(#hidden == 0, "and lose them once it's there", hidden)
end
print("7. what the monsters hold")
do
	-- (a monster's or a boss's weapon is part of its own model since those came, Hunter/MonsterKit: modelled
	-- in its hand by tools/blender/mk_wear.weapon and mk_fam_*, on the joint of the arm that holds it)
	local Monsters = Loader.require(shared.Hunter.Monsters)
	local BossLooks = Loader.require(shared.Hunter.BossLooks)
	local MonsterKit = Loader.require(shared.Hunter.MonsterKit)
	local HELD = 1.2 -- studs: the least a held thing measures (a kobold's sling); a bare hand's gear is under 1
	-- one arm's joints, by what they are without their side
	local function arm(d: any, side: string): { [number]: string }
		local out = {}
		for k, x in d.joints do
			local what = string.match(x.name, "^(%a+)" .. side .. "$")
			if what == "Arm" or what == "Fore" or what == "Hand" then
				out[k] = what
			end
		end
		return out
	end
	-- the longest mesh on that arm that isn't the other arm's mirrored, nor lies on the arm itself (a painted
	-- line, a bracer): what it holds; and how much of its length plain blocks lie along that aren't
	-- the arm itself and touch it (the plain version: all a weak device draws, and what shows far off)
	-- (what a player sees there is Roblox's own shapes fitted to the model, Hunter/MonsterSolids; the server's
	-- blocks are seen by nobody. A design without such a list has only those)
	local MonsterSolids = Loader.require(shared.Hunter.MonsterSolids)
	local function shown(d: any): { any }
		local list, set = MonsterSolids.list(d.id, "weak")
		if not list then
			return d.blocks
		end
		local joints, out = {}, {}
		for k, j in d.joints do joints[j.name] = k end
		for _, q in list do
			local g = set.groups[q.group + 1]
			table.insert(out, { joint = joints[g.joint], phase = g.phase, cf = q.cframe, size = q.size })
		end
		return out
	end
	local function held(d: any, side: string): (number, number)
		local mine, theirs = arm(d, side), arm(d, if side == "R" then "L" else "R")
		local both, best, long = {}, nil, 0
		for _, m in d.meshes do
			if theirs[m.joint] then both[theirs[m.joint] .. m.mesh] = true end
		end
		local function worn(m: any): boolean
			for _, p in d.meshes do
				if p.joint == m.joint and both[mine[p.joint] .. p.mesh] then
					local off, room = (m.at - p.at) :: any, (p.size - m.size) / 2 :: any
					if math.abs(off.X) < room.X + 0.15 and math.abs(off.Y) < room.Y + 0.15 and math.abs(off.Z) < room.Z + 0.15 then return true end
				end
			end
			return false
		end
		for _, m in d.meshes do
			if mine[m.joint] and not both[mine[m.joint] .. m.mesh] and math.max(m.size.X, m.size.Y, m.size.Z) > long and not worn(m) then
				best, long = m, math.max(m.size.X, m.size.Y, m.size.Z)
			end
		end
		if not best then return 0, 0 end
		local way = if best.size.X == long then "X" elseif best.size.Y == long then "Y" else "Z"
		local n, over = 40, {}
		local function twin(b: any): boolean -- (the other arm's own part is as big: it's the arm)
			for _, o in d.blocks do
				if o.own and theirs[o.joint] == mine[b.joint] and (o.size - b.size).Magnitude < 0.15 * b.size.Magnitude then return true end
			end
			return false
		end
		for _, b in shown(d) do
			if mine[b.joint] and (b.phase == 0 or b.phase >= 8) then
				local r, u, l, off = b.cf.RightVector :: any, b.cf.UpVector :: any, b.cf.LookVector :: any, (b.cf.Position - best.at) :: any
				local touches, inside, half = true, true, 0
				for _, a in { "X", "Y", "Z" } do
					local h = (math.abs(r[a]) * b.size.X + math.abs(u[a]) * b.size.Y + math.abs(l[a]) * b.size.Z) / 2
					local room = (best.size :: any)[a] / 2
					touches = touches and math.abs(off[a]) < room + 0.3
					inside = inside and math.abs(off[a]) + h < room + 0.4
					if a == way then half = h end
				end
				-- (a club bigger than the arm is that joint's own block: that one counts too)
				if if b.own then half > long / 4 and (inside or (touches and not twin(b))) else touches then
					for k = 1, n do
						if math.abs(long * ((k - 0.5) / n - 0.5) - off[way]) <= half then over[k] = true end
					end
				end
			end
		end
		local on = 0
		for k = 1, n do
			if over[k] then on += 1 end
		end
		return long, on / n
	end
	local none, short, looked = {}, {}, 0
	local function look(id: string, d: any, sides: { string }): boolean
		if not d then
			table.insert(none, id .. ": no model of its own")
			return false
		end
		local best, plain = 0, 0
		for _, side in sides do
			local long, on = held(d, side)
			if long > best then
				best, plain = long, on
			end
		end
		if best < HELD then
			table.insert(none, string.format("%s: %.2f", id, best))
			return false
		end
		looked += 1
		if plain < 0.6 then
			table.insert(short, string.format("%s: %.0f%% of it", id, plain * 100))
		end
		return true
	end
	local kinds = 0
	for id, def in Monsters.DEFS do
		local b = def.b or {}
		local right, left = b.weapon and b.weapon ~= "none", b.off
		if right or left then
			for _, side in { if right then "R" else nil, if left or (b.twin and b.weapon ~= "staff") then "L" else nil } :: any do
				look(id, MonsterKit.design(id), { side })
			end
			kinds += 1
		end
	end
	check(kinds >= 120 and #none == 0, string.format("%d kinds of monster hold a modeled weapon, each hand that should", kinds), none)
	none = {}
	-- the bosses BossLooks gives something to hold: each has a model of its own, made with it. One whose
	-- body has no arms carries nothing
	local bosses, armless = 0, 0
	for _, id in BossLooks.ids() do
		local arms = false
		local function walk(x: any)
			if type(x) == "string" then
				arms = arms or string.match(x, "^weapon%.") ~= nil or string.match(x, "^offhand%.") ~= nil
			elseif type(x) == "table" then
				for k, v in x do
					if k == "piece" or k == "kind" or type(k) == "number" or type(v) == "table" then
						if v == "weapon" or v == "offhand" then arms = true end
						walk(v)
					end
				end
			end
		end
		local info = BossLooks.info(id)
		walk(BossLooks.recipe(id, info and info.rank or 4))
		if arms then
			local own = MonsterKit.forBoss(id)
			local d = own and MonsterKit.design(own)
			if d and next(arm(d, "R")) == nil and next(arm(d, "L")) == nil then
				armless += 1
			elseif look(id, d, { "R", "L" }) then
				bosses += 1
			end
		end
	end
	check(#short == 0, string.format("in the plain version, far off or on Low, at least 60%% of it is still in the hand (%d of %d hands and bosses: less)", #short, looked), short)
	check(bosses >= 89 and armless <= 7 and #none == 0, string.format("%d bosses hold what is theirs, modeled (%d more have no arms)", bosses, armless), none)
end
print("8. the pictures in the shop, the bag and the forge")
do
	-- (UI/ItemPreview, as the Gear page, the Auction House and the forge call it, in a ViewportFrame;
	-- client/KitDresser lays the weapon's own meshes there as it does anywhere)
	local stub = setmetatable({}, { __index = function(_, k)
		return function() return { Connect = function() return { Disconnect = function() end } end, Play = function() end } end
	end })
	local was = Loader.globals.game
	Loader.globals.game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { FindFirstChild = function() return shared end, WaitForChild = function() return shared end }
		elseif name == "RunService" then
			return { Heartbeat = { Connect = function() return { Disconnect = function() end } end }, RenderStepped = { Connect = function() end }, IsClient = function() return true end, IsStudio = function() return false end }
		end
		return if name == "AssetService" then assets else stub
	end }
	local ItemPreview = Loader.require(client.UI.ItemPreview)
	KitFromData.ARMS_TRIS = 2e6
	local bare, plain, gem = {}, {}, {}
	local n = 0
	for i, w in Weapons.list do
		local screen = I.new("ScreenGui")
		local h = ItemPreview.weapon(screen, Weapons.gearId(w.id, i % 5 + 1, i % 7 == 0), {})
		local model = h.viewport:FindFirstChildOfClass("Model")
		n += 1
		if not model or model:GetAttribute("WeaponBase") ~= w.id then
			table.insert(gem, w.id)
			screen:Destroy()
			continue
		end
		-- (its meshes are asked for, and it's dressed again once they've come)
		for _ = 1, 2 do
			KitDresser.want(model, "model")
			KitDresser.flush()
			KitDresser.flush()
		end
		local worn, blocks = look(model)
		local want = #WeaponKit.of(w).meshes
		if worn < want then table.insert(bare, string.format("%s: %d of %d meshes", w.id, worn, want)) end
		if blocks > 0 then table.insert(plain, string.format("%s: %d blocks", w.id, blocks)) end
		screen:Destroy()
	end
	-- (however a list hands it over, a weapon is drawn as that weapon, never as the plain gem ring)
	local ring = {}
	for i = 1, #Weapons.list, 9 do
		local w = Weapons.list[i]
		local id = Weapons.gearId(w.id, 3, true)
		for how, it in {
			id = id, base = w.id, short = "w_" .. w.id, marks = id .. "+notreal9", kind = { kind = "weapon", id = id }, gear = { kind = "gear", gearId = id },
			bare = { id = id }, item = { item = id }, k = { k = "w", id = w.id }, worn = { kind = "wearable", id = id },
		} do
			local screen = I.new("ScreenGui")
			local h = ItemPreview.item(screen, it, {})
			local m = h.viewport:FindFirstChildOfClass("Model")
			if h.fallback or not m or m:GetAttribute("WeaponBase") ~= w.id then table.insert(ring, w.id .. " as " .. how) end
			screen:Destroy()
		end
	end
	check(#ring == 0, "a weapon handed over as an id, a base id, a reward or a list row is that weapon's model", ring)
	-- (and in the hand: every one, not a few)
	local hand = {}
	for _, w in Weapons.list do
		local rig = carrier(w.id)
		for _ = 1, 2 do
			MeshLibrary.dress(rig)
		end
		local worn, blocks = look(rig)
		if worn < #WeaponKit.of(w).meshes or blocks > 0 then table.insert(hand, string.format("%s: %d of %d meshes, %d blocks", w.id, worn, #WeaponKit.of(w).meshes, blocks)) end
		rig:Destroy()
	end
	check(#hand == 0, string.format("%d weapons in the hand: all their meshes, no plain block", #Weapons.list), hand)
	-- (a full page at once on a phone: its keep of 60,000 triangles, a crowd's weapons in it already.
	-- Every picture and your own weapon still get their meshes)
	KitFromData.ARMS_TRIS = 60000
	MeshLibrary.worn = {}
	KitFromData.armsTrim(60000)
	local crowd, screens, late = {}, {}, {}
	for i = 1, 12 do
		local rig = carrier(Weapons.list[400 - i].id)
		MeshLibrary.armLevel = "lite"
		MeshLibrary.dress(rig)
		MeshLibrary.dress(rig)
		table.insert(crowd, rig)
	end
	MeshLibrary.armLevel = "full"
	local mine = carrier("ruinmaker")
	for i = 1, 24 do
		local w = Weapons.list[i * 13]
		local screen = I.new("ScreenGui")
		local h = ItemPreview.weapon(screen, Weapons.gearId(w.id, 1, false), { light = true })
		table.insert(screens, { screen, h.viewport:FindFirstChildOfClass("Model"), w })
	end
	for _ = 1, 3 do
		for _, s in screens do KitDresser.want(s[2], "model") end
		KitDresser.flush()
		MeshLibrary.dress(mine)
	end
	for _, s in screens do
		local _, blocks = look(s[2])
		if blocks > 0 then table.insert(late, s[3].id .. ": plain blocks") end
	end
	local _, own = look(mine)
	if own > 0 then table.insert(late, "your own weapon: plain blocks") end
	print(string.format("          (%d triangles kept of 60000)", KitFromData.armsTris))
	Loader.globals.game = was
	check(#late == 0, "a page of 24 pictures on a phone beside a crowd of 12: every one has its meshes, and so does your own weapon", late)
	check(#gem == 0, string.format("%d weapons have a picture of their own model", n), gem)
	check(#bare == 0, "each with all its meshes", bare)
	check(#plain == 0, "and no plain block showing", plain)
end
print(if fails == 0 then "ALL OK" else fails .. " FAILED")
if fails > 0 then
	process.exit(1)
end
