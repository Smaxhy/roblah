--[[
	GARB SETS: which modelled pieces (tools/blender/garb, Hunter/Garb) each option of a look wears,
	and in what colours. Pure data; Hunter/Outfit reads it as it dresses a rig.

	A recipe is a list of { piece, paints, side?, skip = { slot = true }?, shift = {x,y,z}?, scale? }.
	An arm's or a leg's piece goes on both sides unless side is "R" or "L".
	A paint is text: a colour, then what's done to it:
		top trim bottom armor back skin      the look's own colours (topColor, trim, bottomColor...)
		#rrggbb, or a name in COLORS         a fixed colour
		*0.8    darker or lighter
		~m      metal (a little shine), ~g glows, ~l leather
	A slot with no paint takes main's.
]]

local GarbSets = {}

GarbSets.COLORS = {
	ink = { 46, 47, 56 }, coal = { 58, 59, 68 }, sole = { 40, 40, 46 }, white = { 236, 236, 240 }, paper = { 240, 232, 218 },
	steel = { 156, 162, 174 }, iron = { 104, 110, 124 }, silver = { 206, 210, 220 }, gold = { 232, 184, 92 }, brass = { 206, 152, 74 },
	leather = { 112, 74, 54 }, hide = { 142, 98, 66 }, darkhide = { 74, 54, 46 }, cyan = { 64, 226, 255 }, royal = { 52, 66, 178 }, mauve = { 132, 118, 180 }, sandgold = { 226, 200, 154 }, ivory = { 240, 228, 206 }, cream = { 214, 184, 142 },
}

local S: any = {}
GarbSets.S = S

-- ── the raid sets: each a whole outfit, its pieces also options of their own ──
S.TOPS = {
	vesper_jacket = {
		{ "vesper_shirt", { main = "top*0.78" } },
		{ "vesper_jacket", { main = "top", metal = "silver*0.85", glow = "trim~g" } },
		{ "vesper_hood", { main = "top*0.92", metal = "silver", glow = "trim~g" } },
		{ "vesper_belt", { main = "top*0.85", metal = "silver" } },
		{ "vesper_sleeve", { main = "top", metal = "steel", glow = "trim~g" } },
	},
	sable_coat = {
		{ "sable_coat", { main = "top", gold = "trim~m" } },
		{ "sable_sash", { main = "top*0.9", gold = "trim~m" } },
		{ "sable_sleeve", { main = "top", gold = "trim~m" } },
	},
	tor_plate = {
		{ "tor_cuirass", { main = "top", under = "top*0.6", blue = "royal", gold = "trim~m" } },
		{ "tor_gorget", { main = "top*0.8", gold = "trim~m" } },
		{ "tor_belt", { leather = "leather", gold = "trim~m" } },
		{ "tor_sleeve", { under = "top*0.72" } },
	},
	ione_coat = {
		{ "ione_shirt", { main = "bottom", print = "mauve" } },
		{ "ione_coat", { main = "top", gold = "sandgold", print = "mauve", navy = "bottom" } },
		{ "ione_knots", { cord = "trim" } },
		{ "ione_sleeve", { main = "top", print = "mauve" } },
		{ "ione_cuff", { main = "top", gold = "sandgold", cord = "trim" } },
	},
	lyra_tunic = {
		{ "lyra_tunic", { main = "top*0.97", gold = "gold" } },
		{ "lyra_mantle", { white = "white", gold = "gold" } },
		{ "lyra_hood", { white = "white" } },
		{ "lyra_clasp", { gold = "gold~m", mint = "trim" } },
		{ "lyra_arm_mantle", { white = "white", gold = "gold" } },
		{ "lyra_sleeve", { main = "top*0.97", gold = "gold" } },
		{ "lyra_belt", { leather = "leather", gold = "gold~m" } },
		{ "lyra_stole", { mint = "trim*0.88", gold = "gold", white = "white" } },
	},
	rook_mantle = {
		{ "rook_shirt", { main = "bottom*1.1" } },
		{ "rook_mantle", { cloth = "top", ivory = "cream" } },
		{ "rook_scarf", { cloth = "top" } },
		{ "rook_straps", { leather = "leather", steel = "steel~m" } },
		{ "rook_pouch", { leather = "leather", steel = "steel~m" } },
		{ "rook_sleeve", { main = "bottom*1.1" } },
		{ "rook_flap", { cloth = "top" } },
	},
	redline_jacket = {
		{ "redline_jacket", { main = "top", red = "trim", silver = "silver~m", glow = "#ff3a4e~g" } },
		{ "redline_hood", { main = "top*0.95", red = "trim" } },
		{ "redline_belt", { red = "trim", leather = "darkhide", silver = "silver~m", glow = "#ff3a4e~g" } },
		{ "redline_sleeve", { main = "top", red = "trim" } },
		{ "redline_spaulder", { main = "top*0.9", silver = "silver~m", glow = "#ff3a4e~g" }, side = "L" },
	},
}
S.BOTTOMS = {
	vesper_trousers = {
		{ "vesper_trousers", { main = "bottom" } },
		{ "vesper_flap", { main = "bottom*1.05" } },
		{ "vesper_ribbon_front", { glow2 = "trim", white = "white" } },
		{ "vesper_ribbon_back", { glow2 = "trim", white = "white" } },
	},
	sable_skirts = {
		{ "sable_trousers", { main = "bottom" } },
		{ "sable_hip", { main = "bottom", gold = "trim~m" } },
		{ "sable_skirt_front", { cloth = "ivory", gold = "trim", mark = "brass" } },
		{ "sable_skirt_back", { cloth = "ivory", gold = "trim", mark = "brass" } },
		{ "sable_side", { cloth = "ivory", gold = "trim" } },
	},
	tor_tassets = {
		{ "tor_tasset", { main = "bottom", gold = "trim~m" } },
		{ "tor_tabard_front", { blue = "royal", gold = "trim~m" } },
		{ "tor_tabard_back", { blue = "royal", gold = "trim~m" } },
	},
	ione_tails = {
		{ "ione_trousers", { navy = "bottom", print = "mauve*0.8" } },
		{ "ione_apron", { navy = "bottom", print = "mauve" } },
		{ "ione_tail", { main = "top", gold = "sandgold", print = "mauve" } },
	},
	lyra_trousers = {
		{ "lyra_trousers", { main = "bottom*0.97" } },
		{ "lyra_skirt", { main = "bottom", gold = "gold" } },
		{ "lyra_stole_front", { mint = "trim*0.88", gold = "gold", white = "white" } },
		{ "lyra_stole_back", { mint = "trim*0.88", gold = "gold", white = "white" } },
		{ "lyra_satchel", { leather = "leather", gold = "gold~m" }, side = "L" },
	},
	rook_trousers = {
		{ "rook_trousers", { main = "bottom" } },
		{ "rook_skirt_front", { cloth = "top", ivory = "cream" } },
		{ "rook_skirt_back", { cloth = "top", ivory = "cream" } },
		{ "rook_side", { cloth = "top" } },
	},
	redline_tails = {
		{ "redline_trousers", { main = "bottom", leather = "darkhide" } },
		{ "redline_tails", { main = "top*0.9", red = "trim", silver = "silver" } },
	},
}
S.SHOES = {
	vesper_boots = { { "vesper_boot", { main = "bottom", white = "white", sole = "sole" } } },
	sable_boots = { { "sable_boot", { main = "coal", sole = "sole" } } },
	tor_greaves = { { "tor_greave", { main = "bottom", under = "bottom*0.65", gold = "trim~m" } } },
	ione_boots = { { "low_boot", { main = "coal", sole = "sole" } } },
	lyra_boots = { { "lyra_boot", { main = "bottom", gold = "gold" } } },
	rook_boots = { { "rook_boot", { main = "bottom*1.05", sole = "sole" } } },
	redline_boots = { { "redline_boot", { main = "bottom*0.95", silver = "silver~m", leather = "darkhide", glow = "#ff3a4e~g", sole = "sole", red = "trim" } } },
}
S.GLOVES = {
	tor_bracers = { { "tor_bracer", { main = "top", gold = "trim~m" } } },
	rook_bracers = { { "rook_bracer", { steel = "iron~m", leather = "leather" } } },
	redline_bracers = { { "redline_bracer", { leather = "darkhide", main = "top", silver = "silver~m", glow = "#ff3a4e~g" } } },
}
S.ARMOR = {
	sable_pauldrons = { { "sable_pauldron", { rock = "coal", lava = "#ff8a1e~g", gold = "trim~m" } } },
	tor_pauldrons = { { "tor_pauldron", { main = "top", gold = "trim~m" } } },
}
S.HEADWEAR = {
	lyra_pins = { { "lyra_pins", { gold = "gold~m", mint = "trim*0.88" } } },
	sable_rings = { { "sable_rings", { gold = "gold~m" } } },
}
S.BEARD = {
	full = { { "beard_full", { main = "hair*0.9" } } },
	boxed = { { "beard_boxed", { main = "hair*0.85" } } },
	moustache = { { "beard_moustache", { main = "hair*0.95" } } },
	goatee = { { "beard_goatee", { main = "hair*0.9" } } },
	chops = { { "beard_moustache", { main = "hair*0.95" } }, { "beard_chops", { main = "hair*0.85" } } },
}
S.BACK = {
	redline_cape = { { "redline_cape", { main = "back", red = "trim" } } },
}

return GarbSets
