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
	ink = { 34, 35, 44 }, coal = { 44, 45, 54 }, sole = { 28, 28, 34 }, white = { 236, 236, 240 }, paper = { 240, 232, 218 },
	steel = { 156, 162, 174 }, iron = { 104, 110, 124 }, silver = { 206, 210, 220 }, gold = { 232, 184, 92 }, brass = { 206, 152, 74 },
	leather = { 112, 74, 54 }, hide = { 142, 98, 66 }, darkhide = { 74, 54, 46 }, navy = { 40, 52, 96 }, cyan = { 64, 226, 255 }, royal = { 52, 66, 178 }, mauve = { 132, 118, 180 }, sandgold = { 226, 200, 154 }, ivory = { 240, 228, 206 }, cream = { 214, 184, 142 },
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

-- ── everything else: cut from the shared pieces by an option's own flags ───────
local function luma(c: { number }): number
	return (c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11) / 255
end
local METAL = "steel~m"

-- a top (Looks.TOPS' flags) -> its recipe. o: { armoured, noHood, color = the top's colour }
function GarbSets.top(d: any, o: any): { any }
	local own = S.TOPS[d.id]
	if own then
		return own
	end
	local out: { any } = {}
	local function add(piece: string, paints: any, extra: any?)
		local r: any = { piece, paints }
		for k, v in extra or {} do r[k] = v end
		table.insert(out, r)
	end
	local bare = o.armoured == true -- (a cuirass hides the front: its buttons and badges are left off)
	local dark = luma(o.color or { 60, 60, 60 }) < 0.3
	local shirtC = if d.shirt == "white" then "white" elseif d.shirt == "col" then "top*0.62" elseif d.tie or d.crest then "white" elseif dark then "#c4c0ba" else "ink"
	local robed = d.robe ~= nil
	local body = { main = "top", trim = "trim", metal = METAL, second = shirtC, leather = "leather" }
	local coat = d.open and (d.tails or d.coatSkirt)
	-- the body
	if d.open and not bare then
		add("w_shirt", { main = shirtC, trim = shirtC .. "*0.9" })
		if d.tie or d.shirt == "white" or d.crest then
			add("w_shirtfront", { main = shirtC, trim = "#b9b6b0" })
		end
		add(if coat then "w_coat" else "w_jacket", { main = "top", trim = "trim", metal = METAL })
		if d.collar == true or d.collar == nil then
			add("w_lapels", { main = "top*1.08", trim = "trim" })
		end
	elseif d.shirtBody or d.waistcoat then
		local c = if d.waistcoat then "white" else "top"
		add("w_shirt", { main = c, trim = c .. "*0.92" })
		add("w_shirtfront", { main = c, trim = "#a8a6a4" })
		if d.waistcoat then
			add("w_vest", { main = "top", trim = "trim", metal = METAL })
		end
	elseif d.vest then
		add("w_shirt", { main = if d.sleeves == "none" then "skin" else "top*0.7", trim = "top*0.6" })
		add("w_vest", { main = "top", trim = "trim", metal = METAL })
	elseif d.wrap or d.collar == "hanbok" then
		add("w_wrap", body)
	elseif d.quilt then
		add("w_quilt", { main = "top", trim = "trim", metal = METAL })
	elseif d.lamellar then
		add("w_lamellar", { main = "top", metal = "top*1.5", trim = "trim~m" })
	elseif d.hood and not robed and not d.straps and not d.vest then
		add("w_hoodie", { main = "top", trim = "trim", metal = METAL })
	elseif d.sleeves == "none" and not d.hood then
		add("w_tank", { main = "top", trim = "trim" })
	elseif d.sleeves == "mail" then
		add("w_mail", { metal = "iron~m", main = "iron" })
	else
		add("w_shirt", { main = "top", trim = if d.sleeves == "short" then "trim" else "top*0.8" })
	end
	-- what's on it
	if not bare then
		if d.tie and not d.collar == "sailor" or d.tie then add("w_tie", { main = "trim", trim = "trim*1.35" }) end
		if d.buttons == "double" then add("w_buttons2", { main = "top", trim = "trim", metal = "gold~m" }) end
		if d.buttons == "single" then add("w_buttons1", { main = "top", metal = "silver~m" }) end
		if d.zips and not d.open then add("w_zip", { metal = "silver~m" }) end
		if d.stripes then add("w_stripes", { trim = "trim" }) end
		if d.pockets then add("w_pockets", { main = "top", metal = METAL }) end
		if d.print then add("w_print", { trim = "trim" }) end
		if d.emblem or d.badge or d.crest or d.letter then
			if d.emblem ~= "cross" and d.emblem ~= "sun" then add("w_emblem", { metal = "gold~m", trim = "trim" }) end
		end
		if d.cross or d.emblem == "cross" then add("w_cross", { main = "trim" }) end
		if d.apron then add("w_apron", { main = "trim", trim = "trim*0.7" }) end
		if d.stole then add("w_stole", { main = "trim", trim = "gold" }) add("w_stole_end", { main = "trim", trim = "gold" }) end
		if d.surcoat or d.tabard then
			local c = if d.surcoat then "top" else "trim"
			local t = if d.surcoat then "trim" else "gold"
			add("w_tabard_top", { main = c, trim = t })
			add("w_tabard", { main = c, trim = t })
		end
	elseif d.surcoat or d.tabard then
		add("w_tabard", { main = if d.surcoat then "top" else "trim", trim = if d.surcoat then "trim" else "gold" })
	end
	if d.kesa then add("w_kesa", { main = "trim", trim = "gold" }) end
	if d.straps and not bare then add("w_straps", { leather = "darkhide", metal = METAL }) end
	if d.rib then add("w_rib_hem", { trim = "trim*0.8" }) end
	if d.epaulettes then add("w_epaulettes", { main = "top*1.1", metal = "gold~m" }) end
	if d.armband then add("w_armband", { main = "trim", trim = "white" }, { side = "L" }) end
	-- the neck
	local c = d.collar
	if c == "mandarin" or c == "rib" then add("w_collar_stand", { main = "top", trim = "trim" })
	elseif c == "high" or d.highNeck then add("w_collar_high", { main = "top", trim = if d.highNeck then "top*0.8" else "trim" })
	elseif c == "flare" then add("w_collar_flare", { main = "top", trim = "trim" })
	elseif c == "fur" then add("w_collar_fur", { main = "#cdbda4" })
	elseif c == "sailor" then add("w_collar_sailor", { main = "trim", trim = "white", second = "#c8323c" })
	elseif c == true and not d.open and not d.shirtBody then add("w_shirtfront", { main = "top*1.06", trim = METAL }) end
	if d.hood and not o.noHood then add("w_hood", { main = "top*0.95", trim = "trim" }) end
	if d.mantle then
		add("w_mantle", { main = if d.mantle == "plate" then "armor" else "top*0.9", trim = "trim" })
		add("w_mantle_arm", { main = if d.mantle == "plate" then "armor" else "top*0.9", trim = "trim" })
	end
	if d.runes and not bare then add("w_runes", { glow = "trim~g" }) end
	-- the sleeves
	local s = d.sleeves or "long"
	local sp = { main = if d.colorblock then "trim" elseif d.sleeveTrim then "trim" elseif d.waistcoat then "white" else "top", trim = if d.sleeveTrim or d.colorblock then "top" else "trim" }
	if s == "short" then add("w_sleeve_short", sp)
	elseif s == "rolled" then add("w_sleeve_rolled", sp)
	elseif s == "puffy" then add("w_sleeve_puffy", sp)
	elseif s == "wide" then add("w_sleeve_wide", { main = "top", trim = if d.cuffs == "white" then "white" else "trim" })
	elseif s == "bell" then add("w_sleeve_bell", sp) add("w_sleeve_under", { main = "top*0.6", trim = "trim*0.8" })
	elseif s == "layered" then add("w_sleeve_bell", sp) add("w_sleeve_under", { main = "trim*0.7", trim = "gold" })
	elseif s == "mail" then add("w_sleeve_mail", { metal = "iron~m", leather = "leather" })
	elseif s ~= "none" then add("w_sleeve_long", sp) end
	if d.stripes and s == "long" then add("w_sleeve_stripe", { trim = "trim" }) end
	if d.cuffs == "trim" or d.cuffs == "rune" then add("w_cuff", { main = "top*1.08", trim = "trim", metal = "gold~m" }) end
	if d.cuffs == "fur" then add("w_cuff_fur", { main = "#cdbda4" }) end
	if (d.bracers or d.wraps) and not o.bracers then
		if d.wraps then add("w_wraps_arm", { main = "#b8ab94" }) else add("a_bracer_leather", { main = "leather", trim = "hide", leather = "darkhide" }) end
	end
	-- the waist
	if d.belt == true and not o.belt then add("w_belt", { leather = "leather", metal = METAL })
	elseif d.belt == "pouches" and not o.belt then add("w_belt", { leather = "leather", metal = METAL }) add("w_belt_pouches", { leather = "leather", metal = METAL })
	elseif d.belt == "sash" then add("w_sash", { main = "trim", trim = "gold~m" }) add("w_sash_tail", { main = "trim", trim = "gold" })
	elseif d.belt == "rope" then add("w_rope", { main = "trim" }) end
	-- below it (on the legs)
	local t = d.tails or (d.coatSkirt == "long" and "ankle") or d.coatSkirt
	if t == "knee" or t == "ankle" or t == "tatter" then add("w_tails_" .. t, { main = "top", trim = "trim" }) end
	if robed then
		local which = if d.trail then "floor" else d.robe
		add("w_robe_" .. which, { main = "top", trim = "trim" })
		if d.runes and which ~= "knee" then add("w_robe_rune", { glow = "trim~g" }) end
	end
	return out
end

-- bottoms. o: { robed = the top's robe already covers the legs }
function GarbSets.bottom(d: any, o: any): { any }
	local own = S.BOTTOMS[d.id]
	if own then
		return own
	end
	local out: { any } = {}
	local function add(piece: string, paints: any) table.insert(out, { piece, paints }) end
	local P = { main = "bottom", trim = "bottom*0.72", second = "skin", leather = "darkhide", metal = METAL }
	if d.short then add("w_shorts", P)
	elseif d.hakama or d.wide then add("w_wide", { main = "bottom", trim = "trim" })
	elseif d.wraps then add("w_wraps_leg", { main = "bottom", trim = "#8d8478" })
	elseif d.skirt == "pleat" then add("w_pleats", { main = "bottom", trim = "trim" })
	elseif d.skirt == "long" then add("w_robe_long", { main = "bottom", trim = "trim" })
	elseif d.id == "cargo" or d.kneepads then add("w_cargo", P)
	elseif d.cuffs then add("w_joggers", { main = "bottom", trim = "bottom*0.8" })
	elseif d.seams then add("w_jeans", { main = "bottom", trim = "#c79a5c" })
	else add("w_trousers", P) end
	if d.stripes then add("w_leg_stripe", { trim = "trim" }) end
	if d.rips then add("w_rips", { second = "skin" }) end
	if d.laces then add("w_laces", { leather = "hide" }) end
	if d.straps or d.holster then add("w_thigh_strap", { leather = "leather", metal = METAL }) end
	if d.kneepads then add("w_kneepads", { leather = "ink", metal = "iron" }) end
	if d.robe and not o.robed then
		add("w_robe_" .. (if d.robe == "ankle" then "long" else d.robe), { main = "bottom", trim = "trim" })
	end
	if d.plates then add("a_greave_plate", { main = "armor~m", trim = "trim~m" }) end
	if d.tassets or d.cuisses then add("a_tasset_plate", { main = "armor~m", trim = "trim~m" }) end
	if d.mail then add("w_robe_knee", { main = "iron", trim = "leather" }) end
	return out
end

local SHOE: { [string]: any } = {
	sneakers = { { "w_sneaker", { main = "white", second = "white", trim = "trim" } } },
	hightops = { { "w_sneaker", { main = "ink", second = "white", trim = "trim" } }, { "w_hightop", { main = "ink", trim = "trim", second = "white" } } },
	runners = { { "w_sneaker", { main = "bottom*1.2", second = "trim", trim = "white" } } },
	dress = { { "w_dress", { main = "#2a2424", dark = "sole" } } },
	loafers = { { "w_dress", { main = "leather", dark = "sole" } } },
	sandals = { { "w_sandal", { main = "hide", leather = "leather" } } },
	geta = { { "w_sandal", { main = "#a87a4c", leather = "trim" } } },
	boots = { { "w_boot", { main = "#4a3f3a", trim = "hide", leather = "leather", metal = METAL, dark = "sole" } } },
	knee_boots = { { "w_boot_knee", { main = "#52423a", trim = "trim", leather = "leather", metal = METAL, dark = "sole" } } },
	tabi = { { "w_tabi", { main = "bottom", trim = "#8d8478", dark = "sole" } } },
	curled = { { "w_curled", { main = "top*0.9", trim = "trim" } } },
	sabatons = { { "a_greave_plate", { main = "armor~m", trim = "trim~m" } }, { "w_boot", { main = "iron", trim = "iron", leather = "iron", metal = METAL, dark = "sole" } } },
	greaves = { { "a_greave_plate", { main = "armor~m", trim = "trim~m" } }, { "w_boot", { main = "#4a3f3a", trim = "hide", leather = "leather", metal = METAL, dark = "sole" } } },
	shade_boots = { { "w_boot_knee", { main = "ink", trim = "trim", leather = "darkhide", metal = METAL, dark = "sole" } }, { "a_greave_leather", { main = "ink", trim = "trim", leather = "darkhide" } } },
	ranger_boots = { { "w_boot_knee", { main = "leather", trim = "hide", leather = "darkhide", metal = METAL, dark = "sole" } }, { "w_boot_fur", { main = "#cdbda4" } } },
	war_boots = { { "a_greave_plate", { main = "armor~m", trim = "trim~m" } }, { "w_boot", { main = "coal", trim = "coal", leather = "leather", metal = METAL, dark = "sole" } }, { "a_leg_rune", { glow = "trim~g" } } },
}
function GarbSets.shoes(id: string): { any }
	return S.SHOES[id] or SHOE[id] or SHOE.boots
end

local GLOVE: { [string]: any } = {
	none = {},
	gloves = { { "w_glove", { main = "ink", trim = "ink" } } },
	leather = { { "w_glove", { main = "leather", trim = "darkhide" } } },
	fingerless = { { "w_glove_half", { main = "ink", trim = "coal", metal = "iron" } } },
	work = { { "w_glove", { main = "#c4a468", trim = "leather" } } },
	silk = { { "w_glove", { main = "white", trim = "#c8c8d0" } } },
	medical = { { "w_glove", { main = "#bcd8ec", trim = "#9cc0dc" } } },
	wraps = { { "w_wraps_arm", { main = "#e4dcc8" } } },
	long = { { "w_glove_long", { main = "ink", trim = "trim" } } },
	mage = { { "w_glove", { main = "top*0.7", trim = "trim" } }, { "a_bracer_rune", { main = "top*0.9", trim = "trim~m", glow = "trim~g" } } },
	bracers = { { "a_bracer_leather", { main = "leather", trim = "hide", leather = "darkhide" } } },
	gauntlets = { { "a_gauntlet", { main = "armor~m", trim = "trim~m" } } },
	claws = { { "a_claws", { main = "coal~m", trim = "silver~m" } } },
	rune_gauntlets = { { "a_gauntlet", { main = "armor~m", trim = "trim~m" } }, { "a_bracer_rune", { main = "armor~m", trim = "trim~m", glow = "trim~g" } } },
	shade_claws = { { "a_claws", { main = "#2c2838~m", trim = "trim~m" } } },
	ward_gloves = { { "w_glove", { main = "white", trim = "gold" } }, { "a_bracer_rune", { main = "white", trim = "gold~m", glow = "trim~g" } } },
}
function GarbSets.gloves(id: string): { any }
	return S.GLOVES[id] or GLOVE[id] or GLOVE.gloves
end

-- the plain armours, as the tiers' recipes say them (Looks TIER_ARMOR)
GarbSets.ARMOR_FLAGS = {
	vest = { vest = true }, harness = { straps = 2 }, leather_armor = { chest = "leather" }, shadow_leather = { chest = "shadow" },
	archer_guard = { guard = true, bracers = "leather" }, mage_bracers = { bracers = "rune" }, cloak = { mantle = "cloth" },
	pauldrons = { shoulders = "plate" }, single_pauldron = { shoulders = "layered", one = true }, breastplate = { chest = "breast" },
	chainmail = { chest = "mail" }, brigandine = { chest = "brigandine", shoulders = "leather" }, scale = { chest = "scale", shoulders = "round" },
	plate = { chest = "plate", shoulders = "round" }, heavy = { chest = "plate", shoulders = "plate", gorget = true, tassets = "plate" },
	full_plate = { chest = "muscle", shoulders = "layered", gorget = true, tassets = "plate", greaves = "plate", bracers = "plate" },
	holy_plate = { chest = "ornate", shoulders = "round", gorget = true, trim = "metal", sun = true }, spiked = { chest = "plate", shoulders = "winged" },
	dragon_scale = { chest = "scale", shoulders = "scales", tassets = "leather", gorget = true }, bone = { chest = "leather", shoulders = "bone", one = true },
}
-- each class line's own shapes (tools/blender/garb/p_lines.py): the first from E, the second from
-- C, the third from A, each worn with the ones before; { piece, side? }
local LINES: { [string]: { { { any } } } } = {
	fighter = { { { "l_knight1" }, { "l_knight2", "L" }, { "l_knight3" } }, { { "l_duelist1" }, { "l_duelist2", "L" }, { "l_duelist3" } }, { { "l_raider1", "R" }, { "l_raider2" }, { "l_raider3", "R" } } },
	mage = { { { "l_arcanist1" }, { "l_arcanist2" }, { "l_arcanist3" } }, { { "l_spellblade1" }, { "l_spellblade2", "R" }, { "l_spellblade3" } }, { { "l_sage1" }, { "l_sage2" }, { "l_sage3" } } },
	assassin = { { { "l_shadow1", nil, "l_shadow_tail" }, { "l_shadow2", "L" }, { "l_shadow3" } }, { { "l_phantom1" }, { "l_phantom2", "R" }, { "l_phantom3" } }, { { "l_agent1" }, { "l_agent2", "L" }, { "l_agent3" } } },
	tanker = { { { "l_bulwark1", "L" }, { "l_bulwark2" }, { "l_bulwark3" } }, { { "l_riot1" }, { "l_riot2" }, { "l_riot3" } }, { { "l_general1" }, { "l_general2" }, { "l_general3" } } },
	ranger = { { { "l_pathfinder1" }, { "l_pathfinder2", "L" }, { "l_pathfinder3" } }, { { "l_beast1" }, { "l_beast2", "R" }, { "l_beast3" } }, { { "l_sharp1" }, { "l_sharp2" }, { "l_sharp3", "L" } } },
	healer = { { { "l_cleric1" }, { "l_cleric2" }, { "l_cleric3" } }, { { "l_medic1" }, { "l_medic2" }, { "l_medic3" } }, { { "l_monk1" }, { "l_monk2", "R" }, { "l_monk3" } } },
}
GarbSets.LINES = LINES
-- THE S RANKS' SIGNATURES (tools/blender/garb/p_star.py): each S set's own shoulders and its own
-- shape at the back. They take the place of the tier's shoulders and of the line's third piece
-- (two = true: the second as well), so no two S ranks share an outline. sh: on both arms, or
-- { right, left }; more: the rest; paint: its own colours; over: the armour recipe's flags changed
local SIGN: { [string]: { any } } = {
	fighter = {
		{ sh = "s_gate_sh", more = { "s_gate_back" }, two = true },
		{ sh = { "a_sh_plate", "s_moon_sh" }, more = { "s_moon_back" }, over = { chest = "breast" } },
		{ sh = "s_wolf_sh", more = { "s_wolf_back" }, one = true, paint = { fur = "#41434f", dark = "#16171d", bone = "#ded5bf" }, over = { chest = "brigandine", fur = false } },
	},
	mage = {
		{ sh = "s_star_sh", more = { "s_star_back" }, paint = { armor = "#5c74b8", metal = "gold~m" } },
		{ sh = "s_phoenix_sh", more = { "s_phoenix_back" }, two = true, paint = { armor = "#b3261c", trim = "#ef6a1e", metal = "#f2b13a", glow = "#ffd35c~g", dark = "#7a1812" }, over = { chest = "breast" } },
		{ sh = "s_cloud_sh", more = { "s_cloud_back" }, two = true, paint = { mint = "#8fd9c0" } },
	},
	assassin = {
		{ sh = "s_night_sh", more = {}, two = true },
		{ sh = { "a_sh_leather", "s_fox_sh" }, more = { "s_fox_back" }, one = true, paint = { white = "#efe9e2" } },
		{ sh = { "s_eclipse_sh2", "s_eclipse_sh" }, more = {}, keep = true, two = true },
	},
	tanker = {
		{ sh = "s_titan_sh", more = { "s_titan_arm" }, one = true, two = true, paint = { armor = "#a8781f~m", trim = "#e9bd55~m", second = "#2e3448~m" }, over = { bracers = false } },
		{ sh = "s_wall_sh", more = { "s_wall_back" }, two = true, paint = { armor = "#7d828c", dark = "#33363f" }, over = { chest = "plate" } },
		{ sh = "s_banner_sh", more = { "s_banner_back" }, two = true, paint = { main = "#a3202c", armor = "#23242c" } },
	},
	ranger = {
		{ sh = "s_starfall_sh", more = { "s_starfall_back" }, two = true, over = { chest = "breast" } },
		{ sh = { "s_dragon_sh", "s_dragon_sh2" }, more = { "s_dragon_back" }, two = true, paint = { armor = "#2f5a4c", trim = "#d39a3c~m", metal = "#d39a3c~m", second = "#8a2f2a" }, over = { chest = "scale", fur = false } },
		{ sh = { "a_sh_plate", "s_falcon_sh" }, more = { "s_falcon_back" } },
	},
	healer = {
		{ sh = "s_dawn_sh", more = { "s_dawn_back" }, over = { chest = "breast" } },
		{ sh = "s_life_sh", more = { "s_life_back" }, two = true },
		{ sh = "s_lotus_sh", more = { "s_lotus_back" }, two = true, paint = { mint = "#e89aa8", white = "#f7e3dc" } },
	},
}
GarbSets.SIGN = SIGN
local LINE_PAINT = {
	main = "top", trim = "trim", armor = "armor", metal = "gold~m", leather = "leather", glow = "trim~g", fur = "#cdbda4",
	bone = "#e4d9bf", wood = "#8a5a36", paper = "paper", dark = "ink", white = "white",
}

function GarbSets.armor(d: any): { any }?
	if d.id == "none" then
		return {}
	end
	if S.ARMOR[d.id] then
		return S.ARMOR[d.id]
	end
	local f = d.set or GarbSets.ARMOR_FLAGS[d.id]
	if not f then
		return nil
	end
	local sign = d.set and d.tier == 6 and SIGN[d.cls or ""] and SIGN[d.cls][d.style or 1]
	if sign then
		f = table.clone(f)
		f.shoulders, f.one, f.sun = nil, nil, nil
		for k, v in sign.over or {} do
			f[k] = v or nil
		end
	end
	local out: { any } = {}
	local function add(piece: string, paints: any, extra: any?)
		local r: any = { piece, paints }
		for k, v in extra or {} do r[k] = v end
		table.insert(out, r)
	end
	local soft = f.chest == nil or f.chest == "leather" or f.chest == "shadow" or f.chest == "padded"
	local own = sign and sign.paint or {}
	local metal = string.gsub(own.armor or "armor", "~m$", "") -- (a signature's plate is in its own metal)
	local m = if soft and f.shoulders ~= "plate" and f.shoulders ~= "winged" then metal else metal .. "~m"
	local P = { main = m, second = if own.second and d.cls == "tanker" then own.second else metal .. "*0.78~m", trim = if own.trim then own.trim elseif f.trim or not soft then "trim~m" else "armor*1.35", metal = METAL, leather = "leather", glow = own.glow or "trim~g" }
	local L = { main = metal, trim = metal .. "*1.35", metal = METAL, leather = "leather" }
	local c = f.chest
	if c == "padded" then add("w_quilt", { main = "armor", trim = "leather", metal = METAL })
	elseif c == "mail" then add("w_mail", { metal = "iron~m", main = "iron" })
	elseif c then add("a_" .. c, if c == "leather" then L else P) end
	if f.vest then add("a_vest", { main = "#4c5448", leather = "#333830", metal = METAL, trim = "trim" }) end
	if f.guard then add("a_guard", { main = "armor", trim = P.trim, leather = "leather" }) end
	if f.shoulders == "scales" then
		add("s_dragon_sh2", { armor = m, trim = P.trim, bone = "#e4d9bf" })
	elseif f.shoulders == "bone" then
		add("l_raider3", LINE_PAINT, { side = "R" })
	elseif f.shoulders then
		add("a_sh_" .. f.shoulders, if f.shoulders == "leather" then L else P, { side = if f.one then "L" else nil })
	end
	if f.gorget then add("a_gorget", P) end
	if f.fur then add("w_collar_fur", { main = "#cdbda4" }) end
	if f.mantle then
		add("w_mantle", { main = "top*0.85", trim = "trim" })
		if not f.shoulders then add("w_mantle_arm", { main = "top*0.85", trim = "trim" }) end
	end
	if f.tassets then add("a_tasset_" .. f.tassets, if f.tassets == "leather" then L else P) end
	if f.greaves then add("a_greave_" .. f.greaves, if f.greaves == "leather" then L else P) end
	if f.knees then add("a_knee", { main = "armor", trim = "armor*1.4", leather = "leather" }) end
	if f.bracers == "wrap" then add("w_wraps_arm", { main = "#b8ab94" })
	elseif f.bracers then add("a_bracer_" .. f.bracers, if f.bracers == "leather" then L else P) end
	if f.belt == "plain" or f.belt == "pouches" or f.belt == "book" then add("w_belt", { leather = "leather", metal = METAL }) end
	if f.belt == "pouches" then add("w_belt_pouches", { leather = "leather", metal = METAL }) end
	if f.belt == "book" then add("a_book", { main = "trim*0.7", metal = "paper", leather = "darkhide", trim = "gold~m" }) end
	if f.belt == "ornate" then add("a_belt_ornate", { leather = "darkhide", trim = "trim~m", metal = "trim~g" }) end
	if f.straps == 1 then add("w_strap1", { leather = "leather", metal = METAL }) elseif f.straps then add("w_straps", { leather = "darkhide", metal = METAL }) end
	if f.knives then add("w_knives", { leather = "darkhide", metal = "silver~m" }) end
	local n = f.runes or 0
	if n >= 1 and f.shoulders and f.shoulders ~= "round" and f.shoulders ~= "leather" then add("a_sh_rune", { glow = "trim~g" }, { side = if f.one then "L" else nil }) end
	if n >= 2 and c and c ~= "breast" then add("a_plate_rune", { glow = "trim~g" }) end
	if n >= 3 and f.greaves == "plate" then add("a_leg_rune", { glow = "trim~g" }) end
	if f.core then add("a_core", { glow = "trim~g" }) end
	-- the line's own shapes, as far as the rank goes
	local line = d.set and d.cls and LINES[d.cls] and LINES[d.cls][d.style or 1]
	if sign then
		local paint = table.clone(LINE_PAINT)
		for k, v in sign.paint or {} do
			paint[k] = v
		end
		local sh = sign.sh
		if type(sh) == "table" then
			add(sh[1], paint, { side = "R" })
			add(sh[2], paint, { side = "L" })
		else
			add(sh, paint)
		end
		for _, q in sign.more do
			add(q, paint)
		end
	end
	if line and d.tier then
		for i = 1, 3 do
			local q = line[i]
			if sign and ((i == 1 and sign.one) or (i == 2 and sign.two) or (i == 3 and not sign.keep)) then
				continue
			end
			-- (a third-tier back piece takes the place of a second-tier one: never two packs)
			local covered = i == 2 and d.tier >= 5 and (q[1] == "l_medic2" or q[1] == "l_cleric2" and false)
			if d.tier >= 2 * i - 1 and not covered then
				add(q[1], LINE_PAINT, { side = q[2] })
				if q[3] then add(q[3], LINE_PAINT) end
			end
		end
	end
	if f.sun and not f.core then add("a_sun", { trim = "gold~m", glow = "trim~g" }) end
	return out
end

-- THE ARMOUR EQUIPPED ON THE GEAR PAGE (Games/BitLeveling/Gear: life.gear.armor), as it's worn over
-- the look's clothes: its pieces, what of the look's own armour it takes the place of (all of it),
-- and the top or the legs it covers (top, bottom: an option's id worn instead)
local STONE = { main = "#8f97a3", glow = "#5fd0ff~g" }
local BONE = { main = "#e4d9bf", dark = "#2a2430", glow = "#ff5a3c~g" }
GarbSets.WORN_ARMOR = {
	gw_raid_vest = { pieces = { { "a_vest", { main = "#46503f", leather = "#2c3228", metal = METAL, trim = "#5a9ad8" } }, { "a_knee", { main = "#46503f", trim = "ink", leather = "ink" } } } },
	gw_jacket = { top = { "g_winter", "w_sleeve_puffy" }, pieces = { { "g_winter", { main = "#34486c", trim = "#d8a94c", fur = "#d8cbb4" } }, { "w_sleeve_puffy", { main = "#34486c", trim = "#22304a" } } } },
	gw_field_coat = { top = true, pieces = { { "w_shirt", { main = "#c4c0ba" } }, { "w_coat", { main = "#5b5344", trim = "#8a7a58", metal = METAL } }, { "w_lapels", { main = "#645b4a", trim = "#8a7a58" } }, { "w_sleeve_long", { main = "#5b5344", trim = "#8a7a58" } }, { "w_tails_knee", { main = "#5b5344", trim = "#8a7a58" } }, { "g_field_plates", { metal = "steel~m", trim = "brass~m", leather = "leather" } }, { "g_field_shoulder", { metal = "steel~m" } } } },
	gw_bear_coat = { top = true, pieces = { { "w_shirt", { main = "#51647a" } }, { "g_bear_coat", { main = "#cfe0ea", fur = "#f2f8fb", leather = "leather", bone = "#e8dcc0" } }, { "g_bear_head", { main = "#dbe9f1", dark = "ink", bone = "#efe6d0", glow = "#7fe0ff~g" }, side = "L" }, { "w_sleeve_long", { main = "#51647a", trim = "#3d4d60" }, side = "R" }, { "g_bear_sleeve", { main = "#cfe0ea", fur = "#f2f8fb" } }, { "g_bear_skirt", { main = "#cfe0ea", fur = "#f2f8fb" } } } },
	gw_weave_robe = { top = true, pieces = { { "w_wrap", { main = "#2c3f86", trim = "#9fd8ff" } }, { "w_sleeve_bell", { main = "#2c3f86", trim = "#9fd8ff" } }, { "w_sleeve_under", { main = "#1d2a5c", trim = "#9fd8ff" } }, { "w_sash", { main = "#6fb8ff", trim = "silver~m" } }, { "w_robe_split", { main = "#2c3f86", trim = "#9fd8ff" } }, { "w_robe_rune", { glow = "#8fe0ff~g" } }, { "g_weave_top", { glow = "#8fe0ff~g" } } } },
	gw_nightsilk = { top = true, pieces = { { "w_shirt", { main = "#17131f" } }, { "w_coat", { main = "#241d33", trim = "#a9a0c4", metal = "silver~m" } }, { "w_sleeve_long", { main = "#241d33", trim = "#a9a0c4" } }, { "w_tails_tatter", { main = "#241d33", trim = "#a9a0c4" } }, { "w_sash", { main = "#4a2f7a", trim = "silver~m" } }, { "g_night_collar", { main = "#241d33", trim = "#c9c2de", glow = "#b06cff~g" } }, { "g_night_legs", { main = "#2f2743", trim = "#c9c2de~m", glow = "#b06cff~g" } } } },
	gw_wyvern_mail = { pieces = { { "a_scale", { main = "#4f8f5a~m", trim = "#d9b24a~m" } }, { "g_wyvern_spines", { main = "#4f8f5a~m", trim = "#d9b24a~m" } }, { "g_wyvern_shoulder", { main = "#4f8f5a~m", trim = "#d9b24a~m" } }, { "a_tasset_leather", { main = "#3f7449", trim = "#d9b24a", metal = "#d9b24a~m" } }, { "a_bracer_plate", { main = "#4f8f5a~m", trim = "#d9b24a~m" } } } },
	gw_plate = { pieces = { { "g_golem_chest", STONE }, { "g_golem_shoulder", STONE }, { "g_golem_fist", STONE }, { "g_golem_leg", STONE } } },
	gw_wyrmbone = { top = true, pieces = { { "g_bone_ribs", BONE }, { "g_bone_jaw", BONE }, { "w_sleeve_long", { main = "#2a2430", trim = "#2a2430" } }, { "g_bone_arm", BONE }, { "g_bone_leg", BONE }, { "a_tasset_leather", { main = "#3a3040", trim = "#e4d9bf", metal = "#e4d9bf" } } } },
	gw_captain_harness = { pieces = { { "g_captain_chest", { main = "#2f3a63~m", trim = "gold~m", second = "#c23a44" } }, { "g_captain_shoulder", { main = "#2f3a63~m", trim = "gold~m" } }, { "a_gorget", { main = "#2f3a63~m", trim = "gold~m" } }, { "a_belt_ornate", { leather = "darkhide", trim = "gold~m", metal = "#c23a44" } }, { "a_tasset_plate", { main = "#2f3a63~m", trim = "gold~m" } }, { "a_bracer_plate", { main = "#2f3a63~m", trim = "gold~m" } }, { "a_greave_plate", { main = "#2f3a63~m", trim = "gold~m" } }, { "w_cape_half", { main = "#a02834", trim = "gold" } } } },
}

-- WHAT'S WORN (Hunter/Accessories): the piece for each kind at each spot. In its paints "main" is
-- the accessory's own colour and "gem" its glow (Hunter/R6Rig accessoryOn fills them in)
local NECK = { amulet = "links", fang = "cord", talisman = "cord", holy = "links", token = "cord", coin = "links", key = "links", crystal = "links", locket = "links" }
local JEWEL: { [string]: { [string]: string } } = {
	chest = { brooch = "brooch", badge = "badge", ribbon = "ribbon", leaf = "leaf", sun = "sun", medal = "medal", guild = "badge" },
	wrist = { bracer = "bracer", bracelet = "bracelet", beads = "beads", wrap = "wrap", vambrace = "vambrace" },
	hand = { ring = "ring", signet = "signet" },
	waist = { belt = "belt", knives = "knives", sash = "sash", chain = "waistchain" },
	hip = { pouch = "pouch", charm = "charm", tassel = "tassel", book = "book", quiver = "quiver", vial = "vial", censer = "censer", licence = "licence", dagger = "dagger", lantern = "lantern" },
	face = { domino = "domino", goggles = "goggles", visor = "visor" },
	float = { crystal = "f_crystal", orbs = "f_orbs", rune = "f_rune", blades = "f_blades", feather = "f_feather", orb = "f_orb" },
}
function GarbSets.jewel(spot: string, kind: string): { string }?
	if spot == "neck" then
		if kind == "torc" or kind == "choker" then
			return { "j_" .. kind }
		elseif kind == "chain" then
			return { "j_heavy", "j_amulet" }
		end
		return if NECK[kind] then { "j_" .. NECK[kind], "j_" .. kind } else nil
	elseif spot == "shoulder" then
		if kind == "spaulder" then return { "j_spaulder" } end
		if kind == "fur" then return { "j_fur" } end
		if kind == "mantle" or kind == "veil" then return { "w_mantle", "w_mantle_arm" } end
		if kind == "stole" then return { "w_stole", "w_stole_end" } end
		return nil
	end
	local piece = JEWEL[spot] and JEWEL[spot][kind]
	return if piece then { "j_" .. piece } else nil
end

-- helms, hoods and hats that cover the hair (the ones worn over it are fitted by R6Rig)
local AP = { main = "armor~m", trim = "trim~m", metal = "gold~m", dark = "ink" }
local HP = { main = "top*0.88", trim = "trim" }
local HAT: { [string]: any } = {
	half_helm = { { "h_half", AP } },
	horned_helm = { { "h_half", AP }, { "h_horns", { main = "#dcd2bc", trim = "trim~m" } } },
	winged_helm = { { "h_half", AP }, { "h_wings", { main = "white", trim = "trim~m" } } },
	spiked_helm = { { "h_half", AP }, { "h_spikes", { main = "silver~m" } } },
	crested_helm = { { "h_half", AP }, { "h_crest", { main = "trim", trim = "gold~m" } } },
	champion_helm = { { "h_full", AP }, { "h_crest", { main = "trim", trim = "gold~m" } } },
	knight_helm = { { "h_full", AP } },
	great_helm = { { "h_full", AP }, { "h_spikes", { main = "armor*1.2~m" } } },
	bastion_helm = { { "h_full", AP }, { "h_crest", { main = "trim", trim = "gold~m" } }, { "h_slits", { glow = "trim~g" } } },
	aegis_helm = { { "h_full", AP }, { "h_wings", { main = "armor*1.25~m", trim = "trim~m" } }, { "h_slits", { glow = "trim~g" } } },
	kabuto = { { "h_kabuto", AP } },
	raid_helmet = { { "h_visor", { main = "armor", trim = "ink", glow = "trim*0.8~g", dark = "ink" } } },
	hood = { { "h_hood", HP }, { "h_hood_drape", HP } },
	cowl = { { "h_hood", HP }, { "h_hood_drape", HP } },
	peaked_hood = { { "h_hood", HP }, { "h_hood_drape", HP } },
	shade_hood = { { "h_hood", HP }, { "h_hood_drape", HP }, { "h_mask", { main = "ink", trim = "trim" } } },
	feather_hood = { { "h_hood", HP }, { "h_hood_drape", HP }, { "h_feather", { main = "white", trim = "trim", metal = "gold~m" } } },
	assassin_wrap = { { "h_hood", HP }, { "h_mask", { main = "top*0.6", trim = "trim" } } },
	officer_cap = { { "h_cap", { main = "navy", trim = "ink", dark = "ink", metal = "gold~m" } } },
	hardhat = { { "h_hard", { main = "#f0c428", dark = "ink", glow = "#fff4c0~g" } } },
	bucket_hat = { { "h_bucket", { main = "top", trim = "trim" } } },
	fur_hat = { { "h_fur", { main = "back", trim = "#cdbda4" } } },
	feather_cap = { { "h_tricorn", { main = "top", trim = "trim" } }, { "h_feather", { main = "white", trim = "trim", metal = "gold~m" } } },
}
function GarbSets.headwear(id: string): { any }?
	return S.HEADWEAR[id] or HAT[id]
end

local CAPE: { [string]: any } = {
	cape = { "w_cape" }, long_cape = { "w_cape_long" }, half_cape = { "w_cape_half" }, tattered = { "w_cape_torn" },
	hooded_cloak = { "w_cape", hood = true }, hood_cloak = { "w_cape_long", hood = true }, fur_cape = { "w_cape", fur = true },
	war_cape = { "w_cape_long", fur = true, trim = "gold" }, rune_cape = { "w_cape", glow = true }, star_cloak = { "w_cape_long", glow = true },
	shade_shroud = { "w_cape_torn", hood = true }, feather_cloak = { "w_cape_torn", fur = true }, dawn_cape = { "w_cape_long", glow = true, trim = "gold" },
}
function GarbSets.back(id: string, headwear: string?): { any }?
	if S.BACK[id] then
		return S.BACK[id]
	end
	local c = CAPE[id]
	if not c then
		return nil
	end
	local edge = c.trim or "trim"
	local out: { any } = {
		{ c[1], { main = "back", trim = if c.glow then edge .. "~g" else edge } },
		{ "w_cape_collar", { main = "back*0.92", metal = "gold~m" } },
	}
	if c.hood and not (headwear and string.find(headwear, "hood")) then table.insert(out, { "w_hood", { main = "back*0.94", trim = edge } }) end
	if c.fur then table.insert(out, { "w_collar_fur", { main = "#cdbda4" } }) end
	return out
end

return GarbSets
