--[[
	THE PART LAYOUTS FOR BLENDER (tools/blender/kit.py reads this): every monster, every weapon and
	every outfit preset, built by the game's own builders on real Roblox instance types, as JSON:
	each part's name, role (Hunter/MeshLibrary.roleOf: the same function the game uses), size,
	CFrame (relative to the model's root, or to the right arm for a weapon), colour, material,
	shape and transparency.
		lune run tools/blender/dump_layout.luau        -> tools/blender/out/layout.json
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Loader = require("../../tests/loader")
local I = roblox.Instance

Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
-- (Monsters finds the mesh library through ReplicatedStorage.LifeSim)
Loader.globals.game = { GetService = function(_, name)
	if name == "ReplicatedStorage" then
		return { WaitForChild = function()
			return shared
		end, FindFirstChild = function()
			return nil
		end }
	end
	return {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Looks = Loader.require(shared.Hunter.Looks)
local Weapons = Loader.require(shared.Hunter.Weapons)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local Monsters = Loader.require(server.HunterLive.Monsters)
-- (the layouts a place with the kit gets: one box for the head that holds ears, beard, horns or mane)
Monsters.MESH_LAYOUT = true
Loader.require(shared.Hunter.WeaponModels).MESH_LAYOUT = true

local function shapeOf(p): string
	if p:IsA("WedgePart") then
		return "Wedge"
	end
	if p:IsA("Part") then
		return tostring(p.Shape.Name)
	end
	return "Block"
end

local function partsOf(model, origin, gait, filter)
	local out = {}
	-- the limbs on joints (Motor6D Part1 -> the joint, in the root's space) and what rides on them
	local joints = {}
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") and m.Part1 then
			local j = (origin:Inverse() * m.Part0.CFrame * m.C0).Position
			joints[m.Part1.Name] = { j.X, j.Y, j.Z }
		end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "FacePlate" and (filter == nil or filter(p)) then
			local rel = origin:Inverse() * p.CFrame
			local c = { rel:GetComponents() }
			table.insert(out, {
				name = p.Name,
				role = MeshLibrary.roleOf(p, gait),
				size = { p.Size.X, p.Size.Y, p.Size.Z },
				cf = c,
				color = { math.floor(p.Color.R * 255 + 0.5), math.floor(p.Color.G * 255 + 0.5), math.floor(p.Color.B * 255 + 0.5) },
				material = p.Material.Name,
				shape = shapeOf(p),
				transparency = p.Transparency,
				-- a socket (one kit mesh drawn, without the kit, by its MeshCover parts) and the
				-- outfit detail a kit mesh already has (CoveredBy): the previews hide them as the game does
				meshId = p:GetAttribute("MeshId"),
				meshCover = p:GetAttribute("MeshCover"),
				coveredBy = p:GetAttribute("CoveredBy"),
				kitOnly = p:GetAttribute("KitOnly"),
				-- (a part that rides a kit-only part when the kit draws it: MeshLibrary.dress)
				rides = p:GetAttribute("Rides"),
				rideAt = (function()
					local v = p:GetAttribute("RideAt")
					return if typeof(v) == "Vector3" then { v.X, v.Y, v.Z } else nil
				end)(),
				rideTurn = (function()
					local v = p:GetAttribute("RideTurn")
					return if typeof(v) == "Vector3" then { v.X, v.Y, v.Z } else nil
				end)(),
				joint = joints[p.Name],
				follows = (function()
					local w = p:FindFirstChildOfClass("WeldConstraint")
					local base = w and w.Part0
					return if base and joints[base.Name] then base.Name else nil
				end)(),
			})
		end
	end
	return out
end

-- `-- census`: every option of every look field and every accessory, on a rig, part by part
-- (name, sizes, shapes, the limb it rides, its role) -> out/census.json: what the kit must cover
local process = require("@lune/process")
if table.find(process.args, "census") then
	local Accessories = Loader.require(shared.Hunter.Accessories)
	local census = {}
	local builds = 0
	local function scan(model, label)
		builds += 1
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and string.sub(p.Name, 1, 6) ~= "Weapon" then
				local n = string.gsub(p.Name, "[%-%d]+$", "")
				local e = census[n]
				if not e then
					e = { n = 0, sizes = {}, shapes = {}, limbs = {}, roles = {}, materials = {}, labels = {}, hidden = 0, kitOnly = 0 }
					census[n] = e
				end
				e.n += 1
				local key = string.format("%.2f,%.2f,%.2f", p.Size.X, p.Size.Y, p.Size.Z)
				e.sizes[key] = (e.sizes[key] or 0) + 1
				local shape = if p:IsA("Part") then p.Shape.Name else p.ClassName
				e.shapes[shape] = (e.shapes[shape] or 0) + 1
				local w = p:FindFirstChildOfClass("WeldConstraint")
				local limb = if w and w.Part0 then w.Part0.Name else "-"
				e.limbs[limb] = (e.limbs[limb] or 0) + 1
				local role = MeshLibrary.roleOf(p, nil) or "-"
				e.roles[role] = (e.roles[role] or 0) + 1
				e.materials[p.Material.Name] = (e.materials[p.Material.Name] or 0) + 1
				if p.Transparency >= 0.95 then
					e.hidden += 1
				end
				if p:GetAttribute("KitOnly") then
					e.kitOnly += 1
				end
				if #e.labels < 4 and not table.find(e.labels, label) then
					table.insert(e.labels, label)
				end
			end
		end
	end
	local combos = { {}, { top = "archmage", bottom = "long_robe", armor = "full_plate", gloves = "gauntlets" }, { top = "tee", bottom = "shorts", armor = "none" } }
	for field, listName in Looks.FIELDS do
		if field ~= "weapon" then
			for _, o in Looks[listName] do
				for _, combo in combos do
					local look = table.clone(Looks.DEFAULT)
					for k, v in combo do
						look[k] = v
					end
					look[field] = o.id
					scan(R6Rig.build(look, { rank = 4, weapon = false }), field .. "=" .. tostring(o.id))
				end
				scan(R6Rig.build({ [field] = o.id }, { civilian = true, npc = true }), "civ " .. field .. "=" .. tostring(o.id))
			end
		end
	end
	for _, h in Looks.HAIR do
		local look = table.clone(Looks.DEFAULT)
		look.hair = h.id
		scan(R6Rig.build(look, { weapon = false }), "hair=" .. tostring(h.fallback or h.id))
	end
	for _, a in Accessories.list do
		scan(R6Rig.build({ accessories = { a.id } }, { weapon = false }), a.id)
	end
	for _, p in Looks.PRESETS do
		scan(R6Rig.build(Looks.applyPreset(Looks.DEFAULT, p.id), { rank = 4, weapon = false }), p.id)
	end
	if not fs.isDir("tools/blender/out") then
		fs.writeDir("tools/blender/out")
	end
	fs.writeFile("tools/blender/out/census.json", serde.encode("json", census, true))
	local names, roled = 0, 0
	for _, e in census do
		names += 1
		if e.roles["-"] == nil then
			roled += 1
		end
	end
	print(string.format("wrote tools/blender/out/census.json: %d rigs, %d part names, %d of them always dressed", builds, names, roled))
	return
end

local layout = { monsters = {}, weapons = {}, rigs = {}, roles = MeshLibrary.ROLES }
for r = 1, 6 do
	for _, kind in Monsters.KINDS[r] do
		local model = Monsters.build(kind)
		local d = Monsters.DEFS[kind]
		table.insert(layout.monsters, { kind = kind, name = d.name, rank = r, gait = d.gait, parts = partsOf(model, model.PrimaryPart.CFrame, d.gait) })
	end
end
for _, w in Weapons.list do
	local rig = R6Rig.build({}, { weapon = { base = w.id, stars = 1 } })
	local arm = rig:FindFirstChild("Right Arm")
	table.insert(layout.weapons, { base = w.id, name = w.name, family = w.family, grade = w.grade, parts = partsOf(rig, arm.CFrame, nil, function(p)
		return string.sub(p.Name, 1, 6) == "Weapon"
	end) })
end
-- the face, drawn on the FacePlate's SurfaceGuis (R6Rig): every Frame as a rectangle in the
-- canvas (0..1 from the top left), its turn, colour, opacity and corner radius, so the Blender
-- previews can paint it where the game draws it
local function faceOf(model, origin)
	local plate = model:FindFirstChild("FacePlate")
	if not plate then
		return nil
	end
	local rects = {}
	local canvas = { 200, 180 }
	local function walk(parent, px, py, pw, ph, glow)
		for _, f in parent:GetChildren() do
			if f:IsA("Frame") then
				local w, h = f.Size.X.Scale * pw, f.Size.Y.Scale * ph
				local x = px + f.Position.X.Scale * pw - f.AnchorPoint.X * w
				local y = py + f.Position.Y.Scale * ph - f.AnchorPoint.Y * h
				local corner = f:FindFirstChildOfClass("UICorner")
				-- (a UICorner's scale is of the shorter side, at most half of it: a pill)
				local short = math.min(w * canvas[1], h * canvas[2])
				local radius = if corner then math.min(corner.CornerRadius.Scale * short, short / 2) else 0
				table.insert(rects, {
					x = x, y = y, w = w, h = h, rot = f.Rotation, glow = glow,
					color = { math.floor(f.BackgroundColor3.R * 255 + 0.5), math.floor(f.BackgroundColor3.G * 255 + 0.5), math.floor(f.BackgroundColor3.B * 255 + 0.5) },
					alpha = 1 - f.BackgroundTransparency, radius = radius,
				})
				walk(f, x, y, w, h, glow)
			end
		end
	end
	for _, g in plate:GetChildren() do
		if g:IsA("SurfaceGui") then
			canvas = { g.CanvasSize.X, g.CanvasSize.Y }
			walk(g, 0, 0, 1, 1, g.Name == "Glow")
		end
	end
	local rel = origin:Inverse() * plate.CFrame
	return { cf = { rel:GetComponents() }, size = { plate.Size.X, plate.Size.Y, plate.Size.Z }, canvas = canvas, rects = rects }
end

-- a rig's parts as the game shows them: the visible ones, and the kit-only ones (R6Rig's
-- KitOnly parts: invisible as parts, drawn only by the kit's mesh: the fists, the hips)
local function rigParts(rig)
	return partsOf(rig, rig.PrimaryPart.CFrame, nil, function(part)
		return part.Transparency < 0.99 or part:GetAttribute("KitOnly") == true
	end)
end
for _, p in Looks.PRESETS do
	local rig = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, p.id), { rank = 4, weapon = false })
	table.insert(layout.rigs, { preset = p.id, name = p.name, parts = rigParts(rig), face = faceOf(rig, rig.PrimaryPart.CFrame) })
end
-- close-ups: a few presets with the weapon in hand (front and back, tools/blender/preview.py closeup)
layout.closeups = {}
for _, id in { "fighter_a", "mage_a", "tank_a", "ranger_a", "assassin_a", "healer_a", "streetwear", "office" } do
	for _, p in Looks.PRESETS do
		if p.id == id then
			local rig = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, p.id), { rank = 4 })
			table.insert(layout.closeups, { preset = p.id, name = p.name, parts = rigParts(rig), face = faceOf(rig, rig.PrimaryPart.CFrame) })
		end
	end
end
-- the weapon fit: one weapon of every family in the hand of a plain rig (bare hands), whole
layout.fit = {}
local seenFamily = {}
for _, w in Weapons.list do
	if not seenFamily[w.family] then
		seenFamily[w.family] = true
		local rig = R6Rig.build({ top = "tee", topColor = "slate", bottom = "jeans", gloves = "none", armor = "none", hair = 0 }, { weapon = { base = w.id, stars = 1 } })
		table.insert(layout.fit, { base = w.id, name = w.name, family = w.family, parts = rigParts(rig), face = faceOf(rig, rig.PrimaryPart.CFrame) })
	end
end

if not fs.isDir("tools/blender/out") then
	fs.writeDir("tools/blender/out")
end
fs.writeFile("tools/blender/out/layout.json", serde.encode("json", layout, false))
local roled, total = 0, 0
for _, group in { layout.monsters, layout.weapons, layout.rigs } do
	for _, m in group do
		for _, p in m.parts do
			total += 1
			if p.role then
				roled += 1
			end
		end
	end
end
print(string.format("wrote tools/blender/out/layout.json: %d monsters, %d weapons, %d outfits (%d close-ups, %d weapon fits); %d of %d parts have a mesh role", #layout.monsters, #layout.weapons, #layout.rigs, #layout.closeups, #layout.fit, roled, total))
