--[[
	LOOK SCENES: R6 characters as a player sees them, with every mesh drawn, for pictures. Builds
	real rigs with Hunter/R6Rig on @lune/roblox instances, in two ways:
		meshes   what a client with EditableMesh draws: the owner's tailored clothes (Hunter/Outfit:
		         each OutfitShape part as its mesh, the square limbs under the body's mesh unseen)
		         and the Blender kit (MeshLibrary.dress: each KitRole mesh from kit_mesh.json)
		parts    what a client without it draws: the parts alone (the classic R6 in the outfit's
		         colours, block hair, the parts that stand in for what the meshes would draw)
	and writes one JSON file per sheet: every cell's parts (shape, size, CFrame, colour,
	material), the cameras of its views, and the geometry of every mesh it used.
		lune run tools/avatar/look_scenes.luau -- <sheet> <out.json> [meshes|parts|both]
		node tools/gui_render/look_grid.js <out.json> <out.png>
	Sheets:
		hair:<headwear>   every haircut (the kit's sculpted cuts) under that headwear, front, side,
		                  back ("none": bare-headed)
		hairall           every haircut under a spread of headwear, three-quarter view
		hairgear:<class>  every haircut with that class's S set (and its helm) and its A set
		sets:<class>      each of the class's three gear lines, E to S, front and back
		setsall           every class's line 1, E to S, front (a quick look at all of them)
		file:<path>       a JSON list of { label, look, rank?, class?, civilian? }
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

Loader.globals = {
	Instance = I, Vector3 = V3, Vector2 = roblox.Vector2, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function()
		return {}
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Looks = Loader.require(shared.Hunter.Looks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local Outfit = Loader.require(shared.Hunter.Outfit)

local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local sheet = args[1] or "hair:none"
local outPath = args[2] or "look_scenes.json"
local modes = if args[3] == "parts" then { "parts" } elseif args[3] == "meshes" then { "meshes" } else { "meshes", "parts" }

local meshJson = serde.decode("json", fs.readFile("tools/blender/out/kit_mesh.json"))
local kit = I.new("Model")
kit.Name = MeshLibrary.KIT_NAME
for _, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = role
	m.Parent = kit
end

-- (Roblox's lookAt, built from its axes)
local function lookAt(at, target)
	local up = V3.new(0, 1, 0)
	local d = target - at
	local look = d.Unit
	local right = look:Cross(up)
	if right.Magnitude < 1e-6 then
		right = look:Cross(V3.new(0, 0, 1))
	end
	right = right.Unit
	return CF.fromMatrix(at, right, right:Cross(look), -look)
end

local geo = {}
local function r4(x)
	return math.floor(x * 10000 + 0.5) / 10000
end
local function kitGeo(role)
	local key = "k:" .. role
	if not geo[key] then
		local m = meshJson.roles[role]
		if not m then
			return nil
		end
		local v = {}
		for i, x in m.v do
			v[i] = r4(x)
		end
		geo[key] = { v = v, t = m.t }
	end
	return key
end
local function outfitGeo(shapeKey)
	local key = "o:" .. shapeKey
	if not geo[key] then
		local s = Outfit.shape(shapeKey)
		if not s then
			return nil
		end
		local v, t = {}, {}
		local sz = s.size
		local function n(x, d)
			return if d > 1e-6 then x / d else 0
		end
		for _, p in s.pts do
			local q = p - s.centre
			table.insert(v, r4(n(q.X, sz.X)))
			table.insert(v, r4(n(q.Y, sz.Y)))
			table.insert(v, r4(n(q.Z, sz.Z)))
		end
		for _, q in s.quads do
			for _, k in { q[1], q[4], q[3], q[1], q[3], q[2] } do
				table.insert(t, k - 1)
			end
		end
		for _, tri in s.caps do
			for _, k in { tri[1], tri[3], tri[2] } do
				table.insert(t, k - 1)
			end
		end
		geo[key] = { v = v, t = t }
	end
	return key
end

local function c3(c)
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end
local function comps(cf)
	local out = {}
	for i, x in { cf:GetComponents() } do
		out[i] = r4(x)
	end
	return out
end

-- every part that shows, as the mode draws it
local function partsOf(model, mode)
	local out = {}
	local hidden = {}
	if mode == "meshes" then
		-- (the tailored body's mesh takes the square limb's place)
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("OutfitBody") then
				local fit = p:FindFirstChild("Fit")
				if fit and fit.Part0 then
					hidden[fit.Part0.Name] = true
				end
			end
		end
	end
	for _, p in model:GetDescendants() do
		if not p:IsA("BasePart") or p.Name == "HumanoidRootPart" then
			continue
		end
		local rec = { cf = comps(p.CFrame), s = { r4(p.Size.X), r4(p.Size.Y), r4(p.Size.Z) }, c = c3(p.Color), m = p.Material.Name, t = p.Transparency }
		local shape = p:GetAttribute("OutfitShape")
		if type(shape) == "string" then
			if mode ~= "meshes" then
				continue
			end
			rec.g = outfitGeo(shape)
			rec.t = 0
			if not rec.g then
				continue
			end
		elseif p:IsA("MeshPart") then
			local role = p:GetAttribute("KitRole")
			if mode ~= "meshes" or type(role) ~= "string" or p.Transparency >= 0.98 then
				continue
			end
			rec.g = kitGeo(role)
			if not rec.g then
				continue
			end
		else
			if p.Transparency >= 0.98 or (hidden[p.Name] and p.Parent == model) then
				continue
			end
			if p:IsA("WedgePart") then
				rec.sh = "Wedge"
			elseif p:IsA("CornerWedgePart") then
				rec.sh = "CornerWedge"
			elseif p:IsA("Part") then
				local sm = p:FindFirstChildWhichIsA("SpecialMesh")
				if sm and sm.MeshType.Name == "Head" then
					rec.sh = "Head"
				elseif sm and sm.MeshType.Name == "Sphere" then
					rec.sh = "Sphere"
					rec.s = { r4(p.Size.X * sm.Scale.X), r4(p.Size.Y * sm.Scale.Y), r4(p.Size.Z * sm.Scale.Z) }
				elseif sm and sm.MeshType.Name == "Cylinder" then
					rec.sh = "Cylinder"
				else
					rec.sh = p.Shape.Name
				end
			else
				rec.sh = "Block"
			end
		end
		table.insert(out, rec)
	end
	return out
end

-- the views: { name, from (offset from the target), target height, fov }
local HEAD_Y = 4.625
local VIEWS = {
	head3 = { { "front", V3.new(0, 0.35, -4.6), HEAD_Y, 30 }, { "side", V3.new(4.6, 0.35, 0), HEAD_Y, 30 }, { "back", V3.new(0, 0.35, 4.6), HEAD_Y, 30 } },
	head1 = { { "3/4", V3.new(2.9, 0.6, -3.6), HEAD_Y, 30 } },
	body2 = { { "front", V3.new(2.2, 1.2, -10.5), 2.9, 36 }, { "back", V3.new(-2.2, 1.2, 10.5), 2.9, 36 } },
	body1 = { { "front", V3.new(2.6, 1.0, -10.5), 2.9, 36 } },
}

local function camerasOf(viewSet)
	local out = {}
	for _, v in VIEWS[viewSet] do
		local target = V3.new(0, v[3], 0)
		table.insert(out, { name = v[1], cf = comps(lookAt(target + v[2], target)), fov = v[4] })
	end
	return out
end

local cells = {}
local function addCell(label, look, opts, viewSet)
	for _, mode in modes do
		MeshLibrary.setKit(if mode == "meshes" then kit else nil)
		local o = table.clone(opts or {})
		o.weapon = if o.weapon == nil then false else o.weapon
		o.npc = true
		local ok, rig = pcall(R6Rig.build, look, o)
		if not ok then
			print("  (didn't build: " .. label .. ": " .. tostring(rig) .. ")")
			continue
		end
		table.insert(cells, { label = label .. (if #modes > 1 then " [" .. mode .. "]" else ""), parts = partsOf(rig, mode), views = camerasOf(viewSet) })
		rig:Destroy()
	end
	MeshLibrary.setKit(nil)
end

local kitCuts = {}
for _, h in Looks.HAIR do
	if h.kit then
		table.insert(kitCuts, h)
	end
end
local DYES = { "jet", "chestnut", "platinum", "crimson", "azure", "ash" }
local function dye(i)
	local id = DYES[(i - 1) % #DYES + 1]
	return if Looks.find("HAIR_DYES", id) then id else nil
end
local BASE = { skin = "light", face = "calm", eyes = "brown", top = "hoodie", topColor = "charcoal", trim = "mana", bottom = "cargo", bottomColor = "black", shoes = "boots" }
local function with(t)
	local out = table.clone(BASE)
	for k, v in t do
		out[k] = v
	end
	return out
end

local kind, arg = string.match(sheet, "^(%w+):?(.*)$")
local title = sheet
local cols = 6
if kind == "hair" then
	local hw = if arg == "" then "none" else arg
	title = "Every haircut under " .. hw .. " (front, side, back)"
	cols = 4
	for i, h in kitCuts do
		addCell(h.name, with({ hair = h.id, hairDye = dye(i), headwear = hw }), {}, "head3")
	end
elseif kind == "hairall" then
	local list = if arg ~= "" then string.split(arg, ",") else { "none", "beret", "bucket_hat", "gat", "sedge_hat", "mage_hat", "pointed_hat", "circlet", "crown", "halo", "healer_veil", "mitre", "bandana", "headphones", "goggles", "ribbon" }
	title = "Haircuts under headwear (three-quarter): " .. table.concat(list, ", ")
	cols = #list
	for i, h in kitCuts do
		for _, hw in list do
			addCell(h.name .. " / " .. hw, with({ hair = h.id, hairDye = dye(i), headwear = hw }), {}, "head1")
		end
	end
elseif kind == "hairgear" then
	local cls = if arg == "" then "fighter" else arg
	title = "Every haircut with the " .. cls .. "'s sets (three-quarter)"
	cols = 6
	for i, h in kitCuts do
		for _, st in { 1, 2, 3 } do
			for _, r in { 4, 6 } do
				local g = Looks.gearSet(cls, r, st)
				if g then
					local look = Looks.wearSet(with({ hair = h.id, hairDye = dye(i) }), g)
					addCell(string.format("%s %s%d", h.name, ({ "E", "D", "C", "B", "A", "S" })[r], st), look, { class = cls, rank = r }, "head1")
				end
			end
		end
	end
elseif kind == "sets" then
	local cls = if arg == "" then "fighter" else arg
	title = "The " .. cls .. "'s gear lines, E to S (front, back)"
	cols = 6
	for st = 1, #(Looks.GEAR_LINES[cls] or { 1 }) do
		for r = 1, 6 do
			local g = Looks.gearSet(cls, r, st)
			if g then
				local look = Looks.wearSet(with({ hair = "k_messy", hairDye = "jet" }), g)
				addCell(string.format("%s %s", ({ "E", "D", "C", "B", "A", "S" })[r], g.name or g.id), look, { class = cls, rank = r }, "body2")
			end
		end
	end
elseif kind == "setsall" then
	title = "Every class's gear, E to S (front)"
	cols = 6
	local st = tonumber(arg) or 1
	for _, c in Looks.CLASSES do
		for r = 1, 6 do
			local g = Looks.gearSet(c.id, r, st)
			if g then
				local look = Looks.wearSet(with({ hair = "k_messy", hairDye = "jet" }), g)
				addCell(string.format("%s %s", c.id, ({ "E", "D", "C", "B", "A", "S" })[r]), look, { class = c.id, rank = r }, "body1")
			end
		end
	end
elseif kind == "file" then
	local list = serde.decode("json", fs.readFile(arg))
	title = arg
	cols = list.cols or 4
	for _, e in list.cells or list do
		addCell(e.label, e.look, { class = e.class, rank = e.rank, civilian = e.civilian }, e.views or "head3")
	end
else
	error("unknown sheet " .. sheet)
end

local used = {}
for _, c in cells do
	for _, p in c.parts do
		if p.g then
			used[p.g] = geo[p.g]
		end
	end
end
fs.writeFile(outPath, serde.encode("json", { title = title, cols = cols, cells = cells, geo = used }))
print(string.format("wrote %s: %d cells", outPath, #cells))
