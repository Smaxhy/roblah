--[[
	A picture's scene from the real rig: builds looks with Hunter/R6Rig and writes every part that
	shows, for tools/blender/garb/shot.py to draw with the modelled garments' own meshes.
		lune run tools/avatar/garb_scene.luau -- <looks.json> <scene.json>
	looks.json: { { label, look, crown?, opts? }... } (opts: R6Rig.build's: class, rank, weapon, civilian)
		pose = { ra, la, rl, ll, head = { degrees forward, degrees out } }: the limbs turned at their joints
		act = "sprint", frame = 20, family = "sword"?: or in the middle of one of the game's own moves
		(tests/pose_lib's names, frames of a thirtieth); mount = true: on client/Movement's beast
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local PoseRig = require("./pose_rig")
local I = roblox.Instance
local Lib = require("../../tests/pose_lib")
local shared = Lib.setup()
local Looks = Loader.require(shared.Hunter.Looks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)

local args = {}
for _, a in process.args do
	if a ~= "--" then table.insert(args, a) end
end
local kit = I.new("Model")
kit.Name = MeshLibrary.KIT_NAME
for _, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = role
	m.Parent = kit
end
MeshLibrary.setKit(kit)

local function r5(x) return math.floor(x * 1e5 + 0.5) / 1e5 end
local cells = {}
for _, e in serde.decode("json", fs.readFile(args[1])) do
	local look = table.clone(Looks.DEFAULT)
	if e.preset then look = Looks.applyPreset(look, e.preset) end
	if e.set then
		local g = Looks.gearSet(e.set[1], e.set[2], e.set[3])
		look = Looks.wearSet(look, g)
		e.label = "EDCBAS"; e.label = e.label:sub(e.set[2], e.set[2]) .. "  " .. g.name
	end
	for k, v in e.look or {} do look[k] = v end
	if e.crown then look = Looks.crowned(look, e.crown) end -- (a Monarch's outfit over it: Hunter/CrownSets)
	local opts = e.opts or {}
	if opts.weapon == nil then opts.weapon = false end
	opts.npc = true
	local rig = R6Rig.build(look, opts)
	if e.pose then PoseRig(rig, e.pose, shared) end -- (a moment of a blow: tools/avatar/pose_rig)
	local hide = {}
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("GarbBody") then
			hide[p:FindFirstChild("Fit").Part0.Name] = true
		end
	end
	-- a pose: everything that rides a limb turns with it at the joint
	local LIMB = { ["Right Arm"] = { "ra", 1, -0.5, 0.5 }, ["Left Arm"] = { "la", -1, 0.5, 0.5 }, ["Right Leg"] = { "rl", 1, 0, 1 }, ["Left Leg"] = { "ll", -1, 0, 1 }, Head = { "head", 1, 0, -0.5 } }
	local turn = {}
	for name, l in LIMB do
		local a, part = (e.pose or {})[l[1]], rig:FindFirstChild(name)
		if a and part then
			local at = roblox.CFrame.new((part.CFrame * roblox.CFrame.new(l[3], l[4], 0)).Position)
			turn[name] = at * roblox.CFrame.Angles(math.rad(a[1]), 0, math.rad((a[2] or 0) * l[2])) * at:Inverse()
		end
	end
	if e.act then
		if e.family then rig:SetAttribute("WeaponFamily", e.family) end
		local acts = Lib.acts(e.family)
		for _, a in Lib.shared() do table.insert(acts, a) end
		for _, a in acts do
			if a.name ~= e.act then continue end
			local was = {}
			for _, c in rig:GetChildren() do
				if c:IsA("BasePart") then was[c.Name] = c.CFrame end
			end
			Lib.play(rig, a, function(k, joints)
				if k == (e.frame or 1) or a.classic then
					for limb, cf in Lib.frames(joints, rig) do turn[limb] = cf * was[limb]:Inverse() end
				end
			end)
		end
		assert(next(turn), "no such move: " .. e.act)
	end
	local function turnOf(p)
		for _ = 1, 12 do
			if p == nil then return nil end
			if (LIMB[p.Name] or p.Name == "Torso") and p.Parent == rig then return turn[p.Name] end
			local w = p:FindFirstChildWhichIsA("WeldConstraint") or p:FindFirstChildWhichIsA("Weld")
			p = if w then (if w.Part0 ~= p then w.Part0 else nil) else nil
		end
		return nil
	end
	local parts = {}
	-- far = 1 or 2: as it's drawn from across the street (Hunter/GarbFar), a joined mesh a limb
	local far = nil
	if e.far then
		local GarbFar, Garb = Loader.require(shared.Hunter.GarbFar), Loader.require(shared.Hunter.Garb)
		GarbFar.use(Garb.row, Garb.bend)
		far = GarbFar
		local look = GarbFar.read(rig)
		for limb, g in GarbFar.join(look, e.far) do
			for lane, m in g do
				local pos, col = {}, {}
				local at = look.limbs[limb].CFrame
				at = if turn[limb] then turn[limb] * at else at
				for i, v in m.pos do
					local w = at * v
					pos[i] = { r5(w.X), r5(w.Y), r5(w.Z) }
				end
				table.insert(parts, { n = "Far" .. limb, cf = { 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 }, s = { 1, 1, 1 }, c = { 1, 1, 1 }, m = if lane == 2 then "Neon" else "SmoothPlastic", mesh = { pos, m.col, m.tri } })
			end
		end
	end
	for _, p in rig:GetDescendants() do
		if far and p:IsA("BasePart") and (p:GetAttribute("GarbMesh") or far.small(p) or (p.Parent == rig and p.Name ~= "Head")) then continue end
		if not p:IsA("BasePart") or p.Name == "HumanoidRootPart" or (hide[p.Name] and p.Parent == rig) then continue end
		local cf = {}
		local tn = turnOf(p)
		for i, x in { (if tn then tn * p.CFrame else p.CFrame):GetComponents() } do cf[i] = r5(x) end
		local rec: any = { n = p.Name, cf = cf, s = { r5(p.Size.X), r5(p.Size.Y), r5(p.Size.Z) }, c = { r5(p.Color.R), r5(p.Color.G), r5(p.Color.B) }, m = p.Material.Name, t = p.Transparency, r = p.Reflectance }
		local g, role = p:GetAttribute("GarbMesh"), p:GetAttribute("KitRole")
		if type(g) == "string" then
			rec.garb, rec.t, rec.tint = g, 0, p:GetAttribute("GarbTint")
			if p:GetAttribute("GarbClear") then continue end -- (a lens: not drawn here)
		elseif p:IsA("MeshPart") then
			if type(role) ~= "string" or p.Transparency > 0.97 then continue end
			rec.kit = role
		else
			if p.Transparency > 0.97 then continue end
			local sm = p:FindFirstChildWhichIsA("SpecialMesh")
			rec.sh = if sm then sm.MeshType.Name elseif p:IsA("WedgePart") then "Wedge" elseif p:IsA("Part") then p.Shape.Name else "Block"
			if sm then rec.s = { r5(p.Size.X * sm.Scale.X), r5(p.Size.Y * sm.Scale.Y), r5(p.Size.Z * sm.Scale.Z) } end
		end
		table.insert(parts, rec)
	end
	if e.mount then
		local root = rig:FindFirstChild("HumanoidRootPart").CFrame
		for _, m in { { 2.2, 1.8, 4.6, 0, -2.7, 0.2, 0 }, { 1.1, 2, 1.1, 0, -1.5, -2.1, -25 }, { 1.1, 1, 1.8, 0, -0.6, -2.9, 0 }, { 2.3, 0.3, 1.6, 0, -1.75, 0.3, 0 }, { 0.5, 2, 0.5, 0.75, -4.55, -1.6, 0 }, { 0.5, 2, 0.5, -0.75, -4.55, -1.6, 0 }, { 0.5, 2, 0.5, 0.75, -4.55, 1.9, 0 }, { 0.5, 2, 0.5, -0.75, -4.55, 1.9, 0 } } do
			local cf = {}
			for i, x in { (root * roblox.CFrame.new(m[4], m[5], m[6]) * roblox.CFrame.Angles(math.rad(m[7]), 0, 0)):GetComponents() } do cf[i] = r5(x) end
			table.insert(parts, { n = "Mount", cf = cf, s = { m[1], m[2], m[3] }, c = { 0.47, 0.43, 0.39 }, m = "SmoothPlastic", t = 0, r = 0, sh = "Block" })
		end
	end
	table.insert(cells, { label = e.label or "", parts = parts })
	rig:Destroy()
end
fs.writeFile(args[2], serde.encode("json", cells))
print("scene: " .. #cells .. " rigs")
