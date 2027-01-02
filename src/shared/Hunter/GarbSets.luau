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

local CrownSets = require(script.Parent:WaitForChild("CrownSets"))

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

-- everyday and work clothes with a cut of their own: { the whole recipe }, laid as written. (What
-- isn't here is cut from its flags below.) "~shirt": the shirt's own colour under an open jacket.
local KNIT = { main = "top*0.97", trim = "top*0.82" }
local WHITE_SHIRT = { "w_shirt", { main = "white", trim = "white*0.92" } }
local WHITE_FRONT = { "w_shirtfront", { main = "white", trim = "#a8a6a4" } }
local TIE = { "w_tie", { main = "trim", trim = "trim*1.35" } }
local UNDER = { "w_shirt", { main = "~shirt", trim = "~shirt*0.9" } }
local CIV: { [string]: any } = {
	tee = { { "w_shirt", { main = "top", trim = "top*0.82" } }, { "w_pocket", { main = "top*1.05", trim = "trim" } }, { "w_sleeve_short", { main = "top", trim = "top*0.86" } } },
	longsleeve = { { "w_shirt", { main = "top", trim = "trim" } }, { "w_raglan", { main = "top*1.05", trim = "trim", metal = "ink" } }, { "w_sleeve_long", { main = "trim", trim = "top" } } },
	turtleneck = { { "w_knit", KNIT }, { "w_collar_roll", KNIT }, { "w_sleeve_knit", KNIT } },
	tracksuit = { { "w_shirt", { main = "top", trim = "top*0.8" } }, { "w_track", { trim = "trim" } }, { "w_zip", { metal = "silver~m" } }, { "w_collar_stand", { main = "top", trim = "trim" } }, { "w_sleeve_long", { main = "top", trim = "trim" } }, { "w_sleeve_stripe", { trim = "trim" } } },
	windbreaker = { { "w_shirt", { main = "top", trim = "top*0.8" } }, { "w_block", { main = "top*1.06", trim = "trim", second = "white", metal = METAL } }, { "w_hood", { main = "trim*0.95", trim = "white" } }, { "w_sleeve_long", { main = "trim", trim = "top" } } },
	varsity = { { "w_shirt", { main = "top", trim = "top*0.8" } }, { "w_buttons1", { main = "top*1.05", metal = "silver~m" } }, { "w_emblem", { metal = "gold~m", trim = "trim" } }, { "w_rib_hem", { trim = "trim" } }, { "w_collar_rib", { trim = "trim" } }, { "w_sleeve_bomber", { main = "trim", trim = "top", metal = METAL } } },
	cardigan = { WHITE_SHIRT, WHITE_FRONT, { "w_cardigan", { main = "top", trim = "top*0.78", metal = "trim" } }, { "w_sleeve_knit", { main = "top", trim = "top*0.78" } } },
	apron = { { "w_shirt", { main = "top", trim = "top*0.85" } }, { "w_apron", { main = "trim", trim = "trim*0.7" } }, { "w_sleeve_rolled", { main = "top", trim = "top*0.85" } } },
	chef = { { "w_shirt", { main = "top", trim = "top*0.85" } }, { "w_buttons2", { main = "top", trim = "trim", metal = "gold~m" } }, { "w_neckerchief", { trim = "trim" } }, { "w_sleeve_long", { main = "top", trim = "trim" } }, { "w_cuff", { main = "top*1.08", trim = "trim", metal = "gold~m" } }, { "w_towel", { main = "white", trim = "trim" }, side = "R" } },
	jacket = { UNDER, { "w_bomber", { main = "top", trim = "trim", metal = METAL } }, { "w_collar_rib", { trim = "trim" } }, { "w_sleeve_bomber", { main = "top", trim = "trim", metal = METAL } } },
	leather = { UNDER, { "w_biker", { main = "top*1.1", trim = "trim", metal = "silver~m" } }, { "w_sleeve_biker", { main = "top*1.1", trim = "trim*0.8", metal = "silver~m" } }, { "w_collar_stand", { main = "top*1.05", trim = "trim" } } },
	suit = { WHITE_SHIRT, WHITE_FRONT, TIE, { "w_suit", { main = "top", trim = "trim", metal = "ink" } }, { "w_sleeve_long", { main = "top", trim = "white" } } },
	waistcoat = { WHITE_SHIRT, WHITE_FRONT, { "w_vest", { main = "top", trim = "trim", metal = METAL } }, TIE, { "w_watch_chain", { metal = "gold~m" } }, { "w_sleeve_long", { main = "white", trim = "white*0.85" } }, { "w_garter", { leather = "trim", metal = METAL } } },
	office_shirt = { { "w_shirt", { main = "top", trim = "top*0.92" } }, { "w_shirtfront", { main = "top", trim = "#a8a6a4" } }, TIE, { "w_pens", { main = "top*0.98", trim = "trim", dark = "ink", metal = METAL } }, { "w_sleeve_rolled", { main = "top", trim = "top*0.88" } } },
	uniform = { WHITE_SHIRT, WHITE_FRONT, TIE, { "w_sweater_vest", { main = "top", trim = "trim" } }, { "w_sleeve_long", { main = "white", trim = "white*0.85" } } },
	blazer = { WHITE_SHIRT, WHITE_FRONT, TIE, { "w_blazer", { main = "top", trim = "trim", metal = "gold~m" } }, { "w_emblem", { metal = "gold~m", trim = "trim" } }, { "w_sleeve_long", { main = "top", trim = "trim" } } },
	assoc = { WHITE_SHIRT, WHITE_FRONT, TIE, { "w_suit", { main = "top", trim = "trim", metal = METAL } }, { "w_lanyard", { trim = "trim", second = "white", dark = "ink", metal = METAL } }, { "w_earpiece", { dark = "ink" } }, { "w_sleeve_long", { main = "top", trim = "white" } } },
	guild = { { "w_shirt", { main = "top", trim = "top*0.8" } }, { "w_shirtfront", { main = "top*1.06", trim = METAL } }, { "w_emblem", { metal = "gold~m", trim = "trim" } }, { "w_cord", { trim = "trim", metal = "gold~m" } }, { "w_shoulder_tab", { main = "top*1.12", trim = "trim", metal = "gold~m" } }, { "w_belt", { leather = "leather", metal = METAL } }, { "w_sleeve_long", { main = "top", trim = "trim" } }, { "w_cuff", { main = "top*1.08", trim = "trim", metal = "gold~m" } } },
	tactical = { { "w_shirt", { main = "top", trim = "top*0.8" } }, { "w_pockets", { main = "top*1.08", metal = METAL } }, { "w_zip", { metal = "ink" } }, { "w_collar_stand", { main = "top", trim = "trim" } }, { "w_radio", { dark = "ink", trim = "trim" } }, { "w_shoulder_tab", { main = "top*1.12", trim = "trim", metal = METAL } }, { "w_elbow", { main = "coal", trim = "trim", leather = "ink" } }, { "w_sleeve_long", { main = "top", trim = "trim" } } },
	gi = { { "w_gi", { main = "top", second = "skin" } }, { "w_obi", { main = "trim" } }, { "w_obi_end", { main = "trim", trim = "gold" } }, { "w_sleeve_wide", { main = "top", trim = "top*0.94" } } },
	hanbok = { { "w_jeogori", { main = "top", trim = "trim", second = "bottom", white = "white" } }, { "w_goreum", { trim = "trim" } }, { "w_sleeve_wide", { main = "top", trim = "white" } } },
	durumagi = { { "w_wrap", { main = "top", trim = "trim" } }, { "w_goreum", { trim = "trim" } }, { "w_sleeve_wide", { main = "top", trim = "white" } }, { "w_robe_long", { main = "top", trim = "trim" } } },
}
GarbSets.CIV = CIV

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
	local civ = CIV[d.id]
	if civ and not bare then
		for _, r in civ do
			local paints = {}
			for slot, c in r[2] do
				paints[slot] = string.gsub(c, "^~shirt", shirtC)
			end
			table.insert(out, { r[1], paints, side = r.side })
		end
		return out
	end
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
		if not bare then add("w_lamellar_arm", { main = "top", metal = "top*1.5", trim = "trim~m" }) end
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
		if d.sidePanel then add("w_side_panel", { main = "top*1.18", trim = "trim", metal = "gold~m" }) end
		if d.laces then add("w_chest_laces", { leather = "hide", metal = METAL }) end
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
	elseif c == "fur" then add("w_collar_fur", { main = "fur" })
	elseif c == "sailor" then add("w_collar_sailor", { main = "trim", trim = "white", second = "#c8323c" })
	elseif c == true and not d.open and not d.shirtBody then add("w_shirtfront", { main = "top*1.06", trim = METAL }) end
	if d.hood and not o.noHood then add("w_hood", { main = "top*0.95", trim = "trim" }) end
	if d.mantle and not o.worn then -- (the armour put on at the Gear page lay under it, unseen)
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
	if d.cuffs == "fur" then add("w_cuff_fur", { main = "fur" }) end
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
	elseif d.hakama then add("w_wide", { main = "bottom", trim = "trim" })
	elseif d.ties then add("w_baji", { main = "bottom", trim = "trim" })
	elseif d.wide then add("w_flare", { main = "bottom", trim = "bottom*0.78" })
	elseif d.wraps then add("w_wraps_leg", { main = "bottom", trim = "#8d8478" })
	elseif d.skirt == "pleat" then
		add("w_pleats", { main = "bottom", trim = "trim" })
		if d.pockets then add("w_skirt_kit", { main = "bottom*0.7", leather = "leather", metal = METAL }) end
	elseif d.skirt == "long" then add("w_robe_long", { main = "bottom", trim = "trim" })
	elseif d.id == "cargo" or d.kneepads then add("w_cargo", P)
	elseif d.cuffs then add("w_joggers", { main = "bottom", trim = "bottom*0.8" })
	elseif d.seams then
		add("w_jeans", { main = "bottom", trim = "#c79a5c" })
		if not d.rips and o.low then add("w_turnup", { trim = "bottom*1.5", second = "#c79a5c" }) end
	else
		add("w_trousers", P)
		if d.crease then add("w_crease", { main = "bottom" }) end
	end
	if d.stripes then add("w_leg_stripe", { trim = "trim" }) end
	if d.rips then add("w_rips", { second = "skin" }) end
	if d.laces then add("w_laces", { leather = "hide" }) end
	-- (not under a coat: its tails hang there)
	if (d.straps or d.holster) and not o.tails then add("w_thigh_strap", { leather = "leather", metal = METAL }) end
	if d.kneepads then add("w_kneepads", { leather = "ink", metal = "iron" }) end
	if d.robe and not o.robed then
		add("w_robe_" .. (if d.robe == "ankle" then "long" else d.robe), { main = "bottom", trim = "trim" })
	end
	if d.plates then add("a_greave_plate", { main = "armor~m", trim = "trim~m" }) end
	if d.tassets or d.cuisses then add("a_tasset_plate", { main = "armor~m", trim = "trim~m" }) end
	if d.mail then add("w_robe_knee", { main = "iron", trim = "leather" }) end
	return out
end

-- (shoes a trouser hem shows over: jeans are rolled above them)
GarbSets.LOW = { sneakers = true, runners = true, dress = true, loafers = true, sandals = true, geta = true }
local SHOE: { [string]: any } = {
	sneakers = { { "w_sneaker", { main = "white", second = "white", trim = "trim" } } },
	hightops = { { "w_sneaker", { main = "ink", second = "white", trim = "trim" } }, { "w_hightop", { main = "ink", trim = "trim", second = "white" } } },
	runners = { { "w_runner", { main = "bottom*1.25", second = "white", trim = "trim" } } },
	dress = { { "w_dress", { main = "#2a2424", dark = "sole" } } },
	loafers = { { "w_loafer", { main = "leather", dark = "sole", metal = "gold~m" } } },
	sandals = { { "w_sandal", { main = "hide", leather = "leather" } } },
	geta = { { "w_geta", { main = "#a87a4c", second = "white", trim = "trim" } } },
	boots = { { "w_boot", { main = "#4a3f3a", trim = "hide", leather = "leather", metal = METAL, dark = "sole" } }, { "w_work_boot", { main = "#5a4c44", trim = "#5a4c44" } } },
	knee_boots = { { "w_boot_knee", { main = "#52423a", trim = "trim", leather = "leather", metal = METAL, dark = "sole" } } },
	tabi = { { "w_tabi", { main = "bottom", trim = "#8d8478", dark = "sole" } } },
	curled = { { "w_curled", { main = "top*0.9", trim = "trim" } } },
	sabatons = { { "a_greave_plate", { main = "armor~m", trim = "trim~m" } }, { "a_sabaton", { main = "armor*1.1~m", trim = "trim~m" } }, { "w_boot", { main = "iron", trim = "iron", leather = "iron", metal = METAL, dark = "sole" } } },
	greaves = { { "a_greave_plate", { main = "armor~m", trim = "trim~m" } }, { "w_boot", { main = "#4a3f3a", trim = "hide", leather = "leather", metal = METAL, dark = "sole" } } },
	shade_boots = { { "w_boot_knee", { main = "ink", trim = "trim", leather = "darkhide", metal = METAL, dark = "sole" } }, { "a_greave_leather", { main = "ink", trim = "trim", leather = "darkhide" } } },
	ranger_boots = { { "w_boot_knee", { main = "leather", trim = "hide", leather = "darkhide", metal = METAL, dark = "sole" } }, { "w_boot_fur", { main = "fur" } } },
	war_boots = { { "a_greave_plate", { main = "armor~m", trim = "trim~m" } }, { "w_boot", { main = "coal", trim = "coal", leather = "leather", metal = METAL, dark = "sole" } }, { "a_leg_rune", { glow = "trim~g" } } },
}
function GarbSets.shoes(id: string): { any }
	return S.SHOES[id] or SHOE[id] or SHOE.boots
end

local GLOVE: { [string]: any } = {
	none = {},
	gloves = { { "w_glove", { main = "ink", trim = "ink" } } },
	leather = { { "w_glove", { main = "leather", trim = "darkhide" } }, { "w_glove_strap", { main = "darkhide", metal = "brass~m" } } },
	fingerless = { { "w_glove_half", { main = "ink", trim = "coal", metal = "iron" } } },
	work = { { "w_glove", { main = "#c4a468", trim = "leather" } }, { "w_glove_work", { main = "#c4a468", leather = "leather" } } },
	silk = { { "w_glove", { main = "white", trim = "#c8c8d0" } }, { "w_glove_lace", { main = "white", trim = "trim", metal = "gold~m" } } },
	medical = { { "w_glove", { main = "#bcd8ec", trim = "#9cc0dc" } }, { "w_glove_roll", { main = "#bcd8ec" } } },
	wraps = { { "w_wraps_arm", { main = "#e4dcc8" } } },
	long = { { "w_glove_long", { main = "ink", trim = "trim" } } },
	mage = { { "w_glove", { main = "top*0.7", trim = "trim" } }, { "a_bracer_rune", { main = "top*0.9", trim = "trim~m", glow = "trim~g" } } },
	bracers = { { "a_bracer_leather", { main = "leather", trim = "hide", leather = "darkhide" } } },
	gauntlets = { { "a_gauntlet", { main = "armor~m", trim = "trim~m" } } },
	claws = { { "a_claws", { main = "coal~m", trim = "silver~m" } } },
	rune_gauntlets = { { "a_gauntlet", { main = "armor~m", trim = "trim~m" } }, { "a_bracer_rune", { main = "armor~m", trim = "trim~m", glow = "trim~g" } } },
	shade_claws = { { "a_claws", { main = "#2c2838~m", trim = "trim~m" } }, { "w_claw_edge", { main = "#2c2838~m", glow = "trim~g" } } },
	ward_gloves = { { "w_glove", { main = "white", trim = "gold" } }, { "a_bracer_rune", { main = "white", trim = "gold~m", glow = "trim~g" } }, { "w_glove_ward", { glow = "trim~g" } } },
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
-- each class line's fur ("fur" in a recipe): its own beast's, so no two lines share a ruff
GarbSets.FUR = {
	fighter = { "#4a3630", "#565761", "#6f7480" }, mage = { "#aeb8cc", "#b9793f", "#e2ddd0" }, assassin = { "#2f2c37", "#8d3f2a", "#454b55" },
	tanker = { "#d3c19d", "#868a94", "#8f5432" }, ranger = { "#86663f", "#bd9c72", "#525b67" }, healer = { "#ebe2d0", "#dfe6e4", "#d9b08c" },
}
local LINE_PAINT = {
	main = "top", trim = "trim", armor = "armor", metal = "gold~m", leather = "leather", glow = "trim~g", fur = "fur",
	bone = "#e4d9bf", wood = "#8a5a36", paper = "paper", dark = "ink", white = "white",
}

-- over: the names of the pieces the top itself brings (its own sash, obi or belt stays the only one)
function GarbSets.armor(d: any, over: { [string]: boolean }?): { any }?
	local on: { [string]: boolean } = over or {}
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
	elseif c == "carrier" then
		-- (a Hunter in modern gear: cloth over hard plates, so no shine; the Agent's is cut slim)
		add(if d.cls == "assassin" then "a_carrier_slim" else "a_carrier", { main = metal, second = metal .. "*0.72", trim = "trim", leather = "ink", dark = "ink", metal = METAL, glow = "trim~g" })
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
	if f.fur then add("w_collar_fur", { main = "fur" }) end
	if f.mantle then
		add("w_mantle", { main = "top*0.85", trim = "trim" })
		if not f.shoulders then add("w_mantle_arm", { main = "top*0.85", trim = "trim" }) end
	end
	if f.tassets then add("a_tasset_" .. f.tassets, if f.tassets == "leather" then L else P) end
	if f.greaves then add("a_greave_" .. f.greaves, if f.greaves == "leather" then L else P) end
	if f.knees then add("a_knee", { main = "armor", trim = "armor*1.4", leather = "leather" }) end
	if f.bracers == "wrap" then add("w_wraps_arm", { main = "#b8ab94" })
	elseif f.bracers then add("a_bracer_" .. f.bracers, if f.bracers == "leather" then L else P) end
	if f.elbows and f.shoulders ~= "layered" and f.shoulders ~= "winged" then add("a_elbow", { main = m, trim = P.trim, leather = "leather" }) end
	-- (cloth worn over the armour is in the back's colour)
	local girt = on.w_sash or on.w_obi or on.w_sash_tail
	if f.belt == "obi" and not on.w_obi then
		if on.w_sash then else add("w_obi", { main = "back" }) add("w_obi_end", { main = "back", trim = "trim" }) end
	elseif f.belt == "sash" and not girt then
		add("w_sash", { main = "back", trim = "trim~m" })
		add("w_sash_tail", { main = "back", trim = "trim" })
	elseif f.belt == "rope" and not on.w_rope then
		add("w_rope", { main = "#c8b184" })
	end
	if f.sash and not girt and f.belt ~= "sash" then
		if f.belt == nil or f.belt == "obi" then
			if f.belt == nil then add("w_sash", { main = "back", trim = "trim~m" }) end
			add("w_sash_tail", { main = "back", trim = "trim" })
		else
			add("w_sash_tail", { main = "back", trim = "trim" }) -- (its ends hang from under the belt)
		end
	end
	if f.tabard and not on.w_tabard then add("w_tabard", { main = "back", trim = P.trim }, { side = nil }) end
	if f.armband and not on.w_armband then add("w_armband", { main = "back", trim = "white" }, { side = "L" }) end
	if f.holster and not on.w_thigh_strap then add("w_thigh_strap", { leather = "ink", metal = METAL }, { side = "R" }) end
	if f.belt == "plain" or f.belt == "pouches" or f.belt == "book" then add("w_belt", { leather = "leather", metal = METAL }) end
	if f.belt == "pouches" then add("w_belt_pouches", { leather = "leather", metal = METAL }) end
	if f.belt == "book" then add("a_book", { main = "trim*0.7", metal = "paper", leather = "darkhide", trim = "gold~m" }) end
	if f.belt == "ornate" then add("a_belt_ornate", { leather = "darkhide", trim = "trim~m", metal = "trim~g" }) end
	if f.straps == 1 then add("w_strap1", { leather = "leather", metal = METAL }) elseif f.straps then add("w_straps", { leather = "darkhide", metal = METAL }) end
	if f.knives then add("w_knives", { leather = "darkhide", metal = "silver~m" }) end
	local n = f.runes or 0
	if n >= 1 and f.shoulders and f.shoulders ~= "round" and f.shoulders ~= "leather" then add("a_sh_rune", { glow = "trim~g" }, { side = if f.one then "L" else nil }) end
	if n >= 2 and c and c ~= "breast" and c ~= "carrier" and c ~= "lamellar" then add("a_plate_rune", { glow = "trim~g" }) end
	if n >= (if f.shoulders == nil or f.shoulders == "round" then 1 else 2) and (not c or c == "breast") then add("a_rune_chest", { glow = "trim~g" }) end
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

-- THE VAULT SETS (Games/BitLeveling/Gear: "vault_mantle1".."vault_shell6", out of the Gates' own crystals):
-- six makes, E to S, each a coat you fight in (the mantle) and a plate (the carapace). Each make has its
-- colours, and a richer cut than the one before it
do
	local VAULT = {
		{ main = "#5a3026", deep = "#34211d", trim = "#e0703a", metal = "#8c6a58~m", glow = "#ff8a3c~g" }, -- Cinder
		{ main = "#34507c", deep = "#22334f", trim = "#c4dcf6", metal = "#c8d4e4~m", glow = "#a8dcff~g" }, -- Moonwell
		{ main = "#33553d", deep = "#243629", trim = "#b28f52", metal = "#76807a~m", glow = "#9be86a~g" }, -- Ironpine
		{ main = "#1f5f6c", deep = "#17404c", trim = "#a7f0ea", metal = "#9fc4cc~m", glow = "#6ff2ff~g" }, -- Stormglass
		{ main = "#8c2027", deep = "#4c161d", trim = "#e8b850", metal = "#e8b850~m", glow = "#ffb04a~g" }, -- Ember Court
		{ main = "#2a2138", deep = "#17121f", trim = "#d2ab55", metal = "#d2ab55~m", glow = "#b578ff~g" }, -- Eclipse
	}
	for n, c in VAULT do
		local cloth = { main = c.main, trim = c.trim, metal = c.metal, fur = "#cfc4ae" }
		local under = { main = c.deep, trim = c.trim }
		local shirt = { "w_shirt", { main = c.deep } }
		local over = { "w_mantle", { main = c.deep, trim = c.trim } }
		local overArm = { "w_mantle_arm", { main = c.deep, trim = c.trim } }
		local belt = { "w_belt", { leather = "darkhide", metal = c.metal } }
		local rich = { "a_belt_ornate", { leather = "darkhide", trim = c.metal, metal = c.glow } }
		local plate = { main = c.main .. "~m", trim = c.trim .. "~m", metal = c.metal, second = c.deep .. "~m", leather = "darkhide" }
		local hide = { main = c.main, trim = c.trim, metal = c.metal, leather = "darkhide" }
		local lit = { glow = c.glow }
		GarbSets.WORN_ARMOR["vault_mantle" .. n] = { top = true, pieces = ({
			{ shirt, { "w_wrap", cloth }, { "w_sleeve_rolled", cloth }, over, overArm, belt, { "w_tails_knee", cloth } },
			{ shirt, { "w_coat", cloth }, { "w_collar_stand", cloth }, { "w_sleeve_bell", cloth }, { "w_sleeve_under", under }, over, overArm, { "w_sash", { main = c.trim, trim = c.metal } }, { "w_tails_knee", cloth } },
			{ shirt, { "w_coat", cloth }, { "w_sleeve_long", cloth }, over, overArm, { "w_collar_fur", { main = "#b9ab90" } }, { "a_bracer_leather", hide }, { "w_straps", { leather = "darkhide", metal = c.metal } }, belt, { "w_belt_pouches", { leather = "leather", metal = c.metal } }, { "w_tails_ankle", cloth } },
			{ shirt, { "w_coat", cloth }, { "w_lapels", under }, { "w_collar_high", cloth }, { "w_sleeve_wide", cloth }, { "w_sleeve_under", under }, { "a_sh_layered", plate }, { "a_sh_rune", lit }, { "a_rune_chest", lit }, rich, { "w_robe_split", cloth }, { "w_robe_rune", lit } },
			{ shirt, { "w_coat", cloth }, { "w_buttons2", { main = c.main, trim = c.trim, metal = c.metal } }, { "w_collar_flare", cloth }, { "w_sleeve_long", cloth }, { "a_sh_winged", plate }, { "a_bracer_rune", { main = c.deep .. "~m", trim = c.metal, glow = c.glow } }, rich, { "w_tabard", under }, { "w_robe_split", cloth }, { "w_cape_half", { main = c.deep, trim = c.trim } } },
			{ shirt, { "w_coat", cloth }, { "w_lapels", under }, { "w_collar_flare", cloth }, { "w_sleeve_bell", cloth }, { "w_sleeve_under", under }, { "s_night_sh", { armor = "#3a3050~m", trim = c.metal, main = c.main, glow = c.glow } }, { "a_core", lit }, rich, { "w_robe_floor", cloth }, { "w_robe_rune", lit }, { "s_moon_back", { armor = "#3a3050~m", trim = c.metal, metal = c.metal, glow = c.glow } } },
		} :: any)[n] }
		GarbSets.WORN_ARMOR["vault_shell" .. n] = { pieces = ({
			{ { "a_leather", hide }, { "a_sh_leather", hide }, { "a_bracer_leather", hide }, belt, { "a_knee", hide } },
			{ { "a_scale", plate }, { "a_sh_round", plate }, { "a_gorget", plate }, { "a_bracer_leather", hide }, belt, { "a_tasset_leather", hide }, { "a_greave_leather", hide } },
			{ { "a_brigandine", plate }, { "a_gorget", plate }, { "a_sh_plate", plate }, { "w_collar_fur", { main = "#b9ab90" } }, { "a_bracer_plate", plate }, belt, { "a_tasset_leather", hide }, { "a_greave_plate", plate } },
			{ { "a_muscle", plate }, { "a_plate_rune", lit }, { "a_gorget", plate }, { "a_sh_layered", plate }, { "a_sh_rune", lit }, { "a_bracer_rune", { main = c.main .. "~m", trim = c.trim .. "~m", glow = c.glow } }, rich, { "a_tasset_plate", plate }, { "a_greave_plate", plate } },
			{ { "a_ornate", plate }, { "a_gorget", plate }, { "a_sh_winged", plate }, { "a_sh_rune", lit }, { "a_gauntlet", plate }, rich, { "a_tasset_plate", plate }, { "a_greave_plate", plate }, { "a_leg_rune", lit }, { "w_cape_half", { main = c.deep, trim = c.trim } } },
			{ { "a_plate", plate }, { "a_core", lit }, { "a_gorget", plate }, { "s_eclipse_sh2", { armor = "#3a3050~m", glow = c.glow }, side = "R" }, { "s_eclipse_sh", { armor = "#3a3050~m", dark = c.deep, glow = c.glow }, side = "L" }, { "a_gauntlet", plate }, { "a_bracer_rune", { main = c.main .. "~m", trim = c.metal, glow = c.glow } }, rich, { "a_tasset_plate", plate }, { "a_greave_plate", plate }, { "a_leg_rune", lit }, { "w_cape_long", { main = c.deep, trim = c.trim } } },
		} :: any)[n] }
	end
end

-- THE BOOTS EQUIPPED ON THE GEAR PAGE (Hunter/Wearables, slot "feet"): the pair of Looks.SHOES each
-- is worn as, in the place of the look's own
GarbSets.WORN_BOOTS = {
	wr_warbringer_s_greaves = "greaves", wr_archmage_s_soft_boots = "ione_boots", wr_nightrunner_s_soft_soles = "tabi", wr_marshal_s_sabatons = "sabatons",
	wr_skyhunter_s_trail_boots = "ranger_boots", wr_dawnmender_s_sandals = "sandals", wr_gate_runner_s_sprint_shoes = "runners", wr_crew_steel_toe_boots = "boots",
	wr_stormchaser_s_road_boots = "knee_boots", wr_boots_of_seven_bridges = "rook_boots",
	wr_rookie_trail_boots = "boots", wr_courier_runners = "hightops", wr_ironshod_boots = "tor_greaves", wr_softstep_shoes = "shade_boots", wr_windwalker_boots = "redline_boots",
	wr_scholar_slippers = "curled", wr_stormstride_greaves = "war_boots", wr_pilgrim_sandals = "sandals", wr_skybridge_boots = "sable_boots",
}

-- WHAT'S WORN (Hunter/Accessories): the piece for each kind at each spot. In its paints "main" is
-- the accessory's own colour and "gem" its glow (Hunter/R6Rig accessoryOn fills them in)
local NECK = { amulet = "links", fang = "cord", talisman = "cord", holy = "links", token = "cord", coin = "links", key = "links", crystal = "links", locket = "links" }
local JEWEL: { [string]: { [string]: string } } = {
	chest = { brooch = "brooch", badge = "badge", ribbon = "ribbon", leaf = "leaf", sun = "sun", medal = "medal", guild = "crest" },
	wrist = { bracer = "bracer", bracelet = "bracelet", beads = "beads", wrap = "wrap", vambrace = "vambrace" },
	hand = { ring = "ring", signet = "signet" },
	waist = { belt = "belt", knives = "knives", sash = "sash", chain = "waistchain" },
	hip = { pouch = "pouch", charm = "charm", tassel = "tassel", book = "book", quiver = "quiver", vial = "vial", censer = "censer", licence = "licence", dagger = "dagger", lantern = "lantern" },
	face = { domino = "domino", goggles = "goggles", visor = "visor" },
	float = { crystal = "f_crystal", orbs = "f_orbs", rune = "f_rune", blades = "f_blades", feather = "f_feather", orb = "f_orb" },
}
local BODY_GEAR = { pads = true, band = true, rig = true, thigh = true, aura = true }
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
		if kind == "bastion" then return { "j_bastion" } end
		if kind == "fur" then return { "j_fur" } end
		if kind == "mantle" or kind == "veil" then return { "w_mantle", "w_mantle_arm" } end
		if kind == "stole" then return { "w_stole", "w_stole_end" } end
		return nil
	elseif spot == "head" then
		return { if kind == "diadem" then "h_ornate" elseif kind == "laurel" then "h_leaves" elseif kind == "hairpin" then "h_hairpin" elseif kind == "halo" then "h_halo" else "h_circlet" }
	elseif spot == "ear" then
		return { if kind == "stud" or kind == "hoop" or kind == "cuff" or kind == "feather" then "h_ear_" .. kind else "h_ear_drop" }
	end
	if BODY_GEAR[spot] then
		return { "b_" .. kind } -- (body gear: Hunter/BodyGear names its model)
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
	cowl = { { "h_cowl", HP } },
	peaked_hood = { { "h_peak", HP }, { "h_hood_drape", HP } },
	shade_hood = { { "h_hood", HP }, { "h_hood_drape", HP }, { "h_mask", { main = "ink", trim = "trim" } } },
	feather_hood = { { "h_hood", HP }, { "h_hood_drape", HP }, { "h_feather", { main = "white", trim = "trim", metal = "gold~m" } } },
	assassin_wrap = { { "h_hood", HP }, { "h_mask", { main = "top*0.6", trim = "trim" } } },
	officer_cap = { { "h_cap", { main = "navy", trim = "ink", dark = "ink", metal = "gold~m" } } },
	hardhat = { { "h_hard", { main = "#f0c428", dark = "ink", glow = "#fff4c0~g" } } },
	bucket_hat = { { "h_bucket", { main = "top", trim = "trim" } } },
	fur_hat = { { "h_fur", { main = "back", trim = "fur" } } },
	feather_cap = { { "h_tricorn", { main = "top", trim = "trim" } }, { "h_feather", { main = "white", trim = "trim", metal = "gold~m" } } },
}
-- worn over the hair (LID: a hat with a brim, over the short cut for under hats: GarbSets.hatCut)
local GOLD_M, SILVER_M = "gold~m", "silver~m"
local OVER: { [string]: any } = {
	bandana = { { "h_bandana", { main = "trim*0.9", trim = "white" } } },
	beret = { { "h_beret", { main = "top", trim = "top*0.6", metal = GOLD_M } } },
	gat = { { "h_gat", { main = "#23232b", trim = "ink", metal = "#e0b45a" } } },
	sedge_hat = { { "h_sedge", { main = "#cdb079", trim = "#a07f4a", leather = "leather" } } },
	mage_hat = { { "h_witch", { main = "top*0.92", trim = "trim", leather = "leather", metal = GOLD_M } } },
	pointed_hat = { { "h_pointed", { main = "top", trim = "trim", glow = "trim~g", metal = GOLD_M } } },
	mitre = { { "h_mitre", { main = "white", trim = GOLD_M } } },
	healer_veil = { { "h_veil", { main = "white", trim = GOLD_M, glow = "trim~g" } } },
	circlet = { { "h_circlet", { metal = SILVER_M, glow = "trim~g" } } },
	tiara = { { "h_tiara", { metal = SILVER_M, glow = "trim~g" } } },
	ornate_circlet = { { "h_ornate", { metal = GOLD_M, glow = "trim~g" } } },
	leaf_circlet = { { "h_leaves", { main = "#5f9a4a", trim = "#7fbf5a", metal = GOLD_M, glow = "#ffe08a~g" } } },
	crown = { { "h_king", { metal = GOLD_M, trim = "white", glow = "#e2405a~g" } } },
	spectral_crown = { { "h_spectral", { metal = SILVER_M, glow = "trim~g" } } },
	star_crown = { { "h_starcrown", { metal = "#33406e~m", glow = "trim~g" } } },
	war_crown = { { "h_warcrown", { main = "#d9cdb4", metal = "iron~m", glow = "trim~g" } } },
	dawn_crown = { { "h_dawncrown", { metal = GOLD_M, glow = "#ffe7a0~g" } } },
	halo = { { "h_halo", { metal = GOLD_M, glow = "#fff0c0~g" } } },
	horns = { { "h_demonhorns", { main = "#3a2f36", trim = "trim*0.8" } } },
	headphones = { { "h_headphones", { main = "trim", trim = "white", dark = "ink" } } },
	hairpin = { { "h_hairpin", { metal = SILVER_M, glow = "trim~g" } } },
	ribbon = { { "h_ribbon", { main = "trim", trim = "trim*1.3" } } },
	festival_mask = { { "h_foxmask", { white = "#f4efe6", trim = "#cf3a3f", dark = "ink" } } },
	goggles = { { "h_browgoggles", { leather = "leather", metal = "brass~m", glass = "#8fd8ff" } } },
}
-- (a band or a crown: an accessory worn on the head takes its place)
GarbSets.BAND = { circlet = true, tiara = true, ornate_circlet = true, leaf_circlet = true, crown = true, spectral_crown = true, star_crown = true, war_crown = true, dawn_crown = true, halo = true, hairpin = true }
local LID = { bandana = true, beret = true, gat = true, sedge_hat = true, mage_hat = true, pointed_hat = true, mitre = true, healer_veil = true }
function GarbSets.headwear(id: string): { any }?
	return S.HEADWEAR[id] or HAT[id] or OVER[id]
end

-- on the face, the ears and round the neck (Looks.EXTRAS); at: "face" (left off under a covered
-- face), "hat" (a hat of its own: left off under another), "head" (left off under a helm)
local EXTRA: { [string]: any } = {
	glasses = { at = "face", { "h_glasses", { main = "ink", metal = "ink", glass = "#cfe2f2~c" } } },
	round_glasses = { at = "face", { "h_roundglasses", { main = GOLD_M, metal = GOLD_M, glass = "#d8e6f0~c" } } },
	shades = { at = "face", { "h_shades", { main = "ink", metal = "ink", dark = "#15161c~m" } } },
	monocle = { at = "face", { "h_monocle", { main = GOLD_M, glass = "#d8e6f0~c" } } },
	visor = { at = "face", { "j_visor", { main = "ink", gem = "trim~g", trim = "trim" } } },
	eyepatch = { at = "face", { "h_eyepatch", { main = "ink", metal = SILVER_M } } },
	mask = { at = "face", { "h_clothmask", { main = "#2b2c33" } } },
	medical = { at = "face", { "h_medmask", { white = "#dfeef4" } } },
	half_mask = { at = "face", { "h_halfmask", { main = "#33323c", trim = "trim~g", dark = "ink" } } },
	demon_mask = { at = "face", { "h_demonmask", { main = "#a8252f", trim = "#e0b45a", dark = "ink", white = "#efe6d0" } } },
	face_veil = { at = "face", { "h_faceveil", { main = "trim*0.8", metal = GOLD_M } } },
	respirator = { at = "face", { "h_respirator", { main = "#59604f", metal = "steel~m", dark = "ink", leather = "leather" } } },
	gaiter = { { "b_gaiter", { main = "top*0.7" } } },
	scarf = { { "b_scarf", { main = "trim*0.9", trim = "white" } } },
	headband = { at = "head", { "h_headband", { main = "trim", metal = "steel~m" } } },
	cap = { at = "hat", { "h_ballcap", { main = "trim*0.85", trim = "trim*0.55", metal = "white" } } },
	beanie = { at = "hat", { "h_beanie", { main = "trim*0.75", trim = "trim" } } },
	earpiece = { at = "head", { "h_comm", { dark = "ink", metal = "steel~m", glow = "trim~g" } } },
	headset = { at = "head", { "h_headphones", { main = "#2b2d35", trim = "trim", dark = "ink" } }, { "h_mic", { dark = "ink" } } },
	earrings = { at = "head", { "h_ear_stud", { main = GOLD_M, gold = GOLD_M } } },
	crystal_earring = { at = "head", { "h_ear_drop", { gem = "trim~g", gold = GOLD_M } } },
	ear_cuffs = { at = "head", { "h_ear_cuff", { main = SILVER_M, gem = "trim" } } },
	choker = { { "j_choker", { main = "ink", gem = "trim", gold = GOLD_M } } },
	necklace = { chest = true, { "j_links", { main = GOLD_M, gem = "trim~g", gold = GOLD_M } }, { "j_amulet", { main = GOLD_M, gem = "trim~g", gold = GOLD_M } } },
	bead_necklace = { chest = true, { "j_cord", { main = "#7a4a34", leather = "leather" } }, { "j_token", { main = "#a5673f", gem = GOLD_M, gold = GOLD_M } } },
	dog_tags = { chest = true, { "b_tags", { metal = SILVER_M } } },
	lanyard = { chest = true, { "b_lanyard", { main = "trim", white = "white", dark = "ink" } } },
	bandage = { at = "face", { "h_bandagecheek", { white = "#f4f0e8", main = "#e2d8c8" } } },
	nose_band = { at = "face", { "h_plaster", { main = "#e6b98c", white = "#f4e6d4" } } },
}
function GarbSets.extra(id: string, headwear: any?): ({ any }?, boolean?)
	local e = EXTRA[id]
	if not e then
		return if id == "none" then {} else nil
	end
	local hat = headwear and headwear.id ~= "none"
	if e.at and hat then
		if headwear.hidesHair and (e.at ~= "face" or headwear.coversFace) or e.at == "hat" or (e.at == "head" and LID[headwear.id] and id == "headband") then
			return {}
		end
	end
	return table.move(e, 1, #e, 1, {}), e.chest
end

-- the haircut that shows under a hat with a brim (nil: the look's own cut shows)
function GarbSets.hatCut(headwear: string?, extra: string?, kit: string?, long: boolean?): string?
	local own = headwear ~= nil and headwear ~= "none"
	if LID[headwear or ""] or (not own and (extra == "cap" or extra == "beanie")) then
		return if kit == "hair_buzz" then kit elseif long then "hair_hat_long" else "hair_hat"
	end
	return nil
end

local CAPE: { [string]: any } = {
	cape = { "w_cape" }, long_cape = { "w_cape_long" }, half_cape = { "w_cape_half" }, tattered = { "w_cape_torn" },
	hooded_cloak = { "w_cape", hood = true }, hood_cloak = { "w_cape_long", hood = true }, fur_cape = { "w_cape", fur = true },
	war_cape = { "w_cape_long", fur = true, trim = "gold" }, rune_cape = { "w_cape_rune" }, star_cloak = { "w_cape_star" },
	shade_shroud = { "w_cape_torn", hood = true }, feather_cloak = { "w_cape_torn", fur = true }, dawn_cape = { "w_cape_sun", trim = "gold" },
}
-- carried on the back
local WOODY = { main = "back", leather = "leather", metal = "steel~m", trim = "trim", glow = "trim~g", wood = "#8a5a36", dark = "ink", white = "white", paper = "paper" }
local function carry(name: string, over: any?): { any }
	local p = table.clone(WOODY)
	for k, v in over or {} do p[k] = v end
	return { { "b_" .. name, p } }
end
local CARRY: { [string]: any } = {
	pack = carry("pack"), school_bag = carry("satchelback", { metal = GOLD_M }), guitar_case = carry("guitar", { main = "back*0.8" }),
	scrolls = carry("scrolls"), crystal_crate = carry("crate", { leather = "#8a5f3a", glow = "#6fd0ff~g" }),
	banner = carry("banner", { leather = "#7a5232", metal = GOLD_M }), quiver = carry("quiver", { main = "back", trim = "trim" }),
	bow = carry("bow", { main = "#8a5a36", trim = "trim~m" }), spear = carry("spear", { main = "trim", trim = GOLD_M }),
	sheath = carry("sheath", { trim = GOLD_M }), twin_sheaths = carry("twinsheath"),
	greatsword = carry("greatsword", { main = "steel*0.6~m", trim = GOLD_M }),
	shield = carry("kite", { main = "armor~m", metal = "steel~m", trim = "trim~m" }), round_shield = carry("round", { main = "back", metal = "steel~m", trim = GOLD_M }),
	tower_shield = carry("tower", { main = "armor~m", metal = "armor*1.4~m", trim = "trim~m" }),
	staff = carry("staff", { metal = GOLD_M }), grimoire = carry("tome", { metal = GOLD_M }), lantern = carry("lantern", { metal = "brass~m", glow = "#ffd98a~g" }),
	rune_ring = carry("runering", { metal = GOLD_M }), mana_wings = carry("lightwings", { main = "trim*1.3", metal = GOLD_M }),
	shadow_wings = { { "s_night_wings", { main = "#1f1b2a", armor = "#322b42", glow = "trim~g" } } },
	long_scarf = { { "b_scarf_long", { main = "back", trim = "trim" } }, { "b_scarf", { main = "back", trim = "trim" } } },
	medic_pack = { { "b_pack", { main = "#e9eee9", trim = "back", leather = "leather", metal = "steel~m" } }, { "b_cross", { main = "#2ea068" } } },
}
-- the Monarchs' own crowns, armour and mantles (Hunter/CrownSets)
for id, m in CrownSets.rows do
	local own = "mon_" .. id
	S.HEADWEAR[own], S.ARMOR[own], S.BACK[own] = m.head, m.armor, m.back
	GarbSets.BAND[own] = not m.helm or nil
end

function GarbSets.back(id: string, headwear: string?): { any }?
	if S.BACK[id] then
		return S.BACK[id]
	end
	if CARRY[id] then
		return CARRY[id]
	end
	local c = CAPE[id]
	if not c then
		return nil
	end
	local edge = c.trim or "trim"
	local out: { any } = {
		{ c[1], { main = "back", trim = edge, glow = edge .. "~g" } },
		{ "w_cape_collar", { main = "back*0.92", metal = "gold~m" } },
	}
	if c.hood and not (headwear and string.find(headwear, "hood")) then table.insert(out, { "w_hood", { main = "back*0.94", trim = edge } }) end
	if c.fur then table.insert(out, { "w_collar_fur", { main = "fur" } }) end
	return out
end

return GarbSets
