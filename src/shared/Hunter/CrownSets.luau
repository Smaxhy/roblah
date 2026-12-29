--[[
	THE MONARCHS' OUTFITS: one for each id in Hunter/Crowns, a rank above the S sets. Pure data.

	Each has a crown, an armour and a back piece of its own (the options "mon_<id>" of HEADWEAR, ARMOR and
	BACK), in the Monarch's own colours, over clothes from the wardrobe (look). They go on by themselves
	when a Hunter is crowned (server/HunterLive/CrownWear); the life's own look is never touched, so
	taking the crown off gives back exactly what they wore.

		CrownSets.rows[id] = { id, cls, short, title, name, desc, look, head, armor, back, helm? }
		CrownSets.order                  their ids, by class
		CrownSets.of(class) -> { row }   those of a class
	Hunter/Looks adds them to its lists (Looks.crowned puts one over a look), Hunter/GarbSets their
	recipes, Hunter/Unlocks who owns them. The recipes are GarbSets': { piece, paints, side = ? }.
]]

local CrownSets = { rows = {}, order = {} }

type Paint = { plate: string, deep: string, trim: string, metal: string, glow: string, cloth: string, lining: string, fur: string?, bone: string? }

-- a piece's colours: hard plates (a_, g_) in the Monarch's metal, cloth (w_, b_) in their cloth, the
-- shaped pieces (s_, l_, h_, k_) in all of them
local function paints(piece: string, c: Paint): { [string]: string }
	local head = string.sub(piece, 1, 2)
	local out = {
		main = c.cloth, second = c.deep .. "~m", trim = c.trim .. "~m", metal = c.metal .. "~m", armor = c.plate .. "~m", leather = "darkhide",
		glow = c.glow .. "~g", fur = c.fur or c.lining, bone = c.bone or "#e4d9bf", wood = "#6a4630", paper = "#f0e8da", dark = c.deep, white = "white",
		deep = c.deep, cloth = c.cloth, lining = c.lining, plate = c.plate .. "~m", gem = c.glow .. "~g",
	}
	if head == "a_" or head == "g_" then
		out.main = c.plate .. "~m"
	elseif head == "w_" then
		out.trim, out.glow = c.trim, c.glow .. "~g"
	end
	return out
end

-- "a_ornate a_sh_winged:L ...": the pieces, each in the Monarch's colours (":L", ":R": on one side)
local function wear(c: Paint, list: string): { any }
	local out = {}
	for word in string.gmatch(list, "%S+") do
		local piece, side = string.match(word, "^([%w_]+):?([LR]?)$")
		table.insert(out, { piece, paints(piece :: string, c), side = if side ~= "" then side else nil })
	end
	return out
end

local function monarch(cls: string, id: string, short: string, title: string, desc: string, c: Paint, look: any, o: { head: string, armor: string, back: string, helm: boolean? })
	local own = "mon_" .. id
	look.headwear, look.armor, look.back, look.gear = own, own, own, "none"
	look.extra = look.extra or "none"
	CrownSets.rows[id] = {
		id = id, cls = cls, short = short, title = title, name = short .. " Monarch", desc = desc, look = look, paint = c, helm = o.helm,
		head = wear(c, o.head), armor = wear(c, o.armor), back = wear(c, o.back),
	}
	table.insert(CrownSets.order, id)
end

-- ── fighter ──────────────────────────────────────────────────────────────────
monarch("fighter", "blade_master", "Edge", "Monarch of the Thousand Edges", "Silver plate over midnight cloth, and a wheel of swords that never comes down.",
	{ plate = "#c9d4e8", deep = "#26345c", trim = "#eef3ff", metal = "#dfe7f6", glow = "#9cc2ff", cloth = "#1c2646", lining = "#4a62a0" },
	{ top = "war_coat", topColor = "midnight", trim = "silver", bottom = "hakama", bottomColor = "midnight", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "silver", backColor = "navy" },
	{ head = "h_mon_edge", back = "s_mon_edge w_cape_torn w_cape_collar",
		armor = "a_gorget s_front_edge a_sh_winged a_sh_rune a_bracer_plate a_belt_ornate w_sash_tail a_tasset_plate a_greave_plate a_leg_rune" })
monarch("fighter", "iron_breaker", "Anvil", "Monarch of the Unbending Anvil", "Black iron as thick as a door, and the forge still burning behind it.",
	{ plate = "#4a4d58", deep = "#24252c", trim = "#c9772f", metal = "#8d7a6a", glow = "#ff8a2c", cloth = "#3a2a24", lining = "#7a3b1c" },
	{ top = "jerkin", topColor = "black", trim = "orange", bottom = "plate_legs", bottomColor = "charcoal", shoes = "sabatons", gloves = "gauntlets", armorColor = "gunmetal", backColor = "rust" },
	{ head = "h_mon_anvil", back = "s_mon_anvil",
		armor = "a_gorget s_front_anvil s_titan_sh a_gauntlet a_belt_ornate a_tasset_plate a_greave_plate a_leg_rune" })
monarch("fighter", "wildheart", "Wild", "Monarch of the Roaring Wilds", "A golden pelt with the claws still on, and antlers wide as a doorway.",
	{ plate = "#a8702c", deep = "#4a2a14", trim = "#ffc65a", metal = "#d9a441", glow = "#ffb63c", cloth = "#7a4418", lining = "#c98a3a", fur = "#c8862e", bone = "#efe2c2" },
	{ top = "brawler_vest", topColor = "brown", trim = "gold", bottom = "leather_pants", bottomColor = "brown", shoes = "greaves", gloves = "claws", armorColor = "bronze", backColor = "rust" },
	{ head = "h_mon_wild", back = "s_mon_wild",
		armor = "s_front_wild s_wolf_sh w_collar_fur a_bracer_leather a_belt_ornate a_tasset_leather a_greave_leather w_cuff_fur" })

-- ── mage ─────────────────────────────────────────────────────────────────────
monarch("mage", "arcanist", "Codex", "Monarch of the Starlit Codex", "Robes the blue of the last page, and the book that writes itself.",
	{ plate = "#5a68c8", deep = "#1e1a5c", trim = "#d8def8", metal = "#e6c878", glow = "#a8b8ff", cloth = "#2e2a86", lining = "#6a78e0" },
	{ top = "high_robe", topColor = "royal", trim = "silver", bottom = "long_robe", bottomColor = "midnight", shoes = "curled", gloves = "ward_gloves", armorColor = "slate_blue", backColor = "royal" },
	{ head = "h_mon_codex", back = "s_mon_codex",
		armor = "s_front_codex s_star_sh a_bracer_rune a_belt_ornate a_book" })
monarch("mage", "tempest_weaver", "Storm", "Monarch of the Ninefold Storm", "Nine drums at the back, and thunder in every one of them.",
	{ plate = "#d6dfee", deep = "#1b2a74", trim = "#7fe0ff", metal = "#b9c6dc", glow = "#8fe8ff", cloth = "#24358c", lining = "#dfeaff" },
	{ top = "battle_robe", topColor = "white", trim = "cyan", bottom = "split_robe", bottomColor = "navy", shoes = "knee_boots", gloves = "ward_gloves", armorColor = "silver", backColor = "navy" },
	{ head = "h_mon_storm", back = "s_mon_storm",
		armor = "a_gorget s_front_storm s_cloud_sh a_bracer_rune a_belt_ornate w_sash_tail" })
monarch("mage", "emberwright", "Furnace", "Monarch of the Crimson Furnace", "Soot-black robes, split where the fire shows through.",
	{ plate = "#2c2326", deep = "#160f11", trim = "#e0451c", metal = "#7d5a45", glow = "#ff6a24", cloth = "#7c1612", lining = "#ff8a3c" },
	{ top = "sorcerer", topColor = "black", trim = "orange", bottom = "long_robe", bottomColor = "garnet", shoes = "curled", gloves = "long", armorColor = "gunmetal", backColor = "crimson" },
	{ head = "h_mon_furnace", back = "s_mon_furnace",
		armor = "a_gorget s_front_furnace s_phoenix_sh a_bracer_plate a_belt_ornate a_tasset_plate" })
monarch("mage", "gravecaller", "Grave", "Monarch of the Restless Grave", "A gravedigger's long coat, a cage of ribs over it, and a lantern that never goes out.",
	{ plate = "#d9cfb2", deep = "#10292b", trim = "#9fb8a6", metal = "#7c8a80", glow = "#3edeb0", cloth = "#1d3b3c", lining = "#2f6a62", bone = "#e6dcc0" },
	{ top = "high_robe", topColor = "midnight", trim = "silver", bottom = "long_robe", bottomColor = "charcoal", shoes = "knee_boots", gloves = "long", armorColor = "gunmetal", backColor = "charcoal" },
	{ head = "h_mon_grave", back = "s_mon_grave",
		armor = "a_gorget s_front_grave s_rib_sh a_bracer_plate a_belt_ornate a_tasset_plate" })

-- ── assassin ─────────────────────────────────────────────────────────────────
monarch("assassin", "phantom", "Veil", "Monarch of the Silent Veil", "Eight long veils that move when there's no wind.",
	{ plate = "#4b3a68", deep = "#150c24", trim = "#c9a6ff", metal = "#a08cc4", glow = "#b478ff", cloth = "#2a1a44", lining = "#7a4fc0" },
	{ top = "shade_coat", topColor = "shadow", trim = "lavender", bottom = "wrapped", bottomColor = "black", shoes = "shade_boots", gloves = "shade_claws", extra = "face_veil", armorColor = "plum", backColor = "shadow" },
	{ head = "h_mon_veil", back = "s_mon_veil",
		armor = "a_shadow a_core s_night_sh a_bracer_plate w_sash w_sash_tail" })
monarch("assassin", "venom_dancer", "Venom", "Monarch of the Thousand Venoms", "Scale and black silk, and a sting that looks over the shoulder.",
	{ plate = "#3f8a34", deep = "#1a2414", trim = "#c2f060", metal = "#8fae5a", glow = "#a4ff4e", cloth = "#2c2036", lining = "#5fae3a" },
	{ top = "assassin_garb", topColor = "black", trim = "lime", bottom = "wrapped", bottomColor = "plum", shoes = "tabi", gloves = "claws", armorColor = "forest", backColor = "plum" },
	{ head = "h_mon_venom", back = "s_mon_venom",
		armor = "a_scale s_dragon_sh2 a_gorget a_bracer_leather a_belt_ornate w_sash_tail a_tasset_leather" })
monarch("assassin", "rimeblade", "Winter", "Monarch of the Pale Winter", "White on white, and a snowflake as tall as a door.",
	{ plate = "#dcecf8", deep = "#33588c", trim = "#8fcdf5", metal = "#c4dcee", glow = "#a6e6ff", cloth = "#e8f1f8", lining = "#7fb4de", fur = "#f4f9fd" },
	{ top = "wayfarer_coat", topColor = "white", trim = "sky", bottom = "wrapped", bottomColor = "slate_blue", shoes = "ranger_boots", gloves = "wraps", armorColor = "silver", backColor = "white" },
	{ head = "h_mon_winter", back = "s_mon_winter w_cape_half w_cape_collar",
		armor = "s_front_winter a_sh_layered w_collar_fur a_bracer_plate a_belt_ornate" })

-- ── tanker ───────────────────────────────────────────────────────────────────
monarch("tanker", "sentinel", "Mountain", "Monarch of the Mountain Throne", "Cut stone and old bronze, and the throne comes along.",
	{ plate = "#a08a6c", deep = "#4a3a2c", trim = "#e0b878", metal = "#b88a4a", glow = "#ffc46a", cloth = "#5c4632", lining = "#8a6a44" },
	{ top = "knight_surcoat", topColor = "brown", trim = "bronze", bottom = "plate_legs", bottomColor = "brown", shoes = "sabatons", gloves = "gauntlets", armorColor = "sand", backColor = "brown" },
	{ head = "h_mon_mountain", back = "s_mon_mountain",
		armor = "a_gorget s_front_mountain s_wall_sh a_gauntlet a_belt_ornate a_tasset_plate a_greave_plate a_leg_rune" })
monarch("tanker", "bulwark", "Bastion", "Monarch of the Last Bastion", "White plate and gold, with two gates that fold like wings.",
	{ plate = "#eef0f4", deep = "#8a6a28", trim = "#f0c860", metal = "#e6b84a", glow = "#ffe08a", cloth = "#f4efe2", lining = "#d8a83c" },
	{ top = "arming_coat", topColor = "white", trim = "gold", bottom = "armored", bottomColor = "ivory", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "white", backColor = "gold" },
	{ head = "h_full h_wings h_slits h_mon_bastion", back = "s_mon_bastion w_cape_long w_cape_collar", helm = true,
		armor = "a_ornate a_core a_plate_rune a_gorget a_sh_winged a_sh_rune a_gauntlet a_belt_ornate a_tasset_plate a_greave_plate a_leg_rune" })
monarch("tanker", "tidewall", "Tide", "Monarch of the Deep Tide", "Blue lamellar, coral and pearl, and a wave that never breaks.",
	{ plate = "#2468b8", deep = "#0c2a5c", trim = "#8fe6f4", metal = "#c8e4ee", glow = "#58d2ff", cloth = "#123c7c", lining = "#38a4d8", bone = "#ff7f72" },
	{ top = "lamellar", topColor = "navy", trim = "cyan", bottom = "armored_skirt", bottomColor = "navy", shoes = "greaves", gloves = "gauntlets", armorColor = "royal", backColor = "royal" },
	{ head = "h_mon_tide", back = "s_mon_tide w_cape w_cape_collar",
		armor = "a_gorget s_front_tide s_cloud_sh a_bracer_plate a_belt_ornate a_tasset_lamellar a_greave_plate" })

-- ── ranger ───────────────────────────────────────────────────────────────────
monarch("ranger", "marksman", "Horizon", "Monarch of the Far Horizon", "Night-black leathers and a half sun, its rays all arrows.",
	{ plate = "#3a3630", deep = "#1c1a18", trim = "#f2d68a", metal = "#e2bc62", glow = "#ffe29a", cloth = "#26282e", lining = "#c89a44" },
	{ top = "wayfarer_coat", topColor = "black", trim = "gold", bottom = "breeches", bottomColor = "black", shoes = "ranger_boots", gloves = "bracers", armorColor = "charcoal", backColor = "black" },
	{ head = "h_mon_horizon", back = "s_mon_horizon w_cape_half w_cape_collar",
		armor = "s_front_horizon a_sh_plate:R s_starfall_sh:L a_belt_ornate a_tasset_leather a_greave_leather" })
monarch("ranger", "pathfinder", "Sky", "Monarch of the Endless Sky", "White and mint, light as a kite, with four sails to the wind.",
	{ plate = "#e6f4ee", deep = "#2a7a70", trim = "#8ff0d2", metal = "#cfe8de", glow = "#9cffe0", cloth = "#f0f8f4", lining = "#4cc4a8" },
	{ top = "ranger_leathers", topColor = "white", trim = "mint", bottom = "breeches", bottomColor = "teal", shoes = "ranger_boots", gloves = "bracers", armorColor = "white", backColor = "mint" },
	{ head = "h_mon_sky", back = "s_mon_sky",
		armor = "s_front_sky s_falcon_sh:L a_sh_plate:R a_belt_ornate a_tasset_leather" })
monarch("ranger", "beastcaller", "Host", "Monarch of the Marching Host", "A marshal's red and gold, and the whole army's banners.",
	{ plate = "#d8a03c", deep = "#5c1a20", trim = "#ffd878", metal = "#e8b850", glow = "#ffcf5c", cloth = "#8e1f28", lining = "#d84a3c" },
	{ top = "war_coat", topColor = "garnet", trim = "gold", bottom = "breeches", bottomColor = "black", shoes = "war_boots", gloves = "bracers", armorColor = "gold", backColor = "crimson" },
	{ head = "h_mon_host", back = "s_mon_host w_cape_long w_cape_collar",
		armor = "a_gorget s_front_host s_banner_sh a_belt_ornate a_tasset_plate a_greave_leather" })

-- ── healer ───────────────────────────────────────────────────────────────────
monarch("healer", "lifebinder", "Bloom", "Monarch of the Evergreen Bloom", "Leaves for a robe, blossom for a crown, and a flower that's always open.",
	{ plate = "#4f9a4c", deep = "#1f4a2c", trim = "#b6f07e", metal = "#d8c06a", glow = "#b8ff8c", cloth = "#2f6a3a", lining = "#f08cb4", bone = "#f8d2e2", fur = "#ea78a8" },
	{ top = "dawn_robe", topColor = "forest", trim = "lime", bottom = "long_robe", bottomColor = "jade", shoes = "sandals", gloves = "silk", armorColor = "forest", backColor = "forest" },
	{ head = "h_mon_bloom", back = "s_mon_bloom",
		armor = "s_front_bloom s_lotus_sh a_belt_ornate" })
monarch("healer", "exorcist", "Dawn", "Monarch of the Radiant Dawn", "Cloth of gold and the whole sun behind it.",
	{ plate = "#f2c650", deep = "#b0762a", trim = "#fff6d8", metal = "#f4cc66", glow = "#fff0b0", cloth = "#f7e3a4", lining = "#ffffff" },
	{ top = "high_robe", topColor = "gold", trim = "white", bottom = "long_robe", bottomColor = "white", shoes = "curled", gloves = "ward_gloves", armorColor = "gold", backColor = "gold" },
	{ head = "h_mon_dawn", back = "s_mon_dawn w_cape_sun w_cape_collar",
		armor = "a_gorget s_front_dawn s_dawn_sh a_bracer_rune a_belt_ornate" })
monarch("healer", "choirwarden", "Choir", "Monarch of the Resounding Choir", "Lilac vestments, and an organ's pipes that hum when you fight.",
	{ plate = "#b8a0ec", deep = "#4a3a86", trim = "#fff2c8", metal = "#e4c46c", glow = "#dcc4ff", cloth = "#c8b4f4", lining = "#f4ecff" },
	{ top = "priest", topColor = "lavender", trim = "gold", bottom = "long_robe", bottomColor = "violet", shoes = "curled", gloves = "ward_gloves", armorColor = "lavender", backColor = "lavender" },
	{ head = "h_mon_choir", back = "s_mon_choir w_cape_rune w_cape_collar",
		armor = "s_front_choir s_life_sh a_bracer_rune a_belt_ornate" })

function CrownSets.of(class: string?): { any }
	local out = {}
	for _, id in CrownSets.order do
		if CrownSets.rows[id].cls == class then
			table.insert(out, CrownSets.rows[id])
		end
	end
	return out
end

return CrownSets
