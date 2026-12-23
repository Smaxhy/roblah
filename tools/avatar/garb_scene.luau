--[[
	A picture's scene from the real rig: builds looks with Hunter/R6Rig and writes every part that
	shows, for tools/blender/garb/shot.py to draw with the modelled garments' own meshes.
		lune run tools/avatar/garb_scene.luau -- <looks.json> <scene.json>
	looks.json: { { label, look, opts?, pose? }... } (opts: R6Rig.build's: class, rank, weapon, civilian)
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local PoseRig = require("./pose_rig")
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
	if e.pose then PoseRig(rig, e.pose, shared) end -- (a moment of a blow: tools/avatar/pose_rig)
	local hide = {}
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("GarbBody") then
			hide[p:FindFirstChild("Fit").Part0.Name] = true
		end
	end
	local parts = {}
	for _, p in rig:GetDescendants() do
		if not p:IsA("BasePart") or p.Name == "HumanoidRootPart" or (hide[p.Name] and p.Parent == rig) then continue end
		local cf = {}
		for i, x in { p.CFrame:GetComponents() } do cf[i] = r5(x) end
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
