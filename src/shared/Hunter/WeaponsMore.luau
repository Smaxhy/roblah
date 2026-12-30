--[[
	MORE NAMED WEAPONS (BitLeveling, ORIGINAL items): data only, read by Hunter/Weapons.luau.
	Twenty-four named weapons, four or so for each class (the last twelve are the owner's
	RaidKit arms: `kit` names their Blender design, Hunter/WeaponKit), every one in a family the class already holds and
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

local RIFT, NIGHT, MINT, LAVA, REDS, LION = rgb(64, 235, 255), rgb(176, 92, 255), rgb(90, 255, 180), rgb(255, 150, 40), rgb(255, 44, 72), rgb(70, 196, 255)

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
	-- THE TWELVE AWAKENED ARMS, from the owner's RaidKit sheets W1-W6, each with a Blender model of
	-- its own (kit = its design in Hunter/WeaponPack; its colours are the model's, c is for the UI)
	{ id = "rift_fangs", kit = "rift_fangs", name = "Rift Fangs", family = "daggers", grade = 6, element = "frost", c = { rgb(66, 68, 84), rgb(44, 41, 54), rgb(150, 156, 178), RIFT }, p = { len = 1.4 }, desc = "A pair cut from the edge of a closing Gate. The edges never finished closing." },
	{ id = "night_needle", kit = "night_needle", name = "Night Needle", family = "rapier", grade = 6, element = "void", c = { rgb(64, 56, 78), rgb(46, 41, 54), rgb(150, 134, 178), NIGHT }, p = { len = 3.1 }, desc = "The thorns grew round the hand of the first Hunter who held it, and then stopped, satisfied." },
	{ id = "dawnbloom", kit = "dawnbloom", name = "Dawnbloom", family = "scepter", grade = 6, element = "wind", c = { rgb(240, 234, 238), rgb(92, 176, 146), rgb(244, 190, 88), MINT }, p = { gem = true }, desc = "It opens at first light, wherever you are, even underground." },
	{ id = "seraph_book", kit = "seraph", name = "Seraph", family = "mirror", grade = 6, element = "holy", c = { rgb(226, 216, 208), rgb(222, 238, 222), rgb(244, 190, 92), MINT }, p = {}, desc = "A winged book that reads you back. It has never once skipped a page." },
	{ id = "orbit_staff", kit = "orbit", name = "Orbit", family = "staff", grade = 6, element = "void", c = { rgb(232, 216, 196), rgb(62, 48, 104), rgb(232, 216, 196), rgb(186, 134, 255) }, p = { len = 5.6 }, desc = "The star at its head was caught, not made. The broken ring is what it broke out of." },
	{ id = "eclipse_orb", kit = "eclipse", name = "Eclipse", family = "orb", grade = 6, element = "void", c = { rgb(206, 202, 214), rgb(40, 32, 52), rgb(206, 202, 214), NIGHT }, p = { size = 0.9 }, desc = "Two hoops keep it where it is. Nobody has tried it with one." },
	{ id = "kiln", kit = "kiln", name = "Kiln", family = "greatsword", grade = 6, element = "fire", c = { rgb(62, 63, 74), rgb(46, 44, 54), rgb(238, 188, 98), LAVA }, p = { len = 4.5, width = 1 }, desc = "The forge that made it was poured into the slot when the work was done. It is still lit." },
	{ id = "sunder", kit = "sunder", name = "Sunder", family = "katana", grade = 6, element = "fire", c = { rgb(206, 210, 224), rgb(240, 228, 210), rgb(232, 184, 106), rgb(236, 24, 48) }, p = { len = 3.2 }, desc = "The red line down the blade is the cut it has not made yet." },
	{ id = "bastion", kit = "bastion", name = "Bastion", family = "towershield", grade = 6, element = "frost", c = { rgb(56, 74, 136), rgb(48, 58, 104), rgb(246, 192, 92), LION }, p = {}, desc = "A lion for a door and a hammer for an answer." },
	{ id = "iron_vow", kit = "iron_vow", name = "Iron Vow", family = "hammer", grade = 6, element = "holy", c = { rgb(74, 72, 88), rgb(56, 48, 54), rgb(232, 178, 92), rgb(255, 206, 96) }, p = {}, desc = "A small cathedral on a long haft. The windows are lit from inside, and somebody is always in." },
	{ id = "aegis", kit = "aegis", name = "Aegis", family = "gauntlets", grade = 6, element = "frost", c = { rgb(52, 92, 226), rgb(48, 46, 60), rgb(204, 200, 210), rgb(96, 206, 255) }, p = { big = true }, desc = "Two closed fists the size of a front door, and about as easy to argue with." },
	{ id = "redline_bow", kit = "redline", name = "Redline", family = "longbow", grade = 6, element = "fire", c = { rgb(60, 56, 72), rgb(54, 48, 68), rgb(186, 180, 186), REDS }, p = { len = 5.2 }, desc = "The string is a line of light. Pull it past the mark and it starts to hum your pulse." },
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
-- (Kettlehorn's: one for each class; Games/BitLeveling/KettlehornArc)
local GLASS, COPPER = rgb(54, 48, 60), rgb(190, 108, 62) -- art: black glass, copper that lay in the sea
for _, w in {
	{ id = "long_beat", arc = "kettlehorn", name = "The Long Beat", family = "warhammer", grade = 6, element = "fire", c = { rgb(196, 158, 122), rgb(72, 46, 38), COPPER, rgb(255, 138, 52) }, p = {}, desc = "What was left of the last drummer's drum, on his own beater. Hit slowly. It knows the rest." },
	{ id = "pane_captains_glaive", arc = "kettlehorn", name = "The Pane Captain's Glaive", family = "glaive", grade = 6, element = "fire", c = { GLASS, rgb(60, 40, 40), COPPER, rgb(255, 138, 52) }, p = {}, desc = "One window of a drowned hall, broken into a blade. Somebody left the light on in there." },
	{ id = "lowharbor_hooks", arc = "kettlehorn", name = "The Lowharbor Hooks", family = "sickles", grade = 6, element = "fire", c = { GLASS, rgb(72, 46, 38), COPPER, rgb(255, 120, 44) }, p = {}, desc = "Two boat hooks the sea grew glass on. The long one brings it to you. The short one keeps it." },
	{ id = "eel_spine_bow", arc = "kettlehorn", name = "Eelspine", family = "longbow", grade = 6, element = "fire", c = { rgb(214, 196, 172), rgb(72, 46, 38), COPPER, rgb(255, 138, 52) }, p = { len = 5.4 }, desc = "The backbone of something that swam in the lava. Bend it, and what ran through it runs again." },
	{ id = "last_breath", arc = "kettlehorn", name = "Last Breath", family = "warfan", grade = 6, element = "fire", c = { rgb(196, 158, 122), rgb(72, 46, 38), COPPER, rgb(255, 138, 52) }, p = {}, desc = "A pair of bellows somebody made a fan of. There is one breath left in it. There always is." },
	{ id = "last_lamp", arc = "kettlehorn", name = "The Last Lamp of Lowharbor", family = "thurible", grade = 6, element = "holy", c = { rgb(150, 214, 200), rgb(72, 46, 38), COPPER, rgb(255, 190, 110) }, p = {}, desc = "It burned at the gate of a town under the sea for three hundred years. Carry it up. It likes people." },
} do
	table.insert(More.ISLAND, w)
end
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
	long_beat = { "One, Two, Three, Four", "nova", { every = 4 } },
	pane_captains_glaive = { "Held Window", "ward" },
	lowharbor_hooks = { "Come Here", "mark" },
	eel_spine_bow = { "Out of the River", "chain", { arcs = 3 } },
	last_breath = { "Breathe Out", "finisher" },
	last_lamp = { "Somebody's Home", "lifesteal" },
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
	rift_fangs = { "Second Bite", "echo", { chance = 0.3 } },
	night_needle = { "Pinprick", "mark" },
	dawnbloom = { "Full Bloom", "lifesteal" },
	seraph_book = { "Open Page", "ward" },
	orbit_staff = { "Slow Turn", "mana" },
	eclipse_orb = { "Totality", "crit" },
	kiln = { "White Heat", "finisher" },
	sunder = { "Clean Line", "execute", { below = 0.2 } },
	bastion = { "Shut the Gate", "ward" },
	iron_vow = { "Bell Tower", "nova", { every = 3 } },
	aegis = { "Knock", "nova", { every = 3 } },
	redline_bow = { "Past the Mark", "precision" },
}

-- what a fallen Monarch leaves behind: one for each of the four and each class (Hunter/Invasion/Regalia)
local Regalia = require(script.Parent:WaitForChild("Invasion"):WaitForChild("Regalia")) :: any
for _, w in Regalia.WEAPONS do
	table.insert(More.LIST, w)
end
for id, b in Regalia.BUFFS do
	More.BUFFS[id] = b
end
-- and what the Measure's bosses leave, one for each class (Hunter/Measure/Arms)
local Arms = require(script.Parent:WaitForChild("Measure"):WaitForChild("Arms")) :: any
for _, w in Arms.WEAPONS do
	table.insert(More.LIST, w)
end
for id, b in Arms.BUFFS do
	More.BUFFS[id] = b
end

return More
