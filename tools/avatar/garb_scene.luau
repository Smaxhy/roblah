--[[
	A picture's scene from the real rig: builds looks with Hunter/R6Rig and writes every part that
	shows, for tools/blender/garb/shot.py to draw with the modelled garments' own meshes.
		lune run tools/avatar/garb_scene.luau -- <looks.json> <scene.json>
	looks.json: { { label, look, opts? }... } (opts: R6Rig.build's: class, rank, weapon, civilian)
		pose = { ra, la, rl, ll, head = { degrees forward, degrees out } }: the limbs turned at their joints
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance
Loader.globals = {
	Instance = I, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function() return {} end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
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
	local opts = e.opts or {}
	if opts.weapon == nil then opts.weapon = false end
	opts.npc = true
	local rig = R6Rig.build(look, opts)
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
	local function turnOf(p)
		for _ = 1, 12 do
			if p == nil then return nil end
			if LIMB[p.Name] and p.Parent == rig then return turn[p.Name] end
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
			rec.garb, rec.t = g, 0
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
	table.insert(cells, { label = e.label or "", parts = parts })
	rig:Destroy()
end
fs.writeFile(args[2], serde.encode("json", cells))
print("scene: " .. #cells .. " rigs")
