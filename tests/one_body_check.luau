--[[
	ONE BODY: every person is Hunter/R6Rig's figure in the modelled clothes (Hunter/Garb), whatever they
	wear. No option builds a piece of the old look (part-built clothes, tailored shells, the kit's old
	bodies and helms), and no other script puts a person together out of blocks.
		lune run tests/one_body_check
	The list it walks: every option of the creator; every preset, class set and armour; every accessory;
	everything the shops and Gates sell to wear; the creator's basics and spins; the named people, the
	guilds' masters, the townspeople and the Hunters a Gate, a guild war or a rogue hunt brings; and
	what lives saved before all this can hold. Each option also has to give a piece of its own, not
	another's in the same colours.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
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

-- ── the people of the game, the shops, the spins ──
local Wardrobe = Loader.require(shared.Hunter.Wardrobe)
local PersonLooks = Loader.require(shared.Hunter.PersonLooks)
local Wearables = Loader.require(shared.Hunter.Wearables)
for _, seed in { 1, 2 } do
	for _, b in Wardrobe.basics(seed) do look("the creator's basics", b.name .. " #" .. seed, Wardrobe.applyBasic(base, b), { civilian = b.cat == "civilian" }) end
end
do
	local ids = {}
	for id in PersonLooks.PEOPLE do table.insert(ids, id) end
	table.sort(ids)
	for _, id in ids do
		look("a named person", id, (Looks.forPerson(id, nil, { class = "fighter", rank = 4 })), { class = "fighter", rank = 4 })
		look("a named person", id .. " (off duty)", (Looks.forPerson(id, nil, { civilian = true })), { civilian = true })
	end
end
for i = 1, 100 do
	look("a townsperson", "civ:" .. i, (Looks.forPerson("civ:7:" .. i, nil, { civilian = true, crowd = true, mixed = true, student = i % 7 == 0 })), { civilian = true })
	local c = Looks.CLASSES[i % #Looks.CLASSES + 1].id
	look("a Hunter in the world", "hunter:" .. i, (Looks.forPerson("hunter:7:" .. i, nil, { class = c, crowd = true, mixed = true })), { class = c, rank = i % 6 + 1 })
end
do
	local sold, bare = 0, {}
	for _, w in Wearables.list do
		local v = Wearables.visualOf(w)
		sold += 1
		local boots = GarbSets.WORN_BOOTS[w.id]
		if boots and Looks.find("SHOES", boots) then
			look("something sold to wear", w.id, base, { bootsGear = w.id })
		elseif not v or not Accessories.find(v) then
			table.insert(bare, w.id)
		else
			look("something sold to wear", w.id, base, { accessories = { v } })
		end
	end
	if #bare > 0 then bad("sold with nothing to show for it", #bare .. " of " .. sold .. ": " .. table.concat(bare, ", ", 1, math.min(8, #bare))) end
end

-- ── nothing a recipe names is missing ── (Garb.wear leaves out a piece it doesn't know)
do
	local named, lost = 0, {}
	local function recipe(who: string, list: { any }?)
		for _, q in list or {} do
			named += 1
			if not Garb.info(q[1]) then lost[q[1]] = who end
		end
	end
	for _, d in Looks.ARMOR do
		recipe(d.id, GarbSets.armor(d))
		-- (and each word of a set draws something: take it out, and the set looks different)
		if d.set then
			local function key(x: any): string
				local k = {}
				for _, q in GarbSets.armor(x) or {} do table.insert(k, q[1] .. tostring(q.side) .. serde.encode("json", q[2] or {})) end
				return table.concat(k, "|")
			end
			local whole = key(d)
			for word, v in d.set do
				-- (big: folded into the shoulders' own size; the signature sets have shoulders of their own)
				if word == "big" or word == "trim" or d.tier == 6 or (word == "elbows" and (d.set.shoulders == "layered" or d.set.shoulders == "winged")) then continue end -- (an elbow under a big shoulder's lames is covered; trim: hard plate shines anyway)
				local less = table.clone(d)
				less.set = table.clone(d.set)
				less.set[word] = nil
				if key(less) == whole then bad("a set's word that draws nothing", word .. " = " .. tostring(v) .. " in " .. d.id) end
			end
		end
	end
	for id, w in GarbSets.WORN_ARMOR do recipe(id, w.pieces) end
	for _, d in Looks.HEADWEAR do recipe(d.id, GarbSets.headwear(d.id)) end
	for _, d in Looks.SHOES do recipe(d.id, GarbSets.shoes(d.id)) end
	for _, d in Looks.TOPS do recipe(d.id, GarbSets.top(d, {})) end
	for _, d in Looks.BOTTOMS do recipe(d.id, GarbSets.bottom(d, {})) end
	for spot, kinds in Accessories.KINDS do
		for kind in kinds do
			local l = {}
			for _, n in GarbSets.jewel(spot, kind) or {} do table.insert(l, { n }) end
			recipe(spot .. " " .. kind, l)
		end
	end
	for n, who in lost do bad("a piece nobody modelled", n .. " (" .. who .. ")") end
	print(string.format("  %d pieces named in the recipes", named))
end

-- ── each option its own ──
do
	local stand = table.clone(base)
	stand.top, stand.bottom, stand.shoes, stand.hair = "tee", "slacks", "sneakers", "k_buzz"
	local function pieces(l: any, o: any?): string
		o = o or {}
		o.npc, o.weapon = true, false
		local rig = R6Rig.build(l, o)
		local set, t = {}, {}
		for _, p in rig:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("GarbMesh") and not p:GetAttribute("GarbBody") then set[p:GetAttribute("GarbMesh") .. " " .. tostring(p.Color) .. " " .. p.Material.Name] = true end
		end
		rig:Destroy()
		for k in set do table.insert(t, k) end
		table.sort(t)
		return table.concat(t, ",")
	end
	local n = 0
	local function all(kind: string, list: { any }, wear: (any, any) -> any)
		local seen = {}
		for _, d in list do
			n += 1
			local l = table.clone(stand)
			local k = pieces(l, wear(l, d))
			if seen[k] then bad("two options that look the same", kind .. " " .. tostring(d.id) .. " and " .. seen[k]) end
			seen[k] = seen[k] or tostring(d.id)
		end
	end
	for list, field in { TOPS = "top", BOTTOMS = "bottom", SHOES = "shoes", GLOVES = "gloves", ARMOR = "armor", HEADWEAR = "headwear", BACK = "back", EXTRAS = "extra", BEARD = "beard" } do
		all(field, Looks[list], function(l, d) l[field] = d.id return nil end)
	end
	all("accessory", Accessories.list, function(l, d) l.accessories = { d.id } return nil end)
	checks += n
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
