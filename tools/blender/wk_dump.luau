--[[
	WEAPON KIT, POSED (BitLeveling): the game's own rigs holding, fighting with and carrying weapons, as
	JSON for tools/blender/wk_shots.py to draw.
		lune run tools/blender/wk_dump.luau <out.json> weapon@stars:pose,pose ...
	poses: rest (standing), stance (the family's fight stance), blow (the second blow at its end), carry
	(put away); build=slim|broad and cape=1 before a weapon apply to those after it.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local services = {
	RunService = { Heartbeat = { Connect = function() end }, RenderStepped = { Connect = function() end } },
	Workspace = {}, Players = { LocalPlayer = {}, GetPlayers = function()
		return {}
	end },
	ReplicatedStorage = { FindFirstChild = function()
		return nil
	end },
}
process.env.LIFESIM_PACK = "BitLeveling"
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	game = { GetService = function(_, name)
		return services[name] or error("no service " .. name)
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Weapons = Loader.require(shared.Hunter.Weapons)
local WeaponModels = Loader.require(shared.Hunter.WeaponModels)
local WeaponGrips = Loader.require(shared.Hunter.WeaponGrips)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local PlayerAnim = Loader.require(client.PlayerAnim)
WeaponModels.MESH_LAYOUT = true
PlayerAnim.useGrips(WeaponGrips)

local LIMBS = { "HumanoidRootPart", "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local ORDER = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Right Wrist", "Left Wrist", "Right Carry", "Left Carry" }
local function posed(model, pose)
	local t = { model = model, motors = {}, base = {} }
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") and (table.find(PlayerAnim.JOINTS, m.Name) or table.find(PlayerAnim.WRISTS, m.Name)) then
			t.motors[m.Name] = m
			t.base[m.Name] = m.C0
		end
	end
	local c0 = PlayerAnim.offsets(t, pose)
	local limbs = {}
	for _, n in LIMBS do
		limbs[n] = model:FindFirstChild(n)
	end
	local rides = {}
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("Weld") or (d:IsA("Motor6D") and string.sub(d.Name, -5) == "Float") then
			local a, b = d.Part0, d.Part1
			if a and b then
				local child, host = b, a
				if limbs[b.Name] == b and limbs[a.Name] ~= a then
					child, host = a, b
				end
				if limbs[child.Name] ~= child then
					table.insert(rides, { child = child, host = host, rel = host.CFrame:Inverse() * child.CFrame })
				end
			end
		end
	end
	for _, name in ORDER do
		for _, m in model:GetDescendants() do
			if m:IsA("Motor6D") and m.Name == name and m.Part0 and m.Part1 and m.Enabled ~= false then
				m.Part1.CFrame = m.Part0.CFrame * m.C0 * (c0[name] or CFrame.new()) * m.C1:Inverse()
			end
		end
	end
	for _ = 1, 5 do
		for _, r in rides do
			r.child.CFrame = r.host.CFrame * r.rel
		end
	end
end
local function shapeOf(p): string
	if p:IsA("WedgePart") then
		return "Wedge"
	end
	return if p:IsA("Part") then tostring(p.Shape.Name) else "Block"
end
local bodyOnly = true
-- the outfit's own shapes (Hunter/Outfit), as the client builds them
local Outfit = Loader.require(shared.Hunter.Outfit)
local outfit = {}
local function outfitShape(key)
	if key and outfit[key] == nil then
		outfit[key] = false
		local ok, s = pcall(Outfit.shape, key)
		if ok and s and s.pts then
			local v, f = {}, {}
			for _, p in s.pts do
				local q = p - s.centre
				table.insert(v, { q.X / math.max(s.size.X, 0.001), q.Y / math.max(s.size.Y, 0.001), q.Z / math.max(s.size.Z, 0.001) })
			end
			for _, q in s.quads do
				table.insert(f, { q[1] - 1, q[4] - 1, q[3] - 1, q[2] - 1 })
				if s.both then
					table.insert(f, { q[1] - 1, q[2] - 1, q[3] - 1, q[4] - 1 })
				end
			end
			for _, t in s.caps do
				table.insert(f, { t[1] - 1, t[3] - 1, t[2] - 1 })
			end
			outfit[key] = { v = v, f = f }
		end
	end
	return if outfit[key] then key else nil
end
local shots = {}
local build, cape = nil, nil
for i = 2, #process.args do
	local a = process.args[i]
	local k, v = string.match(a, "^(%a+)=(.*)$")
	if k == "build" then
		build = v
		continue
	elseif k == "cape" then
		cape = v
		continue
	elseif k == "dressed" then
		bodyOnly = v == "0"
		continue
	end
	local id, poses = string.match(a, "^([^:]+):?(.*)$")
	local base, stars = string.match(id, "^([^@]+)@?(%d*)$")
	if not Weapons.byId[base] then
		-- (a family: its weapon at that grade, family/3)
		local fam, gr = string.match(base, "^([%a]+)/(%d)$")
		for _, w in Weapons.list do
			if w.family == fam and not w.kit and w.grade == tonumber(gr) then
				base = w.id
				break
			end
		end
	end
	local w = Weapons.byId[base]
	if not w then
		print("no weapon " .. base)
		continue
	end
	for _, pose in string.split(if poses == "" then "rest" else poses, ",") do
		local look: any = {}
		if build then
			look.build = build
		end
		if cape then
			look.back = cape
			look.cape = cape
		end
		local rig = R6Rig.build(look, { name = "W", weapon = { base = base, stars = tonumber(stars) or 1 } })
		rig.Parent = I.new("Folder")
		if pose == "carry" then
			WeaponModels.sheathe(rig, true)
			posed(rig, PlayerAnim.blank())
		elseif pose == "stance" then
			posed(rig, PlayerAnim.stancePose(w.family))
		elseif pose == "blow" then
			posed(rig, (PlayerAnim.blowPose(w.family, 2, "to")))
		else
			posed(rig, PlayerAnim.blank())
		end
		local root = rig:FindFirstChild("HumanoidRootPart").CFrame
		local parts = {}
		for _, p in rig:GetDescendants() do
			local isW = string.sub(p.Name, 1, 6) == "Weapon"
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "FacePlate" and (isW or table.find(LIMBS, p.Name) or not bodyOnly) then
				local sm = p:FindFirstChildOfClass("SpecialMesh")
				table.insert(parts, {
					name = p.Name, role = MeshLibrary.roleOf(p), size = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { (root:Inverse() * p.CFrame):GetComponents() },
					color = { math.floor(p.Color.R * 255 + 0.5), math.floor(p.Color.G * 255 + 0.5), math.floor(p.Color.B * 255 + 0.5) },
					material = p.Material.Name, shape = shapeOf(p), transparency = p.Transparency, meshId = p:GetAttribute("MeshId"), meshCover = p:GetAttribute("MeshCover"),
					coveredBy = p:GetAttribute("CoveredBy"), kitOnly = p:GetAttribute("KitOnly"), mesh = if sm then sm.MeshType.Name else nil, weapon = isW, outfit = outfitShape(p:GetAttribute("OutfitShape")),
				})
			end
		end
		local wr = rig:FindFirstChild("WeaponWristRight") or rig:FindFirstChild("WeaponWristLeft")
		table.insert(shots, { id = base, name = w.name, family = w.family, grade = w.grade, pose = pose, parts = parts, slot = (function()
			local j = wr and (wr:FindFirstChild("Right Carry") or wr:FindFirstChild("Left Carry"))
			return j and j:GetAttribute("Slot")
		end)(), gap = (function()
			local j = wr and (wr:FindFirstChild("Right Carry") or wr:FindFirstChild("Left Carry"))
			return j and j:GetAttribute("Gap")
		end)(), axis = wr and tostring(wr:GetAttribute("GripAxis")), tip = wr and wr:GetAttribute("GripTip"), aim = rig:GetAttribute("WeaponAim") })
		rig.Parent:Destroy()
	end
end
fs.writeFile(process.args[1], serde.encode("json", shots))
if next(outfit) ~= nil then
	fs.writeFile(process.args[1] .. ".outfit", serde.encode("json", outfit))
end
print(#shots .. " shots -> " .. process.args[1])
