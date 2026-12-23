--[[
	THE WEAPONS' BLENDER MODELS (Hunter/WeaponPack, WeaponKit, KitFromData.arm; made and packed by
	tools/blender/weapons_kit.py), on @lune/roblox:
		lune run tests/weapon_kit_check
	  1. every mesh unpacks (its mirrored half added): the vertices and triangles the index says, in
	     range, corner for corner the source (tools/blender/out/weapon_mesh.json.gz), painted
	  2. every weapon in the game has a design at its tier; every piece names a mesh there is; none is
	     too heavy; a family's tiers get richer, never plainer
	  3. the twelve RaidKit arms: named, S-rank, dropped and sold like other named weapons, with the
	     points the effects start from
	  4. built: a few pieces and a few plain blocks, gripped in the arm's end, what floats on its own
	     joint; the pieces' meshes are asked for as the weapon is dressed, and its blocks then hide
	  5. what floats moves (client/WeaponIdle), and what hangs stays pointing down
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
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Content = { fromObject = function(o)
		return { object = o }
	end },
	task = { wait = function() end, spawn = function(f, ...)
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

local fails = 0
local function check(ok, what, list)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
		for i = 1, math.min(#(list or {}), 8) do
			print("          " .. tostring(list[i]))
		end
	end
end

print("1. the meshes")
local rows = KitCodec.arms()
do
	local src = serde.decode("json", serde.decompress("gzip", fs.readFile("tools/blender/out/weapon_mesh.json.gz")))
	local bad, n, tris = {}, 0, 0
	local t0 = os.clock()
	for name, e in rows do
		n += 1
		local ok, m = pcall(KitCodec.load, e)
		if not ok then
			table.insert(bad, name .. ": " .. tostring(m))
			continue
		end
		tris += m.nt
		local s = src[name]
		if not s or m.nv ~= e[5] or m.nt ~= e[6] or m.nt ~= #s.t // 3 then
			table.insert(bad, string.format("%s: %d/%d vertices, %d/%d triangles", name, m.nv, e[5], m.nt, e[6]))
			continue
		end
		local tb = KitCodec.triangles(m)
		local colours, which = KitCodec.paint(m)
		for k = 0, m.nt * 3 - 1 do
			local i, j = buffer.readu32(tb, k * 4), s.t[k + 1]
			local x, y, z = KitCodec.position(m, i)
			if math.max(math.abs(x - s.v[j * 3 + 1]), math.abs(y - s.v[j * 3 + 2]), math.abs(z - s.v[j * 3 + 3])) > 1e-3 then
				table.insert(bad, name .. ": a corner is off")
				break
			end
		end
		for t = 0, m.nt - 1 do
			if buffer.readu8(which, t) >= #colours then
				table.insert(bad, name .. ": a colour out of range")
				break
			end
		end
	end
	local orphans = 0
	for name in src do
		if not rows[name] then
			orphans += 1
		end
	end
	check(#bad == 0 and n > 500 and orphans == 0, string.format("%d meshes unpack as they were made, %d triangles (%.1f s here)", n, tris, os.clock() - t0), bad)
end

print("2. the designs")
do
	local bad, count, heavy = {}, 0, 0
	local cost = {}
	for id in WeaponKit.lines do
		local d = WeaponKit.design(id)
		count += 1
		local tris = 0
		for _, m in d.meshes do
			if not rows[m.mesh] then
				table.insert(bad, id .. ": no mesh " .. tostring(m.mesh))
			else
				tris += rows[m.mesh][6]
			end
			if m.pivot and not d.pivots[m.pivot] then
				table.insert(bad, id .. ": no pivot " .. m.pivot)
			end
		end
		cost[id] = tris
		heavy = math.max(heavy, tris)
		if #d.meshes == 0 or #d.meshes > 26 or #d.boxes == 0 or #d.boxes > 16 or tris > 9500 or not WeaponKit.HOLDS[d.hold] then
			table.insert(bad, string.format("%s: %d pieces, %d blocks, %d triangles, held %s", id, #d.meshes, #d.boxes, tris, tostring(d.hold)))
		end
		if not d.points.Tip then
			table.insert(bad, id .. ": no Tip")
		end
	end
	check(#bad == 0, string.format("%d designs, each of meshes there are, none over 9500 triangles (the heaviest %d)", count, heavy), bad)
	local without, order = {}, {}
	for _, w in Weapons.list do
		local d = WeaponKit.of(w)
		if not d then
			table.insert(without, w.id .. " (" .. w.family .. ", " .. Weapons.GRADES[w.grade] .. ")")
		end
	end
	check(#without == 0, string.format("every weapon in the game has one (%d weapons)", #Weapons.list), without)
	for fam in Weapons.FAMILIES do
		local last = 0
		for t = 1, 5 do
			local c = cost[fam .. "_" .. t]
			if c then
				if c < last * 0.8 then
					table.insert(order, string.format("%s tier %d: %d after %d", fam, t, c, last))
				end
				last = c
			end
		end
	end
	check(#order == 0, "a family's tiers get richer", order)
end

print("3. the RaidKit arms")
do
	local want = {
		rift_fangs = "EdgeBase EdgeTip", night_needle = "Tip Gem", dawnbloom = "Core", seraph_book = "Spine Halo", orbit_staff = "Star RingPivot", eclipse_orb = "Core RingPivot",
		kiln = "EdgeBase EdgeTip Furnace OffGrip", sunder = "EdgeBase EdgeTip", bastion = "ShieldFace HammerCore", iron_vow = "StrikeFace OffGrip", aegis = "KnuckleL KnuckleR", redline_bow = "EdgeBase EdgeTip",
	}
	local bad, n = {}, 0
	local WeaponBuffs = Weapons.WeaponBuffs
	for id, names in want do
		local w = Weapons.byId[id]
		if not w or not w.kit or w.grade ~= 6 or not w.named or w.unique or not w.buff or #WeaponBuffs.problems(w.buff) > 0 then
			table.insert(bad, id .. " isn't a named S-rank weapon with a buff of its own")
			continue
		end
		n += 1
		local rig = R6Rig.build({}, { name = "K", weapon = { base = id, stars = 1 } })
		for name in string.gmatch(names, "%S+") do
			if not WeaponKit.point(rig, name) then
				table.insert(bad, id .. " has no " .. name)
			end
		end
	end
	local dropped = {}
	local k = 0
	for _ = 1, 6000 do
		k += 1
		local base = Weapons.roll(6, function(m)
			return (k * 7919) % m + 1
		end, function()
			return ((k * 104729) % 1000) / 1000
		end)
		dropped[base] = true
	end
	for id in want do
		if not dropped[id] then
			table.insert(bad, id .. " never drops from an S Gate")
		end
	end
	check(#bad == 0 and n == 12, "all twelve are named S-rank weapons with their own buff, S Gates drop them, and the effects' points are there", bad)
end

print("4. in the hand")
do
	local bad, noHand = {}, {}
	local most = 0
	local boxes = I.new("Folder")
	MeshLibrary.setKit(I.new("Model"))
	MeshLibrary.arm = nil
	for id in WeaponKit.lines do
		local w = nil
		for _, q in Weapons.list do
			if WeaponKit.of(q) and WeaponKit.of(q).id == id then
				w = q
				break
			end
		end
		if not w then
			table.insert(bad, id .. ": no weapon wears it")
			continue
		end
		local rig = R6Rig.build({}, { name = "K", weapon = { base = w.id, stars = 2 } })
		rig.Parent = boxes
		local parts, blocks, wrists = 0, 0, 0
		local near = math.huge
		for _, p in rig:GetChildren() do
			if p:GetAttribute("KitWeapon") then
				parts += 1
			elseif p:GetAttribute("KitBlock") then
				blocks += 1
				if p.Transparency > 0.5 then
					table.insert(bad, id .. ": a block unseen with no mesh over it")
				end
				local arm = WeaponModels.armOf(p)
				if arm then
					local l = p.CFrame:PointToObjectSpace((arm.CFrame * CFrame.new(0, -0.95, 0)).Position)
					local h = p.Size / 2
					near = math.min(near, Vector3.new(math.max(0, math.abs(l.X) - h.X), math.max(0, math.abs(l.Y) - h.Y), math.max(0, math.abs(l.Z) - h.Z)).Magnitude)
				end
			elseif p:GetAttribute("WeaponWrist") then
				wrists += 1
			end
		end
		most = math.max(most, parts + blocks)
		if parts == 0 or blocks == 0 or wrists == 0 then
			table.insert(bad, string.format("%s: %d pieces, %d blocks, %d wrists", id, parts, blocks, wrists))
		end
		local hold = WeaponKit.of(w).hold
		if near > (if hold == "hover" then 1.3 elseif hold == "book" or hold == "palm" or hold == "palmpair" or hold == "hang" then 1.12 else 0.5) then
			table.insert(noHand, string.format("%s (%s): %.2f from the arm's end", id, hold, near))
		end
		rig:Destroy()
	end
	check(#bad == 0, string.format("every design builds: its pieces unseen, its blocks shown (at most %d parts)", most), bad)
	check(#noHand == 0, "each is held in the arm's end (or floats just over it)", noHand)
	-- the meshes, asked for as it's dressed
	MeshLibrary.arm = KitFromData.arm
	local rig = R6Rig.build({}, { name = "K", weapon = { base = "kiln", stars = 1 } })
	rig.Parent = boxes
	MeshLibrary.dress(rig)
	local worn, seen, pieces = 0, 0, 0
	for _, p in rig:GetChildren() do
		if p:IsA("MeshPart") and string.match(tostring(p:GetAttribute("KitRole")), "^w%d+$") then
			worn += 1
		elseif p:GetAttribute("KitBlock") and p.Transparency < 1 then
			seen += 1
		elseif p:GetAttribute("KitWeapon") then
			pieces += 1
		end
	end
	check(worn == pieces and worn > 0 and seen == 0 and made < 60 and #unpainted == 0, string.format("dressed, it wears its own meshes and its blocks are gone; only it was built (%d meshes made), painted, a normal a face", made), { string.format("%d of %d pieces worn, %d blocks still seen, %d unpainted", worn, pieces, seen, #unpainted) })
	MeshLibrary.arm = nil
	MeshLibrary.setKit(nil)
end

print("5. what floats")
do
	local rig = R6Rig.build({}, { name = "K", weapon = { base = "orbit_staff", stars = 1 } })
	local star = rig:FindFirstChild("WeaponPivotStar")
	local j = star and star:FindFirstChildOfClass("Motor6D")
	local ok = j ~= nil and WeaponIdle.moves(j) and string.find(j.Part0.Name, "WeaponWrist") ~= nil
	local a, b
	if ok then
		WeaponIdle.step(j, 1)
		a = j.C1
		WeaponIdle.step(j, 1.7)
		b = j.C1
		j:SetAttribute("Held", true)
		WeaponIdle.step(j, 3)
	end
	check(ok and a ~= b and j.C1 == b, "Orbit's star turns on its own joint on the wrist, and an effect can hold it still")
	-- a lantern in an arm held forward
	local lan = nil
	for _, w in Weapons.list do
		if w.family == "censer" then
			lan = w
			break
		end
	end
	local r2 = R6Rig.build({}, { name = "K", weapon = { base = lan.id, stars = 1 } })
	local lamp = r2:FindFirstChild("WeaponPivotLamp")
	local lj = lamp and lamp:FindFirstChildOfClass("Motor6D")
	local worst = 1
	if lj then
		for _, deg in { 0, 40, 75, -30 } do
			lj.Part0.CFrame = CFrame.new(0, 5, 0) * CFrame.Angles(math.rad(deg), 0, 0)
			for t = 0, 3 do
				WeaponIdle.step(lj, t * 0.7)
				local cf = lj.Part0.CFrame * lj.C0 * lj.C1:Inverse()
				worst = math.min(worst, -(cf.UpVector.Y))
			end
		end
	end
	check(lj ~= nil and worst > 0.94, string.format("a lantern hangs straight down however the arm is held (%.2f)", worst))
end
if fails > 0 then
	process.exit(1)
end
