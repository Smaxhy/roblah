--[[
	THE WEAPONS' BLENDER MODELS (Hunter/WeaponPack, WeaponKit, KitFromData.arm; made and packed by
	tools/blender/weapons_kit.py), on @lune/roblox:
		lune run tests/weapon_kit_check
	  1. every mesh unpacks (its mirrored half added): the vertices and triangles the index says, in
	     range, corner for corner the source (tools/blender/out/weapon_mesh.json.gz), painted
	  2. every weapon in the game has a design of its own, and no two have the same outline; every piece names a mesh there is; none is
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
	for _, more in { "more", "carnival", "sky" } do
		for k, m in serde.decode("json", serde.decompress("gzip", fs.readFile("tools/blender/out/weapon_mesh_" .. more .. ".json.gz"))) do
			assert(src[k] == nil, "a mesh's name is in two packs: " .. k)
			src[k] = m
		end
	end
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
				table.insert(bad, name .. ": a color out of range")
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
		if #d.meshes == 0 or #d.meshes > 26 or #d.boxes == 0 or #d.boxes > 16 or tris > 9500 or not (WeaponKit.HOLDS[d.hold] or d.hold == "mob") then
			table.insert(bad, string.format("%s: %d pieces, %d blocks, %d triangles, held %s", id, #d.meshes, #d.boxes, tris, tostring(d.hold)))
		end
		if not d.points.Tip then
			table.insert(bad, id .. ": no Tip")
		end
	end
	check(#bad == 0, string.format("%d designs, each of meshes there are, none over 9500 triangles (the heaviest %d)", count, heavy), bad)
	local without = {}
	for _, w in Weapons.list do
		local d = WeaponKit.of(w)
		if not d then
			table.insert(without, w.id .. " (" .. w.family .. ", " .. Weapons.GRADES[w.grade] .. ")")
		end
	end
	check(#without == 0, string.format("every weapon in the game has one (%d weapons)", #Weapons.list), without)
	-- its own: not a family's shared body
	local shared_ = {}
	local own = {}
	for _, w in Weapons.list do
		local d = WeaponKit.of(w)
		if d and d.id ~= w.kit and d.id ~= w.id then
			table.insert(shared_, w.id .. " wears " .. d.id)
		elseif d then
			table.insert(own, w)
		end
	end
	check(#shared_ == 0, string.format("each is its own (%d of %d)", #own, #Weapons.list), shared_)
	-- the outlines: what isn't handle, seen from the side, on a grid of 48 in its own box
	local N = 48
	local function outline(d: any): any
		local tri = {}
		local lo, hi = { math.huge, math.huge }, { -math.huge, -math.huge }
		for _, m in d.meshes do
			if m.piece ~= "grip" and m.piece ~= "wood" and m.piece ~= "cap" and not m.fine and not (m.arm == "L" and d.both) then
				local u = KitCodec.load(rows[m.mesh])
				local tb = KitCodec.triangles(u)
				local side = if m.arm == "L" then 8 else 0 -- (a shield beside its arm)
				for k = 0, u.nt - 1 do
					local t = {}
					for c = 0, 2 do
						local x, y, z = KitCodec.position(u, buffer.readu32(tb, (k * 3 + c) * 4))
						local a = m.at[2] + y * m.size.Y
						local b = m.at[3] + z * m.size.Z + side
						-- (what lies across, a crossbow or a fan of claws, shows its other way too)
						local e = m.at[1] + x * m.size.X
						t[c + 1] = { a, b + e * 0.55 }
						lo[1], hi[1] = math.min(lo[1], a), math.max(hi[1], a)
						lo[2], hi[2] = math.min(lo[2], b + e * 0.55), math.max(hi[2], b + e * 0.55)
					end
					table.insert(tri, t)
				end
			end
		end
		local k = (N - 1) / math.max(hi[1] - lo[1], hi[2] - lo[2], 1e-3)
		local g = table.create(N * N, false)
		local n = 0
		for _, t in tri do
			local p = {}
			for c = 1, 3 do
				p[c] = { (t[c][1] - lo[1]) * k, (t[c][2] - lo[2]) * k }
			end
			local x0, x1 = math.floor(math.min(p[1][1], p[2][1], p[3][1])), math.ceil(math.max(p[1][1], p[2][1], p[3][1]))
			local y0, y1 = math.floor(math.min(p[1][2], p[2][2], p[3][2])), math.ceil(math.max(p[1][2], p[2][2], p[3][2]))
			local area = (p[2][1] - p[1][1]) * (p[3][2] - p[1][2]) - (p[3][1] - p[1][1]) * (p[2][2] - p[1][2])
			for i = x0, x1 do
				for j = y0, y1 do
					local at = i * N + j + 1
					if not g[at] and math.abs(area) > 1e-6 then
						local w0 = ((p[2][1] - i) * (p[3][2] - j) - (p[3][1] - i) * (p[2][2] - j)) / area
						local w1 = ((p[3][1] - i) * (p[1][2] - j) - (p[1][1] - i) * (p[3][2] - j)) / area
						if w0 >= -0.02 and w1 >= -0.02 and w0 + w1 <= 1.02 then
							g[at] = true
							n += 1
						end
					end
				end
			end
		end
		return { g = g, n = n }
	end
	local ol = {}
	for _, w in own do
		table.insert(ol, { w.id, outline(WeaponKit.of(w)), w.family })
	end
	local same, closest, who = {}, 0, ""
	for i = 1, #ol do
		for j = i + 1, #ol do
			local a, b = ol[i][2], ol[j][2]
			-- (too different in area to be alike)
			if math.min(a.n, b.n) / math.max(a.n, b.n, 1) > 0.8 then
				local both = 0
				for k = 1, N * N do
					if a.g[k] and b.g[k] then
						both += 1
					end
				end
				local like = both / math.max(1, a.n + b.n - both)
				if like > closest then
					closest, who = like, ol[i][1] .. " and " .. ol[j][1]
				end
				if like > 0.86 then
					table.insert(same, { like, string.format("%s and %s: %.2f alike", ol[i][1], ol[j][1], like) })
				end
			end
		end
	end
	table.sort(same, function(a, b)
		return a[1] > b[1]
	end)
	for i, s in same do
		same[i] = s[2]
	end
	check(#same == 0, string.format("no two have the same outline (the closest, %s: %.2f of 1)", who, closest), same)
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
		if string.sub(id, 1, 4) == "mob_" then continue end -- (a monster's: tests/weapon_load_check)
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
	-- a bow: hanging, its arrow lies along it; held upright, the arrow is on the string, ahead
	local r3 = R6Rig.build({}, { name = "K", weapon = { base = "redline_bow", stars = 1 } })
	local shaft = r3:FindFirstChild("WeaponPivotArrow")
	local aj = shaft and shaft:FindFirstChildOfClass("Motor6D")
	local lying, nocked = 1, 0
	if aj then
		local function ahead()
			for t = 1, 20 do
				WeaponIdle.step(aj, t / 30)
			end
			local bow = aj.Part0.CFrame * aj.C0
			return (bow * aj.C1:Inverse()).LookVector:Dot(bow.LookVector)
		end
		lying = ahead()
		aj.Part0.CFrame = aj.C0:Inverse() -- (the bow upright)
		nocked = ahead()
	end
	check(aj ~= nil and lying < 0.3 and nocked > 0.99, string.format("a bow's arrow lies along it at rest (%.2f) and is on the string when it's raised (%.2f)", lying, nocked))
	check(lj ~= nil and worst > 0.94, string.format("a lantern hangs straight down however the arm is held (%.2f)", worst))
end
if fails > 0 then
	process.exit(1)
end
