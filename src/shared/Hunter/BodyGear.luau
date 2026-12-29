--[[
	BODY GEAR (BitLeveling, ORIGINAL items): what's strapped on over the clothes. Five gear slots on
	top of the thirteen of Hunter/Wearables, each a modelled piece on the body (tools/blender/garb/
	p_rig.py, drawn through Hunter/Accessories):

		shoulders  a pair of pads        arms   a band on the upper arm     chest  a strapped rig
		legs       a strap on the thigh  aura   what floats behind you (A and S only)

	Data and sums only. Hunter/Wearables makes the items, the drops, the shop and the gear page from
	it; Hunter/Accessories makes what's drawn.

	WHAT THEY GIVE. LIMITS is the most that everything worn in these slots may add together, set
	bonuses too, E to S. A piece gives its slot's share of the stat points (its set's main stat, and
	its second), and a fifth of one more line. A set gives the last third of the points and 0.4 of its
	own line: a little at 2 pieces, the rest at 4. So a whole set comes to about two lines filled, and
	no mix of pieces can pass a limit (tests/body_gear_check tries every one).
	Every number goes in a key the game already reads (wear, live, mana, manaRegen, toughness), where
	Hunter/Scaling adds it to its group: nothing here multiplies damage.
]]
local BodyGear = {}

BodyGear.SLOTS = {
	{ id = "shoulders", kind = "shoulders", name = "Shoulders", icon = "slot.shoulders" },
	{ id = "arms", kind = "arms", name = "Arms", icon = "slot.arms" },
	{ id = "chest", kind = "chest", name = "Chest rig", icon = "slot.chest" },
	{ id = "legs", kind = "legs", name = "Legs", icon = "slot.legs" },
	{ id = "aura", kind = "aura", name = "Aura", icon = "slot.aura" },
}
-- the place on the body each is drawn at (Hunter/Accessories SPOTS)
BodyGear.SPOT = { shoulders = "pads", arms = "band", chest = "rig", legs = "thigh", aura = "aura" }
BodyGear.SLOT_LINE = { shoulders = "Worn on both shoulders.", arms = "Worn on the upper arm.", chest = "Strapped over the chest.", legs = "Strapped to the thigh.", aura = "Floats behind you." }

BodyGear.LIMITS = {
	stats = { 6, 10, 16, 24, 34, 46 }, -- (every stat together; no more than ONE_STAT of it in one)
	dmg = { 0.01, 0.02, 0.03, 0.04, 0.06, 0.08 }, skill = { 0.01, 0.02, 0.03, 0.04, 0.06, 0.08 },
	crit = { 0.01, 0.01, 0.015, 0.02, 0.03, 0.04 }, critMult = { 0, 0, 0.03, 0.05, 0.08, 0.1 },
	hp = { 0.02, 0.03, 0.04, 0.06, 0.08, 0.1 }, heal = { 0.02, 0.03, 0.04, 0.06, 0.08, 0.1 },
	haste = { 0, 0.01, 0.015, 0.02, 0.03, 0.04 }, cool = { 0, 0.01, 0.015, 0.02, 0.03, 0.04 }, speed = { 0, 0.01, 0.015, 0.02, 0.03, 0.04 },
	guard = { 0.02, 0.03, 0.04, 0.05, 0.06, 0.08 }, -- (less damage taken)
	regen = { 0.03, 0.05, 0.07, 0.09, 0.12, 0.15 }, mana = { 5, 8, 12, 18, 26, 40 },
	fortune = { 0.01, 0.02, 0.03, 0.04, 0.05, 0.06 },
	reflect = { 0, 0, 0, 0.02, 0.04, 0.05 }, execute = { 0, 0, 0.03, 0.04, 0.06, 0.08 }, -- (sets only)
}
BodyGear.ONE_STAT = 0.6
BodyGear.PIECE_SHARE, BodyGear.SET_SHARE, BodyGear.FIRST = 0.2, 0.4, 0.3 -- (a piece's line; a set's; how much of that at 2 pieces)
-- the stat points of a piece by slot, E..S: { the main stat, the second }
local POINTS = {
	shoulders = { { 1, 0 }, { 1, 1 }, { 2, 1 }, { 2, 2 }, { 3, 2 }, { 4, 3 } },
	arms = { { 1, 0 }, { 1, 0 }, { 1, 1 }, { 2, 2 }, { 2, 2 }, { 3, 2 } },
	chest = { { 1, 0 }, { 1, 1 }, { 2, 1 }, { 3, 1 }, { 3, 2 }, { 4, 2 } },
	legs = { { 0, 1 }, { 1, 0 }, { 1, 1 }, { 2, 2 }, { 2, 2 }, { 3, 3 } },
	aura = { { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 3, 1 }, { 4, 2 } },
}
-- and of a set: at 2 pieces, at 4
local SET_POINTS = { { { 0, 1 }, { 0, 1 } }, { { 1, 0 }, { 1, 2 } }, { { 1, 0 }, { 2, 3 } }, { { 2, 0 }, { 3, 3 } }, { { 2, 1 }, { 5, 4 } }, { { 3, 2 }, { 6, 5 } } }

local STAT = { str = "strength", agi = "agility", int = "intelligence", vit = "vitality", mp = "willpower", lck = "luck" }
BodyGear.STAT = STAT
-- one line of a bonus, `share` of its limit
local function line(out: any, key: string, grade: number, share: number)
	local n = BodyGear.LIMITS[key][grade] * share
	if n <= 0 then
		return
	end
	if key == "mana" then
		out.mana = (out.mana or 0) + math.max(1, math.floor(n + 0.001))
	elseif key == "regen" then
		out.manaRegen = (out.manaRegen or 0) + math.floor(n * 1000 + 0.001) / 1000
	elseif key == "guard" then
		out.toughness = (out.toughness or 1) * (1 - math.floor(n * 1000 + 0.001) / 1000)
	else
		out.live = out.live or {}
		out.live[key] = (out.live[key] or 0) + math.floor(n * 1000 + 0.001) / 1000
	end
end
local function points(out: any, two: { string }, p: { number })
	for i, k in two do
		if p[i] > 0 then
			out.wear = out.wear or {}
			out.wear[STAT[k]] = (out.wear[STAT[k]] or 0) + p[i]
		end
	end
end
-- what a piece gives (as a set's tier is written: Hunter/Wearables norm)
function BodyGear.give(slot: string, grade: number, two: { string }, key: string): any
	local out: any = {}
	points(out, two, POINTS[slot][grade])
	line(out, key, grade, BodyGear.PIECE_SHARE)
	return out
end
function BodyGear.tiers(grade: number, two: { string }, key: string, extra: any?): any
	local a, b: any = {}, {}
	points(a, two, SET_POINTS[grade][1])
	points(b, two, SET_POINTS[grade][2])
	local s = BodyGear.SET_SHARE
	line(a, key, grade, s * BodyGear.FIRST)
	line(b, key, grade, s * (1 - BodyGear.FIRST))
	for k, v in extra or {} do
		if k == "resistLive" then
			b.resistLive = v
		else
			b.live = b.live or {}
			b.live[k] = (b.live[k] or 0) + v
		end
	end
	return { [2] = a, [4] = b }
end

-- ── the sets ──
-- { id, name, what it's for, grade, rarity, class, { main stat, second }, its line, colour, glow, line of text,
--   themes (the Gates whose chests hold it), extra?, pieces { slot, name, model, its line, text } }
BodyGear.SETS = {
	{ "yard_crew", "Dockyard Straps", "Hits a little harder and stands a little longer.", 1, "common", "any", { "str", "vit" }, "hp", { 196, 122, 58 }, { 255, 206, 110 }, "Lifting gear from a crystal yard, patched and handed down.", { "mine", "cavern" }, nil, {
		{ "shoulders", "Dockyard Shoulder Pads", "pad_plate", "guard", "They were made for carrying beams." },
		{ "arms", "Dockyard Arm Strap", "band_strap", "dmg", "Buckled tight so a sleeve can't catch." },
		{ "chest", "Dockyard Harness", "rig_harness", "hp", "Two pouches and a ring for the crane hook." },
		{ "legs", "Dockyard Tool Holster", "thigh_holster", "hp", "It held a drill once." },
	} },
	{ "paper_charm", "Paper Charm Bundle", "More MP for a first spell or two.", 1, "common", "any", { "int", "mp" }, "mana", { 236, 214, 170 }, { 226, 70, 60 }, "Folded charms sold by the shrine steps, three for the price of two.", { "manor", "graveyard" }, nil, {
		{ "shoulders", "Paper Charm Shawl", "pad_cloth", "regen", "A short shawl with a charm in the clasp." },
		{ "arms", "Paper Charm Beads", "band_beads", "mana", "Three rows, one wish each." },
		{ "chest", "Paper Charm Scroll Strap", "rig_scrolls", "mana", "Three blank scrolls. Nobody has to know." },
		{ "legs", "Paper Charm Leg Wrap", "thigh_wrap", "regen", "Warm, and it smells of incense." },
	} },
	{ "alley_runner", "Alley Runner Straps", "Faster feet and a longer dash.", 2, "uncommon", "any", { "agi", "lck" }, "speed", { 70, 180, 160 }, { 170, 255, 214 }, "For couriers who know every back lane in the district.", { "ruin", "bamboo" }, nil, {
		{ "shoulders", "Alley Runner Shoulder Wrap", "pad_cloth", "speed", "It never flaps, however fast you go." },
		{ "arms", "Alley Runner Scarf", "band_scarf", "speed", "Tied on the arm that points the way." },
		{ "chest", "Alley Runner Parcel Rig", "rig_bandolier", "haste", "Six small parcels, all of them urgent." },
		{ "legs", "Alley Runner Pouches", "thigh_pouches", "fortune", "Tips go in the left one." },
	} },
	{ "candle_ward", "Candle Ward Vestments", "Heals a little stronger.", 2, "uncommon", "healer", { "mp", "vit" }, "heal", { 250, 236, 206 }, { 255, 190, 92 }, "Worn by the night ward, where one candle is always kept lit.", { "crypt", "lichtower" }, nil, {
		{ "shoulders", "Candle Ward Mantle", "pad_leaf", "hp", "Stiff white leaves with a flame at the top." },
		{ "arms", "Candle Ward Armlet", "band_coil", "heal", "It is warm where it touches you." },
		{ "chest", "Candle Ward Chest Straps", "rig_cross", "heal", "Bandages on the left, more bandages on the right." },
		{ "legs", "Candle Ward Vials", "thigh_vials", "mana", "Three doses. Count them twice." },
	} },
	{ "ring_brawler", "Ring Brawler's Kit", "More damage with a weapon in your hand.", 3, "rare", "fighter", { "str", "agi" }, "dmg", { 190, 46, 44 }, { 255, 196, 86 }, "From the cellar rings, where the bell is a frying pan.", { "bastion", "forge" }, { execute = 0.03 }, {
		{ "shoulders", "Ring Brawler's Spiked Pads", "pad_spike", "dmg", "House rules say one spike. These have three." },
		{ "arms", "Ring Brawler's Arm Plate", "band_plate", "dmg", "Dented in the shape of somebody's chin." },
		{ "chest", "Ring Brawler's Title Strap", "rig_harness", "hp", "Won, lost and won back." },
		{ "legs", "Ring Brawler's Thigh Wrap", "thigh_wrap", "crit", "Tape over tape over tape." },
	} },
	{ "glassreader", "Glassreader's Kit", "Stronger skills and the MP to use them.", 3, "rare", "mage", { "int", "mp" }, "skill", { 70, 88, 178 }, { 138, 214, 255 }, "Readers of glass slates carry their whole desk with them.", { "library", "mirror" }, { cool = 0.004 }, {
		{ "shoulders", "Glassreader's Crystal Pads", "pad_crystal", "mana", "The crystals hum when a page is turned." },
		{ "arms", "Glassreader's Coil", "band_coil", "skill", "It winds itself up overnight." },
		{ "chest", "Glassreader's Slate Rig", "rig_scrolls", "skill", "Three slates, in case two are wrong." },
		{ "legs", "Glassreader's Ink Vials", "thigh_vials", "regen", "Blue, dark blue, and the one you don't open." },
	} },
	{ "hedge_ranger", "Hedge Ranger's Kit", "Better crits from far away.", 3, "rare", "ranger", { "agi", "str" }, "crit", { 94, 128, 62 }, { 222, 236, 120 }, "Leaf, bark and patience.", { "grove", "jungle", "thornmaze", "roots" }, { execute = 0.03 }, {
		{ "shoulders", "Hedge Ranger's Leaf Pads", "pad_leaf", "crit", "They turn brown in autumn." },
		{ "arms", "Hedge Ranger's Arm Strap", "band_strap", "dmg", "Keeps the string off the sleeve." },
		{ "chest", "Hedge Ranger's Bandolier", "rig_bandolier", "crit", "Six arrowheads, six kinds of trouble." },
		{ "legs", "Hedge Ranger's Forage Pouches", "thigh_pouches", "speed", "Mostly acorns." },
	} },
	{ "long_watch", "Long Watch Plates", "Less damage taken, more Health.", 4, "rare", "tanker", { "vit", "str" }, "guard", { 92, 112, 140 }, { 255, 206, 104 }, "Issued to those who hold the gate until morning.", { "citadel", "bastion", "throne" }, { reflect = 0.02 }, {
		{ "shoulders", "Long Watch Shield Pads", "pad_round", "guard", "Small shields for when the big one is busy." },
		{ "arms", "Long Watch Arm Plate", "band_plate", "hp", "Scratched with a tally of quiet nights. There are four." },
		{ "chest", "Long Watch Breast Guard", "rig_guard", "guard", "Two plates and a ridge that turns a point aside." },
		{ "legs", "Long Watch Thigh Plates", "thigh_plate", "hp", "They click when you kneel." },
	} },
	{ "night_courier", "Night Courier's Kit", "Quick blows, quick feet, sharp crits.", 4, "rare", "assassin", { "agi", "lck" }, "haste", { 44, 42, 58 }, { 232, 82, 122 }, "Nobody sees the letter arrive.", { "crypt", "rift", "manor" }, { execute = 0.04 }, {
		{ "shoulders", "Night Courier's Half Shawl", "pad_cloth", "speed", "Black, with one rose-red stone." },
		{ "arms", "Night Courier's Arm Scarf", "band_scarf", "crit", "The ends are weighted. Slightly." },
		{ "chest", "Night Courier's Knife Rig", "rig_knives", "critMult", "Six handles, none of them loose." },
		{ "legs", "Night Courier's Thigh Knives", "thigh_knives", "haste", "For when the first six are out." },
	} },
	{ "field_medic", "Field Medic's Kit", "Stronger heals, and MP that comes back sooner.", 4, "rare", "healer", { "mp", "vit" }, "heal", { 226, 78, 74 }, { 130, 236, 190 }, "Red and white, so they can find you through smoke.", { "hive", "nest", "bog", "slime" }, { cool = 0.006 }, {
		{ "shoulders", "Field Medic's Round Pads", "pad_round", "hp", "People grab them when they fall. That's fine." },
		{ "arms", "Field Medic's Arm Band", "band_strap", "heal", "Everyone knows what it means." },
		{ "chest", "Field Medic's Chest Kit", "rig_cross", "heal", "Everything has its place, even in the dark." },
		{ "legs", "Field Medic's Tonic Strap", "thigh_vials", "regen", "Green for them. Also green for you." },
	} },
	{ "red_banner", "Red Banner Warplates", "The most weapon damage of the A-rank sets.", 5, "epic", "fighter", { "str", "vit" }, "dmg", { 172, 34, 40 }, { 255, 150, 70 }, "Every plate is cut from a door somebody said couldn't be opened.", { "lair", "caldera", "forge" }, { execute = 0.06 }, {
		{ "shoulders", "Red Banner War Pads", "pad_plate", "dmg", "Three plates each. The third is for the next war." },
		{ "arms", "Red Banner Arm Guard", "band_plate", "critMult", "It has the banner's arrow on it, pointing forward." },
		{ "chest", "Red Banner Heart Guard", "rig_guard", "hp", "The ridge is a real spearhead." },
		{ "legs", "Red Banner Thigh Plates", "thigh_plate", "haste", "Heavy enough that running feels like charging." },
		{ "aura", "Red Banner Sword Fan", "aura_swords", "dmg", "Four blades of light that remember being held." },
	} },
	{ "tidecaller", "Tidecaller's Regalia", "The most skill damage of the A-rank sets.", 5, "epic", "mage", { "int", "mp" }, "skill", { 32, 108, 148 }, { 128, 240, 236 }, "The sea leaned in to listen, and stayed.", { "drowned", "ice", "crevasse" }, { cool = 0.006 }, {
		{ "shoulders", "Tidecaller's Coral Pads", "pad_crystal", "mana", "Still growing, very slowly." },
		{ "arms", "Tidecaller's Coil", "band_coil", "skill", "A wave that wound itself round your arm." },
		{ "chest", "Tidecaller's Deep Core", "rig_core", "skill", "Put your ear to it: gulls." },
		{ "legs", "Tidecaller's Brine Vials", "thigh_vials", "regen", "High tide, low tide, and one in between." },
		{ "aura", "Tidecaller's Moons", "aura_orbit", "critMult", "Three small moons. The water does as they say." },
	} },
	{ "gale_step", "Gale Step Harness", "The longest dash and the quickest feet at A rank.", 5, "epic", "any", { "agi", "lck" }, "speed", { 222, 236, 240 }, { 120, 226, 170 }, "Worn by people who take the stairs four at a time, going down, outside.", { "skyisle", "stormpeak", "roost", "ridge" }, { dodge = 1 }, {
		{ "shoulders", "Gale Step Feather Pads", "pad_leaf", "speed", "They lift a little before you do." },
		{ "arms", "Gale Step Wing Band", "band_wing", "haste", "One small wing. It pulls to the left." },
		{ "chest", "Gale Step Light Rig", "rig_harness", "speed", "Lighter than the shirt under it." },
		{ "legs", "Gale Step Strider Straps", "thigh_wrap", "crit", "Wound eight times, for luck." },
		{ "aura", "Gale Step Wings", "aura_wings", "haste", "Not for flying. For landing first." },
	} },
	{ "iron_choir", "Iron Choir Plates", "Less damage taken, and some of it goes back.", 5, "epic", "tanker", { "vit", "mp" }, "guard", { 128, 134, 146 }, { 180, 206, 255 }, "Struck together, the plates sound one low note. The front line sings it.", { "tomb", "throne", "obsidian" }, { reflect = 0.04 }, {
		{ "shoulders", "Iron Choir Bell Pads", "pad_round", "guard", "They ring when they're hit. That's the song." },
		{ "arms", "Iron Choir Arm Guard", "band_plate", "hp", "The verses are written on the inside." },
		{ "chest", "Iron Choir Organ Plate", "rig_guard", "guard", "It hums against your ribs." },
		{ "legs", "Iron Choir Kneelers", "thigh_plate", "hp", "Kneel once, then never again." },
		{ "aura", "Iron Choir Standing Shields", "aura_plates", "regen", "Four shields that hold themselves." },
	} },
	{ "sunforge", "Sunforge Warharness", "The hardest crits in the game's body gear, for Strength.", 6, "legendary", "fighter", { "str", "agi" }, "critMult", { 216, 128, 32 }, { 255, 226, 120 }, "Beaten out at noon, on an anvil that was looking up.", { "caldera", "lavatube", "forge" }, { execute = 0.08 }, {
		{ "shoulders", "Sunforge Crown Pads", "pad_spike", "dmg", "The points stay hot all night." },
		{ "arms", "Sunforge Band", "band_plate", "dmg", "It left a mark shaped like a sunrise." },
		{ "chest", "Sunforge Heart", "rig_core", "critMult", "It beats faster than yours. Yours catches up." },
		{ "legs", "Sunforge Thigh Plates", "thigh_plate", "hp", "Gold over iron over stubbornness." },
		{ "aura", "Sunforge Halo", "aura_halo", "crit", "Noon, following you around." },
	} },
	{ "ninth_sky", "Regalia of the Ninth Sky", "Stronger skills that come back sooner.", 6, "legendary", "mage", { "int", "mp" }, "cool", { 88, 58, 158 }, { 206, 160, 255 }, "There are eight skies on the charts. This was left on the doorstep.", { "celestial", "starfall", "library" }, nil, {
		{ "shoulders", "Ninth Sky Crystal Pads", "pad_crystal", "skill", "Each point is a star that isn't on the charts." },
		{ "arms", "Ninth Sky Prayer Beads", "band_beads", "mana", "Fifty-four planets, all in order." },
		{ "chest", "Ninth Sky Core", "rig_core", "skill", "Dark until you mean it." },
		{ "legs", "Ninth Sky Vials", "thigh_vials", "regen", "Bottled dusk. Shake first." },
		{ "aura", "Ninth Sky Shards", "aura_shards", "skill", "Six pieces of a sky that fell very politely." },
	} },
	{ "quiet_moon", "Quiet Moon Rig", "The surest crits, for blades and bows.", 6, "legendary", "assassin", { "agi", "str" }, "crit", { 48, 54, 84 }, { 206, 222, 255 }, "Moonlight makes no sound either.", { "rift", "mirror", "manor" }, { execute = 0.08 }, {
		{ "shoulders", "Quiet Moon Shawl", "pad_cloth", "critMult", "It folds where the light would have been." },
		{ "arms", "Quiet Moon Scarf", "band_scarf", "crit", "It moves a moment after you do." },
		{ "chest", "Quiet Moon Knife Rig", "rig_knives", "dmg", "The seventh knife is the moon." },
		{ "legs", "Quiet Moon Thigh Blades", "thigh_knives", "haste", "Drawn before you decided to." },
		{ "aura", "Quiet Moon Ring", "aura_orbit", "critMult", "It wanes when you hold your breath." },
	} },
	{ "white_harbour", "White Harbour Vestments", "The strongest heals, and MP to keep going.", 6, "legendary", "healer", { "mp", "vit" }, "heal", { 246, 246, 240 }, { 120, 226, 206 }, "Any storm, any hour, the lamp at the end of the pier is lit.", { "skyisle", "celestial", "drowned" }, { cool = 0.008 }, {
		{ "shoulders", "White Harbour Wing Pads", "pad_leaf", "guard", "Gull feathers, given freely." },
		{ "arms", "White Harbour Wing Band", "band_wing", "heal", "It points toward whoever needs you." },
		{ "chest", "White Harbour Lamp Rig", "rig_cross", "heal", "The lamp has never gone out. You've checked." },
		{ "legs", "White Harbour Tonics", "thigh_vials", "regen", "Sea salt, honey, and something that glows." },
		{ "aura", "White Harbour Bloom", "aura_petals", "regen", "It opens when somebody stands back up." },
	} },
	{ "world_pillar", "World Pillar Plates", "The least damage taken of any set, and the most Health.", 6, "legendary", "tanker", { "vit", "str" }, "guard", { 74, 92, 88 }, { 255, 190, 84 }, "The old maps have four pillars. You're wearing part of the fifth.", { "citadel", "obsidian", "tomb" }, { reflect = 0.05 }, {
		{ "shoulders", "World Pillar Capstones", "pad_round", "guard", "They weigh what a promise weighs." },
		{ "arms", "World Pillar Bracket", "band_plate", "hp", "Built to hold up a sky." },
		{ "chest", "World Pillar Keystone", "rig_guard", "guard", "Take it out and everything leans." },
		{ "legs", "World Pillar Footings", "thigh_plate", "hp", "The ground asks before it moves." },
		{ "aura", "World Pillar Walls", "aura_plates", "hp", "Four walls. You are the house." },
	} },
	{ "ninth_coin", "Lucky Ninth Coin Set", "More won from every crystal, and lucky crits.", 6, "epic", "any", { "lck", "agi" }, "fortune", { 212, 168, 62 }, { 120, 236, 150 }, "Eight coins were spent. The ninth keeps coming back.", { "mine", "grove", "celestial" }, { dodge = 1 }, {
		{ "shoulders", "Ninth Coin Fur Collar", "pad_fur", "fortune", "The cat it's from is fine. The cat is rich." },
		{ "arms", "Ninth Coin Beads", "band_beads", "crit", "Worry them. They like it." },
		{ "chest", "Ninth Coin Pocket Rig", "rig_bandolier", "fortune", "Six pockets, and always one more coin." },
		{ "legs", "Ninth Coin Purse Strap", "thigh_pouches", "fortune", "It jingles. Let it." },
		{ "aura", "Ninth Coin Halo", "aura_halo", "crit", "It turns up heads." },
	} },
}

-- what the Gates give of it (Hunter/WearablesGate BODY): the same rows, each piece with a model of its own
for _, s in (require(script.Parent:WaitForChild("WearablesGate")) :: any).BODY do
	table.insert(BodyGear.SETS, s)
end
-- what a fallen Monarch leaves behind (Hunter/Invasion/Regalia): a set for each of the four and each class. Each
-- has the numbers of one of the sets above (twin), and comes from nowhere else (from)
for _, s in (require(script.Parent:WaitForChild("Invasion"):WaitForChild("Regalia")) :: any).sets(BodyGear.SETS) do
	table.insert(BodyGear.SETS, s)
end

function BodyGear.slug(name: string): string
	local s = string.gsub(string.lower(string.gsub(name, "'", "")), "[^%w]+", "_")
	return (string.gsub(string.gsub(s, "^_+", ""), "_+$", ""))
end

-- every piece: { id, name, slot, spot, model, grade, set, color, glow, desc }
BodyGear.list = {} :: { any }
BodyGear.byId = {} :: { [string]: any }
for _, s in BodyGear.SETS do
	for _, p in s[14] do
		local e = {
			id = "wr_" .. (p[6] or BodyGear.slug(p[2])), name = p[2], slot = p[1], spot = BodyGear.SPOT[p[1]], model = p[3], line = p[4], desc = p[5],
			grade = s[4], rarity = s[5], class = s[6], set = s[1], two = s[7], color = s[9], glow = s[10],
			only = s.from, lord = s.lord, twin = s.twin,
		}
		-- (its own model, in WearablesGate's LOOKS)
		e.look = if string.sub(e.model, 1, 2) == "x_" then "acc_" .. e.model else "acc_" .. string.sub(e.id, 4)
		table.insert(BodyGear.list, e)
		BodyGear.byId[e.id] = e
	end
end

return BodyGear
