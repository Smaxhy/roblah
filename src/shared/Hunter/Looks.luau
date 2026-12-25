--[[
	R6 LOOKS: every option the R6 character creator offers (pure data, no Instances).
	The same table is read by the creator (client), checked by the server (anything not in
	here is refused), and drawn by Hunter/R6Rig.luau on both sides.

	A look (saved per player as profile.Data.r6):
		{ skin, face, eyes, brows, hair, hairDye, top, topColor, trim, bottom, bottomColor,
		  shoes, gloves, armor, armorColor, weapon, extra, build, marks, eyeGlow, headwear,
		  back, backColor, aura, accessories }
	Every field is an option id below (colors are palette ids); `accessories` is a list of up to
	MAX_ACCESSORIES ids from Hunter/Accessories.luau, in its eight slots. R6 has no body scaling,
	so `build` only changes how thick the clothes sit, never the rig.
	(Old saves had `gloves = true/false`: Looks.clean turns them into "gloves"/"none".)

	The flags on TOPS, BOTTOMS, SHOES, GLOVES, ARMOR, HEADWEAR and BACK are read by R6Rig to
	draw them. Two more flags are for picking:
		civ = true     a civilian can wear it (Looks.random { civilian = true } only picks these)
		cls = "a,b"    the Hunter classes it suits (Looks.random { class = "mage" } prefers these)
		combat = true  (HEADWEAR, BACK) gear a civilian never wears

	HAIR: Roblox's own free hair accessories (creator id 1; ids from the catalog, see
	tools/hair/roblox_hairs.json). The server loads each one with InsertService the first
	time someone wears it and keeps a copy in ReplicatedStorage for the previews. If one ever
	fails to load, the rig draws a block hair in its place (`fallback`).
]]

local Looks = {}

Looks.SKIN = {
	{ id = "porcelain", name = "Porcelain", color = { 255, 232, 214 } },
	{ id = "fair", name = "Fair", color = { 246, 214, 186 } },
	{ id = "light", name = "Light", color = { 234, 196, 160 } },
	{ id = "warm", name = "Warm Beige", color = { 220, 176, 136 } },
	{ id = "honey", name = "Honey", color = { 204, 154, 108 } },
	{ id = "olive", name = "Olive", color = { 186, 146, 102 } },
	{ id = "tan", name = "Tan", color = { 168, 120, 82 } },
	{ id = "bronze", name = "Bronze", color = { 142, 98, 64 } },
	{ id = "umber", name = "Umber", color = { 112, 74, 48 } },
	{ id = "deep", name = "Deep", color = { 86, 56, 38 } },
	{ id = "ebony", name = "Ebony", color = { 62, 42, 30 } },
	{ id = "classic", name = "Classic Yellow", color = { 245, 205, 48 } },
}

-- the palette every piece of clothing and every dye is picked from
Looks.PALETTE = {
	{ id = "black", name = "Black", color = { 24, 24, 28 } },
	{ id = "charcoal", name = "Charcoal", color = { 52, 54, 60 } },
	{ id = "slate", name = "Slate", color = { 88, 96, 108 } },
	-- (metals that read as metal: silver plate looked white under the sun)
	{ id = "gunmetal", name = "Gunmetal", color = { 66, 70, 80 } },
	{ id = "steel", name = "Steel", color = { 124, 130, 142 } },
	{ id = "ash", name = "Ash Grey", color = { 150, 152, 158 } },
	{ id = "silver", name = "Silver", color = { 196, 200, 208 } },
	{ id = "white", name = "White", color = { 236, 236, 232 } },
	{ id = "ivory", name = "Ivory", color = { 240, 230, 206 } },
	{ id = "cream", name = "Cream", color = { 222, 206, 172 } },
	{ id = "sand", name = "Sand", color = { 200, 180, 140 } },
	{ id = "khaki", name = "Khaki", color = { 176, 160, 116 } },
	{ id = "tan", name = "Tan", color = { 186, 142, 96 } },
	{ id = "bronze", name = "Bronze", color = { 160, 108, 56 } },
	{ id = "brown", name = "Brown", color = { 98, 66, 42 } },
	{ id = "rust", name = "Rust", color = { 150, 66, 36 } },
	{ id = "orange", name = "Orange", color = { 230, 120, 40 } },
	{ id = "gold", name = "Gold", color = { 214, 172, 72 } },
	{ id = "red", name = "Red", color = { 214, 52, 52 } },
	{ id = "crimson", name = "Crimson", color = { 160, 28, 36 } },
	{ id = "garnet", name = "Burgundy", color = { 102, 22, 40 } },
	{ id = "pink", name = "Pink", color = { 232, 140, 176 } },
	{ id = "lavender", name = "Lavender", color = { 176, 156, 226 } },
	{ id = "violet", name = "Violet", color = { 110, 60, 170 } },
	{ id = "plum", name = "Plum", color = { 84, 38, 86 } },
	{ id = "shadow", name = "Shadow Purple", color = { 50, 26, 80 } },
	{ id = "midnight", name = "Midnight", color = { 16, 20, 44 } },
	{ id = "navy", name = "Navy", color = { 26, 36, 72 } },
	{ id = "slate_blue", name = "Steel Navy", color = { 66, 74, 116 } },
	{ id = "royal", name = "Royal Blue", color = { 46, 84, 190 } },
	{ id = "denim", name = "Denim", color = { 62, 92, 140 } },
	{ id = "mana", name = "Mana Blue", color = { 70, 150, 255 } },
	{ id = "sky", name = "Sky", color = { 140, 196, 240 } },
	{ id = "cyan", name = "Rift Cyan", color = { 64, 226, 255 } },
	{ id = "teal", name = "Teal", color = { 30, 130, 130 } },
	{ id = "jade", name = "Jade", color = { 52, 120, 96 } },
	{ id = "mint", name = "Mint", color = { 150, 220, 190 } },
	{ id = "forest", name = "Forest", color = { 40, 84, 52 } },
	{ id = "olive", name = "Olive Drab", color = { 96, 100, 56 } },
	{ id = "lime", name = "Lime", color = { 150, 232, 90 } },
}

Looks.HAIR_DYES = {
	{ id = "natural", name = "Natural (as made)" },
	{ id = "jet", name = "Jet Black", color = { 18, 18, 22 } },
	{ id = "dark_brown", name = "Dark Brown", color = { 58, 38, 26 } },
	{ id = "chestnut", name = "Chestnut", color = { 110, 64, 36 } },
	{ id = "auburn", name = "Auburn", color = { 140, 52, 32 } },
	{ id = "blonde", name = "Blonde", color = { 222, 190, 122 } },
	{ id = "ash_blonde", name = "Ash Blonde", color = { 196, 184, 160 } },
	{ id = "silver", name = "Silver", color = { 210, 212, 218 } },
	{ id = "white", name = "White", color = { 240, 240, 240 } },
	{ id = "navy", name = "Midnight Blue", color = { 30, 40, 90 } },
	{ id = "red", name = "Red", color = { 180, 30, 40 } },
	{ id = "pink", name = "Pink", color = { 236, 150, 186 } },
	{ id = "peach", name = "Peach", color = { 246, 178, 150 } },
	{ id = "violet", name = "Violet", color = { 120, 70, 180 } },
	{ id = "teal", name = "Teal", color = { 40, 150, 150 } },
	{ id = "honey", name = "Honey", color = { 178, 118, 58 } },
	{ id = "ginger", name = "Ginger", color = { 206, 98, 40 } },
	{ id = "platinum", name = "Platinum", color = { 236, 228, 206 } },
	{ id = "smoke", name = "Smoke Grey", color = { 108, 112, 124 } },
	{ id = "wine", name = "Burgundy", color = { 104, 24, 48 } },
	{ id = "rose", name = "Rose", color = { 214, 86, 122 } },
	{ id = "lilac", name = "Lilac", color = { 184, 160, 222 } },
	{ id = "royal", name = "Royal Blue", color = { 48, 92, 210 } },
	{ id = "sky", name = "Sky Blue", color = { 130, 190, 236 } },
	{ id = "mint", name = "Mint", color = { 142, 214, 182 } },
	{ id = "forest", name = "Forest", color = { 40, 92, 58 } },
	{ id = "lime", name = "Lime", color = { 156, 204, 62 } },
}
-- a second colour, and where it goes (Hunter/Garb.tintAt)
Looks.HAIR_TINTS = {
	{ id = "none", name = "One colour" },
	{ id = "tips", name = "Dyed tips" },
	{ id = "fade", name = "Fading to the ends" },
	{ id = "streaks", name = "Streaks" },
	{ id = "front", name = "Front locks" },
	{ id = "half", name = "Half and half" },
	{ id = "crown", name = "Grown-out crown" },
}

-- (one sculpted cut each, a mesh of its own: tools/blender/hair_locks.py and hair_cuts.py. The numbers are
-- the oldest ids, from when hair came from the catalog: a life saved with one wears the cut nearest it,
-- and undyed ("natural") the colour that hair came in. fallback: the block hair where no mesh can be
-- made; fem: more often a woman's (true) or a man's (false) when a look is dealt)
Looks.HAIR = {
	{ id = 0, name = "Bald / shaved", fallback = "none", group = "Short", fem = false },
	{ id = "k_messy", name = "Messy Short", kit = "hair_messy", fallback = "messy", group = "Short", fem = false },
	{ id = 63690008, name = "Three Steps", kit = "hair_pal", fallback = "crop", group = "Short", fem = false, natural = { 124, 84, 50 } },
	{ id = 9243992729, name = "Short and Sleek", kit = "hair_sleek", fallback = "crop", group = "Short", fem = false },
	{ id = 9244021842, name = "Side Part", kit = "hair_side_part", fallback = "slick", group = "Short", fem = false },
	{ id = "k_pixie", name = "Pixie Cut", kit = "hair_pixie", fallback = "pixie", group = "Short", fem = true },
	{ id = 7193401217, name = "Short Fringe", kit = "hair_fringe_short", fallback = "crop", group = "Short" },
	{ id = 62234425, name = "Classic Short", kit = "hair_classic_short", fallback = "crop", group = "Short", fem = false },
	{ id = 13477818, name = "Office Neat", kit = "hair_neat", fallback = "crop", group = "Short", fem = false },
	{ id = "k_buzz", name = "Buzz Cut", kit = "hair_buzz", fallback = "buzz", group = "Short", fem = false },
	{ id = "k_crew", name = "Buzz Short", kit = "hair_crew", fallback = "buzz", group = "Short", fem = false },
	{ id = "k_french_crop", name = "Choppy Crop", kit = "hair_french_crop", fallback = "crop", group = "Short", fem = false },
	{ id = "k_flat_top", name = "Flat Top", kit = "hair_flat_top", fallback = "crop", group = "Short", fem = false },
	{ id = "k_ivy", name = "Swept Ivy", kit = "hair_ivy", fallback = "slick", group = "Short", fem = false },
	{ id = "k_quiff", name = "Tall Quiff", kit = "hair_quiff", fallback = "pompadour", group = "Short", fem = false },
	{ id = "k_pompadour", name = "Swept Pompadour", kit = "hair_pompadour", fallback = "pompadour", group = "Short", fem = false },
	{ id = "k_slick", name = "Slicked Back", kit = "hair_slick", fallback = "slick", group = "Short", fem = false },
	{ id = 376548738, name = "Charmer", kit = "hair_charmer", fallback = "slick", group = "Short", fem = false },
	{ id = 32278814, name = "Starship Officer", kit = "hair_trecky", fallback = "slick", group = "Short", fem = false },
	{ id = 2397724806, name = "The Count", kit = "hair_widow_peak", fallback = "slick", group = "Short", fem = false },
	{ id = "k_side_swept", name = "Side-Swept Fringe", kit = "hair_side_swept", fallback = "sideswept", group = "Short", fem = false },
	{ id = "k_tousled", name = "Thrown Forward", kit = "hair_tousled", fallback = "messy", group = "Short", fem = false },
	{ id = "k_feathered", name = "Feathered", kit = "hair_feathered", fallback = "curtain", group = "Short" },
	{ id = "k_windswept", name = "Windswept", kit = "hair_windswept", fallback = "sideswept", group = "Short", fem = false },
	{ id = "k_cowlick", name = "One Stubborn Lock", kit = "hair_cowlick", fallback = "messy", group = "Short" },
	{ id = 20372960, name = "Bed Hair", kit = "hair_bed", fallback = "messy", group = "Short", fem = false },
	{ id = 498747460, name = "Bowl Cut", kit = "hair_bowl", fallback = "crop", group = "Short" },
	{ id = 212967757, name = "Chestnut Curl-Under", kit = "hair_chestnut_curl", fallback = "bob", group = "Short", natural = { 124, 70, 40 } },
	{ id = "k_mash", name = "Mushroom", kit = "hair_mash", fallback = "crop", group = "Short", fem = false },
	{ id = "k_spiky", name = "Hero Spikes", kit = "hair_spiky", fallback = "spiky", group = "Spikes", fem = false },
	{ id = 376524487, name = "Straight Up", kit = "hair_spiked", fallback = "spiky", group = "Spikes", fem = false },
	{ id = 398672920, name = "Leading Man", kit = "hair_manga", fallback = "spiky", group = "Spikes", fem = false },
	{ id = 16972690019, name = "Starburst", kit = "hair_atomic", fallback = "spiky", group = "Spikes", fem = false },
	{ id = 158066100, name = "Martial Master", kit = "hair_master", fallback = "spiky", group = "Spikes", fem = false },
	{ id = 3814450142, name = "Porcupine", kit = "hair_tall_spikes", fallback = "spiky", group = "Spikes", fem = false },
	{ id = "k_hedgehog", name = "Hedgehog", kit = "hair_hedgehog", fallback = "spiky", group = "Spikes", fem = false },
	{ id = "k_swept_up", name = "Rising Flame", kit = "hair_swept_up", fallback = "spiky", group = "Spikes", fem = false },
	{ id = "k_wild_mane", name = "Wild Mane", kit = "hair_wild_mane", fallback = "shaggy", group = "Spikes", fem = false },
	{ id = 323476364, name = "Midnight Show", kit = "hair_scene", fallback = "sideswept", group = "Spikes", fem = true },
	{ id = "k_bob", name = "Sharp Bob", kit = "hair_bob", fallback = "bob", group = "Medium", fem = true },
	{ id = "k_curtain", name = "Curtain Bangs", kit = "hair_curtain", fallback = "curtain", group = "Medium" },
	{ id = 9244089488, name = "Middle Part", kit = "hair_medium_part", fallback = "curtain", group = "Medium" },
	{ id = "k_shaggy", name = "Shaggy Layers", kit = "hair_shaggy", fallback = "shaggy", group = "Medium", fem = false },
	{ id = 20573078, name = "Slept-On Bob", kit = "hair_messy_bob", fallback = "shaggy", group = "Medium", fem = true },
	{ id = 9174353649, name = "Surfer", kit = "hair_surfer", fallback = "messy", group = "Medium", fem = false, natural = { 204, 168, 104 } },
	{ id = "k_wolf", name = "Wolf Cut", kit = "hair_wolf", fallback = "wolf", group = "Medium" },
	{ id = 16131017, name = "Mullet", kit = "hair_mullet", fallback = "wolf", group = "Medium", fem = false },
	{ id = "k_layered_bob", name = "Three-Step Bob", kit = "hair_layered_bob", fallback = "bob", group = "Medium", fem = true },
	{ id = "k_inverted_bob", name = "Long-Fronted Bob", kit = "hair_inverted_bob", fallback = "bob", group = "Medium", fem = true },
	{ id = "k_lob", name = "Straight to the Shoulder", kit = "hair_lob", fallback = "bob", group = "Medium", fem = true },
	{ id = "k_french_bob", name = "Cheekbone Bob", kit = "hair_french_bob", fallback = "bob", group = "Medium", fem = true },
	{ id = "k_wavy_bob", name = "Wavy Bob", kit = "hair_wavy_bob", fallback = "bob", group = "Medium", fem = true },
	{ id = "k_flip_bob", name = "Flicked-Out Bob", kit = "hair_flip_bob", fallback = "bob", group = "Medium", fem = true },
	{ id = "k_asym_bob", name = "Uneven Bob", kit = "hair_asym_bob", fallback = "bob", group = "Medium", fem = true },
	{ id = "k_jellyfish", name = "Jellyfish", kit = "hair_jellyfish", fallback = "hime", group = "Medium", fem = true },
	{ id = "k_curtains_long", name = "Long Curtains", kit = "hair_curtains_long", fallback = "curtain", group = "Medium", fem = false },
	{ id = "k_shoulder_layers", name = "Shoulder Layers", kit = "hair_shoulder_layers", fallback = "curtain", group = "Medium", fem = true },
	{ id = "k_eye_cover", name = "One Eye Hidden", kit = "hair_eye_cover", fallback = "sideswept", group = "Medium" },
	{ id = "k_half_up", name = "Half Up", kit = "hair_half_up", fallback = "ponytail_high", group = "Medium", fem = true },
	{ id = "k_page", name = "Rolled Under", kit = "hair_page", fallback = "bob", group = "Medium", fem = false },
	{ id = "k_long_straight", name = "Long, Full Fringe", kit = "hair_long_straight", fallback = "long", group = "Long", fem = true },
	{ id = "k_long_wavy", name = "Long Waves", kit = "hair_long_wavy", fallback = "wavy", group = "Long", fem = true },
	{ id = 451221329, name = "True Blue", kit = "hair_true_blue", fallback = "long", group = "Long", fem = true, natural = { 44, 84, 190 } },
	{ id = 376526888, name = "Long, Middle Part", kit = "hair_straight_part", fallback = "long", group = "Long", fem = true },
	{ id = 7193448258, name = "Wavy Middle Part", kit = "hair_wavy_part", fallback = "wavy", group = "Long", fem = true },
	{ id = 16630147, name = "Glossy Curtain", kit = "hair_glossy", fallback = "long", group = "Long", fem = true },
	{ id = 1772372988, name = "Long and Jagged", kit = "hair_long_and_straight", fallback = "long", group = "Long" },
	{ id = 2956239660, name = "Caught by the Wind", kit = "hair_flowing", fallback = "long", group = "Long", fem = true },
	{ id = 12819292, name = "Long and Loose", kit = "hair_loose", fallback = "long", group = "Long" },
	{ id = 295456068, name = "Dreamy", kit = "hair_dreamy", fallback = "wavy", group = "Long", fem = true },
	{ id = "k_hime", name = "Princess Cut", kit = "hair_hime", fallback = "hime", group = "Long", fem = true },
	{ id = "k_side_part_long", name = "Deep Side Wave", kit = "hair_side_part_long", fallback = "long", group = "Long", fem = true },
	{ id = "k_very_long", name = "To the Knees", kit = "hair_very_long", fallback = "long", group = "Long", fem = true },
	{ id = "k_mermaid", name = "Mermaid", kit = "hair_mermaid", fallback = "wavy", group = "Long", fem = true },
	{ id = "k_one_shoulder", name = "Over One Shoulder", kit = "hair_one_shoulder", fallback = "long", group = "Long", fem = true },
	{ id = "k_princess", name = "Ringlets and a Bow", kit = "hair_princess", fallback = "wavy", group = "Long", fem = true },
	{ id = "k_warrior", name = "Old Warrior", kit = "hair_warrior", fallback = "long", group = "Long", fem = false },
	{ id = "k_wolf_long", name = "Long Wolf Cut", kit = "hair_wolf_long", fallback = "wolf", group = "Long" },
	{ id = "k_long_layers", name = "Long Layers", kit = "hair_long_layers", fallback = "wolf", group = "Long", fem = false },
	{ id = "k_swept_mane", name = "Swept-Back Mane", kit = "hair_swept_mane", fallback = "slick", group = "Long", fem = false },
	{ id = "k_long_wild", name = "Wild to the Waist", kit = "hair_long_wild", fallback = "spiky", group = "Long", fem = false },
	{ id = "k_butterfly", name = "Curled-Out Layers", kit = "hair_butterfly", fallback = "wavy", group = "Long", fem = true },
	{ id = "k_two_curtains", name = "Over Both Shoulders", kit = "hair_two_curtains", fallback = "long", group = "Long" },
	{ id = "k_steps", name = "Three Straight Steps", kit = "hair_steps", fallback = "hime", group = "Long", fem = true },
	{ id = "k_long_one_eye", name = "Long, One Eye Hidden", kit = "hair_long_one_eye", fallback = "sideswept", group = "Long" },
	{ id = "k_ponytail_low", name = "Low Ponytail", kit = "hair_ponytail_low", fallback = "ponytail", group = "Tied up" },
	{ id = 7193442167, name = "Neat Ponytail", kit = "hair_pony_simple", fallback = "ponytail", group = "Tied up", fem = true },
	{ id = "k_ponytail_high", name = "High Ponytail", kit = "hair_ponytail_high", fallback = "ponytail_high", group = "Tied up", fem = true },
	{ id = 376527350, name = "Princess Cut, Tied", kit = "hair_hime_tail", fallback = "ponytail_high", group = "Tied up", fem = true },
	{ id = 1708329071, name = "Action Ponytail", kit = "hair_pony_action", fallback = "ponytail_high", group = "Tied up", fem = true },
	{ id = "k_pony_side", name = "Side Ponytail", kit = "hair_pony_side", fallback = "ponytail", group = "Tied up", fem = true },
	{ id = "k_pony_short", name = "Stub of a Tail", kit = "hair_pony_short", fallback = "ponytail", group = "Tied up", fem = false },
	{ id = "k_pony_bubble", name = "Bubble Ponytail", kit = "hair_pony_bubble", fallback = "ponytail_high", group = "Tied up", fem = true },
	{ id = "k_pony_wrapped", name = "Wrapped Tail", kit = "hair_pony_wrapped", fallback = "ponytail", group = "Tied up" },
	{ id = "k_half_pony_long", name = "High Tail, Hair Down", kit = "hair_half_pony_long", fallback = "ponytail_high", group = "Tied up", fem = true },
	{ id = "k_half_knot_long", name = "Rough Knot, Hair Down", kit = "hair_half_knot_long", fallback = "topknot", group = "Tied up", fem = false },
	{ id = "k_spiked_tail", name = "Spiked Tail", kit = "hair_spiked_tail", fallback = "ponytail_high", group = "Tied up", fem = false },
	{ id = "k_folded_tail", name = "Folded Tail", kit = "hair_folded_tail", fallback = "ponytail_high", group = "Tied up" },
	{ id = "k_stacked_tails", name = "Three Tails in a Row", kit = "hair_stacked_tails", fallback = "ponytail_high", group = "Tied up" },
	{ id = "k_sword_knot", name = "Low Knot, Two Locks", kit = "hair_sword_knot", fallback = "bun", group = "Tied up", fem = false },
	{ id = 21635620, name = "Wandering Swordsman", kit = "hair_samurai", fallback = "topknot", group = "Tied up", fem = false },
	{ id = "k_twintails", name = "Twin Tails", kit = "hair_twintails", fallback = "twintails", group = "Tied up", fem = true },
	{ id = "k_twintails_long", name = "Twin Tails to the Knees", kit = "hair_twintails_long", fallback = "twintails", group = "Tied up", fem = true },
	{ id = "k_low_twins_front", name = "Low Tails in Front", kit = "hair_low_twins_front", fallback = "twintails", group = "Tied up", fem = true },
	{ id = 11913660, name = "Low Pigtails", kit = "hair_pigtails", fallback = "twintails", group = "Tied up", fem = true },
	{ id = "k_pigtails_short", name = "Two Tufts", kit = "hair_pigtails_short", fallback = "twintails", group = "Tied up", fem = true },
	{ id = "k_drills", name = "Corkscrew Twin Tails", kit = "hair_drills", fallback = "twintails", group = "Tied up", fem = true },
	{ id = "k_moon_buns", name = "Buns with Tails", kit = "hair_moon_buns", fallback = "twin_buns", group = "Tied up", fem = true },
	{ id = "k_twin_buns", name = "Twin Buns", kit = "hair_twin_buns", fallback = "twin_buns", group = "Tied up", fem = true },
	{ id = "k_half_buns", name = "Little Buns, Hair Down", kit = "hair_half_buns", fallback = "twin_buns", group = "Tied up", fem = true },
	{ id = "k_bun_low", name = "Low Bun", kit = "hair_bun_low", fallback = "bun", group = "Tied up", fem = true },
	{ id = "k_bun_high", name = "High Bun", kit = "hair_bun_high", fallback = "bun", group = "Tied up", fem = true },
	{ id = "k_bun_messy", name = "Pinned in a Hurry", kit = "hair_bun_messy", fallback = "bun", group = "Tied up", fem = true },
	{ id = "k_side_bun", name = "Bun Behind the Ear", kit = "hair_side_bun", fallback = "bun", group = "Tied up", fem = true },
	{ id = "k_pinned_bun", name = "Bun with Two Pins", kit = "hair_pinned_bun", fallback = "bun", group = "Tied up" },
	{ id = 451220849, name = "Crown of Coils", kit = "hair_updo", fallback = "bun", group = "Tied up", fem = true, natural = { 176, 150, 214 } },
	{ id = 9174354743, name = "Full Top Knot", kit = "hair_top_knot_full", fallback = "topknot", group = "Tied up", fem = false },
	{ id = "k_braid", name = "Long Braid", kit = "hair_braid", fallback = "braid", group = "Braids", fem = true },
	{ id = 3814476174, name = "Two Long Braids", kit = "hair_long_braids", fallback = "braid", group = "Braids", fem = true },
	{ id = "k_front_braids", name = "Braids in Front", kit = "hair_front_braids", fallback = "braid", group = "Braids", fem = true },
	{ id = "k_side_braid", name = "Side Braid", kit = "hair_side_braid", fallback = "braid", group = "Braids", fem = true },
	{ id = 7193454569, name = "Crown Braid", kit = "hair_crown_braid", fallback = "braid", group = "Braids", fem = true },
	{ id = "k_rope_braid", name = "Rope Braid", kit = "hair_rope_braid", fallback = "braid", group = "Braids", fem = true },
	{ id = "k_braid_loops", name = "Looped Braids", kit = "hair_braid_loops", fallback = "twin_buns", group = "Braids", fem = true },
	{ id = "k_braided_bun", name = "Braided Bun", kit = "hair_braided_bun", fallback = "bun", group = "Braids", fem = true },
	{ id = "k_high_plait", name = "High Plait", kit = "hair_high_plait", fallback = "ponytail_high", group = "Braids" },
	{ id = "k_halo_long", name = "Crown Plait, Hair Down", kit = "hair_halo_long", fallback = "wavy", group = "Braids", fem = true },
	{ id = "k_tied_back", name = "Side Plaits Tied Back", kit = "hair_tied_back", fallback = "long", group = "Braids" },
	{ id = "k_cornrows", name = "Cornrows", kit = "hair_cornrows", fallback = "buzz", group = "Braids" },
	{ id = "k_cornrow_tail", name = "Cornrows, High Tail", kit = "hair_cornrow_tail", fallback = "ponytail_high", group = "Braids" },
	{ id = "k_box_braids", name = "Long Box Braids", kit = "hair_box_braids", fallback = "locs", group = "Braids", fem = true },
	{ id = "k_box_bob", name = "Box Braid Bob", kit = "hair_box_bob", fallback = "locs", group = "Braids", fem = true },
	{ id = "k_box_bun", name = "Box Braid Bun", kit = "hair_box_bun", fallback = "bun", group = "Braids", fem = true },
	{ id = 7193452166, name = "Short Curls", kit = "hair_curly_short", fallback = "curls", group = "Curls and coils" },
	{ id = "k_coily_short", name = "Short Coils", kit = "hair_coily_short", fallback = "buzz", group = "Curls and coils" },
	{ id = 7193405096, name = "Curly Fade", kit = "hair_curly_fade", fallback = "curls", group = "Curls and coils", fem = false },
	{ id = 7193450455, name = "Curly Afro", kit = "hair_curly_afro", fallback = "afro", group = "Curls and coils" },
	{ id = "k_afro", name = "Full Afro", kit = "hair_afro", fallback = "afro", group = "Curls and coils" },
	{ id = "k_afro_big", name = "Great Afro", kit = "hair_afro_big", fallback = "afro", group = "Curls and coils" },
	{ id = "k_high_top", name = "High Top", kit = "hair_high_top", fallback = "afro", group = "Curls and coils", fem = false },
	{ id = "k_frohawk", name = "Curly Mohawk", kit = "hair_frohawk", fallback = "mohawk", group = "Curls and coils" },
	{ id = "k_afro_puffs", name = "Two Puffs", kit = "hair_afro_puffs", fallback = "twin_buns", group = "Curls and coils", fem = true },
	{ id = "k_afro_puff", name = "High Puff", kit = "hair_afro_puff", fallback = "bun", group = "Curls and coils", fem = true },
	{ id = "k_curly_bob", name = "Curly Bob", kit = "hair_curly_bob", fallback = "curls", group = "Curls and coils", fem = true },
	{ id = "k_curly_long", name = "Long Ringlets", kit = "hair_curly_long", fallback = "wavy", group = "Curls and coils", fem = true },
	{ id = "k_curly_pony", name = "Curly Ponytail", kit = "hair_curly_pony", fallback = "ponytail_high", group = "Curls and coils", fem = true },
	{ id = "k_curly_undercut", name = "Curls to One Side", kit = "hair_curly_undercut", fallback = "curls", group = "Curls and coils" },
	{ id = "k_bantu", name = "Bantu Knots", kit = "hair_bantu", fallback = "twin_buns", group = "Curls and coils", fem = true },
	{ id = "k_locs", name = "Shoulder Locs", kit = "hair_locs", fallback = "locs", group = "Locs and twists" },
	{ id = "k_twists_short", name = "Short Twists", kit = "hair_twists_short", fallback = "curls", group = "Locs and twists" },
	{ id = "k_locs_short", name = "Short Locs", kit = "hair_locs_short", fallback = "locs", group = "Locs and twists", fem = false },
	{ id = "k_locs_long", name = "Long Locs", kit = "hair_locs_long", fallback = "locs", group = "Locs and twists" },
	{ id = "k_locs_up", name = "Locs Tied High", kit = "hair_locs_up", fallback = "locs", group = "Locs and twists" },
	{ id = 9174355709, name = "Side-Swept Locs", kit = "hair_locs_side", fallback = "locs", group = "Locs and twists", fem = false },
	{ id = "k_locs_hawk", name = "Loc Mohawk", kit = "hair_locs_hawk", fallback = "mohawk", group = "Locs and twists", fem = false },
	{ id = "k_undercut", name = "Undercut", kit = "hair_undercut", fallback = "undercut", group = "Shaved sides", fem = false },
	{ id = 3814474927, name = "One Side Shaved", kit = "hair_side_shave", fallback = "sidecut", group = "Shaved sides" },
	{ id = "k_two_block", name = "Two-Block", kit = "hair_two_block", fallback = "curtain", group = "Shaved sides", fem = false },
	{ id = "k_comb_over", name = "Hard Part Wave", kit = "hair_comb_over", fallback = "slick", group = "Shaved sides", fem = false },
	{ id = "k_faux_hawk", name = "Soft Mohawk", kit = "hair_faux_hawk", fallback = "mohawk", group = "Shaved sides", fem = false },
	{ id = "k_mohawk", name = "Mohawk", kit = "hair_mohawk", fallback = "mohawk", group = "Shaved sides", fem = false },
	{ id = "k_liberty", name = "Seven Fans", kit = "hair_liberty", fallback = "mohawk", group = "Shaved sides", fem = false },
	{ id = "k_undercut_long", name = "Long over Shaved", kit = "hair_undercut_long", fallback = "sidecut", group = "Shaved sides" },
	{ id = "k_half_shaved_long", name = "Half Shaved, Long", kit = "hair_half_shaved_long", fallback = "sidecut", group = "Shaved sides" },
	{ id = "k_undercut_tail", name = "Undercut Tail", kit = "hair_undercut_tail", fallback = "topknot", group = "Shaved sides", fem = false },
	{ id = "k_swept_undercut", name = "Raked Back", kit = "hair_swept_undercut", fallback = "undercut", group = "Shaved sides", fem = false },
	{ id = "k_topknot", name = "Top Knot, Shaved Sides", kit = "hair_topknot", fallback = "topknot", group = "Shaved sides", fem = false },
	{ id = "k_viking", name = "Raider's Plait", kit = "hair_viking", fallback = "mohawk", group = "Shaved sides", fem = false },
	{ id = "k_buzz_lines", name = "Buzz with Lines", kit = "hair_buzz_lines", fallback = "buzz", group = "Shaved sides", fem = false },
}

-- the face is drawn on the head (no decal ids to go missing): eyes, brows, mouth
-- (the mood: how the lids and the brows sit, and the mouth when none is picked: Hunter/Face)
Looks.FACE = {
	{ id = "calm", name = "Calm" },
	{ id = "smile", name = "Smile" },
	{ id = "grin", name = "Grin" },
	{ id = "joy", name = "Joy" },
	{ id = "soft", name = "Soft" },
	{ id = "shy", name = "Shy" },
	{ id = "curious", name = "Curious" },
	{ id = "surprised", name = "Surprised" },
	{ id = "playful", name = "Playful" },
	{ id = "smirk", name = "Smirk" },
	{ id = "daring", name = "Daring" },
	{ id = "focused", name = "Focused" },
	{ id = "resolute", name = "Resolute" },
	{ id = "stern", name = "Stern" },
	{ id = "fierce", name = "Fierce" },
	{ id = "bored", name = "Bored" },
	{ id = "sad", name = "Sad" },
	{ id = "tired", name = "Tired" },
}
-- the eyes' cut (apart from their colour)
Looks.EYE_SHAPES = {
	{ id = "bright", name = "Bright" },
	{ id = "round", name = "Round" },
	{ id = "almond", name = "Almond" },
	{ id = "gentle", name = "Gentle" },
	{ id = "narrow", name = "Narrow" },
	{ id = "sharp", name = "Sharp" },
	{ id = "bold", name = "Bold" },
	{ id = "lashes", name = "Long Lashes" },
	{ id = "cat", name = "Cat" },
	{ id = "sleepy", name = "Sleepy" },
	{ id = "tired", name = "Tired" },
	{ id = "wide", name = "Wide" },
	{ id = "button", name = "Button" },
	{ id = "doe", name = "Doe" },
	{ id = "fox", name = "Fox" },
	{ id = "hooded", name = "Half Hidden" },
	{ id = "puppy", name = "Drooping" },
	{ id = "square", name = "Square" },
	{ id = "tall", name = "Tall" },
	{ id = "tiny", name = "Tiny" },
	{ id = "wedge", name = "Wedge" },
	{ id = "squint", name = "Squint" },
	{ id = "jewel", name = "Jewel" },
	{ id = "glassy", name = "Glassy" },
	{ id = "fierce", name = "Fierce" },
	{ id = "happy", name = "Smiling Shut" },
	{ id = "closed", name = "Resting Shut" },
	{ id = "squeezed", name = "Squeezed Shut" },
	{ id = "dot", name = "Dots" },
	{ id = "dotlash", name = "Dots and Lashes" },
	{ id = "slit", name = "Serpent" },
	{ id = "onescar", name = "One Scarred Shut" },
	{ id = "flower", name = "Flower Pupils" },
	{ id = "heart", name = "Heart Pupils" },
	{ id = "halo", name = "Bright Ring" },
	{ id = "flame", name = "Flame Pupils" },
	{ id = "starry", name = "Star Pupils" },
	{ id = "cross", name = "Four-Point Star" },
	{ id = "hex", name = "Six-Sided" },
	{ id = "rings", name = "Ringed" },
	{ id = "void", name = "Void Light" },
}
-- a little shade in the middle of the face (the drawn dots have none unless you pick one)
Looks.NOSES = {
	{ id = "auto", name = "To suit the eyes" },
	{ id = "soft", name = "Soft" },
	{ id = "button", name = "Button" },
	{ id = "snub", name = "Snub" },
	{ id = "straight", name = "Straight" },
	{ id = "sharp", name = "Sharp" },
	{ id = "long", name = "Long" },
	{ id = "wide", name = "Wide" },
	{ id = "none", name = "None" },
}
Looks.MOUTHS = {
	{ id = "auto", name = "From the mood" },
	{ id = "soft", name = "Soft" },
	{ id = "line", name = "Straight" },
	{ id = "small", name = "Small" },
	{ id = "smile", name = "Smile" },
	{ id = "smirk", name = "Smirk" },
	{ id = "grin", name = "Grin" },
	{ id = "laugh", name = "Laugh" },
	{ id = "open", name = "Open Smile" },
	{ id = "beam", name = "Beaming" },
	{ id = "cat", name = "Cat" },
	{ id = "pout", name = "Pout" },
	{ id = "frown", name = "Frown" },
	{ id = "firm", name = "Firm" },
	{ id = "gasp", name = "Gasp" },
	{ id = "shout", name = "Shout" },
	{ id = "grit", name = "Gritted Teeth" },
	{ id = "fang", name = "One Fang" },
	{ id = "fangs", name = "Fangs" },
	{ id = "shark", name = "Shark Teeth" },
	{ id = "bite", name = "Bitten Lip" },
	{ id = "tongue", name = "Tongue Out" },
	{ id = "blep", name = "Cat Tongue" },
	{ id = "whistle", name = "Whistling" },
	{ id = "gum", name = "Bubblegum" },
	{ id = "lolly", name = "Lollipop" },
	{ id = "lips", name = "Painted Lips" },
	{ id = "straw", name = "Straw" },
	{ id = "stitched", name = "Stitched" },
	{ id = "p_smile", name = "Drawn Smile" },
	{ id = "p_calm", name = "Drawn Line" },
	{ id = "p_smirk", name = "Drawn Smirk" },
	{ id = "p_lash", name = "Drawn Small Smile" },
	{ id = "p_stern", name = "Drawn Frown" },
	{ id = "p_grin", name = "Drawn Grin" },
}
-- on the jaw (modelled pieces, in the hair's colour)
Looks.BEARD = {
	{ id = "none", name = "Clean shaven" },
	{ id = "full", name = "Full Beard" },
	{ id = "boxed", name = "Short Boxed Beard" },
	{ id = "moustache", name = "Moustache" },
	{ id = "goatee", name = "Goatee" },
	{ id = "chops", name = "Moustache and Chops" },
}
Looks.EYES = {
	{ id = "brown", name = "Brown", color = { 132, 80, 46 } },
	{ id = "dark", name = "Near Black", color = { 66, 50, 52 } },
	{ id = "hazel", name = "Hazel", color = { 166, 124, 58 } },
	{ id = "honey", name = "Honey", color = { 214, 158, 72 } },
	{ id = "amber", name = "Amber", color = { 238, 162, 40 } },
	{ id = "gold", name = "Gold", color = { 250, 208, 70 } },
	{ id = "green", name = "Green", color = { 74, 164, 92 } },
	{ id = "serpent", name = "Jade", color = { 69, 208, 142 } },
	{ id = "teal", name = "Teal", color = { 38, 172, 172 } },
	{ id = "glacier", name = "Glacier", color = { 104, 210, 240 } },
	{ id = "blue", name = "Blue", color = { 66, 130, 230 } },
	{ id = "navy", name = "Deep Blue", color = { 60, 78, 170 } },
	{ id = "violet", name = "Violet", color = { 154, 96, 222 } },
	{ id = "rose", name = "Rose", color = { 226, 98, 144 } },
	{ id = "pink", name = "Pink", color = { 250, 150, 190 } },
	{ id = "crimson", name = "Crimson", color = { 212, 44, 56 } },
	{ id = "ember", name = "Ember", color = { 240, 104, 40 } },
	{ id = "grey", name = "Grey", color = { 146, 154, 168 } },
	{ id = "silver", name = "Silver", color = { 208, 216, 230 } },
}
-- the other eye's: the same, or a colour of its own
Looks.EYES2 = { { id = "same", name = "Same as the first" } }
for _, e in Looks.EYES do table.insert(Looks.EYES2, e) end
Looks.BROWS = {
	{ id = "straight", name = "Straight" },
	{ id = "soft", name = "Soft" },
	{ id = "arched", name = "Arched" },
	{ id = "thin", name = "Thin" },
	{ id = "thick", name = "Thick" },
	{ id = "bushy", name = "Bushy" },
	{ id = "flat", name = "Flat" },
	{ id = "angled", name = "Angled" },
	{ id = "swept", name = "Swept Up" },
	{ id = "forked", name = "Sharp" },
	{ id = "slit", name = "Cut" },
	{ id = "short", name = "Short" },
	{ id = "worried", name = "Worried" },
	{ id = "heavy", name = "Heavy" },
	{ id = "wave", name = "Waved" },
	{ id = "long", name = "Long and Drooping" },
	{ id = "joined", name = "Nearly Joined" },
	{ id = "double", name = "Double Line" },
	{ id = "flame", name = "Flame" },
	{ id = "dots", name = "Two Dots" },
	{ id = "none", name = "None" },
}

--[[ what's worn on the torso (and sleeves): each style is a set of shells over the R6 parts.
	sleeves  none | short | long | rolled | bell | layered | wide | puffy | mail
	the rest are pieces R6Rig.dressTop adds (open, collar = true|high|flare|fur|sailor|
	mandarin|hanbok|rib, hood, belt = true|rope|sash|pouches, tails = knee|ankle|tatter,
	robe = knee|long|split, runes, mantle, stole, surcoat, lamellar, straps, ...) ]]
Looks.TOPS = {
	-- everyday
	{ id = "tee", name = "T-shirt", group = "Everyday", civ = true, sleeves = "short" },
	{ id = "graphic_tee", name = "Gate-Print Tee", group = "Everyday", civ = true, sleeves = "short", print = true },
	{ id = "longsleeve", name = "Long Sleeve", group = "Everyday", civ = true, sleeves = "long" },
	{ id = "tank", name = "Tank Top", group = "Everyday", civ = true, sleeves = "none" },
	{ id = "turtleneck", name = "Turtleneck", group = "Everyday", civ = true, sleeves = "long", highNeck = true },
	{ id = "hoodie", name = "Hoodie", group = "Everyday", civ = true, cls = "assassin", sleeves = "long", hood = true, pocket = true, strings = true },
	{ id = "sleeveless_hoodie", name = "Sleeveless Hoodie", group = "Everyday", civ = true, sleeves = "none", hood = true, pocket = true },
	{ id = "tracksuit", name = "Tracksuit Jacket", group = "Everyday", civ = true, sleeves = "long", stripes = true, zips = true, collar = "mandarin" },
	{ id = "windbreaker", name = "Colour-Block Windbreaker", group = "Everyday", civ = true, sleeves = "long", colorblock = true, zips = true, collar = "mandarin" },
	{ id = "varsity", name = "Varsity Jacket", group = "Everyday", civ = true, sleeves = "long", sleeveTrim = true, collar = "rib", rib = true, buttons = "single", letter = true },
	{ id = "puffer", name = "Puffer Jacket", group = "Everyday", civ = true, sleeves = "puffy", bulk = true, bands = true, collar = "mandarin", zips = true },
	{ id = "cardigan", name = "Cardigan", group = "Everyday", civ = true, sleeves = "long", open = true, shirt = "white", buttons = "edge" },
	{ id = "apron", name = "Shop Apron", group = "Everyday", civ = true, sleeves = "short", apron = true },
	{ id = "chef", name = "Chef's Jacket", group = "Everyday", civ = true, sleeves = "long", buttons = "double", collar = "mandarin", cuffs = "trim" },
	-- coats and jackets
	{ id = "jacket", name = "Bomber Jacket", group = "Coats", civ = true, sleeves = "long", open = true, collar = true, rib = true },
	{ id = "leather", name = "Leather Jacket", group = "Coats", civ = true, cls = "fighter,assassin", sleeves = "long", open = true, collar = true, zips = true, leather = true },
	{ id = "coat", name = "Long Coat", group = "Coats", civ = true, cls = "fighter,mage", sleeves = "long", open = true, collar = true, tails = "knee" },
	{ id = "trench", name = "Trench Coat", group = "Coats", civ = true, cls = "ranger", sleeves = "long", open = true, collar = true, tails = "knee", belt = true },
	{ id = "fur_coat", name = "Hunter's Fur-Collar Coat", group = "Coats", cls = "fighter,ranger,tanker", sleeves = "long", open = true, collar = "fur", tails = "knee", belt = true, cuffs = "fur", bulk = true },
	{ id = "raid_coat", name = "Raid Leader's Coat", group = "Coats", cls = "fighter,tanker", sleeves = "long", buttons = "double", epaulettes = true, collar = "mandarin", tails = "knee", belt = true, cuffs = "trim", bulk = true },
	{ id = "duster", name = "Gate Duster", group = "Coats", cls = "ranger,assassin", sleeves = "long", open = true, collar = true, tails = "ankle", mantle = "short", belt = "pouches" },
	-- uniforms
	{ id = "suit", name = "Suit Jacket", group = "Uniforms", civ = true, sleeves = "long", open = true, tie = true, collar = true },
	{ id = "waistcoat", name = "Waistcoat & Shirt", group = "Uniforms", civ = true, sleeves = "long", waistcoat = true, tie = true },
	{ id = "office_shirt", name = "Office Shirt & Tie", group = "Uniforms", civ = true, sleeves = "rolled", shirtBody = true, tie = true, collar = true },
	{ id = "uniform", name = "School Uniform", group = "Uniforms", civ = true, sleeves = "long", tie = true, collar = true },
	{ id = "blazer", name = "School Blazer", group = "Uniforms", civ = true, sleeves = "long", open = true, shirt = "white", tie = true, crest = true },
	{ id = "sailor", name = "Sailor-Collar Uniform", group = "Uniforms", civ = true, sleeves = "long", collar = "sailor", cuffs = "trim" },
	{ id = "assoc", name = "Association Blazer", group = "Uniforms", sleeves = "long", open = true, tie = true, badge = true, collar = true },
	{ id = "assoc_field", name = "Association Field Jacket", group = "Uniforms", sleeves = "long", pockets = true, armband = true, badge = true, collar = "mandarin", zips = true, belt = "pouches", bulk = true },
	{ id = "assoc_officer", name = "Association Officer's Coat", group = "Uniforms", sleeves = "long", buttons = "double", epaulettes = true, badge = true, collar = true, tails = "knee", belt = true, cuffs = "trim" },
	{ id = "guild", name = "Guild Uniform", group = "Uniforms", cls = "fighter", sleeves = "long", collar = true, emblem = true, belt = true },
	{ id = "guild_fighter", name = "Guild Uniform: Vanguard", group = "Uniforms", cls = "fighter", sleeves = "long", collar = "mandarin", emblem = true, belt = "sash", bracers = true, sidePanel = true },
	{ id = "guild_mage", name = "Guild Uniform: Arcanist", group = "Uniforms", cls = "mage", sleeves = "bell", collar = "high", emblem = "circle", robe = "knee", belt = "sash", runes = "small" },
	{ id = "guild_assassin", name = "Guild Uniform: Shadow", group = "Uniforms", cls = "assassin", sleeves = "long", collar = "high", straps = true, wraps = true, emblem = true, belt = "sash" },
	{ id = "guild_tank", name = "Guild Uniform: Bulwark", group = "Uniforms", cls = "tanker", sleeves = "long", quilt = true, emblem = "big", collar = "mandarin", bulk = true, belt = true },
	{ id = "guild_ranger", name = "Guild Uniform: Pathfinder", group = "Uniforms", cls = "ranger", sleeves = "rolled", hood = true, emblem = true, pockets = true, belt = "pouches" },
	{ id = "guild_healer", name = "Guild Uniform: Mender", group = "Uniforms", cls = "healer", sleeves = "long", stole = true, emblem = "cross", collar = "mandarin", tails = "knee", cuffs = "trim" },
	-- robes
	{ id = "robe", name = "Mage's Robe", group = "Robes", cls = "mage", sleeves = "bell", robe = "long", hood = true, belt = "sash", runes = "small" },
	{ id = "battle_robe", name = "Battle-Mage Robe", group = "Robes", cls = "mage", sleeves = "long", bracers = true, robe = "split", mantle = "plate", belt = "pouches", runes = true, collar = "mandarin" },
	{ id = "archmage", name = "Archmage Robe", group = "Robes", cls = "mage", sleeves = "layered", robe = "long", collar = "high", belt = "sash", runes = true, mantle = true },
	{ id = "priest", name = "Priest's Vestments", group = "Robes", cls = "healer", sleeves = "bell", robe = "long", stole = true, emblem = "sun", collar = "mandarin" },
	{ id = "monk", name = "Monk's Robe", group = "Robes", cls = "healer,fighter", sleeves = "wide", wrap = true, robe = "long", belt = "rope", kesa = true },
	{ id = "travel_robe", name = "Hooded Travelling Robe", group = "Robes", cls = "mage,ranger", sleeves = "long", robe = "long", hood = true, cloak = true, belt = "pouches" },
	{ id = "sorcerer", name = "Sorcerer's Coat", group = "Robes", cls = "mage", sleeves = "long", cuffs = "rune", open = true, shirt = "col", collar = "flare", tails = "ankle", runes = true },
	{ id = "ritual", name = "Ritual Robe", group = "Robes", cls = "mage,healer", sleeves = "bell", robe = "long", tabard = true, hood = true, belt = "sash", runes = "column" },
	{ id = "summoner", name = "Summoner's Robe", group = "Robes", cls = "mage", sleeves = "layered", robe = "long", collar = "high", emblem = "circle", belt = "rope", runes = "small" },
	-- combat wear
	{ id = "tactical", name = "Tactical Shirt", group = "Combat", cls = "ranger,tanker", sleeves = "long", pockets = true },
	{ id = "jerkin", name = "Padded Jerkin", group = "Combat", cls = "fighter,tanker,ranger", sleeves = "long", quilt = true, collar = "mandarin", belt = true },
	{ id = "gi", name = "Martial Gi", group = "Combat", civ = true, cls = "fighter", sleeves = "wide", wrap = true, belt = "rope" },
	{ id = "brawler_vest", name = "Brawler's Vest", group = "Combat", cls = "fighter", sleeves = "none", vest = true, wraps = true, belt = "sash" },
	{ id = "knight_surcoat", name = "Knight's Surcoat", group = "Combat", cls = "tanker,fighter", sleeves = "mail", surcoat = "diamond", belt = true },
	{ id = "templar", name = "Holy Tabard", group = "Combat", cls = "healer,tanker", sleeves = "mail", surcoat = "cross", belt = true, mantle = true },
	{ id = "lamellar", name = "Lamellar Coat", group = "Combat", cls = "fighter,tanker", sleeves = "long", lamellar = true, collar = "mandarin" },
	{ id = "assassin_garb", name = "Assassin's Garb", group = "Combat", cls = "assassin", sleeves = "long", wraps = true, straps = true, collar = "high", belt = "sash", sidePanel = true },
	{ id = "shadow_cloak", name = "Shadow Cloak-Coat", group = "Combat", cls = "assassin", sleeves = "long", collar = "high", tails = "tatter", hood = true, straps = true, runes = "small" },
	{ id = "ranger_leathers", name = "Ranger Leathers", group = "Combat", cls = "ranger", sleeves = "rolled", vest = true, laces = true, bracers = true, belt = "pouches", hood = true },
	{ id = "medic", name = "Healer's Coat", group = "Combat", civ = true, cls = "healer", sleeves = "long", open = true, collar = true, tails = "knee", cross = true, pockets = true },
	-- traditional (Korean hanbok-inspired)
	{ id = "hanbok", name = "Hanbok Jacket", group = "Traditional", civ = true, sleeves = "wide", collar = "hanbok", cuffs = "white" },
	{ id = "durumagi", name = "Hanbok Overcoat", group = "Traditional", civ = true, cls = "mage,healer", sleeves = "wide", collar = "hanbok", robe = "long", cuffs = "white" },
	-- (gear tiers) long coats and robes whose skirts reach the shins or the floor: a coat's skirt is
	-- one mesh open at the front (coatSkirt), a robe's train swings behind (trail)
	{ id = "war_coat", name = "Warden's Long Coat", group = "Coats", cls = "fighter,tanker", sleeves = "long", collar = "mandarin", buttons = "double", coatSkirt = "long", belt = true, cuffs = "trim" },
	{ id = "arming_coat", name = "Arming Coat", group = "Combat", cls = "fighter,tanker", sleeves = "long", quilt = true, collar = "mandarin", coatSkirt = "knee", cuffs = "trim" },
	{ id = "wayfarer_coat", name = "Wayfarer's Coat", group = "Coats", cls = "ranger", sleeves = "rolled", collar = true, coatSkirt = "knee", mantle = "short", belt = "pouches", hood = true },
	{ id = "shade_coat", name = "Shade Long Coat", group = "Combat", cls = "assassin", sleeves = "long", collar = "high", coatSkirt = "long", straps = true, belt = "sash", runes = "small" },
	{ id = "high_robe", name = "High Robe", group = "Robes", cls = "mage,healer", sleeves = "layered", robe = "long", trail = true, collar = "high", belt = "sash", runes = "column" },
	{ id = "star_robe", name = "Starcaller's Robe", group = "Robes", cls = "mage", sleeves = "bell", robe = "long", trail = true, collar = "flare", runes = true },
	{ id = "cleric_robe", name = "Cleric's Robe", group = "Robes", cls = "healer", sleeves = "wide", robe = "long", stole = true, tabard = true, collar = "mandarin", emblem = "sun" },
	{ id = "dawn_robe", name = "Robe of the Dawn", group = "Robes", cls = "healer", sleeves = "layered", robe = "long", trail = true, collar = "high", stole = true, emblem = "sun", runes = "small" },
	-- the raid sets (modelled pieces: Hunter/GarbSets)
	{ id = "vesper_jacket", raid = true, name = "Vesper Jacket", group = "Raid sets", cls = "assassin", sleeves = "long", hood = true },
	{ id = "sable_coat", raid = true, name = "Sable Coat", group = "Raid sets", cls = "fighter", sleeves = "long" },
	{ id = "rook_mantle", raid = true, name = "Rook Mantle", group = "Raid sets", cls = "fighter", sleeves = "long" },
	{ id = "ione_coat", raid = true, name = "Ione Coat", group = "Raid sets", cls = "mage", sleeves = "long" },
	{ id = "lyra_tunic", raid = true, name = "Lyra Capelet", group = "Raid sets", cls = "healer", sleeves = "long", hood = true },
	{ id = "tor_plate", raid = true, name = "Tor Plate", group = "Raid sets", cls = "tanker", sleeves = "long" },
	{ id = "redline_jacket", raid = true, name = "Redline Jacket", group = "Raid sets", cls = "ranger", sleeves = "long", hood = true },
}
Looks.BOTTOMS = {
	{ id = "jeans", name = "Jeans", civ = true, seams = true },
	{ id = "slacks", name = "Slacks", civ = true, crease = true },
	{ id = "cargo", name = "Cargo Pants", civ = true, cls = "ranger,tanker,fighter", pockets = true },
	{ id = "joggers", name = "Joggers", civ = true, cls = "assassin", cuffs = true },
	{ id = "track_pants", name = "Track Pants", civ = true, stripes = true, cuffs = true },
	{ id = "shorts", name = "Shorts", civ = true, short = true },
	{ id = "ripped", name = "Ripped Jeans", civ = true, rips = true, seams = true },
	{ id = "wide", name = "Wide Trousers", civ = true, cls = "fighter", wide = true },
	{ id = "baji", name = "Hanbok Trousers", civ = true, wide = true, ties = true },
	{ id = "hakama", name = "Hakama", civ = true, cls = "fighter", hakama = true },
	{ id = "skirt", name = "Pleated Skirt", civ = true, skirt = "pleat" },
	{ id = "long_skirt", name = "Long Skirt", civ = true, cls = "healer", skirt = "long" },
	{ id = "tactical_skirt", name = "Tactical Skirt", cls = "assassin,ranger", skirt = "pleat", pockets = true },
	{ id = "tactical_pants", name = "Tactical Pants", cls = "tanker,ranger,fighter", pockets = true, kneepads = true, holster = true },
	{ id = "leather_pants", name = "Laced Leather Trousers", cls = "fighter,assassin,mage", laces = true, leather = true },
	{ id = "breeches", name = "Ranger Breeches", cls = "ranger", straps = true, leather = true },
	{ id = "wrapped", name = "Wrapped Trousers", cls = "assassin", wraps = true },
	{ id = "robe_skirt", name = "Robe Skirt", cls = "mage,healer", robe = "ankle" },
	{ id = "long_robe", name = "Long Robe Hem", cls = "mage,healer", robe = "floor" },
	{ id = "split_robe", name = "Split Robe over Trousers", cls = "mage,fighter", robe = "split" },
	{ id = "armored", name = "Armored Greaves", cls = "tanker,fighter", plates = true },
	{ id = "armored_skirt", name = "Armored Skirt", cls = "tanker,fighter", tassets = true },
	{ id = "plate_legs", name = "Full Plate Legs", cls = "tanker", plates = true, cuisses = true },
	{ id = "chain_skirt", name = "Mail Skirt", cls = "tanker,healer", mail = true },
	{ id = "vesper_trousers", raid = true, name = "Vesper Trousers", cls = "assassin" },
	{ id = "sable_skirts", raid = true, name = "Sable Split Skirts", cls = "fighter" },
	{ id = "rook_trousers", raid = true, name = "Rook Trousers", cls = "fighter" },
	{ id = "ione_tails", raid = true, name = "Ione Coat Tails", cls = "mage" },
	{ id = "lyra_trousers", raid = true, name = "Lyra Trousers and Stole", cls = "healer" },
	{ id = "tor_tassets", raid = true, name = "Tor Tassets and Tabard", cls = "tanker" },
	{ id = "redline_tails", raid = true, name = "Redline Feather Tails", cls = "ranger" },
}
Looks.SHOES = {
	{ id = "sneakers", name = "Sneakers", civ = true },
	{ id = "hightops", name = "High-Top Sneakers", civ = true, high = true },
	{ id = "runners", name = "Running Shoes", civ = true, trimSole = true },
	{ id = "dress", name = "Dress Shoes", civ = true, cls = "healer" },
	{ id = "loafers", name = "Loafers", civ = true, low = true, loafer = true },
	{ id = "sandals", name = "Sandals", civ = true, low = true },
	{ id = "geta", name = "Wooden Clogs", civ = true, low = true, wood = true },
	{ id = "boots", name = "Combat Boots", civ = true, cls = "fighter,ranger,tanker", tall = true },
	{ id = "knee_boots", name = "Tall Riding Boots", civ = true, cls = "ranger,mage,fighter", knee = true },
	{ id = "tabi", name = "Split-Toe Wraps", cls = "assassin", tabi = true },
	{ id = "curled", name = "Pointed Mage Shoes", cls = "mage,healer", curled = true },
	{ id = "sabatons", name = "Armored Sabatons", cls = "tanker", tall = true, metal = true },
	{ id = "greaves", name = "Greaved War Boots", cls = "tanker,fighter", knee = true, metal = true },
	{ id = "shade_boots", name = "Shade Wrapped Boots", cls = "assassin", tabi = true, straps = true },
	{ id = "ranger_boots", name = "Wayfarer's Boots", cls = "ranger", knee = true, furCuff = true },
	{ id = "vesper_boots", raid = true, name = "Vesper Shin Guards", cls = "assassin", knee = true },
	{ id = "sable_boots", raid = true, name = "Sable Boots", cls = "fighter", knee = true },
	{ id = "rook_boots", raid = true, name = "Rook Boots", cls = "fighter", knee = true },
	{ id = "ione_boots", raid = true, name = "Ione Shoes", cls = "mage", low = true },
	{ id = "lyra_boots", raid = true, name = "Lyra Boots", cls = "healer", knee = true },
	{ id = "tor_greaves", raid = true, name = "Tor Greaves", cls = "tanker", knee = true, metal = true },
	{ id = "redline_boots", raid = true, name = "Redline Boots", cls = "ranger", knee = true },
	{ id = "war_boots", name = "Rune-Lit War Boots", cls = "fighter,tanker", knee = true, metal = true, rune = true },
}
-- on the hands (old saves: `gloves = true` is "gloves", false is "none")
Looks.GLOVES = {
	{ id = "none", name = "Bare hands", civ = true },
	{ id = "gloves", name = "Black Gloves", civ = true },
	{ id = "leather", name = "Leather Gloves", civ = true, cls = "fighter,ranger" },
	{ id = "fingerless", name = "Fingerless Gloves", civ = true, cls = "assassin,ranger" },
	{ id = "work", name = "Work Gloves", civ = true },
	{ id = "silk", name = "White Formal Gloves", civ = true, cls = "healer" },
	{ id = "medical", name = "Medical Gloves", civ = true, cls = "healer" },
	{ id = "wraps", name = "Hand Wraps", cls = "fighter,assassin" },
	{ id = "long", name = "Long Gloves", cls = "mage,assassin" },
	{ id = "mage", name = "Rune Gloves", cls = "mage" },
	{ id = "bracers", name = "Leather Bracers", cls = "ranger,fighter" },
	{ id = "gauntlets", name = "Plate Gauntlets", cls = "tanker,fighter" },
	{ id = "claws", name = "Clawed Gauntlets", cls = "assassin" },
	{ id = "rune_gauntlets", name = "Rune Gauntlets", cls = "fighter,tanker" },
	{ id = "shade_claws", name = "Shade Claws", cls = "assassin" },
	{ id = "ward_gloves", name = "Warding Gloves", cls = "healer,mage" },
	{ id = "tor_bracers", raid = true, name = "Tor Bracers", cls = "tanker" },
	{ id = "rook_bracers", raid = true, name = "Rook Bracers", cls = "fighter" },
	{ id = "redline_bracers", raid = true, name = "Redline Bracers", cls = "ranger" },
}
-- Hunter gear over the clothes (the look only; real gear is bought in a life)
Looks.ARMOR = {
	{ id = "none", name = "No armor" },
	{ id = "vest", name = "Raid Vest", cls = "ranger,tanker" },
	{ id = "harness", name = "Strap Harness", cls = "assassin,ranger" },
	{ id = "leather_armor", name = "Leather Cuirass", cls = "ranger,assassin,fighter" },
	{ id = "shadow_leather", name = "Shadow Leathers", cls = "assassin" },
	{ id = "archer_guard", name = "Archer's Guard", cls = "ranger" },
	{ id = "mage_bracers", name = "Mage's Rune Bracers", cls = "mage" },
	{ id = "cloak", name = "Shoulder Cloak", cls = "mage,ranger" },
	{ id = "pauldrons", name = "Pauldrons", cls = "fighter" },
	{ id = "single_pauldron", name = "War Pauldron", cls = "fighter" },
	{ id = "breastplate", name = "Breastplate", cls = "fighter,healer" },
	{ id = "chainmail", name = "Chainmail", cls = "tanker,healer" },
	{ id = "brigandine", name = "Riveted Brigandine", cls = "fighter,tanker" },
	{ id = "scale", name = "Scale Armor", cls = "fighter,tanker" },
	{ id = "plate", name = "Plate Cuirass", cls = "fighter,tanker" },
	{ id = "heavy", name = "Tank Armor", cls = "tanker" },
	{ id = "full_plate", name = "Full Plate", cls = "tanker" },
	{ id = "holy_plate", name = "Gilded Holy Plate", cls = "healer,tanker" },
	{ id = "spiked", name = "Spiked Plate", cls = "fighter,tanker" },
	{ id = "dragon_scale", name = "Dragon-Scale Armor", cls = "fighter" },
	{ id = "bone", name = "Trophy Bone Armor", cls = "fighter,assassin" },
	{ id = "sable_pauldrons", raid = true, name = "Sable Volcanic Pauldrons", cls = "fighter" },
	{ id = "tor_pauldrons", raid = true, name = "Tor Pauldrons", cls = "tanker" },
}
--[[ the gear tiers' armour: a recipe of pieces per class and rank (R6Rig tierArmor draws them)
		chest      padded | leather | shadow | brigandine | mail | plate | muscle | ornate | breast
		shoulders  leather | round | plate | layered | winged   (one = true: the left only)
		gorget, fur (a fur mantle), mantle ("cloth" | "feather"), tassets ("leather" | "plate"),
		greaves ("leather" | "plate"), knees, bracers ("leather" | "plate" | "rune" | "wrap"),
		belt ("plain" | "pouches" | "ornate" | "book"), straps (1 | 2), knives, guard (an archer's
		chest guard), vest (a raid vest)
		trim       "metal" | "neon": edging on the plates; runes n: glowing inlays; core: a glowing
		           heart on the chest; sun: a holy sun on it; big: the shoulders' size ]]
local TIER_ARMOR = {
	fighter = {
		{ "Recruit's Padded Kit", { shoulders = "leather", one = true, bracers = "leather", belt = "pouches", straps = 1 } },
		{ "Brigand Leathers", { chest = "leather", shoulders = "leather", bracers = "leather", belt = "plain", knees = true } },
		{ "Vanguard Half-Plate", { chest = "brigandine", shoulders = "plate", tassets = "leather", greaves = "plate", belt = "plain", trim = "metal" } },
		{ "Knight-Errant Plate", { chest = "muscle", shoulders = "layered", gorget = true, tassets = "plate", greaves = "plate", belt = "ornate", trim = "metal" } },
		{ "Blademaster's Warplate", { chest = "muscle", shoulders = "layered", big = 1.08, gorget = true, tassets = "plate", greaves = "plate", belt = "ornate", trim = "neon", runes = 3 } },
		{ "Warlord's Crimson Plate", { chest = "ornate", shoulders = "winged", big = 1.12, gorget = true, fur = true, tassets = "plate", greaves = "plate", belt = "ornate", trim = "neon", runes = 5, core = true } },
	},
	mage = {
		{ "Apprentice's Satchel", { belt = "book", straps = 1 } },
		{ "Initiate's Rune Cuffs", { bracers = "rune", belt = "book" } },
		{ "Battle-Mage Mantle", { shoulders = "round", bracers = "rune", belt = "pouches", trim = "neon" } },
		{ "Arcanist's Mantle", { mantle = "cloth", bracers = "rune", belt = "ornate", runes = 2, trim = "neon" } },
		{ "Archmage's Regalia", { shoulders = "round", big = 1.08, mantle = "cloth", bracers = "rune", belt = "ornate", runes = 4, trim = "neon", core = true } },
		{ "Starcaller's Regalia", { shoulders = "winged", bracers = "rune", gorget = true, belt = "ornate", runes = 6, trim = "neon", core = true } },
	},
	assassin = {
		{ "Initiate's Wraps", { straps = 1, bracers = "wrap" } },
		{ "Nightrunner Harness", { straps = 2, bracers = "leather", knives = true } },
		{ "Night Blade Leathers", { chest = "shadow", shoulders = "leather", one = true, bracers = "leather", knives = true } },
		{ "Silent Fang Leathers", { chest = "shadow", shoulders = "layered", one = true, bracers = "leather", straps = 2, greaves = "leather", runes = 1 } },
		{ "Veilwalker's Shadowplate", { chest = "shadow", shoulders = "layered", one = true, bracers = "plate", greaves = "leather", straps = 2, runes = 3, trim = "neon" } },
		{ "Nightfall Raiment", { chest = "shadow", shoulders = "winged", one = true, bracers = "plate", greaves = "plate", straps = 2, runes = 5, trim = "neon", core = true } },
	},
	tanker = {
		{ "Shieldbearer's Vest", { vest = true, knees = true } },
		{ "Mail and Pauldrons", { chest = "mail", shoulders = "plate", belt = "plain" } },
		{ "Bulwark Plate", { chest = "plate", shoulders = "layered", gorget = true, tassets = "plate", greaves = "plate", belt = "plain" } },
		{ "Ironwall Plate", { chest = "plate", shoulders = "layered", big = 1.12, gorget = true, tassets = "plate", greaves = "plate", belt = "ornate", trim = "metal" } },
		{ "Iron Fortress Plate", { chest = "ornate", shoulders = "layered", big = 1.18, gorget = true, tassets = "plate", greaves = "plate", belt = "ornate", trim = "neon", runes = 3 } },
		{ "Aegis Titan Plate", { chest = "ornate", shoulders = "winged", big = 1.2, gorget = true, tassets = "plate", greaves = "plate", belt = "ornate", trim = "neon", runes = 5, core = true } },
	},
	ranger = {
		{ "Scout's Webbing", { straps = 1, belt = "pouches" } },
		{ "Tracker's Guard", { shoulders = "leather", one = true, guard = true, bracers = "leather" } },
		{ "Pathfinder Leathers", { chest = "leather", shoulders = "leather", one = true, bracers = "leather", belt = "pouches", knees = true } },
		{ "Wayfarer's Leaf-Mail", { chest = "leather", shoulders = "layered", one = true, bracers = "leather", greaves = "leather", belt = "pouches", runes = 1 } },
		{ "Windrunner's Leaf-Plate", { chest = "leather", shoulders = "layered", bracers = "rune", greaves = "leather", belt = "ornate", runes = 3, trim = "neon" } },
		{ "Starfall Leaf-Plate", { chest = "ornate", shoulders = "winged", bracers = "rune", greaves = "plate", belt = "ornate", runes = 5, trim = "neon", core = true } },
	},
	healer = {
		{ "Medic's Webbing", { straps = 1, belt = "pouches" } },
		{ "Mender's Cuffs", { bracers = "rune", belt = "plain" } },
		{ "Cleric's Mail", { chest = "mail", belt = "plain" } },
		{ "Templar's Breastplate", { chest = "breast", shoulders = "round", belt = "ornate", trim = "metal", runes = 1 } },
		{ "High Priest's Holy Plate", { chest = "muscle", shoulders = "layered", gorget = true, belt = "ornate", trim = "neon", runes = 3, sun = true } },
		{ "Dawn Saint's Holy Plate", { chest = "ornate", shoulders = "winged", gorget = true, tassets = "plate", greaves = "plate", belt = "ornate", trim = "neon", runes = 5, core = true, sun = true } },
	},
}
local CLASS_ORDER = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
local CLASS_LABEL = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }
local LETTERS = { "E", "D", "C", "B", "A", "S" }
for _, cls in CLASS_ORDER do
	for r, a in TIER_ARMOR[cls] do
		table.insert(Looks.ARMOR, { id = cls .. "_" .. string.lower(LETTERS[r]) .. "_armor", name = a[1], cls = cls, group = CLASS_LABEL[cls] .. " tiers", tier = r, set = a[2] })
	end
end
-- the weapon a look carries in the creator: the workshop weapons (★). A life's own weapon,
-- whatever its rarity, replaces it in the city (Hunter/Weapons.luau)
local Weapons = require(script.Parent:WaitForChild("Weapons"))
local Accessories = require(script.Parent:WaitForChild("Accessories"))
local CrownSets = require(script.Parent:WaitForChild("CrownSets"))
Looks.Accessories = Accessories
Looks.MAX_ACCESSORIES = Accessories.MAX_WORN
Looks.WEAPONS = { { id = "none", name = "Unarmed" } }
for _, w in Weapons.list do
	if w.price then
		table.insert(Looks.WEAPONS, { id = w.id, name = w.name, family = w.family })
	end
end
-- on the face and around the neck (coversFace: hides part of the face on purpose)
Looks.EXTRAS = {
	{ id = "none", name = "Nothing", civ = true },
	{ id = "glasses", name = "Glasses", civ = true },
	{ id = "round_glasses", name = "Round Glasses", civ = true },
	{ id = "shades", name = "Sunglasses", civ = true, coversFace = true },
	{ id = "monocle", name = "Monocle", civ = true },
	{ id = "visor", name = "Tactical Visor", cls = "ranger,tanker" },
	{ id = "eyepatch", name = "Eyepatch", coversFace = true },
	{ id = "mask", name = "Face Mask", civ = true, coversFace = true },
	{ id = "medical", name = "Medical Mask", civ = true, coversFace = true },
	{ id = "half_mask", name = "Raider's Half Mask", cls = "assassin", coversFace = true },
	{ id = "demon_mask", name = "Demon Half Mask", cls = "assassin,fighter", coversFace = true },
	{ id = "face_veil", name = "Face Veil", cls = "assassin,healer", coversFace = true },
	{ id = "respirator", name = "Respirator", cls = "tanker", coversFace = true },
	{ id = "gaiter", name = "Neck Gaiter", civ = true, cls = "ranger,assassin" },
	{ id = "scarf", name = "Scarf", civ = true },
	{ id = "headband", name = "Headband", civ = true, cls = "fighter" },
	{ id = "cap", name = "Cap", civ = true },
	{ id = "beanie", name = "Beanie", civ = true },
	{ id = "earpiece", name = "Association Comm Unit" },
	{ id = "headset", name = "Headset Mic", civ = true },
	{ id = "earrings", name = "Hair Pins", civ = true },
	{ id = "crystal_earring", name = "Mana-Crystal Hairpin", cls = "mage" },
	{ id = "ear_cuffs", name = "Hair Cuffs", civ = true },
	{ id = "choker", name = "Choker", civ = true },
	{ id = "necklace", name = "Pendant", civ = true, cls = "healer,mage" },
	{ id = "bead_necklace", name = "Bead Necklace", civ = true, cls = "healer" },
	{ id = "dog_tags", name = "Dog Tags", civ = true, cls = "tanker,fighter" },
	{ id = "lanyard", name = "ID Lanyard", civ = true },
	{ id = "bandage", name = "Bandaged Cheek", civ = true },
	{ id = "nose_band", name = "Face Plaster", civ = true },
}

-- marks on the face: scars a Gate left, freckles, paint (drawn on the face plate)
Looks.MARKS = {
	{ id = "none", name = "None" },
	{ id = "freckles", name = "Freckles" },
	{ id = "beauty", name = "Beauty Mark" },
	{ id = "mole_eye", name = "Moles Under the Eye" },
	{ id = "blush", name = "Blush" },
	{ id = "dark_circles", name = "Dark Circles" },
	{ id = "plasters", name = "Plasters" },
	{ id = "nose_plaster", name = "Plaster on the Nose" },
	{ id = "whiskers", name = "Whiskers" },
	{ id = "glitter", name = "Glitter" },
	{ id = "moon", name = "Moon on the Brow" },
	{ id = "star", name = "Star" },
	{ id = "heart", name = "Heart" },
	{ id = "tear", name = "Tear" },
	{ id = "tear_lines", name = "Tear Lines" },
	{ id = "scar_eye", name = "Scar Over the Eye" },
	{ id = "scar_cheek", name = "Cheek Scar" },
	{ id = "scar_nose", name = "Scar Across the Face" },
	{ id = "scar_cross", name = "Crossed Scar" },
	{ id = "scar_lip", name = "Split-Lip Scar" },
	{ id = "scar_jaw", name = "Jaw Scar" },
	{ id = "claw", name = "Claw Marks" },
	{ id = "burn", name = "Burn Scar" },
	{ id = "lightning", name = "Lightning Scar" },
	{ id = "war_paint", name = "War Paint" },
	{ id = "war_fangs", name = "Fang Paint" },
	{ id = "war_mask", name = "Paint Band" },
	{ id = "war_hand", name = "Painted Hand" },
	{ id = "clan_lines", name = "Clan Lines" },
	{ id = "tiger", name = "Tiger Stripes" },
	{ id = "half_paint", name = "Half-Painted Face" },
	{ id = "gem", name = "Stone on the Brow" },
	{ id = "scales", name = "Scales" },
	{ id = "mana_veins", name = "Mana Veins (glow)", glow = true },
	{ id = "crack", name = "Cracked Light (glow)", glow = true },
	{ id = "runes", name = "Written Light (glow)", glow = true },
	{ id = "third_eye", name = "Third Eye (glow)", glow = true },
}
-- eyes that shine with mana (a glow drawn over the irises, unlit)
Looks.EYE_GLOW = {
	{ id = "none", name = "No glow" },
	{ id = "blue", name = "Mana Blue", color = { 90, 180, 255 } },
	{ id = "red", name = "Red", color = { 255, 60, 60 } },
	{ id = "gold", name = "Gold", color = { 255, 200, 70 } },
	{ id = "violet", name = "Violet", color = { 180, 110, 255 } },
	{ id = "green", name = "Green", color = { 110, 255, 150 } },
	{ id = "white", name = "White", color = { 235, 245, 255 } },
}
-- on the head, over the hair (some cover it; coversFace: a closed helm, on purpose)
Looks.HEADWEAR = {
	{ id = "none", name = "Nothing", civ = true },
	{ id = "bandana", name = "Bandana", civ = true, cls = "fighter,ranger" },
	{ id = "headphones", name = "Headphones", civ = true },
	{ id = "lyra_pins", raid = true, name = "Lotus Pins (twin buns)", cls = "healer" },
	{ id = "sable_rings", raid = true, name = "Gold Plait Rings (long braid)", cls = "fighter", onHair = "k_braid" },
	{ id = "hairpin", name = "Crystal Hairpin", civ = true, cls = "mage,healer" },
	{ id = "ribbon", name = "Hair Ribbon", civ = true },
	{ id = "bucket_hat", name = "Bucket Hat", civ = true, hidesHair = true },
	{ id = "beret", name = "Beret", civ = true },
	{ id = "fur_hat", name = "Fur Hat", civ = true, hidesHair = true },
	{ id = "gat", name = "Scholar's Gat", civ = true, cls = "mage" },
	{ id = "sedge_hat", name = "Wanderer's Straw Hat", civ = true, cls = "ranger,assassin" },
	{ id = "festival_mask", name = "Festival Mask (worn aside)", civ = true },
	{ id = "hardhat", name = "Mining Hard Hat", civ = true, hidesHair = true },
	{ id = "goggles", name = "Hunter Goggles", cls = "ranger,tanker" },
	{ id = "officer_cap", name = "Association Officer's Cap", hidesHair = true },
	{ id = "feather_cap", name = "Feathered Ranger Cap", cls = "ranger", hidesHair = true },
	{ id = "mage_hat", name = "Mage's Hat", cls = "mage" },
	{ id = "circlet", name = "Mana Circlet", cls = "mage,healer" },
	{ id = "tiara", name = "Silver Tiara", cls = "healer,mage" },
	{ id = "crown", name = "Raid King's Crown", cls = "fighter,tanker" },
	{ id = "spectral_crown", name = "Spectral Crown (glow)", cls = "mage", combat = true },
	{ id = "halo", name = "Mana Halo (glow)", cls = "healer", combat = true },
	{ id = "healer_veil", name = "Healer's Veil", cls = "healer" },
	{ id = "hood", name = "Hood Up", cls = "ranger,assassin,mage", hidesHair = true, combat = true },
	{ id = "cowl", name = "Deep Cowl", cls = "mage,assassin", hidesHair = true, combat = true },
	{ id = "assassin_wrap", name = "Assassin's Wrap", cls = "assassin", hidesHair = true, combat = true, coversFace = true },
	{ id = "horns", name = "Demon Horns", cls = "fighter,assassin", combat = true },
	{ id = "raid_helmet", name = "Raid Helmet", cls = "tanker,ranger", hidesHair = true, combat = true },
	{ id = "half_helm", name = "Open Half-Helm", cls = "tanker,fighter", hidesHair = true, combat = true },
	{ id = "kabuto", name = "Lamellar Helm", cls = "fighter,tanker", hidesHair = true, combat = true },
	{ id = "winged_helm", name = "Winged Helm", cls = "tanker,healer", hidesHair = true, combat = true },
	{ id = "horned_helm", name = "Horned Helm", cls = "fighter,tanker", hidesHair = true, combat = true },
	{ id = "spiked_helm", name = "Spiked War Helm", cls = "fighter", hidesHair = true, combat = true },
	{ id = "knight_helm", name = "Knight's Helm", cls = "tanker", hidesHair = true, combat = true, coversFace = true },
	-- (gear tiers) helms, hoods, circlets and hats with meshes of their own (tools/blender/kit.py)
	{ id = "crested_helm", name = "Crested Helm", cls = "fighter,tanker", hidesHair = true, combat = true },
	{ id = "champion_helm", name = "Champion's Plumed Helm", cls = "fighter", hidesHair = true, combat = true, coversFace = true },
	{ id = "war_crown", name = "Warlord's Horned Crown", cls = "fighter", combat = true },
	{ id = "great_helm", name = "Great Helm", cls = "tanker", hidesHair = true, combat = true, coversFace = true },
	{ id = "bastion_helm", name = "Bastion Crest Helm", cls = "tanker", hidesHair = true, combat = true, coversFace = true },
	{ id = "aegis_helm", name = "Aegis Winged Helm", cls = "tanker", hidesHair = true, combat = true, coversFace = true },
	{ id = "peaked_hood", name = "Peaked Hood", cls = "assassin,ranger", hidesHair = true, combat = true },
	{ id = "shade_hood", name = "Shade Hood and Mask", cls = "assassin", hidesHair = true, combat = true, coversFace = true },
	{ id = "feather_hood", name = "Feathered Hood", cls = "ranger", hidesHair = true, combat = true },
	{ id = "pointed_hat", name = "Wizard's Pointed Hat", civ = true, cls = "mage" },
	{ id = "ornate_circlet", name = "Ornate Circlet", cls = "mage,healer" },
	{ id = "star_crown", name = "Crown of Stars (glow)", cls = "mage", combat = true },
	{ id = "leaf_circlet", name = "Greenwood Circlet", cls = "ranger" },
	{ id = "mitre", name = "High Priest's Mitre", cls = "healer" },
	{ id = "dawn_crown", name = "Dawn Crown (glow)", cls = "healer", combat = true },
}
-- on the back (combat: never on a civilian)
Looks.BACK = {
	{ id = "none", name = "Nothing", civ = true },
	{ id = "pack", name = "Raid Pack", civ = true, cls = "ranger,tanker" },
	{ id = "school_bag", name = "School Bag", civ = true },
	{ id = "guitar_case", name = "Instrument Case", civ = true },
	{ id = "medic_pack", name = "Medic Pack", civ = true, cls = "healer" },
	{ id = "scrolls", name = "Scroll Case", civ = true, cls = "mage,healer" },
	{ id = "long_scarf", name = "Long Trailing Scarf", civ = true, cls = "assassin,fighter" },
	{ id = "crystal_crate", name = "Crystal Crate", civ = true },
	{ id = "cape", name = "Cape", cls = "fighter,mage" },
	{ id = "long_cape", name = "Commander's Cape", cls = "fighter,tanker" },
	{ id = "half_cape", name = "Duelist's Half Cape", cls = "fighter,assassin" },
	{ id = "tattered", name = "Tattered Cape", cls = "assassin,fighter" },
	{ id = "hooded_cloak", name = "Hooded Cloak", cls = "ranger,mage" },
	{ id = "hood_cloak", name = "Wayfarer's Hood-Up Cloak", cls = "ranger,mage,healer,assassin" },
	{ id = "fur_cape", name = "Fur Mantle Cape", cls = "fighter,tanker" },
	{ id = "banner", name = "Guild Banner", combat = true },
	{ id = "quiver", name = "Quiver", cls = "ranger", combat = true },
	{ id = "bow", name = "Bow on the Back", cls = "ranger", combat = true },
	{ id = "spear", name = "Spear on the Back", cls = "ranger,fighter", combat = true },
	{ id = "sheath", name = "Back Sheath", cls = "fighter", combat = true },
	{ id = "twin_sheaths", name = "Crossed Twin Sheaths", cls = "assassin", combat = true },
	{ id = "greatsword", name = "Greatsword on the Back", cls = "fighter", combat = true },
	{ id = "shield", name = "Back Shield", cls = "tanker", combat = true },
	{ id = "round_shield", name = "Round Shield", cls = "tanker", combat = true },
	{ id = "tower_shield", name = "Tower Shield", cls = "tanker", combat = true },
	{ id = "staff", name = "Staff on the Back", cls = "mage", combat = true },
	{ id = "grimoire", name = "Chained Grimoire", cls = "mage", combat = true },
	{ id = "lantern", name = "Spirit Lantern", cls = "healer", combat = true },
	{ id = "rune_ring", name = "Floating Rune Circle (glow)", cls = "mage", combat = true },
	{ id = "mana_wings", name = "Mana Wings (glow)", cls = "healer,mage", combat = true },
	{ id = "shadow_wings", name = "Shadow Wings (glow)", cls = "assassin", combat = true },
	{ id = "war_cape", name = "Warlord's Layered Cape", cls = "fighter,tanker", combat = true },
	{ id = "rune_cape", name = "Rune-Hemmed Cape (glow)", cls = "fighter,mage" },
	{ id = "star_cloak", name = "Starcloak (glow)", cls = "mage", combat = true },
	{ id = "shade_shroud", name = "Shade Shroud", cls = "assassin", combat = true },
	{ id = "feather_cloak", name = "Feather Cloak", cls = "ranger" },
	{ id = "dawn_cape", name = "Dawn Cape (glow)", cls = "healer", combat = true },
	{ id = "redline_cape", raid = true, name = "Redline Half Cloak", cls = "ranger" },
}
-- mana around the body: particles and a light (the rank's colour, or one you pick)
Looks.AURA = {
	{ id = "none", name = "No aura" },
	{ id = "rank", name = "My Rank's Colour" },
	{ id = "mana", name = "Mana Blue", color = { 90, 170, 255 } },
	{ id = "crimson", name = "Crimson", color = { 255, 60, 70 } },
	{ id = "violet", name = "Violet", color = { 170, 100, 255 } },
	{ id = "gold", name = "Gold", color = { 255, 200, 80 } },
	{ id = "frost", name = "Frost", color = { 170, 230, 255 } },
	{ id = "verdant", name = "Verdant", color = { 110, 230, 130 } },
	{ id = "ember", name = "Ember", color = { 255, 130, 50 } },
	{ id = "void", name = "Void", color = { 70, 44, 110 } },
}
-- the colour of each rank (Spec forms), for the Rank aura: 0 unawakened, 1 E .. 6 S
Looks.RANK_COLORS = {
	[0] = { 200, 200, 210 },
	{ 150, 160, 170 }, { 120, 200, 150 }, { 110, 170, 255 }, { 190, 120, 255 }, { 255, 170, 70 }, { 255, 90, 90 },
}
Looks.RANK_LETTERS = { [0] = "-", "E", "D", "C", "B", "A", "S" }

-- the Hunter classes (the creator's class tabs, "wear your class", the class dice): the colours
-- each wears best, and the weapon families it fights with
Looks.CLASSES = {
	{ id = "fighter", name = "Fighter", color = { 230, 90, 70 }, tops = { "black", "charcoal", "crimson", "brown", "slate", "garnet", "navy" }, trims = { "gold", "red", "orange", "silver", "mana" }, metals = { "slate", "silver", "charcoal", "black", "crimson" }, weapons = { sword = true, katana = true, greatsword = true, axe = true, axes = true, cleaver = true, gauntlets = true, falchion = true } },
	{ id = "mage", name = "Mage", color = { 120, 150, 255 }, tops = { "navy", "shadow", "violet", "royal", "midnight", "plum", "white" }, trims = { "gold", "mana", "violet", "silver", "sky" }, metals = { "gold", "silver", "navy", "shadow" }, weapons = { staff = true, wand = true, orb = true, tome = true, spellblade = true, twinorbs = true, prism = true, hourglass = true, quill = true, runegauntlet = true, runestones = true } },
	{ id = "assassin", name = "Assassin", color = { 170, 100, 230 }, tops = { "black", "charcoal", "shadow", "midnight", "garnet" }, trims = { "violet", "crimson", "red", "silver", "lavender" }, metals = { "black", "charcoal", "shadow" }, weapons = { dagger = true, daggers = true, rapier = true, claws = true, tanto = true, karambit = true, hookswords = true, sickles = true, shuriken = true, tonfa = true } },
	{ id = "tanker", name = "Tanker", color = { 120, 170, 200 }, tops = { "slate", "olive", "charcoal", "navy", "brown", "garnet" }, trims = { "gold", "orange", "mana", "silver" }, metals = { "slate", "silver", "gold", "charcoal" }, weapons = { shield = true, hammer = true, mace = true, halberd = true, warpick = true, bardiche = true, spikeshield = true, roundshield = true, warclub = true, shieldspear = true } },
	{ id = "ranger", name = "Ranger", color = { 110, 200, 120 }, tops = { "forest", "olive", "brown", "khaki", "tan", "teal" }, trims = { "khaki", "gold", "tan", "orange", "cream" }, metals = { "brown", "olive", "bronze", "forest" }, weapons = { bow = true, crossbow = true, spear = true, recurve = true, compound = true, handbows = true, sling = true, boomerang = true, throwingaxes = true, blowgun = true, bolas = true } },
	{ id = "healer", name = "Healer", color = { 240, 220, 140 }, tops = { "white", "ivory", "cream", "teal", "sky", "royal" }, trims = { "gold", "teal", "mana", "white", "pink" }, metals = { "gold", "silver", "white", "ivory" }, weapons = { censer = true, rod = true, lotus = true, sundisc = true, beads = true, vessel = true, dewwand = true, harp = true, featherfan = true, mirror = true, parasol = true } },
}
-- the creator's preset shelves
Looks.CATEGORIES = {
	{ id = "fighter", name = "Fighter" },
	{ id = "mage", name = "Mage" },
	{ id = "assassin", name = "Assassin" },
	{ id = "tanker", name = "Tanker" },
	{ id = "ranger", name = "Ranger" },
	{ id = "healer", name = "Healer" },
	{ id = "association", name = "Association" },
	{ id = "guild", name = "Guild" },
	{ id = "civilian", name = "Civilian" },
	{ id = "iconic", name = "Iconic" },
}

--[[ whole outfits in one click (the creator's PRESETS tab). A preset sets the whole outfit
	(anything it doesn't name is taken off: OUTFIT_BLANK) and leaves who you are (skin, face,
	hair, marks) alone unless it names them. `cat` is its shelf, `rank` the rank it's for. ]]
Looks.PRESETS = {
	-- THE RAID SETS
	{ id = "vesper", cat = "assassin", rank = "S", raid = true, name = "Vesper", desc = "A cropped hooded jacket, cyan piping and ribbons that trail the cut.", look = { top = "vesper_jacket", topColor = "charcoal", trim = "cyan", bottom = "vesper_trousers", bottomColor = "charcoal", shoes = "vesper_boots" } },
	{ id = "sable", cat = "fighter", rank = "S", raid = true, name = "Sable", desc = "Black quilting piped in gold, and shoulders of cooling lava.", look = { top = "sable_coat", topColor = "charcoal", trim = "gold", bottom = "sable_skirts", bottomColor = "charcoal", shoes = "sable_boots", armor = "sable_pauldrons" } },
	{ id = "rook", cat = "fighter", rank = "S", raid = true, name = "Rook", desc = "A torn burgundy mantle, crossed belts and steel to the elbow.", look = { top = "rook_mantle", topColor = "garnet", trim = "cream", bottom = "rook_trousers", bottomColor = "charcoal", shoes = "rook_boots", gloves = "rook_bracers" } },
	{ id = "ione", cat = "mage", rank = "S", raid = true, name = "Ione", desc = "A white coat over midnight, violet flames climbing its tails.", look = { top = "ione_coat", topColor = "ivory", trim = "violet", bottom = "ione_tails", bottomColor = "navy", shoes = "ione_boots" } },
	{ id = "lyra", cat = "healer", rank = "S", raid = true, name = "Lyra", desc = "A white capelet of gold lotuses, a mint stole and a healer's satchel.", look = { top = "lyra_tunic", topColor = "ivory", trim = "mint", bottom = "lyra_trousers", bottomColor = "ivory", shoes = "lyra_boots" } },
	{ id = "tor", cat = "tanker", rank = "S", raid = true, name = "Tor", desc = "Navy plate framed in gold, a lion on the chest.", look = { top = "tor_plate", topColor = "slate_blue", trim = "gold", bottom = "tor_tassets", bottomColor = "slate_blue", shoes = "tor_greaves", gloves = "tor_bracers", armor = "tor_pauldrons" } },
	{ id = "redline", cat = "ranger", rank = "S", raid = true, name = "Redline", desc = "A black half cloak lined in crimson; one silver shoulder for the bow arm.", look = { top = "redline_jacket", topColor = "charcoal", trim = "crimson", bottom = "redline_tails", bottomColor = "charcoal", shoes = "redline_boots", gloves = "redline_bracers", back = "redline_cape", backColor = "charcoal" } },
	-- FIGHTER: E to S
	{ id = "fighter_e", acc = { "acc_recruit_belt" }, cat = "fighter", rank = "E", name = "E-Rank Recruit", desc = "A padded jerkin, a shortsword, and everything to prove.", look = { top = "jerkin", topColor = "brown", trim = "tan", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", gloves = "leather", armor = "none", armorColor = "brown", back = "pack", backColor = "olive", weapon = "shortsword" } },
	{ id = "brawler", acc = { "acc_red_tassel", "acc_brawler_bracer" }, cat = "fighter", rank = "D", name = "Martial Fighter", desc = "A gi, wraps on the hands, an ember in the fists.", look = { top = "gi", topColor = "white", trim = "black", bottom = "hakama", bottomColor = "black", shoes = "geta", armor = "none", headwear = "bandana", gloves = "wraps", aura = "ember", marks = "scar_cheek", weapon = "iron_knuckles" } },
	{ id = "fighter_c", acc = { "acc_orc_tusk_amulet", "acc_ember_bracelet" }, cat = "fighter", rank = "C", name = "Vanguard", desc = "Leather, one war pauldron and a crystal blade.", look = { top = "leather", topColor = "black", trim = "red", bottom = "leather_pants", bottomColor = "black", shoes = "knee_boots", gloves = "fingerless", armor = "single_pauldron", armorColor = "silver", back = "sheath", backColor = "black", weapon = "crystal_longsword", extra = "dog_tags" } },
	{ id = "fighter_a", acc = { "acc_titan_grip", "acc_blood_ruby_ring" }, cat = "fighter", rank = "A", name = "Blademaster", desc = "Fur collar, riveted brigandine, a scarf that's been through fire.", look = { top = "fur_coat", topColor = "charcoal", trim = "gold", bottom = "breeches", bottomColor = "black", shoes = "greaves", gloves = "leather", armor = "brigandine", armorColor = "crimson", back = "long_scarf", backColor = "crimson", weapon = "plain_katana", aura = "rank" } },
	{ id = "fighter_s", acc = { "acc_dragonheart", "acc_warlord_brooch" }, cat = "fighter", rank = "S", name = "Red Gate Warlord", desc = "Dragon scale, a crimson cape and eyes that don't blink.", look = { top = "raid_coat", topColor = "black", trim = "gold", bottom = "plate_legs", bottomColor = "black", shoes = "greaves", gloves = "gauntlets", armor = "dragon_scale", armorColor = "crimson", back = "long_cape", backColor = "crimson", headwear = "crown", weapon = "crystal_longsword", aura = "crimson", eyeGlow = "red" } },
	-- MAGE
	{ id = "mage_e", acc = { "acc_apprentice_ring", "acc_chalk_pouch" }, cat = "mage", rank = "E", name = "Apprentice", desc = "A travelling robe, a wand and a case of notes.", look = { top = "travel_robe", topColor = "brown", trim = "khaki", bottom = "slacks", bottomColor = "brown", shoes = "boots", armor = "none", back = "scrolls", backColor = "brown", weapon = "apprentice_wand" } },
	{ id = "mage", acc = { "acc_quartz_earring" }, cat = "mage", rank = "D", name = "Mage", desc = "The robe, the hat, the staff, and mana in the eyes.", look = { top = "robe", topColor = "navy", trim = "gold", bottom = "slacks", bottomColor = "navy", shoes = "curled", armor = "none", headwear = "mage_hat", back = "scrolls", backColor = "brown", eyeGlow = "blue", aura = "mana", weapon = "mana_staff" } },
	{ id = "mage_c", acc = { "acc_floating_shard", "acc_ink_bracelet" }, cat = "mage", rank = "C", name = "Battle-Mage", desc = "Plated mantle, rune bracers, a split robe for running.", look = { top = "battle_robe", topColor = "navy", trim = "mana", bottom = "leather_pants", bottomColor = "black", shoes = "knee_boots", gloves = "mage", armor = "mage_bracers", armorColor = "slate", back = "grimoire", backColor = "brown", weapon = "focus_orb", eyeGlow = "blue" } },
	{ id = "mage_a", acc = { "acc_twin_orbs", "acc_archmage_seal", "acc_frostglass_pendant" }, cat = "mage", rank = "A", name = "Archmage", desc = "Layered sleeves, embroidered runes, a circle that turns behind you.", look = { top = "archmage", topColor = "shadow", trim = "gold", bottom = "long_robe", bottomColor = "violet", shoes = "curled", armor = "none", headwear = "circlet", back = "rune_ring", backColor = "violet", weapon = "mana_staff", aura = "violet", eyeGlow = "violet" } },
	{ id = "mage_s", acc = { "acc_starcore_amulet", "acc_archmage_seal", "acc_void_prism" }, cat = "mage", rank = "S", name = "Starcaller", desc = "A sorcerer's coat, a crown of light. The sky listens.", look = { top = "sorcerer", topColor = "midnight", trim = "sky", bottom = "long_robe", bottomColor = "navy", shoes = "curled", gloves = "long", armor = "mage_bracers", armorColor = "silver", headwear = "spectral_crown", back = "rune_ring", backColor = "sky", weapon = "mana_staff", aura = "mana", eyeGlow = "blue" } },
	-- ASSASSIN
	{ id = "assassin_e", acc = { "acc_shadow_wrap", "acc_black_stud" }, cat = "assassin", rank = "E", name = "Shadow Initiate", desc = "Dark hoodie, a gaiter up, one steel dagger.", look = { top = "hoodie", topColor = "charcoal", trim = "violet", bottom = "joggers", bottomColor = "black", shoes = "hightops", gloves = "fingerless", armor = "none", extra = "gaiter", weapon = "steel_dagger" } },
	{ id = "assassin", acc = { "acc_smoke_pouch" }, cat = "assassin", rank = "D", name = "Assassin", desc = "Dark wraps, light feet, a blade across the back.", look = { top = "hoodie", topColor = "black", trim = "violet", bottom = "joggers", bottomColor = "black", shoes = "sneakers", armor = "harness", armorColor = "black", headwear = "assassin_wrap", back = "sheath", backColor = "black", eyeGlow = "violet", build = "slim", weapon = "twin_stilettos" } },
	{ id = "assassin_c", acc = { "acc_knife_belt", "acc_hidden_blade" }, cat = "assassin", rank = "C", name = "Night Blade", desc = "Wrapped and strapped, a cowl, twin blades crossed.", look = { top = "assassin_garb", topColor = "black", trim = "crimson", bottom = "wrapped", bottomColor = "black", shoes = "tabi", gloves = "wraps", armor = "shadow_leather", armorColor = "charcoal", headwear = "cowl", back = "twin_sheaths", backColor = "black", weapon = "twin_stilettos" } },
	{ id = "assassin_a", acc = { "acc_venom_fang_ring", "acc_night_moth", "acc_eclipse_earring" }, cat = "assassin", rank = "A", name = "Silent Fang", desc = "Guild shadow-cut, a demon mask, venom on the kris.", look = { top = "guild_assassin", topColor = "shadow", trim = "violet", bottom = "wrapped", bottomColor = "black", shoes = "tabi", gloves = "claws", armor = "shadow_leather", armorColor = "black", extra = "demon_mask", back = "twin_sheaths", backColor = "shadow", weapon = "spider_kris", eyeGlow = "violet" } },
	{ id = "assassin_s", acc = { "acc_nightfall_eye", "acc_void_blades", "acc_eclipse_earring" }, cat = "assassin", rank = "S", name = "Nightfall", desc = "A coat of tatters and shadow wings. You saw nothing.", look = { top = "shadow_cloak", topColor = "black", trim = "violet", bottom = "wrapped", bottomColor = "black", shoes = "tabi", gloves = "claws", armor = "none", headwear = "cowl", back = "shadow_wings", backColor = "black", weapon = "spider_kris", aura = "void", eyeGlow = "violet" } },
	{ id = "rogue", acc = { "acc_venom_vial" }, cat = "assassin", rank = "B", name = "Rogue Hunter", desc = "Leather, a half mask, a red glow nobody trusts.", look = { top = "leather", topColor = "black", trim = "red", bottom = "ripped", bottomColor = "charcoal", shoes = "boots", armor = "harness", armorColor = "crimson", extra = "half_mask", back = "tattered", backColor = "black", eyeGlow = "red", aura = "crimson", marks = "scar_eye" } },
	-- TANKER
	{ id = "tank_e", acc = { "acc_iron_band", "acc_oak_charm" }, cat = "tanker", rank = "E", name = "Shieldbearer", desc = "A padded jerkin, a raid vest and a police-surplus shield.", look = { top = "jerkin", topColor = "olive", trim = "khaki", bottom = "cargo", bottomColor = "olive", shoes = "boots", gloves = "work", armor = "vest", armorColor = "olive", headwear = "half_helm", back = "round_shield", backColor = "olive", weapon = "riot_shield", build = "broad" } },
	{ id = "tank", acc = { "acc_steel_buckle" }, cat = "tanker", rank = "C", name = "Tanker", desc = "Heavy armor and a shield on the back.", look = { top = "tactical", topColor = "olive", trim = "orange", bottom = "armored", bottomColor = "olive", shoes = "sabatons", armor = "heavy", armorColor = "slate", headwear = "knight_helm", back = "shield", backColor = "slate", build = "broad" } },
	{ id = "tank_c", acc = { "acc_shield_pin", "acc_golem_core" }, cat = "tanker", rank = "C", name = "Bulwark", desc = "Guild quilting under a plate cuirass, a tower shield on the back.", look = { top = "guild_tank", topColor = "slate", trim = "orange", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "greaves", gloves = "gauntlets", armor = "plate", armorColor = "slate", headwear = "raid_helmet", back = "tower_shield", backColor = "slate", weapon = "iron_mace", build = "broad" } },
	{ id = "tank_a", acc = { "acc_aegis_brooch", "acc_mountain_ring" }, cat = "tanker", rank = "A", name = "Iron Fortress", desc = "A knight's surcoat over full plate. Nothing gets past.", look = { top = "knight_surcoat", topColor = "navy", trim = "silver", bottom = "breeches", bottomColor = "charcoal", shoes = "sabatons", gloves = "gauntlets", armor = "full_plate", armorColor = "silver", headwear = "knight_helm", back = "tower_shield", backColor = "navy", weapon = "stonebreaker", build = "broad" } },
	{ id = "tank_s", acc = { "acc_unbroken_heart", "acc_fortress_sigil" }, cat = "tanker", rank = "S", name = "Aegis Titan", desc = "Gilded full plate, a winged helm, a wall of gold.", look = { top = "lamellar", topColor = "garnet", trim = "gold", bottom = "breeches", bottomColor = "garnet", shoes = "sabatons", gloves = "gauntlets", armor = "full_plate", armorColor = "gold", headwear = "winged_helm", back = "long_cape", backColor = "garnet", weapon = "tower_shield", aura = "gold", eyeGlow = "gold", build = "broad" } },
	{ id = "frost_knight", acc = { "acc_titanhide_mantle" }, cat = "tanker", rank = "A", name = "Frost Knight", desc = "Silver plate, horned helm, frost on the breath.", look = { top = "guild", topColor = "silver", trim = "mana", bottom = "armored", bottomColor = "silver", shoes = "sabatons", armor = "heavy", armorColor = "silver", headwear = "horned_helm", back = "long_cape", backColor = "navy", aura = "frost", eyeGlow = "white" } },
	-- RANGER
	{ id = "ranger_e", acc = { "acc_wolf_tooth", "acc_thumb_ring" }, cat = "ranger", rank = "E", name = "Scout", desc = "Field shirt, goggles up, a quiver and a hunting bow.", look = { top = "tactical", topColor = "forest", trim = "khaki", bottom = "cargo", bottomColor = "olive", shoes = "boots", gloves = "fingerless", armor = "none", headwear = "goggles", back = "quiver", backColor = "brown", weapon = "hunting_bow" } },
	{ id = "ranger", acc = { "acc_hawk_feather" }, cat = "ranger", rank = "D", name = "Ranger", desc = "Field coat, quiver, a hood against the weather.", look = { top = "trench", topColor = "forest", trim = "khaki", bottom = "cargo", bottomColor = "olive", shoes = "boots", armor = "pauldrons", armorColor = "brown", headwear = "hood", back = "quiver", backColor = "brown", weapon = "hunting_bow" } },
	{ id = "ranger_c", acc = { "acc_windleaf", "acc_eagle_eye" }, cat = "ranger", rank = "C", name = "Pathfinder", desc = "Guild field uniform, a feathered cap, an archer's guard.", look = { top = "guild_ranger", topColor = "forest", trim = "gold", bottom = "breeches", bottomColor = "brown", shoes = "knee_boots", gloves = "leather", armor = "archer_guard", armorColor = "brown", headwear = "feather_cap", back = "quiver", backColor = "brown", weapon = "hunting_bow" } },
	{ id = "ranger_a", acc = { "acc_sylvan_bracers", "acc_moonbow_earring", "acc_storm_quiver" }, cat = "ranger", rank = "A", name = "Windrunner", desc = "Laced leathers, a leather cuirass, the hood up.", look = { top = "ranger_leathers", topColor = "brown", trim = "cream", bottom = "breeches", bottomColor = "olive", shoes = "knee_boots", gloves = "bracers", armor = "leather_armor", armorColor = "rust", headwear = "hood", extra = "gaiter", back = "quiver", backColor = "rust", weapon = "composite_bow" } },
	{ id = "ranger_s", acc = { "acc_starfall_pendant", "acc_falcon_spirit", "acc_greenwood_circlet" }, cat = "ranger", rank = "S", name = "Starfall Archer", desc = "A duster that's crossed every Gate, a cloak, green light in the eyes.", look = { top = "duster", topColor = "forest", trim = "gold", bottom = "breeches", bottomColor = "brown", shoes = "knee_boots", gloves = "bracers", armor = "archer_guard", armorColor = "gold", back = "hooded_cloak", backColor = "forest", weapon = "composite_bow", aura = "verdant", eyeGlow = "green" } },
	-- HEALER
	{ id = "healer_e", acc = { "acc_bandage_pouch", "acc_prayer_beads" }, cat = "healer", rank = "E", name = "Field Medic", desc = "A healer's coat, medical gloves and a full medic pack.", look = { top = "medic", topColor = "white", trim = "teal", bottom = "cargo", bottomColor = "slate", shoes = "sneakers", gloves = "medical", armor = "none", back = "medic_pack", backColor = "white", extra = "lanyard" } },
	{ id = "healer", acc = { "acc_tin_symbol" }, cat = "healer", rank = "D", name = "Healer", desc = "White coat, the veil, a quiet glow.", look = { top = "medic", topColor = "white", trim = "teal", bottom = "slacks", bottomColor = "white", shoes = "dress", armor = "none", headwear = "healer_veil", back = "scrolls", backColor = "white", aura = "verdant" } },
	{ id = "healer_c", acc = { "acc_dawn_symbol", "acc_mender_ribbon", "acc_mercy_ring" }, cat = "healer", rank = "C", name = "Cleric", desc = "The Mender's uniform, the veil and a lantern that closes wounds.", look = { top = "guild_healer", topColor = "ivory", trim = "gold", bottom = "long_skirt", bottomColor = "cream", shoes = "dress", gloves = "silk", armor = "none", headwear = "healer_veil", back = "lantern", backColor = "gold", weapon = "mercy_lantern" } },
	{ id = "healer_a", acc = { "acc_little_censer", "acc_lifebloom", "acc_mercy_ring" }, cat = "healer", rank = "A", name = "High Priest", desc = "Vestments, a stole of gold, a silver tiara.", look = { top = "priest", topColor = "ivory", trim = "gold", bottom = "long_robe", bottomColor = "white", shoes = "curled", gloves = "silk", armor = "none", headwear = "tiara", extra = "necklace", back = "lantern", backColor = "gold", weapon = "mercy_lantern", aura = "gold" } },
	{ id = "healer_s", acc = { "acc_heart_of_dawn", "acc_last_light_ring", "acc_spirit_wisp" }, cat = "healer", rank = "S", name = "Saint of Dawn", desc = "Gilded plate over white, a halo and wings of light.", look = { top = "templar", topColor = "white", trim = "gold", bottom = "long_robe", bottomColor = "ivory", shoes = "curled", gloves = "silk", armor = "holy_plate", armorColor = "gold", headwear = "halo", back = "mana_wings", backColor = "white", weapon = "mercy_lantern", aura = "gold", eyeGlow = "gold" } },
	-- ASSOCIATION
	{ id = "assoc_agent", cat = "association", name = "Association Agent", desc = "Black blazer, the badge, a comm unit.", look = { top = "assoc", topColor = "black", trim = "white", bottom = "slacks", bottomColor = "black", shoes = "dress", armor = "none", extra = "earpiece", headwear = "none", back = "none", aura = "none" } },
	{ id = "assoc_officer", acc = { "acc_valour_medal" }, cat = "association", name = "Association Officer", desc = "The officer's coat and cap, gold on navy.", look = { top = "assoc_officer", topColor = "navy", trim = "gold", bottom = "slacks", bottomColor = "navy", shoes = "dress", gloves = "silk", armor = "none", headwear = "officer_cap", extra = "lanyard" } },
	{ id = "assoc_field", acc = { "acc_gate_compass" }, cat = "association", name = "Association Field Team", desc = "Field jacket, armband, raid helmet. First through the cordon.", look = { top = "assoc_field", topColor = "navy", trim = "mana", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "boots", gloves = "gloves", armor = "vest", armorColor = "charcoal", headwear = "raid_helmet", back = "pack", backColor = "charcoal", weapon = "assoc_longsword" } },
	{ id = "surveillance", cat = "association", name = "Surveillance Team", desc = "Tactical shirt, goggles, a pack of sensors.", look = { top = "tactical", topColor = "navy", trim = "mana", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", armor = "vest", armorColor = "navy", headwear = "goggles", back = "pack", backColor = "navy", extra = "earpiece" } },
	{ id = "assoc_research", cat = "association", name = "Association Researcher", desc = "Lab coat, round glasses, a crystal sample in the case.", look = { top = "medic", topColor = "white", trim = "mana", bottom = "slacks", bottomColor = "charcoal", shoes = "loafers", gloves = "medical", armor = "none", extra = "round_glasses", back = "scrolls", backColor = "slate" } },
	{ id = "collector", cat = "association", name = "Collection Crew", desc = "Hard hat, work clothes, a crate of crystals.", look = { top = "tactical", topColor = "orange", trim = "silver", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", armor = "vest", armorColor = "orange", headwear = "hardhat", back = "crystal_crate", backColor = "slate", gloves = "work" } },
	-- GUILD
	{ id = "guild_recruit", acc = { "acc_licence_pin" }, cat = "guild", rank = "E", name = "Guild Recruit", desc = "Fresh guild colours and a raid pack.", look = { top = "guild", topColor = "navy", trim = "gold", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "boots", gloves = "gloves", armor = "none", back = "pack", backColor = "navy", weapon = "shortsword" } },
	{ id = "striker", acc = { "acc_champion_belt" }, cat = "guild", rank = "B", name = "Guild Striker", desc = "Guild colours, plate, a cape that's seen a few Gates.", look = { top = "guild_fighter", topColor = "crimson", trim = "gold", bottom = "armored", bottomColor = "black", shoes = "sabatons", armor = "plate", armorColor = "slate", back = "cape", backColor = "crimson", aura = "rank", weapon = "assoc_longsword" } },
	{ id = "guild_arcanist", acc = { "acc_sigil_circlet", "acc_star_chart" }, cat = "guild", rank = "B", name = "Guild Arcanist", desc = "The Arcanist cut, a grimoire on a chain.", look = { top = "guild_mage", topColor = "royal", trim = "gold", bottom = "robe_skirt", bottomColor = "navy", shoes = "curled", gloves = "mage", armor = "none", headwear = "hairpin", back = "grimoire", backColor = "brown", weapon = "focus_orb", eyeGlow = "blue" } },
	{ id = "commander", acc = { "acc_valour_medal", "acc_guild_signet" }, cat = "guild", rank = "S", name = "Raid Commander", desc = "The long cape, a circlet, an S-rank's bearing.", look = { top = "raid_coat", topColor = "white", trim = "gold", bottom = "slacks", bottomColor = "white", shoes = "knee_boots", gloves = "silk", armor = "pauldrons", armorColor = "gold", back = "long_cape", backColor = "navy", headwear = "circlet", aura = "gold" } },
	{ id = "guild_master", acc = { "acc_gold_chain", "acc_guild_signet" }, cat = "guild", rank = "S", name = "Guild Master", desc = "The officer's coat, the guild's banner. Everyone follows.", look = { top = "raid_coat", topColor = "garnet", trim = "gold", bottom = "breeches", bottomColor = "black", shoes = "knee_boots", gloves = "leather", armor = "single_pauldron", armorColor = "gold", back = "banner", backColor = "garnet", extra = "monocle", aura = "rank" } },
	-- CIVILIAN
	{ id = "student", cat = "civilian", name = "Student", desc = "School uniform and a bag. Not awakened. Yet.", look = { top = "uniform", topColor = "navy", trim = "red", bottom = "slacks", bottomColor = "charcoal", shoes = "sneakers", armor = "none", weapon = "none", headwear = "none", back = "school_bag", backColor = "navy", aura = "none", eyeGlow = "none" } },
	{ id = "sailor_student", cat = "civilian", name = "Sailor Uniform", desc = "The sailor collar, a ribbon, loafers.", look = { top = "sailor", topColor = "white", trim = "navy", bottom = "skirt", bottomColor = "navy", shoes = "loafers", headwear = "ribbon", back = "school_bag", backColor = "brown" } },
	{ id = "office", cat = "civilian", name = "Office Worker", desc = "Waistcoat, tie, tired eyes. Gates are on the news.", look = { top = "waistcoat", topColor = "charcoal", trim = "white", bottom = "slacks", bottomColor = "charcoal", shoes = "dress", armor = "none", weapon = "none", headwear = "none", back = "none", aura = "none", marks = "dark_circles", face = "tired", extra = "lanyard" } },
	{ id = "salaryman", cat = "civilian", name = "Overtime", desc = "Shirt sleeves rolled up, tie loosened, glasses on.", look = { top = "office_shirt", topColor = "white", trim = "navy", bottom = "slacks", bottomColor = "charcoal", shoes = "dress", extra = "glasses" } },
	{ id = "shopkeeper", cat = "civilian", name = "Shopkeeper", desc = "The family restaurant's apron and a bandana.", look = { top = "apron", topColor = "white", trim = "crimson", bottom = "jeans", bottomColor = "denim", shoes = "sneakers", armor = "none", weapon = "none", headwear = "bandana", back = "none", aura = "none" } },
	{ id = "chef", cat = "civilian", name = "Chef", desc = "Double-breasted whites and a beret worn like a crown.", look = { top = "chef", topColor = "white", trim = "black", bottom = "slacks", bottomColor = "black", shoes = "loafers", headwear = "beret", extra = "none" } },
	{ id = "streetwear", acc = { "acc_silver_studs" }, cat = "civilian", name = "Streetwear", desc = "Varsity jacket, high-tops, a bucket hat and headphones round the neck.", look = { top = "varsity", topColor = "black", trim = "cream", bottom = "ripped", bottomColor = "denim", shoes = "hightops", headwear = "bucket_hat", extra = "ear_cuffs", back = "none" } },
	{ id = "runner", cat = "civilian", name = "Morning Run", desc = "Tracksuit, running shoes, headphones on.", look = { top = "tracksuit", topColor = "royal", trim = "white", bottom = "track_pants", bottomColor = "royal", shoes = "runners", headwear = "headphones" } },
	{ id = "winter", acc = { "acc_leather_band" }, cat = "civilian", name = "Winter Commute", desc = "Puffer jacket, a fur hat and a scarf up to the chin.", look = { top = "puffer", topColor = "olive", trim = "cream", bottom = "jeans", bottomColor = "denim", shoes = "boots", gloves = "gloves", headwear = "fur_hat", extra = "scarf" } },
	{ id = "hanbok_day", acc = { "acc_jade_ring" }, cat = "civilian", name = "Hanbok Day", desc = "A hanbok jacket with a ribbon tie, a long skirt and a pin in the hair.", look = { top = "hanbok", topColor = "pink", trim = "crimson", bottom = "long_skirt", bottomColor = "royal", shoes = "loafers", headwear = "hairpin", extra = "none" } },
	{ id = "scholar", cat = "civilian", name = "Hanbok Scholar", desc = "The overcoat, the gat, a string of beads.", look = { top = "durumagi", topColor = "ivory", trim = "navy", bottom = "baji", bottomColor = "cream", shoes = "loafers", headwear = "gat", extra = "bead_necklace" } },
	-- ICONIC: original looks
	{ id = "gate_breaker", acc = { "acc_gatebreaker_mantle", "acc_blood_ruby_ring" }, cat = "iconic", rank = "S", name = "Gate Breaker", desc = "Black fur coat, a greatsword on the back, red eyes. The break stops here.", look = { top = "fur_coat", topColor = "black", trim = "crimson", bottom = "leather_pants", bottomColor = "black", shoes = "boots", gloves = "leather", armor = "spiked", armorColor = "charcoal", back = "greatsword", backColor = "black", weapon = "none", eyeGlow = "red", aura = "crimson", marks = "scar_eye" } },
	{ id = "frost_empress", acc = { "acc_frostglass_pendant", "acc_twin_orbs" }, cat = "iconic", rank = "S", name = "Frost Empress", desc = "White archmage robes, a crown of ice-light, winter in the air.", look = { top = "archmage", topColor = "white", trim = "sky", bottom = "long_robe", bottomColor = "sky", shoes = "curled", armor = "none", headwear = "spectral_crown", back = "mana_wings", backColor = "sky", weapon = "focus_orb", aura = "frost", eyeGlow = "white" } },
	{ id = "crimson_duelist", acc = { "acc_warlord_brooch", "acc_blood_ruby_ring" }, cat = "iconic", rank = "A", name = "Crimson Duelist", desc = "A sorcerer's cut in burgundy and gold, a half cape, a rapier.", look = { top = "sorcerer", topColor = "garnet", trim = "gold", bottom = "leather_pants", bottomColor = "black", shoes = "knee_boots", gloves = "silk", armor = "breastplate", armorColor = "gold", back = "half_cape", backColor = "crimson", weapon = "duelist_rapier", extra = "earrings" } },
	{ id = "ashen_wanderer", acc = { "acc_red_tassel", "acc_lucky_coin" }, cat = "iconic", rank = "B", name = "Ashen Wanderer", desc = "Grey travelling robe, a straw hat, a katana nobody's seen drawn.", look = { top = "travel_robe", topColor = "ash", trim = "charcoal", bottom = "baji", bottomColor = "charcoal", shoes = "sandals", gloves = "wraps", armor = "none", headwear = "sedge_hat", back = "sheath", backColor = "charcoal", weapon = "plain_katana" } },
	{ id = "summoner_queen", acc = { "acc_ninth_circle", "acc_archmage_seal" }, cat = "iconic", rank = "S", name = "Summoner of the Deep", desc = "Plum summoner's robes, demon horns, a circle of runes.", look = { top = "summoner", topColor = "plum", trim = "lavender", bottom = "long_robe", bottomColor = "shadow", shoes = "curled", gloves = "long", armor = "none", headwear = "horns", back = "rune_ring", backColor = "lavender", weapon = "focus_orb", aura = "void", eyeGlow = "violet" } },
}
--[[ THE GEAR TIERS: every class from E-rank to S-rank, a whole set per rank. E is a rookie's
	practical kit; each rank adds plate, layers and trim; A and S carry glowing rune inlays and are
	unmistakable from across the street. Each set is a preset on its class's shelf (tier = true;
	id tier_<class>_<rank>), what "wear my class" gives at that rank, what a look with gear = "rank"
	wears as the life ranks up, and what NPC Hunters of that class and rank wear (Looks.random).
	Its armour is the class's tier recipe (Looks.ARMOR <class>_<rank>_armor, R6Rig tierArmor);
	its accessories are the class's of that grade. ]]
local function set(cls: string, rank: string, name: string, desc: string, look: any)
	look.armor = cls .. "_" .. string.lower(rank) .. "_armor"
	return { cls = cls, rank = rank, name = name, desc = desc, look = look }
end
Looks.GEAR_SETS = {
	-- FIGHTER: red and steel; leather to warplate to a warlord's crown
	set("fighter", "E", "Recruit's Kit", "A padded jerkin, one leather pauldron, a shortsword and a pack.", { top = "jerkin", topColor = "brown", trim = "tan", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", gloves = "leather", armorColor = "brown", back = "pack", backColor = "olive", weapon = "shortsword" }),
	set("fighter", "D", "Brigand Leathers", "A leather cuirass, round pauldrons, knee guards and a sheathed sword.", { top = "leather", topColor = "black", trim = "red", bottom = "leather_pants", bottomColor = "black", shoes = "boots", gloves = "fingerless", armorColor = "brown", back = "sheath", backColor = "brown", weapon = "assoc_longsword" }),
	set("fighter", "C", "Vanguard Half-Plate", "Brigandine and steel pauldrons, greaves, a half helm, a half cape in the guild's red.", { top = "guild_fighter", topColor = "crimson", trim = "gold", bottom = "breeches", bottomColor = "black", shoes = "knee_boots", gloves = "leather", armorColor = "slate", headwear = "half_helm", back = "half_cape", backColor = "crimson", weapon = "crystal_longsword" }),
	set("fighter", "B", "Knight-Errant", "A sculpted cuirass, layered pauldrons, a gorget, a crested helm and a cape.", { top = "arming_coat", topColor = "charcoal", trim = "gold", bottom = "breeches", bottomColor = "black", shoes = "boots", gloves = "gauntlets", armorColor = "steel", headwear = "crested_helm", back = "cape", backColor = "crimson", weapon = "crystal_longsword" }),
	set("fighter", "A", "Blademaster", "Warplate with runes burning in it, rune gauntlets, a plumed helm, a cape with a glowing hem.", { top = "war_coat", topColor = "black", trim = "gold", bottom = "breeches", bottomColor = "black", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "steel", headwear = "champion_helm", back = "rune_cape", backColor = "crimson", weapon = "plain_katana" }),
	set("fighter", "S", "Warlord of the Red Gate", "Crimson plate with a burning core, winged pauldrons, a horned crown and a great layered cape.", { top = "raid_coat", topColor = "black", trim = "gold", bottom = "breeches", bottomColor = "black", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "crimson", headwear = "war_crown", back = "war_cape", backColor = "crimson", weapon = "crystal_longsword" }),
	-- MAGE: robes that lengthen, mantles, circlets, and finally a crown of stars
	set("mage", "E", "Apprentice", "A travelling robe, a book on the belt and a case of notes.", { top = "travel_robe", topColor = "brown", trim = "khaki", bottom = "slacks", bottomColor = "brown", shoes = "boots", armorColor = "brown", back = "scrolls", backColor = "brown", weapon = "apprentice_wand" }),
	set("mage", "D", "Initiate", "Bell sleeves, rune cuffs and a proper pointed hat.", { top = "robe", topColor = "navy", trim = "gold", bottom = "slacks", bottomColor = "navy", shoes = "curled", armorColor = "gold", headwear = "pointed_hat", back = "scrolls", backColor = "brown", weapon = "spark_wand" }),
	set("mage", "C", "Battle-Mage", "A split robe, a plated mantle, rune bracers and a grimoire on a chain.", { top = "battle_robe", topColor = "navy", trim = "mana", bottom = "leather_pants", bottomColor = "black", shoes = "knee_boots", gloves = "mage", armorColor = "slate", headwear = "circlet", back = "grimoire", backColor = "brown", weapon = "focus_orb" }),
	set("mage", "B", "Arcanist", "The Arcanist's cut, a robe to the floor, an ornate circlet, a cape hemmed in runes.", { top = "guild_mage", topColor = "royal", trim = "gold", bottom = "long_robe", bottomColor = "navy", shoes = "curled", gloves = "mage", armorColor = "gold", headwear = "ornate_circlet", back = "rune_cape", backColor = "royal", weapon = "field_spellbook" }),
	set("mage", "A", "Archmage", "A high robe with a train, a rune-lit mantle and a cape hemmed in runes.", { top = "high_robe", topColor = "shadow", trim = "gold", bottom = "long_robe", bottomColor = "violet", shoes = "curled", gloves = "long", armorColor = "gold", headwear = "ornate_circlet", back = "rune_cape", backColor = "violet", weapon = "mana_staff" }),
	set("mage", "S", "Starcaller", "A robe of night with a flared collar, a crown of stars, a cloak full of them.", { top = "star_robe", topColor = "midnight", trim = "sky", bottom = "long_robe", bottomColor = "navy", shoes = "curled", gloves = "ward_gloves", armorColor = "steel", headwear = "star_crown", back = "star_cloak", backColor = "midnight", weapon = "mana_staff" }),
	-- ASSASSIN: wraps, then hood and mask, then shadow and violet fire
	set("assassin", "E", "Shadow Initiate", "A dark hoodie, a gaiter up, wraps on the arms, one steel dagger.", { top = "hoodie", topColor = "charcoal", trim = "violet", bottom = "joggers", bottomColor = "black", shoes = "hightops", gloves = "fingerless", armorColor = "charcoal", extra = "gaiter", weapon = "steel_dagger" }),
	set("assassin", "D", "Nightrunner", "A strap harness, a peaked hood, knives along the belt.", { top = "leather", topColor = "black", trim = "violet", bottom = "wrapped", bottomColor = "black", shoes = "tabi", gloves = "wraps", armorColor = "black", headwear = "peaked_hood", weapon = "twin_stilettos" }),
	set("assassin", "C", "Night Blade", "Shadow leathers, a cowl and a half mask, twin blades crossed on the back.", { top = "assassin_garb", topColor = "black", trim = "crimson", bottom = "wrapped", bottomColor = "black", shoes = "tabi", gloves = "wraps", armorColor = "charcoal", headwear = "cowl", extra = "half_mask", back = "twin_sheaths", backColor = "black", weapon = "twin_stilettos" }),
	set("assassin", "B", "Silent Fang", "Layered leathers, clawed gauntlets, a hood and mask, a tattered cape.", { top = "guild_assassin", topColor = "shadow", trim = "violet", bottom = "wrapped", bottomColor = "black", shoes = "shade_boots", gloves = "claws", armorColor = "black", headwear = "shade_hood", back = "tattered", backColor = "shadow", weapon = "spider_kris" }),
	set("assassin", "A", "Veilwalker", "A shade long coat, runes in the straps, shade claws and a shroud that drinks the light.", { top = "shade_coat", topColor = "black", trim = "violet", bottom = "wrapped", bottomColor = "black", shoes = "shade_boots", gloves = "shade_claws", armorColor = "shadow", headwear = "shade_hood", back = "shade_shroud", backColor = "shadow", weapon = "spider_kris" }),
	set("assassin", "S", "Nightfall", "A coat of tatters, a violet heart, and shadow wings. You saw nothing.", { top = "shadow_cloak", topColor = "black", trim = "violet", bottom = "wrapped", bottomColor = "black", shoes = "shade_boots", gloves = "shade_claws", armorColor = "black", headwear = "shade_hood", back = "shadow_wings", backColor = "black", weapon = "spider_kris" }),
	-- TANKER: a vest and a riot shield, up to a golden wall
	set("tanker", "E", "Shieldbearer", "A padded jerkin, a raid vest, a half helm and a police-surplus shield.", { top = "jerkin", topColor = "olive", trim = "khaki", bottom = "cargo", bottomColor = "olive", shoes = "boots", gloves = "work", armorColor = "olive", headwear = "half_helm", back = "round_shield", backColor = "olive", weapon = "riot_shield", build = "broad" }),
	set("tanker", "D", "Mailed Guard", "Mail and plate pauldrons, a raid helmet, a shield on the back.", { top = "tactical", topColor = "slate", trim = "orange", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "boots", gloves = "gauntlets", armorColor = "slate", headwear = "raid_helmet", back = "shield", backColor = "slate", weapon = "iron_mace", build = "broad" }),
	set("tanker", "C", "Bulwark", "Plate with layered pauldrons, greaves, a crested helm and a tower shield.", { top = "guild_tank", topColor = "slate", trim = "orange", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "sabatons", gloves = "gauntlets", armorColor = "slate", headwear = "crested_helm", back = "tower_shield", backColor = "slate", weapon = "gatewatch_kite", build = "broad" }),
	set("tanker", "B", "Ironwall", "A great helm, heavier plate, a gorget and a commander's cape.", { top = "arming_coat", topColor = "navy", trim = "silver", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "sabatons", gloves = "gauntlets", armorColor = "steel", headwear = "great_helm", back = "long_cape", backColor = "navy", weapon = "patrol_flanged_mace", build = "broad" }),
	set("tanker", "A", "Iron Fortress", "Rune-inlaid plate under a knight's surcoat, a crested great helm, the tower shield.", { top = "knight_surcoat", topColor = "navy", trim = "silver", bottom = "breeches", bottomColor = "charcoal", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "steel", headwear = "bastion_helm", back = "tower_shield", backColor = "navy", weapon = "stonebreaker", build = "broad" }),
	set("tanker", "S", "Aegis Titan", "Gilded plate with winged pauldrons, a winged helm with a burning visor, a wall of gold.", { top = "lamellar", topColor = "crimson", trim = "gold", bottom = "breeches", bottomColor = "crimson", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "gold", headwear = "aegis_helm", back = "war_cape", backColor = "crimson", weapon = "tower_shield", build = "broad" }),
	-- RANGER: field gear, leathers, then leaf-plate and a cloak of feathers
	set("ranger", "E", "Scout", "A field shirt, goggles up, webbing, a quiver and a hunting bow.", { top = "tactical", topColor = "forest", trim = "khaki", bottom = "cargo", bottomColor = "olive", shoes = "boots", gloves = "fingerless", armorColor = "brown", headwear = "goggles", back = "quiver", backColor = "brown", weapon = "hunting_bow" }),
	set("ranger", "D", "Tracker", "A trench coat, an archer's guard, the hood up, a longbow.", { top = "trench", topColor = "forest", trim = "khaki", bottom = "cargo", bottomColor = "olive", shoes = "boots", gloves = "leather", armorColor = "brown", headwear = "hood", back = "quiver", backColor = "brown", weapon = "yew_longbow" }),
	set("ranger", "C", "Pathfinder", "Guild field leathers, a leather cuirass, a feathered cap.", { top = "guild_ranger", topColor = "forest", trim = "gold", bottom = "breeches", bottomColor = "brown", shoes = "knee_boots", gloves = "leather", armorColor = "brown", headwear = "feather_cap", back = "quiver", backColor = "brown", weapon = "sentry_longbow" }),
	set("ranger", "B", "Wayfarer", "A wayfarer's coat, leaf-mail and layered leather, a peaked hood.", { top = "wayfarer_coat", topColor = "forest", trim = "cream", bottom = "breeches", bottomColor = "brown", shoes = "ranger_boots", gloves = "bracers", armorColor = "rust", headwear = "peaked_hood", back = "quiver", backColor = "rust", weapon = "composite_bow" }),
	set("ranger", "A", "Windrunner", "Leaf-plate with green runes, a feather mantle, a feathered hood and a cloak.", { top = "ranger_leathers", topColor = "brown", trim = "cream", bottom = "breeches", bottomColor = "olive", shoes = "ranger_boots", gloves = "bracers", armorColor = "bronze", headwear = "feather_hood", back = "feather_cloak", backColor = "forest", weapon = "composite_bow" }),
	set("ranger", "S", "Starfall Archer", "Gilded leaf-plate, a greenwood circlet, a cloak of feathers that's crossed every Gate.", { top = "duster", topColor = "forest", trim = "gold", bottom = "breeches", bottomColor = "brown", shoes = "ranger_boots", gloves = "bracers", armorColor = "gold", headwear = "leaf_circlet", back = "feather_cloak", backColor = "forest", weapon = "composite_bow" }),
	-- HEALER: a medic's coat to a saint's gilded plate and the light of dawn
	set("healer", "E", "Field Medic", "A healer's coat, medical gloves, webbing and a full medic pack.", { top = "medic", topColor = "white", trim = "teal", bottom = "cargo", bottomColor = "slate", shoes = "sneakers", gloves = "medical", armorColor = "white", back = "medic_pack", backColor = "white", extra = "lanyard", weapon = "field_lantern" }),
	set("healer", "D", "Mender", "The Mender's uniform, rune cuffs, the veil.", { top = "guild_healer", topColor = "ivory", trim = "teal", bottom = "slacks", bottomColor = "white", shoes = "dress", gloves = "silk", armorColor = "gold", headwear = "healer_veil", back = "scrolls", backColor = "white", weapon = "medic_scepter" }),
	set("healer", "C", "Cleric", "A cleric's robe over mail, the veil and a lantern that closes wounds.", { top = "cleric_robe", topColor = "ivory", trim = "gold", bottom = "long_skirt", bottomColor = "cream", shoes = "dress", gloves = "silk", armorColor = "silver", headwear = "healer_veil", back = "lantern", backColor = "gold", weapon = "mercy_lantern" }),
	set("healer", "B", "Templar", "A holy tabard and a breastplate, warding gloves, a silver tiara, a white cape.", { top = "templar", topColor = "ivory", trim = "gold", bottom = "long_robe", bottomColor = "white", shoes = "curled", gloves = "ward_gloves", armorColor = "gold", headwear = "tiara", back = "long_cape", backColor = "ivory", weapon = "willow_rod" }),
	set("healer", "A", "High Priest", "Vestments under holy plate, a sun on the chest, the mitre, a lantern of mercy.", { top = "priest", topColor = "ivory", trim = "gold", bottom = "long_robe", bottomColor = "white", shoes = "curled", gloves = "ward_gloves", armorColor = "gold", headwear = "mitre", extra = "necklace", back = "lantern", backColor = "gold", weapon = "jade_scepter" }),
	set("healer", "S", "Saint of the Dawn", "A robe of dawn, gilded plate, a crown of light and a cape that glows at the hem.", { top = "dawn_robe", topColor = "white", trim = "gold", bottom = "long_robe", bottomColor = "ivory", shoes = "curled", gloves = "ward_gloves", armorColor = "gold", headwear = "dawn_crown", back = "dawn_cape", backColor = "ivory", weapon = "pilgrim_crescent" }),
}
--[[ THE OTHER LINES (the outfit pass): each class has three lines of rank sets, E to S. The first
	is the sets above (style 1: the line of the class's old tiers); these are two more, each with
	its own outline and colours, so two Hunters of one class and rank needn't look alike:
		fighter   Knight (above) · Duelist (long coats, a sash, a katana) · Raider (fur and iron)
		mage      Arcanist · Spellblade (an open coat, a short cape, ember red) · Sage (hanbok
		          coats, the gat, scrolls, jade)
		assassin  Shadow · Phantom (wraps, an obi, a red scarf, a demon mask) · Agent (modern:
		          leather, a plate carrier, a visor, teal)
		tanker    Bulwark · Riot Guard (modern: a plate carrier, a raid helmet, a riot shield,
		          hazard orange) · General (a coat of lamellar plates, a kabuto, a banner)
		ranger    Pathfinder · Beast Hunter (fur coats, a fur hat, a spear) · Sharpshooter
		          (modern: a plate carrier, goggles, a crossbow)
		healer    Cleric · Medic (modern: a carrier and a medic pack, teal on navy) · Monk (saffron
		          robes, an obi, beads, a lantern)
	Each entry: { rank, name, a short line, its armour recipe (R6Rig tierArmor), the outfit }.
	The armour is Looks.ARMOR <class>_<rank>_armor<style>; the set's id tier_<class>_<rank>_<style>.
	The cloth pieces (a sash, an obi, a tabard, a cloth skirt) wear the back colour. ]]
Looks.GEAR_LINES = {
	fighter = { "Knight", "Duelist", "Raider" },
	mage = { "Arcanist", "Spellblade", "Sage" },
	assassin = { "Shadow", "Phantom", "Agent" },
	tanker = { "Bulwark", "Riot Guard", "General" },
	ranger = { "Pathfinder", "Beast Hunter", "Sharpshooter" },
	healer = { "Cleric", "Medic", "Monk" },
}
local MORE_LINES = {
	fighter = {
		{ -- Duelist: black coats, a red sash, steel at one shoulder, a katana
			{ "E", "Dojo Student", "A white gi, a red obi and a plain katana.", { belt = "obi", bracers = "wrap" },
				{ top = "gi", topColor = "white", trim = "black", bottom = "hakama", bottomColor = "black", shoes = "geta", gloves = "wraps", armorColor = "charcoal", backColor = "crimson", extra = "headband", weapon = "plain_katana" } },
			{ "D", "Wandering Blade", "A long coat, a red sash and a plain katana.", { sash = true, bracers = "leather", elbows = true },
				{ top = "coat", topColor = "charcoal", trim = "crimson", bottom = "wide", bottomColor = "black", shoes = "boots", gloves = "fingerless", armorColor = "brown", backColor = "crimson", weapon = "plain_katana" } },
			{ "C", "Red Duelist", "Leather and one steel shoulder, a red sash and a half cape.", { chest = "brigandine", shoulders = "plate", one = true, sash = true, elbows = true, bracers = "leather", belt = "plain", trim = "metal" },
				{ top = "leather", topColor = "black", trim = "crimson", bottom = "hakama", bottomColor = "black", shoes = "knee_boots", gloves = "leather", armorColor = "steel", back = "half_cape", backColor = "crimson", weapon = "plain_katana" } },
			{ "B", "Moon Blade", "A long war coat, a steel chest, a red scarf that trails.", { chest = "muscle", shoulders = "plate", one = true, gorget = true, sash = true, elbows = true, bracers = "plate", belt = "ornate", trim = "metal" },
				{ top = "war_coat", topColor = "black", trim = "crimson", bottom = "hakama", bottomColor = "charcoal", shoes = "greaves", gloves = "leather", armorColor = "steel", back = "long_scarf", backColor = "crimson", weapon = "plain_katana" } },
			{ "A", "Sword Saint", "Layered steel at one shoulder, rune cuffs, a cape of deep red.", { chest = "muscle", shoulders = "layered", one = true, gorget = true, sash = true, elbows = true, bracers = "rune", belt = "ornate", trim = "metal", runes = 3, core = true },
				{ top = "war_coat", topColor = "black", trim = "gold", bottom = "hakama", bottomColor = "garnet", shoes = "war_boots", gloves = "leather", armorColor = "gunmetal", back = "rune_cape", backColor = "garnet", weapon = "plain_katana" } },
			{ "S", "Crimson Moon", "A white war coat, a red sash, a red moon at the heart.", { chest = "ornate", shoulders = "winged", one = true, gorget = true, sash = true, elbows = true, bracers = "rune", belt = "ornate", trim = "neon", runes = 4, core = true },
				{ top = "war_coat", topColor = "white", trim = "crimson", bottom = "hakama", bottomColor = "black", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "gunmetal", back = "war_cape", backColor = "crimson", weapon = "plain_katana" } },
		},
		{ -- Raider: fur, leather and dark iron, axes
			{ "E", "Camp Brawler", "A vest, wrapped arms and a woodsman's axe.", { bracers = "wrap", belt = "pouches", straps = 1 },
				{ top = "brawler_vest", topColor = "brown", trim = "tan", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", gloves = "wraps", armorColor = "brown", extra = "headband", weapon = "woodsman_axe" } },
			{ "D", "Axe Raider", "A jerkin with a fur collar, one leather shoulder, twin axes.", { chest = "leather", shoulders = "leather", one = true, fur = true, bracers = "leather", belt = "plain", knees = true },
				{ top = "jerkin", topColor = "rust", trim = "tan", bottom = "leather_pants", bottomColor = "brown", shoes = "boots", gloves = "leather", armorColor = "brown", headwear = "bandana", weapon = "hatchet_pair" } },
			{ "C", "Wolf Raider", "A fur coat over iron, a horned helm, an axe.", { chest = "brigandine", shoulders = "round", one = true, fur = true, elbows = true, bracers = "leather", belt = "plain", knees = true },
				{ top = "fur_coat", topColor = "brown", trim = "bronze", bottom = "leather_pants", bottomColor = "black", shoes = "greaves", gloves = "leather", armorColor = "gunmetal", headwear = "horned_helm", weapon = "woodsman_axe" } },
			{ "B", "Iron Berserker", "Heavy iron on one side, fur on the back, a greatsword.", { chest = "plate", shoulders = "layered", one = true, big = 1.1, fur = true, elbows = true, bracers = "plate", tassets = "leather", belt = "ornate", trim = "metal" },
				{ top = "brawler_vest", topColor = "rust", trim = "bronze", bottom = "leather_pants", bottomColor = "black", shoes = "greaves", gloves = "gauntlets", armorColor = "gunmetal", headwear = "spiked_helm", back = "greatsword", backColor = "brown", weapon = "training_greatsword" } },
			{ "A", "Storm Raider", "Iron plate with runes, a fur cape, a horned helm.", { chest = "muscle", shoulders = "layered", big = 1.1, fur = true, gorget = true, elbows = true, bracers = "plate", tassets = "plate", greaves = "plate", belt = "ornate", trim = "metal", runes = 3, core = true },
				{ top = "raid_coat", topColor = "black", trim = "bronze", bottom = "leather_pants", bottomColor = "black", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "gunmetal", headwear = "horned_helm", back = "fur_cape", backColor = "brown", weapon = "woodsman_axe" } },
			{ "S", "Wolf King", "Black fur, winged iron, frost runes and a great cape.", { chest = "ornate", shoulders = "winged", big = 1.12, fur = true, gorget = true, elbows = true, bracers = "plate", tassets = "plate", greaves = "plate", belt = "ornate", trim = "neon", runes = 5, core = true },
				{ top = "fur_coat", topColor = "black", trim = "sky", bottom = "leather_pants", bottomColor = "black", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "steel", headwear = "horns", back = "war_cape", backColor = "black", weapon = "woodsman_axe" } },
		},
	},
	mage = {
		{ -- Spellblade: open black coats, ember red and gold, a blade that casts
			{ "E", "Spark Student", "A dark coat, a red band on the arm, a spark wand.", { straps = 1, belt = "pouches", armband = true },
				{ top = "coat", topColor = "charcoal", trim = "orange", bottom = "slacks", bottomColor = "black", shoes = "boots", armorColor = "brown", backColor = "crimson", weapon = "spark_wand" } },
			{ "D", "Ember Adept", "A black coat, a red sash, rune cuffs that glow.", { bracers = "rune", sash = true, belt = "plain" },
				{ top = "coat", topColor = "black", trim = "orange", bottom = "leather_pants", bottomColor = "black", shoes = "knee_boots", gloves = "leather", armorColor = "gunmetal", backColor = "crimson", weapon = "spark_wand" } },
			{ "C", "Spellblade", "An open coat, one round shoulder, a short red cape.", { shoulders = "round", one = true, bracers = "rune", sash = true, elbows = true, belt = "ornate" },
				{ top = "sorcerer", topColor = "black", trim = "orange", bottom = "leather_pants", bottomColor = "black", shoes = "knee_boots", gloves = "mage", armorColor = "gunmetal", back = "cape", backColor = "crimson", weapon = "rune_etched_blade" } },
			{ "B", "Ember Blade", "A red coat, a steel chest, a gold circlet.", { chest = "breast", shoulders = "round", bracers = "rune", sash = true, elbows = true, belt = "ornate", trim = "metal", runes = 1 },
				{ top = "sorcerer", topColor = "garnet", trim = "gold", bottom = "leather_pants", bottomColor = "black", shoes = "knee_boots", gloves = "mage", armorColor = "gunmetal", headwear = "circlet", back = "cape", backColor = "black", weapon = "rune_etched_blade" } },
			{ "A", "Phoenix Blade", "Dark plate with an ember heart, a cape hemmed in runes.", { chest = "muscle", shoulders = "layered", one = true, gorget = true, sash = true, bracers = "rune", belt = "ornate", trim = "metal", runes = 3, core = true },
				{ top = "sorcerer", topColor = "black", trim = "orange", bottom = "leather_pants", bottomColor = "black", shoes = "war_boots", gloves = "mage", armorColor = "gunmetal", headwear = "ornate_circlet", back = "rune_cape", backColor = "crimson", weapon = "rune_etched_blade" } },
			{ "S", "Phoenix Lord", "A red coat, winged gold, a crown of light and a burning heart.", { chest = "ornate", shoulders = "winged", gorget = true, sash = true, bracers = "rune", belt = "ornate", trim = "neon", runes = 5, core = true },
				{ top = "sorcerer", topColor = "crimson", trim = "orange", bottom = "leather_pants", bottomColor = "black", shoes = "war_boots", gloves = "ward_gloves", armorColor = "gold", headwear = "spectral_crown", back = "rune_cape", backColor = "black", weapon = "rune_etched_blade" } },
		},
		{ -- Sage: hanbok coats in white and ivory, jade cloth, the gat, scrolls
			{ "E", "Scroll Keeper", "A hanbok coat, a book on the belt, a case of scrolls.", { belt = "book", straps = 1 },
				{ top = "durumagi", topColor = "ivory", trim = "navy", bottom = "baji", bottomColor = "navy", shoes = "loafers", armorColor = "brown", back = "scrolls", backColor = "brown", weapon = "students_grimoire" } },
			{ "D", "Ink Sage", "A white coat, a jade sash, the scholar's gat.", { bracers = "rune", belt = "book", sash = true },
				{ top = "durumagi", topColor = "white", trim = "jade", bottom = "baji", bottomColor = "navy", shoes = "curled", armorColor = "brown", headwear = "gat", back = "scrolls", backColor = "jade", weapon = "goose_quill" } },
			{ "C", "Rune Sage", "A summoner's robe, a mantle, a jade sash and the gat.", { mantle = "cloth", bracers = "rune", belt = "ornate", sash = true },
				{ top = "summoner", topColor = "ivory", trim = "jade", bottom = "robe_skirt", bottomColor = "navy", shoes = "curled", gloves = "mage", armorColor = "gold", headwear = "gat", back = "scrolls", backColor = "jade", weapon = "goose_quill" } },
			{ "B", "Cloud Sage", "Layered white robes, a jade tabard, a circlet.", { shoulders = "round", mantle = "cloth", bracers = "rune", belt = "ornate", tabard = "front", trim = "metal", runes = 1 },
				{ top = "archmage", topColor = "white", trim = "jade", bottom = "long_robe", bottomColor = "navy", shoes = "curled", gloves = "mage", armorColor = "gold", headwear = "circlet", back = "scrolls", backColor = "jade", weapon = "brass_hourglass" } },
			{ "A", "Jade Sage", "A jade tabard front and back, gold at the shoulders, a case of scrolls.", { shoulders = "round", mantle = "cloth", bracers = "rune", belt = "ornate", tabard = "both", trim = "metal", runes = 3, core = true },
				{ top = "summoner", topColor = "white", trim = "jade", bottom = "long_robe", bottomColor = "jade", shoes = "curled", gloves = "long", armorColor = "gold", headwear = "ornate_circlet", back = "scrolls", backColor = "jade", weapon = "quartz_prism" } },
			{ "S", "Heaven Sage", "A white high robe, winged gold, jade light all around.", { shoulders = "winged", mantle = "cloth", gorget = true, bracers = "rune", belt = "ornate", tabard = "both", trim = "neon", runes = 5, core = true },
				{ top = "high_robe", topColor = "white", trim = "jade", bottom = "long_robe", bottomColor = "ivory", shoes = "curled", gloves = "ward_gloves", armorColor = "gold", headwear = "spectral_crown", back = "star_cloak", backColor = "jade", weapon = "glass_twin_orbs" } },
		},
	},
	assassin = {
		{ -- Phantom: charcoal wraps, a red obi and scarf, a demon mask
			{ "E", "Rooftop Runner", "A black hoodie, a red obi, a gaiter up.", { bracers = "wrap", belt = "obi" },
				{ top = "hoodie", topColor = "black", trim = "crimson", bottom = "wrapped", bottomColor = "black", shoes = "tabi", gloves = "wraps", armorColor = "charcoal", backColor = "crimson", extra = "gaiter", weapon = "alley_tanto" } },
			{ "D", "Smoke Phantom", "Leather and straps, knives on the chest, a half mask.", { straps = 2, bracers = "wrap", knives = true, belt = "obi" },
				{ top = "leather", topColor = "charcoal", trim = "crimson", bottom = "wrapped", bottomColor = "black", shoes = "tabi", gloves = "wraps", armorColor = "black", backColor = "crimson", extra = "half_mask", weapon = "alley_tanto" } },
			{ "C", "Red Phantom", "A face wrap, shadow leathers and a long red scarf.", { chest = "shadow", shoulders = "leather", one = true, bracers = "wrap", belt = "obi", elbows = true },
				{ top = "guild_assassin", topColor = "charcoal", trim = "crimson", bottom = "wrapped", bottomColor = "black", shoes = "tabi", gloves = "wraps", armorColor = "black", headwear = "assassin_wrap", back = "long_scarf", backColor = "crimson", weapon = "hooked_karambits" } },
			{ "B", "Night Fox", "Layered leather, a hood, a red scarf and hook swords.", { chest = "shadow", shoulders = "layered", one = true, bracers = "plate", greaves = "leather", belt = "obi", straps = 1, knives = true, elbows = true, runes = 1 },
				{ top = "assassin_garb", topColor = "black", trim = "crimson", bottom = "wrapped", bottomColor = "black", shoes = "shade_boots", gloves = "wraps", armorColor = "gunmetal", headwear = "hood", back = "long_scarf", backColor = "crimson", weapon = "crane_hooks" } },
			{ "A", "Phantom Fox", "A demon mask, a torn red cape, a red heart in the straps.", { chest = "shadow", shoulders = "layered", one = true, bracers = "plate", greaves = "plate", straps = 2, belt = "obi", runes = 3, trim = "metal", core = true },
				{ top = "shade_coat", topColor = "charcoal", trim = "crimson", bottom = "wrapped", bottomColor = "black", shoes = "shade_boots", gloves = "claws", armorColor = "gunmetal", extra = "demon_mask", back = "tattered", backColor = "crimson", weapon = "twin_stilettos" } },
			{ "S", "Nine-Tail Phantom", "Horns, a demon mask, a coat of tatters with a red fire inside.", { chest = "shadow", shoulders = "winged", one = true, bracers = "plate", greaves = "plate", straps = 1, belt = "plain", runes = 5, trim = "neon", core = true },
				{ top = "shadow_cloak", topColor = "charcoal", trim = "crimson", bottom = "wrapped", bottomColor = "black", shoes = "shade_boots", gloves = "shade_claws", armorColor = "black", headwear = "horns", extra = "demon_mask", back = "shade_shroud", backColor = "garnet", weapon = "spider_kris" } },
		},
		{ -- Agent: modern black, teal light, visors and plate carriers
			{ "E", "Street Scout", "A hoodie, a strap, a knife at the leg.", { straps = 1, holster = true },
				{ top = "hoodie", topColor = "charcoal", trim = "teal", bottom = "joggers", bottomColor = "black", shoes = "sneakers", gloves = "fingerless", armorColor = "black", weapon = "steel_dagger" } },
			{ "D", "Night Courier", "A leather jacket, two straps, a mask and twin blades.", { straps = 2, holster = true, bracers = "leather", armband = true },
				{ top = "leather", topColor = "black", trim = "teal", bottom = "joggers", bottomColor = "black", shoes = "hightops", gloves = "fingerless", armorColor = "charcoal", extra = "mask", weapon = "twin_stilettos" } },
			{ "C", "Silent Agent", "A plate carrier over leather, twin blades on the back.", { chest = "carrier", holster = true, elbows = true, bracers = "leather", belt = "pouches" },
				{ top = "leather", topColor = "black", trim = "teal", bottom = "tactical_skirt", bottomColor = "black", shoes = "shade_boots", gloves = "fingerless", armorColor = "gunmetal", back = "twin_sheaths", backColor = "black", weapon = "hooked_karambits" } },
			{ "B", "Ghost Agent", "A long coat, a carrier, a half mask and a rapier.", { chest = "carrier", shoulders = "leather", one = true, holster = true, elbows = true, bracers = "plate", knives = true, belt = "pouches" },
				{ top = "duster", topColor = "black", trim = "teal", bottom = "tactical_pants", bottomColor = "black", shoes = "shade_boots", gloves = "long", armorColor = "gunmetal", extra = "half_mask", back = "twin_sheaths", backColor = "black", weapon = "fencing_rapier" } },
			{ "A", "Silver Ghost", "A shade coat, a visor, a teal core on the chest.", { chest = "carrier", shoulders = "layered", one = true, holster = true, bracers = "plate", greaves = "leather", belt = "pouches", runes = 3, trim = "metal", core = true },
				{ top = "shade_coat", topColor = "black", trim = "teal", bottom = "tactical_pants", bottomColor = "black", shoes = "shade_boots", gloves = "claws", armorColor = "steel", extra = "visor", back = "shade_shroud", backColor = "black", weapon = "duelist_rapier" } },
			{ "S", "Eclipse Agent", "A midnight coat, winged steel, a visor and a hood.", { chest = "carrier", shoulders = "winged", one = true, bracers = "plate", greaves = "plate", belt = "plain", runes = 5, trim = "neon", core = true },
				{ top = "shade_coat", topColor = "midnight", trim = "teal", bottom = "tactical_pants", bottomColor = "black", shoes = "shade_boots", gloves = "shade_claws", armorColor = "steel", headwear = "hood", extra = "visor", back = "tattered", backColor = "midnight", weapon = "duelist_rapier" } },
		},
	},
	tanker = {
		{ -- Riot Guard: navy and slate with hazard orange, carriers, helmets, riot shields
			{ "E", "Cordon Guard", "A raid vest, pads on the knees, a riot shield.", { vest = true, knees = true, elbows = true },
				{ top = "tactical", topColor = "navy", trim = "orange", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "boots", gloves = "work", armorColor = "slate", headwear = "raid_helmet", weapon = "riot_shield", build = "broad" } },
			{ "D", "Riot Breaker", "A plate carrier, round pads, a visor and a mace.", { chest = "carrier", shoulders = "round", knees = true, elbows = true, holster = true },
				{ top = "tactical", topColor = "slate", trim = "orange", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "boots", gloves = "work", armorColor = "navy", headwear = "raid_helmet", extra = "visor", back = "shield", backColor = "navy", weapon = "patrol_flanged_mace", build = "broad" } },
			{ "C", "Gate Breacher", "Steel shoulders on a carrier, a mask, a kite shield.", { chest = "carrier", shoulders = "plate", gorget = true, elbows = true, greaves = "plate", belt = "pouches" },
				{ top = "guild_tank", topColor = "navy", trim = "orange", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "sabatons", gloves = "gauntlets", armorColor = "gunmetal", headwear = "raid_helmet", extra = "respirator", back = "tower_shield", backColor = "navy", weapon = "gatewatch_kite", build = "broad" } },
			{ "B", "Siege Guard", "Plate and pads, an orange band, a stone-breaker hammer.", { chest = "plate", shoulders = "layered", gorget = true, elbows = true, tassets = "plate", greaves = "plate", belt = "pouches", trim = "metal", armband = true },
				{ top = "arming_coat", topColor = "navy", trim = "orange", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "sabatons", gloves = "gauntlets", armorColor = "gunmetal", headwear = "half_helm", extra = "respirator", back = "tower_shield", backColor = "slate", weapon = "stonebreaker", build = "broad" } },
			{ "A", "Iron Rhino", "Big steel shoulders, a closed helm, a glowing core.", { chest = "plate", shoulders = "layered", big = 1.14, gorget = true, elbows = true, tassets = "plate", greaves = "plate", belt = "pouches", trim = "metal", runes = 3, core = true, armband = true },
				{ top = "raid_coat", topColor = "navy", trim = "orange", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "gunmetal", headwear = "knight_helm", back = "tower_shield", backColor = "navy", weapon = "stonebreaker", build = "broad" } },
			{ "S", "Titan Wall", "Winged steel, a crest helm, a tower shield and an orange core.", { chest = "ornate", shoulders = "winged", big = 1.18, gorget = true, elbows = true, tassets = "plate", greaves = "plate", belt = "ornate", trim = "neon", runes = 5, core = true },
				{ top = "raid_coat", topColor = "navy", trim = "orange", bottom = "tactical_pants", bottomColor = "charcoal", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "steel", headwear = "bastion_helm", back = "tower_shield", backColor = "navy", weapon = "tower_shield", build = "broad" } },
		},
		{ -- General: a coat of lamellar plates in red and black, gold studs, a kabuto, a banner
			{ "E", "Gate Spearman", "A red jerkin, a black obi, a halberd.", { belt = "obi", knees = true, armband = true },
				{ top = "jerkin", topColor = "garnet", trim = "gold", bottom = "baji", bottomColor = "black", shoes = "boots", gloves = "leather", armorColor = "black", backColor = "black", weapon = "cadet_halberd", build = "broad" } },
			{ "D", "Lamellar Guard", "A coat of small plates, laced in rows.", { chest = "lamellar", belt = "plain", knees = true, elbows = true },
				{ top = "lamellar", topColor = "garnet", trim = "gold", bottom = "baji", bottomColor = "black", shoes = "boots", gloves = "leather", armorColor = "black", backColor = "black", weapon = "guard_halberd", build = "broad" } },
			{ "C", "Banner Guard", "Plates in rows, a plate skirt, a kabuto and a banner.", { chest = "lamellar", shoulders = "plate", tassets = "lamellar", belt = "ornate", elbows = true },
				{ top = "lamellar", topColor = "garnet", trim = "gold", bottom = "baji", bottomColor = "black", shoes = "greaves", gloves = "gauntlets", armorColor = "black", headwear = "kabuto", back = "banner", backColor = "garnet", weapon = "guard_halberd", build = "broad" } },
			{ "B", "Iron Marshal", "A red war coat under black plates, gold at the edges.", { chest = "lamellar", shoulders = "layered", gorget = true, tassets = "lamellar", greaves = "plate", belt = "ornate", trim = "metal", elbows = true },
				{ top = "war_coat", topColor = "garnet", trim = "gold", bottom = "baji", bottomColor = "black", shoes = "greaves", gloves = "gauntlets", armorColor = "black", headwear = "kabuto", back = "banner", backColor = "garnet", weapon = "night_watch_bardiche", build = "broad" } },
			{ "A", "Iron General", "A horned helm, a red cape, a gold core in black plates.", { chest = "lamellar", shoulders = "layered", big = 1.12, gorget = true, tassets = "lamellar", greaves = "plate", belt = "ornate", trim = "metal", runes = 3, core = true, elbows = true },
				{ top = "war_coat", topColor = "black", trim = "gold", bottom = "baji", bottomColor = "garnet", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "black", headwear = "horned_helm", back = "war_cape", backColor = "garnet", weapon = "night_watch_bardiche", build = "broad" } },
			{ "S", "Grand General", "Gold plates in rows, winged shoulders, a great red cape.", { chest = "lamellar", shoulders = "winged", big = 1.16, gorget = true, tassets = "lamellar", greaves = "plate", belt = "ornate", trim = "neon", runes = 5, core = true, elbows = true },
				{ top = "war_coat", topColor = "black", trim = "orange", bottom = "baji", bottomColor = "black", shoes = "war_boots", gloves = "rune_gauntlets", armorColor = "gold", headwear = "kabuto", back = "war_cape", backColor = "crimson", weapon = "guard_halberd", build = "broad" } },
		},
	},
	ranger = {
		{ -- Beast Hunter: fur coats and hats, leather, bone and bronze, spears
			{ "E", "Trapper", "A fur hat, a padded jerkin, a hunting spear.", { straps = 1, belt = "pouches", bracers = "wrap" },
				{ top = "jerkin", topColor = "brown", trim = "cream", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", gloves = "leather", armorColor = "brown", headwear = "fur_hat", weapon = "hunter_spear" } },
			{ "D", "Wolf Tracker", "A fur-collar coat, one leather shoulder, a spear on the back.", { shoulders = "leather", one = true, bracers = "leather", belt = "pouches", knees = true },
				{ top = "fur_coat", topColor = "brown", trim = "cream", bottom = "breeches", bottomColor = "brown", shoes = "ranger_boots", gloves = "leather", armorColor = "brown", headwear = "fur_hat", back = "spear", backColor = "brown", weapon = "hunter_spear" } },
			{ "C", "Beast Hunter", "Leather plate under fur, a spear on the back.", { chest = "leather", shoulders = "leather", fur = true, bracers = "leather", belt = "pouches", elbows = true },
				{ top = "fur_coat", topColor = "bronze", trim = "cream", bottom = "breeches", bottomColor = "brown", shoes = "ranger_boots", gloves = "leather", armorColor = "brown", headwear = "fur_hat", back = "spear", backColor = "brown", weapon = "lizard_spear" } },
			{ "B", "Bear Hunter", "Layered leather, a fur cape and a hood.", { chest = "leather", shoulders = "layered", fur = true, bracers = "leather", greaves = "leather", belt = "pouches", elbows = true, trim = "metal" },
				{ top = "fur_coat", topColor = "brown", trim = "bronze", bottom = "breeches", bottomColor = "brown", shoes = "ranger_boots", gloves = "leather", armorColor = "rust", headwear = "hood", back = "fur_cape", backColor = "brown", weapon = "lizard_spear" } },
			{ "A", "Wyvern Hunter", "Bronze and fur, a feathered cap, rune cuffs.", { chest = "leather", shoulders = "layered", fur = true, gorget = true, bracers = "rune", greaves = "leather", belt = "ornate", elbows = true, runes = 3, trim = "metal", core = true },
				{ top = "fur_coat", topColor = "charcoal", trim = "cream", bottom = "breeches", bottomColor = "brown", shoes = "ranger_boots", gloves = "bracers", armorColor = "bronze", headwear = "feather_cap", back = "fur_cape", backColor = "brown", weapon = "lizard_spear" } },
			{ "S", "Dragon Hunter", "Black fur, winged bronze, a horned helm and a dragon's heart.", { chest = "ornate", shoulders = "winged", fur = true, gorget = true, bracers = "rune", greaves = "plate", belt = "ornate", trim = "neon", runes = 5, core = true, elbows = true },
				{ top = "fur_coat", topColor = "black", trim = "gold", bottom = "breeches", bottomColor = "black", shoes = "ranger_boots", gloves = "bracers", armorColor = "bronze", headwear = "horned_helm", back = "fur_cape", backColor = "black", weapon = "lizard_spear" } },
		},
		{ -- Sharpshooter: modern olive, khaki and charcoal, carriers, goggles, crossbows
			{ "E", "Range Cadet", "A field shirt, a cap and a hand crossbow.", { holster = true, belt = "pouches", armband = true },
				{ top = "tactical", topColor = "khaki", trim = "olive", bottom = "cargo", bottomColor = "olive", shoes = "boots", gloves = "fingerless", armorColor = "brown", extra = "cap", weapon = "hand_crossbow" } },
			{ "D", "Field Spotter", "A plate carrier, goggles up, a gaiter.", { chest = "carrier", holster = true, knees = true, belt = "pouches" },
				{ top = "tactical", topColor = "olive", trim = "khaki", bottom = "cargo", bottomColor = "olive", shoes = "boots", gloves = "fingerless", armorColor = "charcoal", headwear = "goggles", extra = "gaiter", weapon = "hand_crossbow" } },
			{ "C", "Sharpshooter", "A trench coat, a carrier, a pack and a repeater.", { chest = "carrier", shoulders = "leather", one = true, holster = true, elbows = true, knees = true, belt = "pouches" },
				{ top = "trench", topColor = "olive", trim = "khaki", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", gloves = "fingerless", armorColor = "charcoal", headwear = "goggles", back = "pack", backColor = "olive", weapon = "repeater" } },
			{ "B", "Storm Sniper", "A long grey coat, a visor, layered leather at one shoulder.", { chest = "carrier", shoulders = "layered", one = true, holster = true, elbows = true, greaves = "leather", belt = "pouches", trim = "metal" },
				{ top = "duster", topColor = "charcoal", trim = "teal", bottom = "cargo", bottomColor = "black", shoes = "knee_boots", gloves = "fingerless", armorColor = "gunmetal", extra = "visor", back = "pack", backColor = "charcoal", weapon = "repeater" } },
			{ "A", "Hawk Eye", "A peaked hood, a visor, a teal core and a big bow.", { chest = "carrier", shoulders = "layered", gorget = true, holster = true, elbows = true, greaves = "leather", bracers = "rune", belt = "pouches", trim = "metal", runes = 3, core = true },
				{ top = "duster", topColor = "charcoal", trim = "teal", bottom = "cargo", bottomColor = "black", shoes = "knee_boots", gloves = "leather", armorColor = "gunmetal", headwear = "peaked_hood", extra = "visor", back = "quiver", backColor = "charcoal", weapon = "range_compound" } },
			{ "S", "Falcon Prime", "Winged steel, a visor, a hood and a cloak of feathers.", { chest = "carrier", shoulders = "winged", one = true, gorget = true, holster = true, elbows = true, greaves = "plate", bracers = "rune", belt = "ornate", trim = "neon", runes = 5, core = true },
				{ top = "duster", topColor = "midnight", trim = "teal", bottom = "cargo", bottomColor = "black", shoes = "knee_boots", gloves = "leather", armorColor = "steel", headwear = "hood", extra = "visor", back = "feather_cloak", backColor = "charcoal", weapon = "range_compound" } },
		},
	},
	healer = {
		{ -- Medic: modern white and navy, teal, medic packs (a green or teal cross only)
			{ "E", "Clinic Helper", "A white coat, a teal band on the arm, a medic pack.", { straps = 1, belt = "pouches", armband = true },
				{ top = "medic", topColor = "white", trim = "teal", bottom = "slacks", bottomColor = "navy", shoes = "sneakers", gloves = "medical", armorColor = "navy", extra = "lanyard", back = "medic_pack", backColor = "white", weapon = "willow_rod" } },
			{ "D", "Gate Medic", "A navy coat, a plate carrier, a full medic pack.", { chest = "carrier", belt = "pouches", armband = true },
				{ top = "medic", topColor = "navy", trim = "white", bottom = "tactical_pants", bottomColor = "navy", shoes = "boots", gloves = "medical", armorColor = "slate", back = "medic_pack", backColor = "white", weapon = "willow_rod" } },
			{ "C", "Rescue Medic", "A rescue helmet, a carrier, pads and a lantern.", { chest = "carrier", shoulders = "round", elbows = true, knees = true, belt = "pouches", armband = true },
				{ top = "guild_healer", topColor = "white", trim = "teal", bottom = "tactical_pants", bottomColor = "navy", shoes = "boots", gloves = "medical", armorColor = "navy", headwear = "raid_helmet", back = "medic_pack", backColor = "white", weapon = "field_lantern" } },
			{ "B", "Lifeline Medic", "Layered pads, a visor, a silver vessel of water.", { chest = "carrier", shoulders = "layered", elbows = true, knees = true, greaves = "leather", belt = "pouches", armband = true, trim = "metal" },
				{ top = "medic", topColor = "white", trim = "teal", bottom = "tactical_pants", bottomColor = "navy", shoes = "boots", gloves = "medical", armorColor = "navy", extra = "visor", back = "medic_pack", backColor = "white", weapon = "silver_vessel" } },
			{ "A", "Mercy Lead", "A halo of light, rune cuffs, a teal core on the chest.", { chest = "carrier", shoulders = "layered", elbows = true, greaves = "leather", bracers = "rune", belt = "pouches", armband = true, runes = 3, core = true, trim = "metal" },
				{ top = "medic", topColor = "white", trim = "teal", bottom = "tactical_pants", bottomColor = "navy", shoes = "boots", gloves = "silk", armorColor = "navy", headwear = "halo", back = "medic_pack", backColor = "white", weapon = "mercy_lantern" } },
			{ "S", "Lifebringer", "Winged shoulders, a halo and wings of soft light.", { chest = "carrier", shoulders = "winged", gorget = true, elbows = true, greaves = "plate", bracers = "rune", belt = "ornate", armband = true, runes = 5, core = true, trim = "neon" },
				{ top = "medic", topColor = "white", trim = "teal", bottom = "tactical_pants", bottomColor = "navy", shoes = "war_boots", gloves = "ward_gloves", armorColor = "navy", headwear = "halo", back = "mana_wings", backColor = "teal", weapon = "mercy_lantern" } },
		},
		{ -- Monk: saffron robes, a burgundy obi and sash, prayer beads, a lantern
			{ "E", "Temple Novice", "A saffron robe, a burgundy obi, prayer beads.", { belt = "obi", bracers = "wrap" },
				{ top = "monk", topColor = "orange", trim = "garnet", bottom = "baji", bottomColor = "garnet", shoes = "sandals", armorColor = "brown", backColor = "garnet", extra = "bead_necklace", weapon = "wooden_beads" } },
			{ "D", "Shrine Keeper", "A straw hat, a sash across the robe, beads in the hand.", { sash = true, belt = "obi", bracers = "wrap" },
				{ top = "monk", topColor = "orange", trim = "garnet", bottom = "baji", bottomColor = "garnet", shoes = "geta", armorColor = "brown", headwear = "sedge_hat", backColor = "garnet", extra = "bead_necklace", weapon = "wooden_beads" } },
			{ "C", "Lantern Monk", "A burgundy coat, a mantle, a lantern on the back.", { sash = true, belt = "obi", bracers = "rune", mantle = "cloth" },
				{ top = "durumagi", topColor = "garnet", trim = "orange", bottom = "baji", bottomColor = "orange", shoes = "geta", armorColor = "bronze", headwear = "sedge_hat", back = "lantern", backColor = "orange", weapon = "field_lantern" } },
			{ "B", "Mountain Monk", "A saffron robe, bronze shoulders, a burgundy tabard.", { shoulders = "round", sash = true, belt = "obi", bracers = "rune", tabard = "front", trim = "metal", runes = 1 },
				{ top = "cleric_robe", topColor = "orange", trim = "garnet", bottom = "baji", bottomColor = "garnet", shoes = "sandals", armorColor = "bronze", back = "lantern", backColor = "garnet", extra = "bead_necklace", weapon = "pond_lotus_staff" } },
			{ "A", "Lotus Abbot", "A circlet, layered bronze, a tabard front and back.", { shoulders = "layered", sash = true, belt = "obi", bracers = "rune", tabard = "both", runes = 3, core = true, trim = "metal" },
				{ top = "priest", topColor = "orange", trim = "gold", bottom = "long_robe", bottomColor = "garnet", shoes = "sandals", gloves = "ward_gloves", armorColor = "bronze", headwear = "circlet", back = "lantern", backColor = "garnet", weapon = "pond_lotus_staff" } },
			{ "S", "Lotus Saint", "A halo, a sun on the chest, a cape that glows at the hem.", { shoulders = "winged", belt = "obi", bracers = "rune", tabard = "front", runes = 5, core = true, trim = "neon" },
				{ top = "dawn_robe", topColor = "orange", trim = "gold", bottom = "long_robe", bottomColor = "garnet", shoes = "curled", gloves = "ward_gloves", armorColor = "gold", headwear = "halo", back = "dawn_cape", backColor = "garnet", weapon = "brass_sun_disc" } },
		},
	},
}
local LETTER_NUM = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
for _, cls in CLASS_ORDER do
	for li, line in MORE_LINES[cls] or {} do
		local style = li + 1
		for _, e in line do
			local rank, name, desc, recipe, look = e[1], e[2], e[3], e[4], e[5]
			local armorId = cls .. "_" .. string.lower(rank) .. "_armor" .. style
			table.insert(Looks.ARMOR, { id = armorId, name = name .. " Gear", cls = cls, group = CLASS_LABEL[cls] .. " tiers", tier = LETTER_NUM[rank], style = style, set = recipe })
			look.armor = armorId
			table.insert(Looks.GEAR_SETS, { cls = cls, rank = rank, name = name, desc = desc, look = look, style = style, line = Looks.GEAR_LINES[cls][style] })
		end
	end
end
-- THE EIGHTEEN MONARCHS' OUTFITS (Hunter/CrownSets): above the S ranks, one for each crown. Its helm or
-- crown, its armour and its back piece are options of their own; `crown` says whose they are (nobody
-- is dealt one at random, and only who has held the crown owns them: Hunter/Unlocks)
for _, id in CrownSets.order do
	local m = CrownSets.rows[id]
	table.insert(Looks.HEADWEAR, { id = "mon_" .. id, name = m.short .. " Crown", cls = m.cls, combat = true, crown = id, hidesHair = m.helm, coversFace = m.helm })
	table.insert(Looks.ARMOR, { id = "mon_" .. id, name = m.short .. " Regalia", group = "Monarchs", cls = m.cls, style = 9, crown = id })
	table.insert(Looks.BACK, { id = "mon_" .. id, name = m.short .. " Mantle", cls = m.cls, combat = true, crown = id })
end
-- the outfit of a crown -> { id, cls, name, short, title, desc, look }
function Looks.crownSet(id: any): any
	return if type(id) == "string" then CrownSets.rows[id] else nil
end
function Looks.crownSets(class: string?): { any }
	return CrownSets.of(class)
end
-- a look with a Monarch's outfit over it: the person (face, hair, build, aura, charms) stays, every
-- piece of clothing is the crown's. The look given is never changed
function Looks.crowned(look: any, id: any): any
	local set = Looks.crownSet(id)
	if not set then
		return look
	end
	local out = Looks.wearSet(look, set)
	out.accessories = look.accessories or {}
	out.weapon = look.weapon
	return out
end

local RANK_NUM = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
-- (the sets by class and rank, and each as a preset on its class's shelf, before the old ones)
local gearByClass: { [string]: { any } } = {}
-- (every line's set: [class][rank][style])
local gearStyles: { [string]: { { any } } } = {}
do
	local tierPresets = {}
	for _, g in Looks.GEAR_SETS do
		g.style = g.style or 1
		g.line = g.line or (Looks.GEAR_LINES[g.cls] or {})[g.style]
		local rn = RANK_NUM[g.rank]
		gearStyles[g.cls] = gearStyles[g.cls] or {}
		gearStyles[g.cls][rn] = gearStyles[g.cls][rn] or {}
		gearStyles[g.cls][rn][g.style] = g
		if g.style == 1 then
			gearByClass[g.cls] = gearByClass[g.cls] or {}
			gearByClass[g.cls][rn] = g
		end
		-- its accessories: the class's own of that grade (two at most)
		local acc = {}
		for _, a in Accessories.ofClass(g.cls) do
			if a.grade == g.rank and not a.wave and #acc < (if RANK_NUM[g.rank] >= 4 then 1 else 2) then
				table.insert(acc, a.id)
			end
		end
		g.id = "tier_" .. g.cls .. "_" .. string.lower(g.rank) .. (if g.style > 1 then "_" .. g.style else "")
		g.acc = acc
		table.insert(tierPresets, { id = g.id, cat = g.cls, rank = g.rank, tier = true, name = g.name, desc = g.desc, acc = acc, look = g.look })
	end
	table.move(Looks.PRESETS, 1, #Looks.PRESETS, #tierPresets + 1, tierPresets)
	Looks.PRESETS = tierPresets
end
-- the class's gear set at a rank (1 E .. 6 S; unawakened wears E's), or nil. style: which of the
-- class's lines (1 its first, Looks.GEAR_LINES); a style it hasn't is its first
function Looks.gearSet(class: string?, rank: number?, style: number?): any
	local row = class and gearByClass[class]
	if not row then
		return nil
	end
	local r = math.clamp(math.floor(rank or 1), 1, 6)
	if style and style ~= 1 then
		local more = gearStyles[class :: string] and gearStyles[class :: string][r]
		local g = more and more[math.floor(style)]
		if g then
			return g
		end
	end
	return row[r]
end
-- every line's set of the class at a rank, by style (1 first)
function Looks.gearSets(class: string?, rank: number?): { any }
	local more = class and gearStyles[class]
	local row = more and more[math.clamp(math.floor(rank or 1), 1, 6)]
	local out = {}
	for st = 1, #(Looks.GEAR_LINES[class or ""] or { 1 }) do
		if row and row[st] then
			table.insert(out, row[st])
		end
	end
	return out
end

-- (with the mesh kit each build has a body of its own: `torso` and `arms` are kit roles; pad is how
-- far the clothes stand off it)
Looks.BUILD = {
	{ id = "slim", name = "Slim", pad = 0.04, torso = "body_torso_slim" },
	{ id = "regular", name = "Regular", pad = 0.08 },
	{ id = "athletic", name = "Athletic", pad = 0.1, torso = "body_torso_athletic" },
	{ id = "broad", name = "Broad", pad = 0.14, torso = "body_torso_broad", arms = "thick" },
	{ id = "heavy", name = "Heavy", pad = 0.16, torso = "body_torso_heavy", arms = "thick" },
}
-- the gear a look wears: its own pieces, or the class's gear tier at the life's rank (it grows as
-- the Hunter ranks up: R6Rig.build reads opts.class and opts.rank)
-- the figure the build is on: the feminine one has a narrower waist and shoulders (Hunter/Garb)
Looks.FIGURE = {
	{ id = "masculine", name = "Masculine" },
	{ id = "feminine", name = "Feminine" },
}
Looks.GEAR = {
	{ id = "none", name = "My own outfit" },
	{ id = "rank", name = "My class's gear at my rank" },
}
-- what a Hunter's rank shows on them: an aura that grows from E (faint) to S (intense), the eyes
-- glowing from B, mana trailing a running A or S (client/PlayerFx)
Looks.PRESENCE = {
	{ id = "grow", name = "Grows with my rank" },
	{ id = "plain", name = "Keep it plain" },
}

-- WHOLE FACES, READY: one press sets the eyes, the mood, the mouth, the brows, the nose and the marks
-- (all of them free ones). A choice of many fields at once: Looks.GROUPS, Looks.with, Looks.wearing.
local function face(id: string, name: string, eyes: string, mood: string, mouth: string, brows: string, nose: string, marks: string?): any
	return { id = id, name = name, look = { eyeShape = eyes, face = mood, mouth = mouth, brows = brows, nose = nose, marks = marks or "none" } }
end
Looks.READY_FACES = {
	face("fresh", "Fresh Start", "bright", "calm", "auto", "straight", "soft"),
	face("sunny", "Sunny", "round", "grin", "beam", "soft", "button", "freckles"),
	face("cool", "Cool Head", "narrow", "calm", "line", "flat", "straight"),
	face("rival", "Rival", "sharp", "daring", "smirk", "angled", "straight"),
	face("doll", "Doll", "doe", "soft", "small", "thin", "button", "blush"),
	face("fox", "Sly Fox", "fox", "smile", "fang", "swept", "sharp", "whiskers"),
	face("troublemaker", "Troublemaker", "bold", "playful", "tongue", "thick", "snub", "nose_plaster"),
	face("bookworm", "Bookworm", "almond", "curious", "small", "soft", "soft", "mole_eye"),
	face("wild", "Wild One", "fierce", "daring", "shark", "flame", "wide", "plasters"),
	face("dreamer", "Dreamer", "jewel", "soft", "soft", "arched", "button", "glitter"),
	face("sleepyhead", "Half Asleep", "sleepy", "bored", "line", "soft", "soft", "dark_circles"),
	face("stone", "Stone Face", "hooded", "focused", "firm", "heavy", "wide"),
	face("prince", "Prince", "tall", "calm", "smile", "arched", "straight", "beauty"),
	face("comic", "Comic Lead", "square", "grin", "grin", "thick", "sharp"),
	face("lazy", "Can't Be Bothered", "squint", "calm", "whistle", "wave", "soft"),
	face("puppy", "Puppy", "puppy", "soft", "pout", "worried", "button", "blush"),
	face("pebble", "Pebble", "tiny", "calm", "line", "none", "snub"),
	face("elder", "Old Master", "closed", "calm", "firm", "long", "long"),
	face("cheerful", "All Smiles", "happy", "joy", "laugh", "soft", "button", "blush"),
	face("moody", "Stormcloud", "wedge", "sad", "frown", "joined", "sharp"),
	face("sweet", "Sweet Tooth", "glassy", "curious", "lolly", "soft", "button", "heart"),
	face("bubble", "Bubblegum", "lashes", "playful", "gum", "double", "button", "star"),
	face("noble", "Old Blood", "cat", "calm", "lips", "dots", "long", "moon"),
	face("night", "Night Eyes", "slit", "daring", "fangs", "forked", "sharp"),
	face("dot", "Classic", "dot", "calm", "p_smile", "none", "none"),
	face("dot_lash", "Classic, Lashes", "dotlash", "soft", "p_lash", "none", "none"),
	face("dot_cool", "Classic, Cool", "dot", "calm", "p_smirk", "flat", "none"),
}
Looks.DEFAULT = {
	skin = "light", face = "calm", eyeShape = "bright", eyes = "amber", eyes2 = "same", mouth = "auto", nose = "auto", brows = "straight",
	hair = "k_messy", hairDye = "jet", hairTint = "none", hairDye2 = "white",
	top = "jacket", topColor = "charcoal", trim = "mana",
	bottom = "cargo", bottomColor = "black",
	shoes = "boots", gloves = "none",
	armor = "none", armorColor = "slate",
	weapon = "none", extra = "none", build = "regular", figure = "masculine", beard = "none",
	marks = "none", eyeGlow = "none", headwear = "none", back = "none", backColor = "charcoal", aura = "none",
	gear = "none", presence = "grow",
	accessories = {},
}
-- what a preset takes off when it doesn't name it (the outfit, not the person)
Looks.OUTFIT_BLANK = {
	accessories = {},
	gloves = "none", armor = "none", weapon = "none", extra = "none", headwear = "none", back = "none", aura = "none", eyeGlow = "none",
}

-- the fields that pick from each list
Looks.FIELDS = {
	skin = "SKIN", face = "FACE", eyeShape = "EYE_SHAPES", eyes = "EYES", eyes2 = "EYES2", mouth = "MOUTHS", nose = "NOSES", brows = "BROWS", hair = "HAIR", hairDye = "HAIR_DYES", hairTint = "HAIR_TINTS", hairDye2 = "HAIR_DYES",
	top = "TOPS", topColor = "PALETTE", trim = "PALETTE", bottom = "BOTTOMS", bottomColor = "PALETTE",
	shoes = "SHOES", gloves = "GLOVES", armor = "ARMOR", armorColor = "PALETTE", weapon = "WEAPONS", extra = "EXTRAS", build = "BUILD", figure = "FIGURE", beard = "BEARD",
	marks = "MARKS", eyeGlow = "EYE_GLOW", headwear = "HEADWEAR", back = "BACK", backColor = "PALETTE", aura = "AURA",
	gear = "GEAR", presence = "PRESENCE",
}
-- (one choice that sets several fields: never kept in a look, so it isn't among FIELDS)
Looks.GROUPS = { readyFace = "READY_FACES" }
function Looks.listOf(field: string): string?
	return Looks.FIELDS[field] or Looks.GROUPS[field]
end
-- the look with this choice made (a new one)
function Looks.with(look: any, field: string, id: any): any
	local out = table.clone(look)
	if Looks.GROUPS[field] then
		local o = Looks.find(Looks.GROUPS[field], id)
		for k, v in if o then o.look else {} do
			out[k] = v
		end
	else
		out[field] = id
	end
	return out
end
-- does the look have this choice on?
function Looks.wearing(look: any, field: string, id: any): boolean
	if not Looks.GROUPS[field] then
		return look[field] == id
	end
	local o = Looks.find(Looks.GROUPS[field], id)
	if not o then
		return false
	end
	for k, v in o.look do
		if look[k] ~= v then
			return false
		end
	end
	return true
end
-- which of the field's choices it has on, if any (a face of your own is none of the ready ones)
function Looks.chosen(look: any, field: string): any
	if not Looks.GROUPS[field] then
		return Looks.find(Looks.FIELDS[field], look[field])
	end
	for _, o in Looks[Looks.GROUPS[field]] do
		if Looks.wearing(look, field, o.id) then
			return o
		end
	end
	return nil
end
-- the order the creator shows them in, with their tab (each piece is followed by its colour)
Looks.TABS = {
	{ id = "presets", name = "Presets", presets = true, fields = {} },
	{ id = "body", name = "Body & Face", fields = { "skin", "figure", "build", "readyFace", "eyeShape", "eyes", "eyes2", "eyeGlow", "face", "mouth", "nose", "brows", "beard", "marks", "extra" } },
	{ id = "hair", name = "Hair", fields = { "hair", "hairDye", "hairTint", "hairDye2", "headwear" } },
	{ id = "clothes", name = "Outfit", fields = { "top", "topColor", "trim", "bottom", "bottomColor", "shoes", "gloves" } },
	{ id = "gear", name = "Gear by Class", fields = { "gear", "armor", "armorColor", "back", "backColor", "weapon", "presence", "aura" } },
	{ id = "colors", name = "Colours", fields = { "topColor", "trim", "bottomColor", "armorColor", "backColor", "hairDye" } },
	{ id = "accessories", name = "Accessories", accessories = true, fields = {} },
}
Looks.LABELS = {
	skin = "Skin tone", build = "Build", figure = "Body", face = "Expression", eyeShape = "Eyes", eyes = "Eye color", eyes2 = "Other eye", readyFace = "Ready faces", nose = "Nose", mouth = "Mouth", brows = "Brows", beard = "Facial hair", extra = "Face and neck",
	hair = "Hairstyle", hairDye = "Hair color", hairTint = "Second hair color", hairDye2 = "Its color", top = "Top", topColor = "Top color", trim = "Trim color",
	bottom = "Bottoms", bottomColor = "Bottoms color", shoes = "Shoes", gloves = "Gloves", armor = "Armor",
	armorColor = "Armor color", weapon = "Weapon",
	marks = "Scars and marks", eyeGlow = "Eye glow", headwear = "Headwear", back = "On your back", backColor = "Back color", aura = "Aura", accessories = "Accessories",
	gear = "Gear tier", presence = "Rank presence",
}

local index: { [string]: { [any]: any } } = {}
for _, listName in { "SKIN", "PALETTE", "HAIR_DYES", "HAIR_TINTS", "HAIR", "FACE", "EYE_SHAPES", "EYES", "EYES2", "MOUTHS", "NOSES", "READY_FACES", "BROWS", "TOPS", "BOTTOMS", "SHOES", "GLOVES", "ARMOR", "WEAPONS", "EXTRAS", "BUILD", "FIGURE", "BEARD", "MARKS", "EYE_GLOW", "HEADWEAR", "BACK", "AURA", "GEAR", "PRESENCE", "PRESETS", "CLASSES", "CATEGORIES" } do
	local m = {}
	for _, o in Looks[listName] do
		m[o.id] = o
	end
	index[listName] = m
end

-- (old saves: an option's id that has since been renamed)
local RENAMED: { [any]: any } = {
	wine = "garnet",
	-- (two of the old catalogue's hairs: the cut nearest each)
	[6993754725] = "k_long_straight", ["6993754725"] = "k_long_straight", [26658141] = "k_messy", ["26658141"] = "k_messy",
}
function Looks.find(listName: string, id: any): any
	local m = index[listName]
	return m and (m[id] or m[RENAMED[id] or false])
end

function Looks.color(listName: string, id: any): { number }?
	local o = Looks.find(listName, id)
	return o and o.color
end

-- does an option suit a class? (no `cls`: it suits nobody in particular)
function Looks.suits(option: any, class: string): boolean
	local cls = option and option.cls
	return type(cls) == "string" and string.find("," .. cls .. ",", "," .. class .. ",", 1, true) ~= nil
end

-- (looks saved before the eyes had a shape: three colours had one of their own, and the printed
-- faces were an expression)
local OLD_EYES = { glacier = "narrow", rose = "round", serpent = "slit" }
local PRINTED = {
	print_smile = { "smile", "dot", "p_smile" }, print_calm = { "calm", "dot", "p_calm" }, print_smirk = { "smirk", "dot", "p_smirk", "flat" },
	print_lash = { "soft", "dotlash", "p_lash" }, print_stern = { "stern", "dot", "p_stern", "flat" }, print_grin = { "grin", "dot", "p_grin" },
}
function Looks.modernFace(raw: any): any
	local p = PRINTED[raw.face]
	if raw.eyeShape ~= nil and not p or (not p and not OLD_EYES[raw.eyes]) then
		return raw
	end
	local out = table.clone(raw)
	if p then
		out.face, out.eyeShape, out.mouth, out.brows = p[1], p[2], p[3], p[4] or "none"
	else
		out.eyeShape = OLD_EYES[raw.eyes]
	end
	return out
end

-- a look the server can trust: every field one of the options, anything else the default
function Looks.clean(raw: any): any
	local out = table.clone(Looks.DEFAULT)
	if type(raw) ~= "table" then
		return out
	end
	raw = Looks.modernFace(raw)
	for field, listName in Looks.FIELDS do
		local v = raw[field]
		local o = if v ~= nil then Looks.find(listName, v) else nil
		if v == "wine" and listName == "PALETTE" then
			o = Looks.find(listName, "garnet") -- (renamed since)
		end
		if not o and field == "hair" and tonumber(v) then
			o = Looks.find(listName, tonumber(v)) -- (an id saved as text)
		end
		if o then
			out[field] = o.id
		end
	end
	-- (old saves: gloves were a yes/no)
	if raw.gloves == true then
		out.gloves = "gloves"
	elseif raw.gloves == false then
		out.gloves = "none"
	end
	out.accessories = Looks.cleanAccessories(raw.accessories)
	return out
end

-- a list of accessories the server can trust: known ids, each slot up to its max and each spot
-- up to its cap (Accessories.fit: head, face, neck, ears, wrists, hands, waist, back), at most
-- MAX_ACCESSORIES (a later one that doesn't fit is dropped)
function Looks.cleanAccessories(raw: any): { string }
	if type(raw) ~= "table" then
		return {}
	end
	local ids = {}
	for i = 1, math.min(#raw, 16) do
		table.insert(ids, raw[i])
	end
	return Accessories.fit(ids, Looks.MAX_ACCESSORIES)
end

-- put an accessory on (making room in its spot and its slot, oldest first, and the oldest of all
-- if all are full), or take it off if it's on: a new list
function Looks.toggleAccessory(list: { string }?, id: string): { string }
	return Accessories.toggle(list, id, Looks.MAX_ACCESSORIES)
end

-- a look with a preset laid over it: the preset's whole outfit (what it doesn't name comes
-- off), and who you are stays unless the preset names it
function Looks.applyPreset(look: any, presetId: string): any
	local p = Looks.find("PRESETS", presetId)
	local out = table.clone(look)
	if p then
		for k, v in Looks.OUTFIT_BLANK do
			out[k] = v
		end
		for k, v in p.look do
			out[k] = v
		end
		out.eyeGlow = look.eyeGlow -- (an outfit never changes your eyes)
		out.accessories = p.acc or {}
	end
	return Looks.clean(out)
end

-- a look wearing a gear set (Looks.gearSet) over it: the set's whole outfit, and who you are
-- (skin, face, hair, build, marks) and the accessories you picked stay
function Looks.wearSet(look: any, g: any): any
	local out = table.clone(look)
	for k, v in Looks.OUTFIT_BLANK do
		if k ~= "accessories" then
			out[k] = v
		end
	end
	for k, v in g.look do
		if k ~= "build" or look.build == nil or look.build == "regular" then
			out[k] = v
		end
	end
	out.gear = "none"
	out.accessories = if look.accessories and #look.accessories > 0 then look.accessories else g.acc
	-- (what a rank shows of itself, the look's own aura and eye glow, are kept)
	out.aura, out.eyeGlow, out.presence = look.aura, look.eyeGlow, look.presence
	return Looks.clean(out)
end

-- the presets on a shelf (Looks.CATEGORIES), in order
function Looks.presetsIn(cat: string): { any }
	local out = {}
	for _, p in Looks.PRESETS do
		if p.cat == cat then
			table.insert(out, p)
		end
	end
	return out
end

local RANK_OF = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
-- the class's outfit for a rank (0 unawakened .. 6 S): the best of its presets at or under it
function Looks.classPreset(class: string, rank: number?, style: number?): string?
	-- (the class's gear tier at that rank, in one of its lines)
	local g = Looks.gearSet(class, math.max(rank or 0, 1), style)
	if g then
		return g.id
	end
	local best, bestRank = nil, -1
	local first, firstRank = nil, math.huge
	for _, p in Looks.PRESETS do
		if p.cat == class and p.rank then
			local r = RANK_OF[p.rank] or 1
			if r <= math.max(rank or 0, 1) and r > bestRank then
				best, bestRank = p.id, r
			end
			if r < firstRank then
				first, firstRank = p.id, r
			end
		end
	end
	return best or first
end

-- a random look (NPCs, the creator's dice). opts.civilian: only what a civilian wears;
-- opts.class: a Hunter of that class (its clothes, colours and weapons); neither: a Hunter
-- of any class
function Looks.random(rand: (number, number) -> number, opts: any?): any
	local civilian = opts and opts.civilian or (opts and opts.class == "civilian")
	local class = if civilian then nil else (opts and Looks.find("CLASSES", opts.class))
	if not civilian and not class then
		class = Looks.CLASSES[rand(1, #Looks.CLASSES)]
	end
	local function pick(list)
		return list[rand(1, #list)].id
	end
	-- from a list: what suits the class (or what a civilian wears), else anything
	local function pickFor(list: { any }, allowNone: boolean?): any
		local pool = {}
		for _, o in list do
			if o.raid or o.crown then
				continue -- (the raid sets are worn whole, or picked: never dealt a piece at a time)
			end
			if civilian then
				if o.civ then
					table.insert(pool, o)
				end
			elseif class and Looks.suits(o, class.id) then
				table.insert(pool, o)
			end
		end
		if #pool == 0 then
			for _, o in list do
				if not civilian or o.civ then
					table.insert(pool, o)
				end
			end
		end
		if allowNone and #pool == 0 then
			return "none"
		end
		return pool[rand(1, #pool)].id
	end
	local function palette(ids: { string }?): string
		if ids and #ids > 0 then
			return ids[rand(1, #ids)]
		end
		return pick(Looks.PALETTE)
	end
	local l = {
		skin = pick(Looks.SKIN),
		face = pick(Looks.FACE),
		eyeShape = Looks.EYE_SHAPES[rand(1, 25)].id, -- (the plain ones: the rest are earned)
		nose = pick(Looks.NOSES),
		eyes = pick(Looks.EYES),
		eyes2 = if rand(1, 16) == 1 then pick(Looks.EYES2) else "same",
		mouth = if rand(1, 4) == 1 then Looks.MOUTHS[rand(2, 14)].id else "auto",
		brows = pick(Looks.BROWS),
		hair = pick(Looks.HAIR),
		hairDye = pick(Looks.HAIR_DYES), hairTint = if rand(1, 6) == 1 then pick(Looks.HAIR_TINTS) else "none", hairDye2 = pick(Looks.HAIR_DYES),
		top = pickFor(Looks.TOPS),
		topColor = palette(class and class.tops),
		trim = palette(class and class.trims),
		bottom = pickFor(Looks.BOTTOMS),
		bottomColor = palette(class and class.tops),
		shoes = pickFor(Looks.SHOES),
		gloves = if rand(1, 3) == 1 then pickFor(Looks.GLOVES) else "none",
		armor = "none",
		armorColor = palette(class and class.metals),
		weapon = "none",
		extra = if rand(1, 3) == 1 then pickFor(Looks.EXTRAS) else "none",
		build = pick(Looks.BUILD),
		figure = pick(Looks.FIGURE),
		beard = "none",
		marks = if rand(1, 3) == 1 then pick(Looks.MARKS) else "none",
		eyeGlow = "none",
		headwear = if rand(1, 3) == 1 then pickFor(Looks.HEADWEAR) else "none",
		back = "none",
		backColor = palette(class and class.tops),
		aura = "none",
		accessories = {},
	}
	if class then
		-- (the other lines' tier armour is worn with its set (above), never mixed into a free look:
		-- with a busy top it ran past the part budget)
		local freeArmor = {}
		for _, a in Looks.ARMOR do
			if not a.style then
				table.insert(freeArmor, a)
			end
		end
		l.armor = if rand(1, 3) > 1 then pickFor(freeArmor) else "none"
		l.back = if rand(1, 2) == 1 then pickFor(Looks.BACK) else "none"
		l.eyeGlow = if rand(1, 5) == 1 then pick(Looks.EYE_GLOW) else "none"
		l.aura = if rand(1, 6) == 1 then pick(Looks.AURA) else "none"
		local weapons = {}
		for _, w in Looks.WEAPONS do
			if w.family and class.weapons[w.family] then
				table.insert(weapons, w.id)
			end
		end
		l.weapon = if #weapons > 0 and rand(1, 4) > 1 then weapons[rand(1, #weapons)] else "none"
		-- a few of the class's accessories (and maybe one anyone wears)
		local acc = {}
		local own = Accessories.ofClass(class.id)
		for _ = 1, rand(0, 2) do
			acc = Looks.toggleAccessory(acc, own[rand(1, #own)].id)
		end
		if rand(1, 3) == 1 then
			local any = Accessories.ofClass("any")
			acc = Looks.toggleAccessory(acc, any[rand(1, #any)].id)
		end
		-- (armour and something on the back already: one accessory at most, so the rig stays light)
		if l.armor ~= "none" and l.back ~= "none" and #acc > 1 then
			acc = { acc[1] }
		end
		l.accessories = acc
	end
	-- most Hunters wear their class's gear at their rank (opts.rank, or one picked: E most often,
	-- S rarely), a colour or two their own; the rest dress as they please
	if class and (opts and opts.rank or rand(1, 20) <= 11) then
		local r = opts and opts.rank
		if not r then
			local roll = rand(1, 100)
			r = if roll <= 30 then 1 elseif roll <= 55 then 2 elseif roll <= 75 then 3 elseif roll <= 88 then 4 elseif roll <= 96 then 5 else 6
		end
		-- (which of the class's lines: from the dice's own picks, so no roll is added)
		local lines = Looks.GEAR_LINES[class.id]
		local g = Looks.gearSet(class.id, r, if lines then (#tostring(l.top) + #tostring(l.bottom) + r) % #lines + 1 else 1)
		if g then
			local worn = Looks.wearSet(l, g)
			worn.accessories = table.clone(g.acc)
			if rand(1, 3) == 1 then
				worn.trim = palette(class.trims)
			end
			if rand(1, 4) == 1 then
				worn.topColor = palette(class.tops)
			end
			-- (the weapon is still the dice's own, or none)
			worn.weapon = if rand(1, 4) > 1 then g.look.weapon or l.weapon else l.weapon
			return worn
		end
	end
	if civilian then
		-- (never combat gear on a civilian, whatever the lists say)
		local hw = Looks.find("HEADWEAR", l.headwear)
		if not hw or hw.combat or not hw.civ then
			l.headwear = "none"
		end
		-- (now and then a ring or a chain: the general set's low grades)
		if rand(1, 4) == 1 then
			local cheap = {}
			for _, a in Accessories.ofClass("any") do
				if Accessories.GRADE_OF[a.grade] <= 2 then
					table.insert(cheap, a.id)
				end
			end
			l.accessories = { cheap[rand(1, #cheap)] }
		end
		if rand(1, 4) == 1 then
			l.back = pickFor(Looks.BACK)
			local b = Looks.find("BACK", l.back)
			if not b or b.combat then
				l.back = "none"
			end
		end
	end
	if l.skin == "classic" and rand(1, 3) > 1 then
		l.skin = "light"
	end
	return l
end

--[[ ══ WHO SOMEONE IS: every named person, and everyone in the crowd, their own ══════════
	Looks.forPerson(id, base, opts) -> (look, signature)
	The same person on every screen and in every life: everything comes from `id` (a roster id,
	"guild:<guild>:<name>", a life's relation, a crowd serial), never from dice.
		base   a preset id (their outfit: Roster.luau's look.preset), a look (its outfit), or nil
		       (a Hunter: their class's gear at their rank; a civilian or opts.crowd: everyday
		       clothes of their own)
		opts   class, rank (0 unawakened .. 6), civilian, home (a district id: their skin),
		       traits (their personality: their usual expression), overrides (fields laid over
		       it last), crowd (base nil: their own clothes, not the class's gear), uniform (the
		       outfit's colours stay: police, staff), taken (a set of signatures already about:
		       pick again until this one is new, and add it), mixed (a side character: their
		       clothes drawn from the named people's, mixed: Hunter/Wardrobe; a uniform preset
		       stays whole), student / staff (with mixed: a whole school or Association uniform)
	Over the base: skin, expression, eyes, brows, haircut and its colour, build, now and then a
	scar or freckles; the outfit's colours (a uniform keeps its own); and one signature piece (an
	accessory of their class and rank, a cape or cloak, glasses or a scarf). Hand-set people
	(Hunter/PersonLooks) have some of it chosen. The player's own looks never come through here.
	The signature (Looks.signature) is hair, hair colour, expression, top, top colour and that
	piece: tests/people_look_check keeps it different for every named person. ]]
local PersonLooks = require(script.Parent:WaitForChild("PersonLooks"))
Looks.PEOPLE = PersonLooks.PEOPLE

-- (FNV-1a, 32 bits: x * 16777619 as x << 24 + x * 403, so it stays exact in a double)
local function hashOf(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = (bit32.lshift(h, 24) + h * 403) % 4294967296
	end
	return h
end
Looks.hashOf = hashOf

-- a little stream of dice for one key (Park-Miller)
local function diceOf(key: string): (number, number) -> number
	local s = hashOf(key) % 2147483646 + 1
	return function(a: number, b: number): number
		s = (s * 48271) % 2147483647
		return a + math.floor(s / 2147483647 * (b - a + 1))
	end
end

-- one choice per field, from its own hash (a list growing elsewhere never moves it)
local function weighted(key: string, entries: { any }): any
	local total = 0
	for _, e in entries do
		total += e[2]
	end
	local x = (hashOf(key) % 1000003) / 1000003 * total
	for _, e in entries do
		x -= e[2]
		if x < 0 then
			return e[1]
		end
	end
	return entries[#entries][1]
end

local function chance(key: string, p: number): boolean
	return (hashOf(key) % 10007) / 10007 < p
end

-- skin by where they're from: East Asia, South Asia, or anyone at all
local SKIN_EAST = { { "porcelain", 2 }, { "fair", 4 }, { "light", 4 }, { "warm", 3 }, { "honey", 1 }, { "olive", 1 } }
local SKIN_SOUTH = { { "warm", 1 }, { "honey", 3 }, { "olive", 2 }, { "tan", 3 }, { "bronze", 3 }, { "umber", 2 }, { "deep", 1 } }
local SKIN_ANY = {}
for _, s in Looks.SKIN do
	if s.id ~= "classic" then
		table.insert(SKIN_ANY, { s.id, 1 })
	end
end
local REGION = {
	busan = "east", incheon = "east", daegu = "east", gwangju = "east", jeju = "east", tokyo = "east", beijing = "east",
	mumbai = "south", us_west = "any", new_york = "any",
}
local function regionOf(home: any): string?
	if type(home) ~= "string" then
		return nil
	end
	if string.sub(home, 1, 6) == "seoul_" then
		return "east"
	end
	return REGION[home]
end

-- what someone's personality does to their face (the first trait, most of the time)
local TRAIT_FACE = {
	cheerful = { "smile", "grin" }, kind = { "soft", "smile" }, proud = { "smirk", "stern" }, brave = { "resolute", "fierce" },
	cautious = { "focused", "calm" }, loyal = { "resolute", "calm" }, ambitious = { "focused", "smirk" }, cold = { "stern", "calm" },
	reckless = { "grin", "fierce" }, scheming = { "smirk" }, greedy = { "smirk", "grin" }, honest = { "calm", "smile" },
}
local DYES = {
	{ "natural", 3 }, { "jet", 5 }, { "dark_brown", 5 }, { "chestnut", 3 }, { "auburn", 1 }, { "blonde", 1 }, { "ash_blonde", 1 },
	{ "silver", 1 }, { "white", 0.5 }, { "navy", 1 }, { "red", 1 }, { "pink", 1 }, { "violet", 1 }, { "teal", 1 },
}
-- (the crowd's eyes: the plain cuts mostly; a rank, a spin or a price has the rest)
local EYE_CUTS = { { "bright", 5 }, { "almond", 4 }, { "round", 3 }, { "gentle", 3 }, { "narrow", 3 }, { "sharp", 2 }, { "bold", 2 }, { "lashes", 1 }, { "cat", 0.7 }, { "sleepy", 1.5 }, { "tired", 1 }, { "wide", 1 }, { "button", 1.5 }, { "dot", 0.7 }, { "happy", 0.3 }, { "doe", 1.5 }, { "hooded", 1.5 }, { "puppy", 1 }, { "square", 1.5 }, { "tall", 1 }, { "tiny", 0.8 }, { "wedge", 0.8 }, { "squint", 0.6 }, { "fox", 0.6 }, { "closed", 0.2 } }
local EYES = { { "honey", 1 }, { "brown", 5 }, { "dark", 5 }, { "hazel", 2 }, { "green", 1 }, { "blue", 1 }, { "grey", 1 }, { "amber", 1 }, { "violet", 0.3 } }
local BROWS = { { "straight", 3 }, { "arched", 2 }, { "thick", 2 }, { "thin", 2 }, { "angled", 2 }, { "soft", 2 }, { "bushy", 0.7 }, { "flat", 1.5 }, { "swept", 0.7 }, { "short", 0.4 }, { "none", 0.1 }, { "heavy", 0.8 }, { "wave", 0.6 }, { "joined", 0.4 } }
local BUILD_OF = {
	tanker = { { "regular", 2 }, { "athletic", 2 }, { "broad", 3 }, { "heavy", 2 } },
	fighter = { { "slim", 1 }, { "regular", 2 }, { "athletic", 3 }, { "broad", 2 }, { "heavy", 1 } },
	mage = { { "slim", 3 }, { "regular", 3 }, { "athletic", 1 }, { "broad", 1 }, { "heavy", 1 } },
	assassin = { { "slim", 4 }, { "regular", 2 }, { "athletic", 2 } },
	ranger = { { "slim", 2 }, { "regular", 2 }, { "athletic", 3 }, { "broad", 1 } },
	healer = { { "slim", 2 }, { "regular", 3 }, { "athletic", 1 }, { "broad", 1 }, { "heavy", 1 } },
	civilian = { { "slim", 3 }, { "regular", 4 }, { "athletic", 1 }, { "broad", 1 }, { "heavy", 2 } },
}
local HUNTER_MARKS = { "scar_eye", "scar_cheek", "scar_nose", "scar_cross", "scar_lip", "scar_jaw", "claw", "burn", "freckles", "beauty", "mole_eye", "plasters", "nose_plaster", "lightning", "war_paint", "war_fangs", "tiger" }
local CIV_MARKS = { "freckles", "beauty", "mole_eye", "dark_circles", "blush", "plasters", "nose_plaster" }
-- the colours people dress in every day
local EVERYDAY = { "black", "charcoal", "slate", "ash", "white", "cream", "sand", "khaki", "brown", "navy", "denim", "royal", "forest", "olive", "midnight", "crimson", "teal", "sky", "pink", "lavender", "mint", "rust", "orange", "tan", "plum" }
local NEUTRAL = { "black", "charcoal", "slate", "navy", "denim", "khaki", "brown", "olive", "cream", "sand" }
-- presets that are a uniform: their colours are the uniform's
local UNIFORM = { student = true, sailor_student = true, chef = true }
-- is a preset a uniform (the Association's, a school's, a kitchen's)? Worn whole, never mixed
function Looks.isUniform(presetId: any): boolean
	local p = Looks.find("PRESETS", presetId)
	return p ~= nil and (p.cat == "association" or UNIFORM[p.id] == true)
end
-- where a signature piece shows (a ring is too small to tell people apart by)
local PIECE_SLOT = { head = 3, face = 2, neck = 3, ears = 1, wrists = 2, hands = 0, waist = 1, back = 3 }
-- what a civilian wears for their own
local CIV_KINDS = { coin = true, choker = true, hoop = true, stud = true, bracelet = true, glasses = true, hairpin = true, earring = true, chain = true }
local CIV_EXTRAS = { "glasses", "round_glasses", "scarf", "beanie", "cap", "earrings", "ear_cuffs", "choker", "headset", "lanyard", "necklace", "bead_necklace" }

-- the hair list, sculpted cuts twice as likely (they never fail to load), baldness rare
local HAIR_W: { any }? = nil
local function hairWeights(): { any }
	if not HAIR_W then
		local w = {}
		for _, h in Looks.HAIR do
			table.insert(w, { h.id, if h.id == 0 then 0.6 else 1 })
		end
		HAIR_W = w
	end
	return HAIR_W :: { any }
end

-- the signature: what tells two people apart at a glance, as it shows (hair under a hat that
-- hides it is the hat; a face behind a mask is the mask)
function Looks.signature(look: any, piece: string?): string
	local hw = Looks.find("HEADWEAR", look.headwear)
	local ex = Looks.find("EXTRAS", look.extra)
	local hair = if hw and hw.hidesHair then "under:" .. hw.id else tostring(look.hair) .. "|" .. tostring(look.hairDye)
	local face = if (hw and hw.coversFace) or (ex and ex.coversFace) then "covered" else tostring(look.face)
	-- (the outfit: the top, and the armour over it in its colour)
	local outfit = tostring(look.top) .. (if look.armor and look.armor ~= "none" then "+" .. tostring(look.armor) .. "/" .. tostring(look.armorColor) else "")
	return table.concat({ hair, face, outfit, tostring(look.topColor), piece or "" }, "|")
end

-- put a signature piece on (an accessory id, or back:/extra:/headwear:<id>): true if it shows
local function wearPiece(look: any, piece: string, classId: string?, key: string): boolean
	local field, id = string.match(piece, "^(%a+):(.+)$")
	if field == "back" or field == "extra" or field == "headwear" then
		local list = if field == "back" then "BACK" elseif field == "extra" then "EXTRAS" else "HEADWEAR"
		if not Looks.find(list, id) then
			return false
		end
		look[field] = id
		if field == "back" then
			local cls = classId and Looks.find("CLASSES", classId)
			look.backColor = if cls then cls.tops[(hashOf(key .. "|backc") % #cls.tops) + 1] else look.backColor
		end
		return true
	end
	if not Accessories.find(piece) then
		return false
	end
	if table.find(look.accessories or {}, piece) then
		return true
	end
	local worn = Looks.cleanAccessories(Looks.toggleAccessory(look.accessories, piece))
	if table.find(worn, piece) then
		look.accessories = worn
		return true
	end
	return false
end

-- the signature pieces someone could wear, in the order their id puts them
local function pieceChoices(key: string, look: any, classId: string?, rank: number, civilian: boolean): { string }
	local out = {}
	local function add(p: string, w: number)
		if w > 0 then
			-- (an order of their own: each candidate's hash, scaled by its weight)
			table.insert(out, { p, (hashOf(key .. "|piece|" .. p) % 100003 + 1) / 100003 * w })
		end
	end
	if civilian then
		if look.extra == "none" then
			for _, e in CIV_EXTRAS do
				add("extra:" .. e, 1.2)
			end
		end
		for _, a in Accessories.list do
			if a.class == "any" and CIV_KINDS[a.kind] and not a.wardrobe and (Accessories.GRADE_OF[a.grade] or 9) <= 3 then
				add(a.id, PIECE_SLOT[a.slot] or 0)
			end
		end
	else
		local cap = math.clamp(rank, 1, 6) + 1
		for _, a in Accessories.list do
			if (a.class == classId or a.class == "any") and (Accessories.GRADE_OF[a.grade] or 9) <= cap then
				add(a.id, (PIECE_SLOT[a.slot] or 0) * (if a.class == classId then 1.5 else 1))
			end
		end
		-- (a cape or a cloak of their class, when nothing's on their back yet)
		if look.back == "none" and classId then
			for _, b in Looks.BACK do
				if b.id ~= "none" and not b.crown and Looks.suits(b, classId) then
					add("back:" .. b.id, 2.5)
				end
			end
		end
	end
	table.sort(out, function(x, y)
		if x[2] ~= y[2] then
			return x[2] > y[2]
		end
		return x[1] < y[1]
	end)
	local ids = {}
	for _, e in out do
		table.insert(ids, e[1])
	end
	return ids
end

-- the figure and the beard that go with a person's hair, when nobody chose them
function Looks.figureOf(key: string, hair: any): (string, string)
	local h = Looks.find("HAIR", hair)
	local fem = chance(key .. "|figure", if not h or h.fem == false then 0.08 elseif h.fem then 0.92 else 0.45)
	if fem or not chance(key .. "|beard", 0.24) then
		return (if fem then "feminine" else "masculine"), "none"
	end
	return "masculine", Looks.BEARD[2 + hashOf(key .. "|beardkind") % (#Looks.BEARD - 1)].id
end

-- one person's clothes go together: trousers for a skirt their figure doesn't wear, and under a
-- bright top quiet legs, lighter or darker than it (hand-set colours and uniforms are left alone)
local QUIET = { black = 0.1, charcoal = 0.22, slate = 0.33, navy = 0.15, denim = 0.33, khaki = 0.6, brown = 0.3, olive = 0.36, cream = 0.9, sand = 0.72, ash = 0.55, midnight = 0.12, white = 0.95, tan = 0.6 }
local DARK, LIGHT = { "charcoal", "navy", "black", "denim", "brown" }, { "khaki", "sand", "denim", "slate", "cream" }
function Looks.harmony(look: any, key: string, set: any?): any
	set = set or {}
	local b = Looks.find("BOTTOMS", look.bottom)
	if b and b.skirt and look.figure ~= "feminine" and not set.bottom then
		look.bottom = if b.civ then "slacks" else "tactical_pants"
	end
	if set.topColor or set.bottomColor then
		return look
	end
	local c = Looks.color("PALETTE", look.topColor)
	if not c or not QUIET[look.bottomColor] or QUIET[look.topColor] == nil then
		local lum = if c then (c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11) / 255 else 0.5
		if QUIET[look.bottomColor] == nil and look.bottomColor ~= look.topColor or QUIET[look.bottomColor] ~= nil and math.abs(QUIET[look.bottomColor] - lum) < 0.12 then
			local from = if lum > 0.42 then DARK else LIGHT
			look.bottomColor = from[hashOf(key .. "|legs") % #from + 1]
		end
	end
	return look
end

local BRIGHT = { "white", "silver", "red", "royal", "teal", "violet", "blonde", "pink", "sky", "ginger" }
local function personOnce(key: string, base: any, opts: any, hand: any?): (any, string)
	local rank = math.clamp(math.floor(tonumber(opts.rank) or 0), 0, 6)
	local classId = if type(opts.class) == "string" and Looks.find("CLASSES", opts.class) then opts.class else nil
	local civilian = opts.civilian == true or (classId == nil and rank == 0)
	if civilian then
		classId = nil
	end
	local cls = classId and Looks.find("CLASSES", classId)
	-- their clothes: the base's outfit over a look of their own
	local own = Looks.random(diceOf(key .. "|outfit"), if civilian then { civilian = true } else { class = classId or "fighter", rank = if rank > 0 and not opts.crowd then rank else nil })
	local presetId: string? = nil
	local look
	if type(base) == "string" and Looks.find("PRESETS", base) then
		presetId = base
		look = Looks.applyPreset(own, base)
	elseif type(base) == "table" then
		look = table.clone(own)
		for k, v in Looks.OUTFIT_BLANK do
			look[k] = v
		end
		for k, v in base do
			look[k] = v
		end
		look = Looks.clean(look)
	elseif not civilian and not opts.crowd then
		local lines = Looks.GEAR_LINES[classId or "fighter"]
		presetId = Looks.classPreset(classId or "fighter", math.max(rank, 1), if lines then (hashOf(key .. "|line") % #lines) + 1 else 1)
		look = if presetId then Looks.applyPreset(own, presetId) else own
	else
		look = Looks.clean(own)
	end
	local preset = presetId and Looks.find("PRESETS", presetId)
	local uniform = opts.uniform == true or (preset ~= nil and (preset.cat == "association" or UNIFORM[preset.id] == true))
	-- who they are
	local region = regionOf(opts.home) or (if chance(key .. "|abroad", 0.15) then "any" else "east")
	look.skin = weighted(key .. "|skin", if region == "south" then SKIN_SOUTH elseif region == "any" then SKIN_ANY else SKIN_EAST)
	local traits = type(opts.traits) == "table" and opts.traits or {}
	local tf = TRAIT_FACE[traits[1] or ""]
	if tf and chance(key .. "|trait", 0.7) then
		look.face = tf[(hashOf(key .. "|face") % #tf) + 1]
	else
		look.face = Looks.FACE[(hashOf(key .. "|face") % #Looks.FACE) + 1].id
	end
	look.eyes = weighted(key .. "|eyes", EYES)
	look.eyeShape = weighted(key .. "|cut", EYE_CUTS)
	look.eyes2, look.mouth = "same", "auto"
	look.brows = weighted(key .. "|brows", BROWS)
	look.hair = weighted(key .. "|hair", hairWeights())
	look.hairDye = weighted(key .. "|dye", DYES)
	look.hairTint, look.hairDye2 = "none", "white"
	if chance(key .. "|tint", if civilian then 0.05 else 0.13) then
		look.hairTint = Looks.HAIR_TINTS[2 + hashOf(key .. "|tintkind") % (#Looks.HAIR_TINTS - 1)].id
		look.hairDye2 = BRIGHT[1 + hashOf(key .. "|tintdye") % #BRIGHT]
	end
	look.build = weighted(key .. "|build", BUILD_OF[classId or "civilian"])
	look.figure, look.beard = Looks.figureOf(key, look.hair)
	local marks = if civilian then CIV_MARKS else HUNTER_MARKS
	look.marks = if chance(key .. "|marks", if civilian then 0.14 else 0.24) then marks[(hashOf(key .. "|mark") % #marks) + 1] else "none"
	-- the outfit's colours, their own (a uniform's stay)
	if not uniform then
		local tops = if cls then cls.tops else EVERYDAY
		if chance(key .. "|top", if preset and preset.tier then 0.4 else 0.6) then
			look.topColor = tops[(hashOf(key .. "|topc") % #tops) + 1]
		end
		if chance(key .. "|trim", 0.35) then
			local trims = if cls then cls.trims else EVERYDAY
			look.trim = trims[(hashOf(key .. "|trimc") % #trims) + 1]
		end
		if chance(key .. "|bottom", 0.3) then
			look.bottomColor = NEUTRAL[(hashOf(key .. "|bottomc") % #NEUTRAL) + 1]
		end
		if look.armor ~= "none" and cls and chance(key .. "|armour", 0.45) then
			look.armorColor = cls.metals[(hashOf(key .. "|armourc") % #cls.metals) + 1]
		end
	end
	-- (a person is mostly seen with their face: a helm, a hood or a hat that hides the hair comes
	-- off most of the time, a mask now and then; the crowd's Hunters keep theirs more often)
	local hw = Looks.find("HEADWEAR", look.headwear)
	if hw and (hw.hidesHair or hw.coversFace) and chance(key .. "|hatoff", if not hw.combat then 0.6 elseif opts.crowd then 0.4 else 0.85) then
		look.headwear = "none"
	end
	local ex = Looks.find("EXTRAS", look.extra)
	if ex and ex.coversFace and chance(key .. "|maskoff", if opts.crowd then 0.3 else 0.5) then
		look.extra = "none"
	end
	-- hand-set: what's chosen for them
	if hand and type(hand.look) == "table" then
		for k, v in hand.look do
			look[k] = v
		end
		if hand.look.hair and not hand.look.figure then
			look.figure, look.beard = Looks.figureOf(key, look.hair)
		end
	end
	-- the signature piece
	local piece = ""
	if hand and type(hand.piece) == "string" and wearPiece(look, hand.piece, classId, key) then
		piece = hand.piece
	elseif not (uniform and opts.uniform) then
		for _, p in pieceChoices(key, look, classId, rank, civilian) do
			if wearPiece(look, p, classId, key) then
				piece = p
				break
			end
		end
	end
	-- (and a second piece of theirs, hand-set)
	for _, p in (hand and type(hand.also) == "table" and hand.also) or {} do
		wearPiece(look, p, classId, key)
	end
	for k, v in (type(opts.overrides) == "table" and opts.overrides) or {} do
		look[k] = v
	end
	if not uniform then
		look = Looks.harmony(look, key, hand and hand.look)
	end
	look = Looks.clean(look)
	return look, Looks.signature(look, piece)
end

function Looks.forPerson(id: any, base: any?, opts: any?): (any, string)
	opts = opts or {}
	-- (a side character: dressed from the named people's clothes, mixed; Hunter/Wardrobe, which
	-- comes back here for who they are)
	if opts.mixed and not (type(base) == "string" and Looks.isUniform(base)) then
		local okW, W = pcall(function()
			return require(script.Parent:FindFirstChild("Wardrobe") :: any)
		end)
		if okW and type(W) == "table" and W.dress then
			local o = table.clone(opts)
			o.mixed = nil
			return W.dress(id, o, base)
		end
	end
	local key = tostring(id)
	local hand = PersonLooks.PEOPLE[key]
	local salt = (hand and tonumber(hand.salt)) or 0
	local taken = type(opts.taken) == "table" and opts.taken or nil
	local look, sig
	for attempt = 0, 23 do
		local s = salt + attempt
		look, sig = personOnce(if s > 0 then key .. "#" .. s else key, base, opts, if attempt == 0 then hand else nil)
		if not taken or not taken[sig] then
			break
		end
	end
	if taken then
		taken[sig] = true
	end
	return look, sig
end

return Looks
