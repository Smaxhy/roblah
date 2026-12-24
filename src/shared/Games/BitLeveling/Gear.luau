--[[
	GEAR (ORIGINAL items in the canon economy: Hunters buy weapons and armour made from monster
	materials and mana crystals). Prices in million won. Slots: weapon, armor, charm, ride.
	A ride's citySpeed is how much faster it takes you round the walked city (server/HunterLive).
]]
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

-- every weapon at every rarity (Hunter/Weapons.luau: every weapon x 3 stars x shiny or not),
-- priced by the economy (Hunter/Forge: workshops sell the plain E..C ones at ★ and ★★, and buy
-- any weapon back for part of its worth). Enchanted weapons ("...+keen3") get their gear defs on
-- demand: Forge.installGear, from Games/BitLeveling/init.luau.
local hunter = script.Parent.Parent.Parent:WaitForChild("Hunter")
local Weapons = require(hunter:WaitForChild("Weapons"))
local Forge = require(hunter:WaitForChild("Forge"))

local list = {
	{ id = "gw_raid_vest", name = "Raid Vest", slot = "armor", price = 4, minAge = 12, rarity = "common", desc = "Kevlar, pouches, an Association patch. Stops a goblin's knife.", effect = "15% less damage taken.", toughness = 0.85, requires = { form = HUNTERS }, look = { kind = "jacket", color = { 60, 66, 76 } } },
	{ id = "gw_bear_coat", name = "Ice Bear Hide Coat", slot = "armor", price = 30, minAge = 18, rarity = "rare", desc = "Warm, tough, and a little terrifying to look at.", effect = "25% less damage taken; Mana Burn is weaker.", toughness = 0.75, resist = { burn = 1 }, requires = { form = HUNTERS }, look = { kind = "coat", color = { 230, 232, 236 } } },
	{ id = "gw_plate", name = "Golem-Plate Armour", slot = "armor", price = 120, minAge = 20, rarity = "epic", desc = "Stone-grey plates cut from an A-rank golem. A Tanker's dream.", effect = "35% less damage taken, +2 to Vitality checks fights. Debuff: -1 Agility a year.", toughness = 0.65, clash = { vitality = { base = 2 } }, yearly = { agility = -1 }, requires = { form = { "hunter_b", "hunter_a", "hunter_s" } }, look = { kind = "coat", color = { 120, 124, 130 } } },
	{ id = "gw_jacket", name = "Good Winter Jacket", slot = "armor", price = 1, minAge = 10, rarity = "common", desc = "Not armour. Warm, though.", effect = "Bad years 10% less likely.", hazardGuard = 0.9, look = { kind = "jacket", color = { 40, 50, 70 } } },
	{ id = "gw_alert_band", name = "Gate Alert Band", slot = "charm", price = 1, minAge = 8, rarity = "common", desc = "Buzzes on your wrist when a Gate opens nearby.", effect = "Bad years 15% less likely.", hazardGuard = 0.85, look = { kind = "token" } },
	{ id = "gw_crystal_charm", name = "Crystal Charm", slot = "charm", price = 6, minAge = 14, rarity = "uncommon", desc = "A sliver of mana crystal on a cord. It hums, faintly, when its wearer is running low.", effect = "MP comes back 12% faster, +3% hit chance.", manaRegen = 0.12, heads = 3, look = { kind = "stone", color = { 90, 170, 255 } } },
	{ id = "gw_healing_potion", name = "Healer's Draught", slot = "charm", price = 10, minAge = 16, rarity = "rare", desc = "A Healer's work in a bottle: one emergency, once a year.", effect = "+6 Vitality a year.", yearly = { vitality = 6 }, look = { kind = "bell" } },

	-- ── armour for every rank, up to the very top ──
	{ id = "gw_field_coat", name = "Reinforced Field Coat", slot = "armor", price = 12, minAge = 12, rarity = "uncommon", desc = "A long coat with plates sewn into the lining. Heavier than it looks.", effect = "20% less damage taken.", toughness = 0.8, requires = { form = HUNTERS }, look = { kind = "coat", color = { 92, 84, 70 } } },
	{ id = "gw_weave_robe", name = "Mana-Weave Robe", slot = "armor", price = 45, minAge = 18, rarity = "rare", desc = "Thread spun with crystal dust. Light, and it hums when you cast.", effect = "15% less damage taken; MP comes back 15% faster.", toughness = 0.85, manaRegen = 0.15, requires = { form = HUNTERS }, look = { kind = "coat", color = { 70, 60, 130 } } },
	{ id = "gw_nightsilk", name = "Nightsilk Coat", slot = "armor", price = 400, minAge = 20, rarity = "epic", desc = "Woven from the silk of a B-rank Gate's spiders. It drinks the light.", effect = "30% less damage taken, +4% hit chance.", toughness = 0.7, heads = 4, requires = { form = { "hunter_b", "hunter_a", "hunter_s" } }, look = { kind = "coat", color = { 34, 32, 44 } } },
	{ id = "gw_wyvern_mail", name = "Wyvern-Scale Mail", slot = "armor", price = 650, minAge = 20, rarity = "epic", desc = "Green-gold scales from an A-rank Gate's wyvern, hammered onto mail.", effect = "40% less damage taken.", toughness = 0.6, requires = { form = { "hunter_a", "hunter_s" } }, look = { kind = "coat", color = { 70, 120, 80 } } },
	{ id = "gw_wyrmbone", name = "Wyrmbone Plate", slot = "armor", price = 3500, minAge = 22, rarity = "legendary", desc = "Plates cut from the bones of an S-rank Gate's great beast. Three guilds bid for it.", effect = "45% less damage taken, +3 to Vitality checks in fights.", toughness = 0.55, clash = { vitality = { base = 3 } }, requires = { form = { "hunter_s" } }, look = { kind = "coat", color = { 232, 226, 206 } } },
	{ id = "gw_captain_harness", name = "Raid Captain's Harness", slot = "armor", price = 9000, minAge = 24, rarity = "legendary", desc = "Made to order for the Hunters who lead the biggest raids. The fitting takes a week.", effect = "50% less damage taken, +4 to Vitality checks, +4% hit chance.", toughness = 0.5, clash = { vitality = { base = 4 } }, heads = 4, requires = { form = { "hunter_s" } }, look = { kind = "coat", color = { 150, 30, 40 } } },

	-- ── charms at the top ──
	{ id = "gw_core_pendant", name = "Boss-Core Pendant", slot = "charm", price = 700, minAge = 18, rarity = "epic", desc = "A whole B-rank boss core, set in silver. It is warm to the touch.", effect = "MP comes back 25% faster, +4% hit chance.", manaRegen = 0.25, heads = 4, requires = { form = { "hunter_b", "hunter_a", "hunter_s" } }, look = { kind = "stone", color = { 200, 120, 255 } } },
	{ id = "gw_s_core_pendant", name = "S-Rank Core Pendant", slot = "charm", price = 6000, minAge = 22, rarity = "legendary", desc = "The core of an S-rank Gate's boss, cut and set. Few exist, and they are rarely sold.", effect = "MP comes back 35% faster, +6% hit chance.", manaRegen = 0.35, heads = 6, requires = { form = { "hunter_a", "hunter_s" } }, look = { kind = "stone", color = { 255, 90, 90 } } },

	-- ── rides: a way round the city (citySpeed: faster in the walked city) ──
	{ id = "gw_ride_bike", name = "City Bicycle", slot = "ride", price = 1, minAge = 10, rarity = "common", desc = "Second-hand, a basket on the front, a bell that works.", effect = "A little faster round the city.", citySpeed = 1.15 },
	{ id = "gw_ride_scooter", name = "Delivery Scooter", slot = "ride", price = 4, minAge = 16, rarity = "common", desc = "A small scooter with a box on the back. It goes everywhere.", effect = "Faster round the city. Bad years 5% less likely.", citySpeed = 1.25, hazardGuard = 0.95 },
	{ id = "gw_ride_hatchback", name = "Used Hatchback", slot = "ride", price = 20, minAge = 18, rarity = "uncommon", desc = "Old, small and reliable. The radio only gets one station.", effect = "Faster round the city. Bad years 8% less likely.", citySpeed = 1.35, hazardGuard = 0.92 },
	{ id = "gw_ride_raid_bike", name = "Raid Motorbike", slot = "ride", price = 90, minAge = 18, rarity = "rare", desc = "A tough bike built for Gate sites: big tyres, a rack for a weapon.", effect = "Much faster round the city. Bad years 10% less likely.", citySpeed = 1.5, hazardGuard = 0.9, requires = { form = HUNTERS } },
	{ id = "gw_ride_van", name = "Armoured Raid Van", slot = "ride", price = 400, minAge = 20, rarity = "epic", desc = "Plated sides, six seats and room for a party's gear.", effect = "Much faster round the city. Bad years 15% less likely.", citySpeed = 1.55, hazardGuard = 0.85, requires = { form = HUNTERS } },
	{ id = "gw_ride_sports", name = "Sports Car", slot = "ride", price = 1500, minAge = 20, rarity = "epic", desc = "Low, loud and very red. People take photos of it at the lights.", effect = "Fastest on the road. +1 Charisma a year.", citySpeed = 1.7, yearly = { charisma = 1 } },
	{ id = "gw_ride_limo", name = "Chauffeured Limousine", slot = "ride", price = 6000, minAge = 24, rarity = "legendary", desc = "A driver, a bar, a screen between you and the front seat.", effect = "Fast round the city. +1 Charisma a year. Bad years 15% less likely.", citySpeed = 1.6, yearly = { charisma = 1 }, hazardGuard = 0.85 },
	{ id = "gw_ride_heli", name = "Private Helicopter", slot = "ride", price = 40000, minAge = 25, rarity = "legendary", desc = "A pad on the roof and a pilot on call. Gate sites in minutes.", effect = "The fastest way round the city. +2 Charisma a year. Bad years 20% less likely.", citySpeed = 1.85, yearly = { charisma = 2 }, hazardGuard = 0.8 },
}
-- Paired Gate sets. The coat trades some protection for a better critical chance.
for rank,name in {"Cinder","Moonwell","Ironpine","Stormglass","Ember Court","Eclipse"} do
	for _,kind in {"mantle","shell"} do
		local shell=kind=="shell"
		local reduction=9+4*rank+(if shell then 6 else 0)
		local crit=if shell then 0 else rank+1
		table.insert(list,{
			id="vault_"..kind..rank,name=name..(if shell then " Carapace" else " Mantle"),slot="armor",
			price=0,unique=true,value=rank*3,rarity=({"common","uncommon","rare","epic","legendary","unreal"})[rank],
			desc="Found inside a "..Weapons.GRADES[rank].."-rank Gate crystal. Can be enchanted at the Forge.",
			effect=reduction.."% less damage"..(if shell then "." else " and extra critical chance in live combat."),
			toughness=1-reduction/100,heads=crit,
			look={kind=if shell then "jacket" else "coat",color=if shell then {40+rank*12,60+rank*7,90+rank*11} else {95+rank*20,45+rank*8,82+rank*10}},
		})
	end
end
local weaponItems = Weapons.gearList()
Forge.priceGear(weaponItems)
for _, item in weaponItems do
	table.insert(list, item)
end
-- every accessory, as a charm (Hunter/Accessories.luau: 15+ per class and a general set)
for _, item in require(script.Parent.Parent.Parent:WaitForChild("Hunter"):WaitForChild("Accessories")).gearList() do
	table.insert(list, item)
end
return list
