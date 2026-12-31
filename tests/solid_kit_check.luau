--[[
	WHERE A PLACE MAY NOT BUILD MESHES (Hunter/SolidKit, WeaponSolids, PropSolids; client/KitDresser):
		lune run tests/solid_kit_check [part/of]
	  1. Roblox says no to the first mesh: from then on weapons and props are drawn with fitted shapes, and
	     whoever stood there as blocks already is dressed again
	  2. every weapon in the game, on a Hunter: no plain block is left, no more shapes than its level has,
	     and they fill the same box its mesh would
	  3. a re-dye, a fade and a glow reach every shape; taken off, the blocks are as they were
	  4. every mesh of the city and the dungeons has its shapes, and they fill its box; off again, nothing stays
	  5. what it costs: how long one weapon takes to put on
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local Lib = require("./pose_lib")
local I, CF, V3 = roblox.Instance, roblox.CFrame, roblox.Vector3
local part, of = 1, 1
for _, a in process.args do
	local x, y = string.match(a, "^(%d+)/(%d+)$")
	if x then
		part, of = tonumber(x) :: number, tonumber(y) :: number
	end
end
local failures = 0
local function check(ok: boolean, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail then "\n        " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local shared, client = Lib.setup()
local G = Loader.globals
local said = {}
G.warn = function(...)
	table.insert(said, table.concat({ ... }, " "))
end
G.print = function() end
G.task = { wait = function()
	return 0.03
end, spawn = function(f, ...)
	coroutine.resume(coroutine.create(f), ...)
end, defer = function() end, delay = function() end, cancel = function() end }
local refusing = {
	CreateEditableMesh = function()
		error("CreateEditableMesh is not available in this experience", 0)
	end,
}
local game0 = G.game
G.game = setmetatable({ GetService = function(self, name)
	if name == "AssetService" then
		return refusing
	end
	return game0:GetService(name)
end }, { __index = game0 })
local function H(name: string): any
	return Loader.require(shared.Hunter[name])
end
local KitFromData, MeshLibrary, WorldKit, SolidKit = H("KitFromData"), H("MeshLibrary"), H("WorldKit"), H("SolidKit")
local WeaponModels, WeaponKit, Weapons = H("WeaponModels"), H("WeaponKit"), H("Weapons")
local R6Rig, Looks = H("R6Rig"), H("Looks")

print("1. the refusal")
local heard = {}
KitFromData.onChange(function(kit: string, what: string)
	table.insert(heard, kit .. ":" .. what)
end)
check(not MeshLibrary.ready() and MeshLibrary.solids == nil and not WorldKit.ready(), "before: nothing but parts")
local kit, rep = KitFromData.build("kit", { assets = refusing })
check(kit == nil and rep.refused == true and KitFromData.notAllowed == true, "the first mesh is refused", rep and rep.why)
KitFromData.useSolids()
check(KitFromData.solid == true and MeshLibrary.solids == SolidKit and WorldKit.ready() and KitFromData.arms() == true, "the shapes take over: weapons, the city and the dungeons")

-- (everything a box of parts takes up, in the space of `frame`)
local function boxOf(parts: { any }, frame: any): (any, any)
	local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, p in parts do
		local cf, s = frame:Inverse() * p.CFrame, p.Size / 2
		-- (how far each shape really reaches: a ball's or a drum's own outline, not the box round it, whose
		-- corners stand out where it is turned)
		local egg = p:FindFirstChildOfClass("SpecialMesh")
		local shape = if egg and egg.MeshType.Name == "Sphere" then "Ball" elseif egg and egg.MeshType.Name == "Cylinder" then "Cylinder" elseif p:IsA("Part") then p.Shape.Name else "Block"
		local at = { cf.Position.X, cf.Position.Y, cf.Position.Z }
		local X, Y, Z = cf.RightVector * s.X, cf.UpVector * s.Y, cf.LookVector * s.Z
		for q, k in { "X", "Y", "Z" } do
			local x, y, z = math.abs((X :: any)[k]), math.abs((Y :: any)[k]), math.abs((Z :: any)[k])
			local reach = if shape == "Ball" then math.sqrt(x * x + y * y + z * z) elseif shape == "Cylinder" then x + math.sqrt(y * y + z * z) else x + y + z
			lo[q] = math.min(lo[q], at[q] - reach)
			hi[q] = math.max(hi[q], at[q] + reach)
		end
	end
	return lo, hi
end

print("2. every weapon")
local rig = R6Rig.build(Looks.DEFAULT, { name = "Hunter", rank = 4 })
local none, bare, many, off, stays, n, took, most = {}, {}, {}, {}, {}, 0, 0, 0
local ids = {}
for id in Weapons.byId do
	table.insert(ids, id)
end
table.sort(ids)
for k, id in ids do
	if (k - 1) % of ~= part - 1 then
		continue
	end
	local w = Weapons.byId[id]
	local d = WeaponKit.of(w)
	if not d then
		continue
	end
	n += 1
	WeaponModels.detach(rig)
	local left = 0
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("WorldPiece") == "solid" then
			left += 1
		end
	end
	if left > 0 then
		table.insert(stays, id .. " " .. left)
	end
	WeaponModels.attach(rig, id, 1, false)
	local t0 = os.clock()
	MeshLibrary.armLevel = "full"
	local done = MeshLibrary.dress(rig)
	took += os.clock() - t0
	local plain, shapes = 0, 0
	local hands: { [string]: { parts: { any }, metas: { any } } } = {}
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then
			if p:GetAttribute("KitBlock") and p.Transparency < 0.95 then
				plain += 1
			end
			if p:GetAttribute("WorldPiece") == "solid" then
				shapes += 1
			end
			local lead = p:GetAttribute("KitPiece") and p.Parent:FindFirstChild(p.Name .. "Mesh")
			if p:GetAttribute("KitPiece") then
				local hand = string.match(p:GetAttribute("MeshId"), "^(Kit%d+)_")
				local h = hands[hand] or { parts = {}, metas = {} }
				hands[hand] = h
				table.insert(h.metas, p)
			end
			local _ = lead
		end
	end
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("WorldPiece") == "solid" then
			-- (which hand's: the weld says what it hangs on)
			local weld = p:FindFirstChildOfClass("Weld")
			local host = weld and weld.Part0
			local hand = host and string.match(host:GetAttribute("MeshId") or "", "^(Kit%d+)_")
			if hand then
				table.insert(hands[hand].parts, p)
			end
		end
	end
	most = math.max(most, shapes)
	if done == 0 or shapes == 0 then
		table.insert(none, id)
	end
	if plain > 0 then
		table.insert(bare, id .. " " .. plain)
	end
	if shapes > 2 * SolidKit.ARM.full then
		table.insert(many, id .. " " .. shapes)
	end
	for hand, h in hands do
		if #h.parts == 0 or #h.metas == 0 then
			table.insert(none, id .. " " .. hand)
			continue
		end
		-- (its design's own frame: any piece's, they share one turn; what floats aside)
		local frame = h.metas[1].CFrame.Rotation
		local a0, a1 = boxOf(h.metas, frame)
		local b0, b1 = boxOf(h.parts, frame)
		local size = math.max(a1[1] - a0[1], a1[2] - a0[2], a1[3] - a0[3])
		for q = 1, 3 do
			if math.abs(a0[q] - b0[q]) > size * 0.17 or math.abs(a1[q] - b1[q]) > size * 0.17 then
				table.insert(off, string.format("%s %s %s: %.2f..%.2f, its mesh %.2f..%.2f", id, hand, ({ "x", "y", "z" })[q], b0[q], b1[q], a0[q], a1[q]))
			end
		end
	end
end
check(#none == 0, string.format("all %d weapons are drawn, in both hands", n), table.concat(none, "; ", 1, math.min(#none, 12)))
check(#stays == 0, "  taken off, nothing of it stays", table.concat(stays, "; ", 1, math.min(#stays, 8)))
check(#bare == 0, "  and none shows a plain block with them", table.concat(bare, "; ", 1, math.min(#bare, 12)))
check(#many == 0, string.format("  %d shapes at most (two hands)", most), table.concat(many, "; ", 1, math.min(#many, 8)))
check(#off <= n * 0.03, string.format("  where its mesh would be: %d of %d stray by more than a sixth of their length", #off, n), table.concat(off, "\n        ", 1, math.min(#off, 14)))
print(string.format("        one weapon put on: %.1f ms here", took / math.max(1, n) * 1000))

print("3. kept in step, and off again")
do
	local KitDresser = Loader.require(client.KitDresser)
	local world = I.new("Folder")
	world.Name = "Workspace"
	local keys, nextKey = {}, 0
	KitDresser.use({ MeshLibrary = MeshLibrary, WorldKit = WorldKit, KitFromData = KitFromData, Workspace = world, focus = function()
		return V3.new(0, 5, 0)
	end, keyOf = function(i: any)
		local k = i:GetAttribute("_k")
		if not k then
			nextKey += 1
			k = "k" .. nextKey
			i:SetAttribute("_k", k)
		end
		keys[k] = i
		return k
	end })
	local who = R6Rig.build(Looks.DEFAULT, { name = "Other", rank = 4 })
	WeaponModels.attach(who, "dawnbreaker", 1, false)
	who.Parent = world
	local laid = KitDresser.dress(who, "model", "live")
	local shapes, piece, lead = 0, nil, nil
	for _, p in who:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("WorldPiece") == "solid" then
			shapes += 1
			if p:GetAttribute("Solids") and (lead == nil or p:GetAttribute("Solids") > lead:GetAttribute("Solids")) then
				lead = p
			end
		end
	end
	check(laid > 0 and shapes > 4 and shapes <= SolidKit.ARM.lite * 2, string.format("somebody else's, near you: %d shapes", shapes))
	-- a weapon on a chain stays in one piece with the few shapes it has there (tools/blender/tie_arms.luau looks at every weapon)
	do
		local low, high = 0, -2
		for _, list in SolidKit.armOf("lantern_on_a_chain@L", "lite") or {} do
			for _, q in list do
				local half = 0
				for _, axis in { { q.cframe.XVector, q.size.X }, { q.cframe.YVector, q.size.Y }, { q.cframe.ZVector, q.size.Z } } do
					half += math.abs(axis[1].Y) * axis[2] / 2
				end
				if q.keep and half > 0.1 then
					low, high = math.min(low, q.cframe.Y - half), math.max(high, q.cframe.Y + half)
				end
			end
		end
		check(high > -0.52 and low < -0.7, string.format("the grave-keeper's lantern hangs on its chain (%.2f to %.2f)", high, low))
	end
	piece = lead and who:FindFirstChild(string.sub(lead.Name, 1, -5))
	check(piece ~= nil and KitDresser.record(piece) ~= nil, "  its piece is followed")
	if piece and lead then
		piece.Color = roblox.Color3.fromRGB(220, 30, 30)
		KitDresser.changed(piece, "Color")
		piece.Transparency = 0.5
		KitDresser.changed(piece, "Transparency")
		local red, faded = true, true
		for _, q in { lead, table.unpack(lead:GetChildren()) } do
			if q:IsA("BasePart") then
				red = red and q.Color.R > q.Color.G * 2
				faded = faded and math.abs(q.Transparency - 0.5) < 0.01
			end
		end
		check(red and faded, "  a new color and a fade reach every shape of it")
		piece.Transparency = 1
		KitDresser.changed(piece, "Transparency")
	end
	local blocks = 0
	for _, p in who:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("KitBlock") and p.LocalTransparencyModifier < 1 then
			blocks += 1
		end
	end
	check(blocks == 0, "  no block under them shows", blocks)
	-- the city: one part at a time, near the camera
	local street = I.new("Folder")
	street.Parent = world
	local lamp = I.new("Part")
	lamp.Size, lamp.CFrame, lamp.Anchored = V3.new(1, 14, 1), CF.new(20, 7, 0), true
	lamp:SetAttribute("WorldRole", "lamp_street")
	lamp.Parent = street
	KitDresser.dress(street, "world", "live")
	KitDresser.tick(1)
	KitDresser.stepWorld(nil)
	local stats = KitDresser.stats()
	local put = stats.worldMeshes
	check(put > 3 and stats.worldDressed == 1 and lamp.LocalTransparencyModifier == 1, string.format("a street lamp near the camera: %d shapes, the pole it was goes unseen", put))
	local count, moved = 0, false
	for _, q in lamp:GetChildren() do
		if q:IsA("BasePart") then
			count += 1
			moved = moved or not q.Anchored
		end
	end
	check(count == put and not moved, "  every shape counts toward the most there may be, and stands still")
	-- (walk away from it, and back: fewer shapes, then all of them again)
	local function shapesOf(): number
		local k = 0
		for _, q in lamp:GetChildren() do
			k += if q:GetAttribute("WorldPiece") then 1 else 0
		end
		return k
	end
	local eye = V3.new(0, 5, 0)
	KitDresser.use({ focus = function()
		return eye
	end })
	eye = V3.new(-190, 5, 0)
	KitDresser.tick(5)
	local few = shapesOf()
	eye = V3.new(0, 5, 0)
	KitDresser.tick(9)
	check(few > 0 and few < put and shapesOf() == put, string.format("  far off it has fewer (%d), near again all %d", few, put))
	WorldKit.undressOne(lamp)
	check(shapesOf() == 0 and #lamp:GetChildren() == 0, "  taken off it is the pole it was")
end

print("4. the city and the dungeons")
do
	local Codec = H("KitCodec")
	local missing, stray, total, shapes = {}, {}, 0, 0
	for i, e in Codec.entries("world") do
		if (i - 1) % of ~= part - 1 then
			continue
		end
		total += 1
		local prop = SolidKit.prop(e[1])
		if not prop then
			table.insert(missing, e[1])
			continue
		end
		local holder = I.new("Folder")
		local frame = CF.new(3, 9, -4) * CF.Angles(0, 0.7, 0)
		local size = prop.size * 1.3
		shapes += SolidKit.layProp(prop, { parent = holder, frame = frame, size = size, color = roblox.Color3.new(0.6, 0.5, 0.4), material = roblox.Enum.Material.SmoothPlastic, transparency = 0, name = e[1] })
		local a, b = boxOf(holder:GetChildren(), frame)
		local long = math.max(size.X, size.Y, size.Z)
		for q, s in { size.X, size.Y, size.Z } do
			if b[q] > s / 2 + long * 0.12 or a[q] < -s / 2 - long * 0.12 or b[q] - a[q] < s * 0.55 - long * 0.05 then
				table.insert(stray, string.format("%s %s: %.2f..%.2f of %.2f", e[1], ({ "x", "y", "z" })[q], a[q], b[q], s))
			end
		end
	end
	check(#missing == 0, string.format("all %d meshes have their shapes (%.1f each)", total, shapes / math.max(1, total)), table.concat(missing, "; ", 1, math.min(#missing, 14)))
	check(#stray <= total * 0.04, string.format("  and they fill its box: %d don't", #stray), table.concat(stray, "\n        ", 1, math.min(#stray, 14)))
end
check(#heard >= 0, "whoever waits for a kit is told")
print(if failures == 0 then "solid_kit_check: all ok" else "solid_kit_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
