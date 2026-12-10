--[[
	GEAR AUDIT: what we made for the character, and what a player can reach.

		lune run tools/avatar/gear_audit            -- the counts
		lune run tools/avatar/gear_audit -- lists   -- and every list's ids

	MADE: the Blender kit's meshes (Hunter/KitPack: tier 1 the body and hair, tier 2 clothes,
	gear and weapons), the creator's lists (Hunter/Looks), the rank sets (Looks.GEAR_SETS, the
	tier armours), the accessories (Hunter/Accessories), the wearables with stats
	(Hunter/Wearables) and the weapons (Hunter/Weapons).
	REACHABLE: what the NEW LIFE creator lists, what the life's shop sells (Games/BitLeveling/Gear),
	what Gates drop (Wearables), and what Hunter/Unlocks lets a player own: the starter set, and
	each other piece by rank, age, a career, a quest or an achievement, or Mana.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("../../tests/loader")

Loader.globals = {
	Instance = roblox.Instance, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Looks = Loader.require(shared.Hunter.Looks)
local Accessories = Loader.require(shared.Hunter.Accessories)
local Wearables = Loader.require(shared.Hunter.Wearables)
local Weapons = Loader.require(shared.Hunter.Weapons)
local okU, Unlocks = pcall(function()
	return Loader.require(shared.Hunter.Unlocks)
end)
local fs = require("@lune/fs")

local showLists = false
for _, a in process.args do
	if a == "lists" then
		showLists = true
	end
end

-- the kit's meshes by tier
local tiers = {}
do
	local text = fs.readFile("src/shared/Hunter/KitPack/init.luau")
	for line in string.gmatch(text, "[^\n]+") do
		local name, tier = string.match(line, '^%s+{ "([%w_]+)", "Kit%d+", %d+, %d+, %d+, %d+, (%d+)')
		if name then
			tiers[tonumber(tier)] = (tiers[tonumber(tier)] or 0) + 1
		end
	end
end
print(string.format("MADE  kit meshes: %d body and hair (tier 1), %d clothes, gear and weapons (tier 2), %d creatures (tier 3)", tiers[1] or 0, tiers[2] or 0, tiers[3] or 0))

local fields = {}
for f in Looks.FIELDS do
	table.insert(fields, f)
end
table.sort(fields)
local total = 0
local line = {}
for _, f in fields do
	local list = Looks[Looks.FIELDS[f]]
	if type(list) == "table" then
		total += #list
		table.insert(line, f .. " " .. #list)
		if showLists then
			local ids = {}
			for _, d in list do
				table.insert(ids, tostring(d.id) .. (if d.group then "/" .. d.group else ""))
			end
			print("  " .. f .. ": " .. table.concat(ids, " "))
		end
	end
end
print(string.format("MADE  creator options: %d (%s)", total, table.concat(line, ", ")))
local sets = 0
for _ in Looks.GEAR_SETS or {} do
	sets += 1
end
local tierArmor = 0
for _, a in Looks.ARMOR do
	if a.set then
		tierArmor += 1
	end
end
print(string.format("MADE  rank sets: %d (6 classes x E..S), %d tier armours", sets, tierArmor))
local perClass = {}
for _, a in Accessories.list do
	local c = a.class or "general"
	perClass[c] = (perClass[c] or 0) + 1
end
local pc = {}
for c, n in perClass do
	table.insert(pc, c .. " " .. n)
end
table.sort(pc)
print(string.format("MADE  accessories: %d (%s)", #Accessories.list, table.concat(pc, ", ")))
print(string.format("MADE  wearables with stats: %d", #Wearables.list))
print(string.format("MADE  weapons: %d", #Weapons.list))

-- reachable
local creatorFields = { "skin", "build", "hair", "hairDye", "eyes", "face", "top", "topColor", "bottom", "bottomColor", "shoes", "headwear", "extra", "gloves" }
local inCreator = 0
for _, f in creatorFields do
	local list = Looks[Looks.FIELDS[f]]
	inCreator += if type(list) == "table" then #list else 0
end
print(string.format("BEFORE the NEW LIFE creator listed %d options in %d fields; the rank sets, armour, back pieces, auras, marks and accessories were only in the HUNTER CREATOR, all of them at once", inCreator, #creatorFields))
if okU and Unlocks then
	local r = Unlocks.audit()
	print(string.format("AFTER  starter (free): %d; by rank: %d; by age: %d; by a career: %d; by a quest or an achievement: %d; for Mana: %d; colours and the face's shapes free: %d", r.starter, r.rank, r.age, r.career, r.feat, r.mana, r.free))
	print(string.format("AFTER  every creator option reachable: %d of %d; rank sets reachable: %d of %d", r.reachable, r.total, r.sets, sets))
end
