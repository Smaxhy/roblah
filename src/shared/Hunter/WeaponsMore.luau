--[[
	MORE NAMED WEAPONS (BitLeveling, ORIGINAL items): data only, read by Hunter/Weapons.luau.
	Twelve named weapons, two for each class, every one in a family the class already holds and
	draws (Hunter/WeaponGrips and WeaponModels need nothing new), each with a buff of its own at
	every star (Hunter/WeaponBuffs kinds). They are not one-of-a-kind: Gates drop them by grade,
	the shop's shelf brings them round a year at a time, the Forge's CRAFT tab makes some
	(Games/BitLeveling/Crafting), and the grand auction sells the two best (Assets.GEAR_LOTS).

	NEW WEAPON FAMILIES are not added here: a family needs a grip and a model, which are the
	art side's files.
]]

local function rgb(r: number, g: number, b: number): { number }
	return { r, g, b }
end
local DARK, GOLD, SILVER, NAVY = rgb(34, 30, 30), rgb(255, 210, 90), rgb(222, 226, 236), rgb(30, 44, 90)
local FIRE, FROST, BOLT, VOID, HOLY, WIND, EARTH, VENOM = rgb(255, 120, 50), rgb(170, 230, 255), rgb(255, 236, 100), rgb(150, 80, 230), rgb(255, 244, 200), rgb(150, 255, 205), rgb(214, 160, 80), rgb(130, 230, 90)

local More = {}

More.LIST = {
	-- fighter
	{ id = "gatebreaker_claymore", name = "Gatebreaker Claymore", family = "greatsword", grade = 5, element = "earth", c = { rgb(200, 190, 170), DARK, GOLD, EARTH }, p = { len = 4.6, width = 0.7 }, desc = "It was swung at a Gate once, in anger. The Gate has a crack in it now." },
	{ id = "ashen_oath_katana", name = "Ashen Oath Katana", family = "katana", grade = 6, element = "fire", c = { rgb(240, 236, 230), rgb(60, 30, 30), GOLD, FIRE }, p = { len = 3.3 }, desc = "The oath is written on the tang, where only the smith and the owner have read it." },
	-- tanker
	{ id = "harbor_wall_shield", name = "Harbor Wall", family = "towershield", grade = 5, element = "frost", c = { rgb(150, 170, 190), NAVY, SILVER, FROST }, p = {}, desc = "A slab of the sea wall that held, with straps bolted on." },
	{ id = "bellringer_mace", name = "Bellringer", family = "mace", grade = 4, element = "holy", c = { rgb(210, 190, 130), DARK, GOLD, HOLY }, p = {}, desc = "Cast from a shelter's warning bell. It still rings when it lands." },
	-- assassin
	{ id = "second_shadow_daggers", name = "Second Shadow", family = "daggers", grade = 5, element = "void", c = { rgb(60, 50, 90), DARK, SILVER, VOID }, p = { len = 1.1 }, desc = "A pair. The left one always arrives a moment after the right." },
	{ id = "glass_thorn_rapier", name = "Glass Thorn", family = "rapier", grade = 4, element = "venom", c = { rgb(190, 240, 200), rgb(30, 60, 40), SILVER, VENOM }, p = { len = 3.2 }, desc = "A blade grown, not forged, in a garden Gate." },
	-- ranger
	{ id = "long_horizon_bow", name = "Long Horizon", family = "longbow", grade = 6, element = "wind", c = { rgb(226, 232, 236), rgb(50, 70, 90), GOLD, WIND }, p = { len = 5.4 }, desc = "Its Hunter says they aim at where the monster is going to be sorry." },
	{ id = "stormline_crossbow", name = "Stormline Crossbow", family = "crossbow", grade = 4, element = "lightning", c = { rgb(90, 96, 120), DARK, GOLD, BOLT }, p = {}, desc = "The string hums before rain." },
	-- mage
	{ id = "tidecaller_staff", name = "Tidecaller's Staff", family = "staff", grade = 5, element = "frost", c = { rgb(170, 200, 230), NAVY, SILVER, FROST }, p = { len = 5.2 }, desc = "Hold it near water and the water leans toward you." },
	{ id = "hollow_star_orb", name = "Hollow Star", family = "orb", grade = 6, element = "void", c = { rgb(40, 30, 70), DARK, GOLD, VOID }, p = { size = 0.9 }, desc = "A sphere of night with one point of light in it, very far away." },
	-- healer
	{ id = "morning_bell", name = "The Morning Bell", family = "bell", grade = 5, element = "holy", c = { rgb(250, 230, 170), rgb(70, 50, 40), GOLD, HOLY }, p = {}, desc = "Rung at every shelter door the day after a Dungeon Break." },
	{ id = "greenheart_rod", name = "Greenheart Rod", family = "rod", grade = 4, element = "earth", c = { rgb(120, 180, 110), rgb(60, 40, 30), GOLD, EARTH }, p = {}, desc = "It is still growing. There is a leaf on it most springs." },
}

-- THE ISLAND ARMS (Games/BitLeveling/IslandArcs): three from each island arc, one for every class
-- between them. No Gate, shelf or blueprint has them (unique): they are found in their own arc, or
-- made on the CRAFT tab from that island's own material.
More.ISLAND = {
	{ id = "queens_lattice_bow", arc = "saltwind", name = "The Queen's Lattice", family = "longbow", grade = 6, element = "wind", c = { rgb(170, 240, 222), rgb(70, 60, 44), GOLD, rgb(129, 233, 225) }, p = { len = 5.3 }, desc = "Limbs of green hive glass, strung with her own silk. It hums when something is about to move." },
	{ id = "glasswing_lancets", arc = "saltwind", name = "Glasswing Lancets", family = "daggers", grade = 6, element = "venom", c = { rgb(190, 246, 230), rgb(60, 48, 34), rgb(226, 158, 58), VENOM }, p = { len = 1.4 }, desc = "A pair of stings, still sharp. You can see your hand through the blades." },
	{ id = "last_ferry_bell", arc = "saltwind", name = "The Last Ferry Bell", family = "bell", grade = 6, element = "holy", c = { rgb(226, 178, 92), rgb(56, 84, 104), GOLD, rgb(150, 244, 232) }, p = {}, desc = "It called everyone off the pier at Saltwind. It still brings people back." },
	{ id = "cinder_drake_fang", arc = "jeju", name = "Cinder Drake's Fang", family = "greatsword", grade = 6, element = "fire", c = { rgb(236, 220, 200), rgb(60, 40, 40), GOLD, rgb(255, 130, 60) }, p = { len = 4.7, width = 0.8 }, desc = "One tooth, a door's length of it, with the mountain's heat still in the root." },
	{ id = "grandfathers_hand", arc = "jeju", name = "The Grandfather's Hand", family = "hammer", grade = 6, element = "earth", c = { rgb(112, 116, 122), rgb(64, 60, 62), rgb(255, 190, 110), EARTH }, p = {}, desc = "Black basalt on a pine haft. It is always a little warm, and it never lands twice in anger." },
	{ id = "crater_heart_orb", arc = "jeju", name = "Heart of the Crater", family = "orb", grade = 6, element = "fire", c = { rgb(255, 150, 70), rgb(60, 56, 70), rgb(200, 210, 220), rgb(255, 110, 50) }, p = { size = 0.95 }, desc = "A heartstone that chose to stay lit. Snow melts in a ring round it." },
}
for _, w in More.ISLAND do
	w.unique = true
	table.insert(More.LIST, w)
end

-- [weapon id] = { the buff's name, its kind, its own numbers? }  (Hunter/WeaponBuffs)
More.BUFFS = {
	queens_lattice_bow = { "Glass Ring", "mark" },
	glasswing_lancets = { "Second Sting", "echo", { chance = 0.3 } },
	last_ferry_bell = { "All Aboard", "lifesteal" },
	cinder_drake_fang = { "Splitting Ground", "finisher" },
	grandfathers_hand = { "Old Shelter", "ward" },
	crater_heart_orb = { "Slow Eruption", "nova", { every = 3 } },
	gatebreaker_claymore = { "Door Kicker", "execute", { below = 0.2 } },
	ashen_oath_katana = { "The Oath Kept", "finisher" },
	harbor_wall_shield = { "Held Line", "ward" },
	bellringer_mace = { "Ring Out", "nova", { every = 3 } },
	second_shadow_daggers = { "A Moment Late", "echo", { chance = 0.3 } },
	glass_thorn_rapier = { "Thorn Mark", "mark" },
	long_horizon_bow = { "Far Sight", "precision" },
	stormline_crossbow = { "Storm Line", "chain", { arcs = 3 } },
	tidecaller_staff = { "Rising Tide", "mana" },
	hollow_star_orb = { "Far Light", "crit" },
	morning_bell = { "First Light", "lifesteal" },
	greenheart_rod = { "Still Growing", "haste" },
}

return More
