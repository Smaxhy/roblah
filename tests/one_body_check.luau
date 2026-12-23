--[[
	ONE BODY: every person is Hunter/R6Rig's figure in the modelled clothes (Hunter/Garb), whatever they
	wear. No option builds a piece of the old look (part-built clothes, tailored shells, the kit's old
	bodies and helms), and no other script puts a person together out of blocks.
		lune run tests/one_body_check
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local Loader = require("./loader")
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
local Garb = Loader.require(shared.Hunter.Garb)
local GarbSets = Loader.require(shared.Hunter.GarbSets)
local Accessories = Loader.require(shared.Hunter.Accessories)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)

local kit = I.new("Model")
kit.Name = MeshLibrary.KIT_NAME
for _, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = role
	m.Parent = kit
end
MeshLibrary.setKit(kit)

local fails, checks = 0, 0
local said: { [string]: number } = {}
local function bad(kind: string, text: string)
	fails += 1
	said[kind] = (said[kind] or 0) + 1
	if said[kind] <= 6 then print("  FAIL  " .. kind .. ": " .. text) end
end

-- what may be in a rig besides the modelled pieces: the six limbs, the root, the face, the hair,
-- what the light and the mana hang on
local LIMB = { Head = true, Torso = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true, HumanoidRootPart = true }
local function allowed(p: BasePart): boolean
	if LIMB[p.Name] or p:GetAttribute("GarbMesh") ~= nil then return true end
	return string.match(p.Name, "^Hair") ~= nil or string.match(p.Name, "^Face") ~= nil or string.match(p.Name, "^Aura") ~= nil or p:GetAttribute("FacePart") == true
end
local missing: { [string]: boolean } = {}
local function look(kind: string, name: string, l: any, opts: any?)
	checks += 1
	local o: any = opts or {}
	o.npc, o.weapon = true, false
	local rig = R6Rig.build(l, o)
	local limbs, n = {}, 0
	for _, p in rig:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		if p:GetAttribute("GarbBody") then limbs[p:GetAttribute("GarbMesh")] = true end
		local g = p:GetAttribute("GarbMesh")
		if g then
			n += 1
			if not Garb.shape(g) and not missing[g] then
				missing[g] = true
				bad("a mesh that isn't in the pack", g)
			end
		end
		if not allowed(p) then
			bad(kind, name .. " builds " .. p.Name .. (if p:GetAttribute("OutfitShape") then " (tailored shell)" elseif p:GetAttribute("MeshStyle") then " (" .. tostring(p:GetAttribute("MeshStyle")) .. ")" else ""))
			break
		end
	end
	for _, b in { "body_torso", "body_arm", "body_leg" } do
		local has = false
		for k in limbs do has = has or string.sub(k, 1, #b) == b end
		if not has then bad("the body", name .. " has no " .. b) break end
	end
	rig:Destroy()
end

local base = table.clone(Looks.DEFAULT)
look("the default look", "DEFAULT", base)
for list, field in { TOPS = "top", BOTTOMS = "bottom", SHOES = "shoes", GLOVES = "gloves", ARMOR = "armor", HEADWEAR = "headwear", BACK = "back", EXTRAS = "extra", BUILD = "build", HAIR = "hair" } do
	for _, d in Looks[list] do
		local l = table.clone(base)
		l[field] = d.id
		look(field, field .. " " .. tostring(d.id), l)
		if d.civ then look(field, field .. " " .. tostring(d.id) .. " (off duty)", l, { civilian = true }) end
	end
end
for id in GarbSets.WORN_ARMOR do
	look("armour from the Gear page", id, base, { armorGear = id })
end
for _, a in Accessories.list do
	local l = table.clone(base)
	l.accessories = { a.id }
	look("accessory", a.id, l)
end
for _, p in Looks.PRESETS do
	look("preset", tostring(p.id), Looks.applyPreset(base, p.id))
end
for _, c in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
	for tier = 1, 6 do
		for style = 1, 3 do
			look("class set", c .. " " .. tier .. "/" .. style, Looks.wearSet(base, Looks.gearSet(c, tier, style)), { class = c, rank = tier })
		end
	end
end

-- no other script makes a person: only R6Rig names the limbs of a new body
local function walk(dir: string)
	for _, f in fs.readDir(dir) do
		local path = dir .. "/" .. f
		if fs.isDir(path) then
			if f ~= "GarbPack" and f ~= "KitPack" then walk(path) end
		elseif string.sub(f, -5) == ".luau" and f ~= "R6Rig.luau" then
			checks += 1
			local text = fs.readFile(path)
			for _, pat in { "CreateHumanoidModelFrom", "HumanoidDescription%.new", 'Instance%.new%("HumanoidDescription"', 'Instance%.new%("BodyColors"', 'Name = "Left Arm"', 'oldClothes = true' } do
				if string.find(text, pat) then bad("another script builds a body", path .. " (" .. pat .. ")") end
			end
		end
	end
end
walk("src")

print(checks .. " checks, " .. fails .. " failures")
if fails > 0 then process.exit(1) end
