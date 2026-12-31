--[[
	PERSON LOOKS (pure data): the hand-set touches for the people who matter most. Everyone named
	(Roster.luau, the saga's cast, the guilds' masters and officers, every generated rival and
	party Hunter) already looks like nobody else: Hunter/Looks.forPerson derives a face, a
	haircut and its colour, skin, build, the outfit's colours and one signature piece from the
	person's id, over their preset. An entry here sets some of that by hand instead.

	Keyed by person id, the same id Looks.forPerson takes (Engine/Party.lookOf sends it):
		a roster person          their roster id ("npc_dasol_yeo")
		a guild's own people     "guild:<guild id>:<full name>" (Games/BitLeveling/GuildList)
	An entry:
		look   fields of a look (Looks.FIELDS ids) laid over the derived one
		piece  the signature piece: an accessory id, or "back:<id>", "extra:<id>",
		       "headwear:<id>" (a garment or something worn on the face or the head)
		also   (a few) a second piece, the same way
		salt   (rarely) a number that picks again: only if tests/people_look_check ever finds two
		       people with the same signature

	Every look here is this game's own. None is a canon character's (no long black coat with
	black hair and violet eyes, no blonde swordswoman in silver plate, no fire Mage with slicked
	hair and glasses).
]]

local PersonLooks = {}

PersonLooks.PEOPLE = {
	-- ══ SEOUL'S HUNTERS (Roster.luau) ═══════════════════════════════════════════
	npc_dasol_yeo = { look = { hair = "k_ponytail_high", hairDye = "chestnut", face = "grin", build = "athletic", extra = "nose_band" }, piece = "acc_lucky_coin" },
	npc_jaehyuk_nam = { look = { hair = "k_undercut", hairDye = "jet", face = "stern", topColor = "crimson", trim = "orange" }, piece = "acc_resonance_crystal", also = { "acc_archmage_seal" } },
	npc_yuri_bang = { look = { hair = "k_twintails", hairDye = "pink", face = "smirk", build = "slim" }, piece = "acc_crystal_hairpin" },
	npc_kanghyun_yeom = { look = { hair = "k_wolf", hairDye = "dark_brown", face = "resolute", marks = "scar_eye", build = "athletic" }, piece = "acc_war_spaulder", also = { "acc_titan_grip" } },
	npc_dahye_kwon = { look = { hair = "k_bob", hairDye = "jet", face = "calm", build = "slim" }, piece = "acc_raider_mask" },
	npc_okja_bong = { look = { hair = 451220849, hairDye = "silver", face = "soft", build = "broad" }, piece = "acc_wisp_lantern" },
	npc_yena_seok = { look = { hair = "k_side_swept", hairDye = "white", face = "smirk", eyes = "blue" }, piece = "acc_star_hairpin" },
	npc_taemin_jang = { look = { hair = "k_mohawk", hairDye = "red", face = "fierce", marks = "claw", build = "broad" }, piece = "acc_gold_chain" },
	npc_hayun_kang = { look = { hair = "k_hime", hairDye = "jet", face = "focused" }, piece = "acc_valour_medal", also = { "acc_crystal_drop" } },
	npc_bonggu_wi = { look = { hair = "k_shaggy", hairDye = "dark_brown", face = "tired", marks = "scar_cheek" }, piece = "acc_wanderer_cloak" },
	npc_beomsoo_yuk = { look = { hair = "k_buzz", hairDye = "silver", face = "smile", build = "heavy" }, piece = "acc_bastion_torc" },
	npc_sujin_ko = { look = { hair = "k_ponytail_low", hairDye = "dark_brown", face = "resolute", build = "broad" }, piece = "acc_bastion_spaulder" },
	npc_kiho_dong = { look = { hair = 13477818, hairDye = "jet", face = "grin", build = "heavy", skin = "tan" }, piece = "acc_commander_cape" },
	npc_daichi_hayashi = { look = { hair = "k_slick", hairDye = "jet", face = "smirk" }, piece = "acc_aegis_brooch" },
	npc_priya_nair = { look = { hair = "k_braid", hairDye = "jet", face = "soft", skin = "bronze" }, piece = "acc_dawn_crystal" },
	npc_misook_jo = { look = { hair = 9244089488, hairDye = "ash_blonde", face = "smile", extra = "round_glasses" }, piece = "acc_licence_pin" },
	npc_soonim_geum = { look = { hair = 451220849, hairDye = "white", face = "smile" }, piece = "extra:scarf" },
	npc_dukhwan_sa = { look = { hair = "k_buzz", hairDye = "white", face = "soft", build = "heavy" }, piece = "acc_prayer_beads" },
	npc_moonhee_yang = { look = { hair = 9174354743, hairDye = "silver", face = "smirk" }, piece = "acc_jade_ring" },
	npc_youngsik_ha = { look = { hair = 9244021842, hairDye = "silver", face = "calm", extra = "glasses" }, piece = "acc_cord_choker" },
	npc_nobuo_ishida = { look = { hair = "k_topknot", hairDye = "ash_blonde", face = "stern" }, piece = "acc_red_tassel" },
	npc_okhee_mun = { look = { hair = 7193442167, hairDye = "silver", face = "calm" }, piece = "acc_hawk_feather" },
	npc_kwangmin_sim = { look = { hair = 62234425, hairDye = "white", face = "resolute", marks = "scar_nose" }, piece = "acc_whetstone_charm" },
	npc_frank_odell = { look = { hair = 20372960, hairDye = "silver", face = "tired", skin = "light", build = "heavy" }, piece = "acc_steel_buckle" },

	-- (people from abroad: their skin and hair as they'd have them, wherever they live now)
	npc_lukas_brandt = { look = { skin = "fair", hairDye = "ash_blonde", eyes = "grey" } },
	npc_tunde_adeyemi = { look = { skin = "deep", hair = "k_afro", hairDye = "jet", eyes = "dark" } },
	npc_camille_laurent = { look = { skin = "porcelain", hairDye = "chestnut", eyes = "hazel" } },
	npc_oliver_hughes = { look = { skin = "light", hairDye = "auburn", eyes = "green" } },
	npc_matteo_conti = { look = { skin = "olive", hairDye = "dark_brown", eyes = "brown" } },
	npc_ana_lima = { look = { skin = "tan", hair = "k_long_wavy", hairDye = "dark_brown" } },
	npc_minh_tran = { look = { skin = "honey", hairDye = "jet" } },
	npc_elif_yilmaz = { look = { skin = "olive", hairDye = "dark_brown", eyes = "hazel" } },
	npc_rafael_cruz = { look = { skin = "bronze", hairDye = "jet" } },
	npc_tomas_silva = { look = { skin = "olive", hairDye = "dark_brown", eyes = "brown" } },
	npc_layla_hassan = { look = { skin = "tan", hairDye = "dark_brown", eyes = "amber" } },
	npc_sebastian_ward = { look = { skin = "fair", hairDye = "blonde", eyes = "blue", marks = "freckles" } },
	npc_aleksandra_nowak = { look = { skin = "porcelain", hairDye = "auburn", eyes = "grey" } },
	npc_ingrid_dahl = { look = { skin = "porcelain", hair = "k_long_straight", hairDye = "ash_blonde", eyes = "blue", face = "calm" }, piece = "acc_frostglass_pendant" },
	npc_dwayne_carter = { look = { skin = "umber", hair = 7193405096, hairDye = "jet", build = "athletic" } },
	npc_marisol_vega = { look = { skin = "warm", hairDye = "dark_brown", hair = "k_braid" } },
	npc_dante_morales = { look = { skin = "honey", hairDye = "jet" } },

	-- ══ THE NIGHT CARNIVAL'S SIX (Games/BitLeveling/CarnivalPeople.luau) ══════════════
	-- (silver curls, blue work clothes, the clock key on its cord)
	npc_cv_iva = { look = { figure = "feminine", beard = "none", hair = "k_curly_bob", hairDye = "silver", face = "calm", build = "regular", skin = "light", topColor = "denim", trim = "gold", headwear = "none" }, piece = "acc_gate_key" },
	-- (round glasses; the green arm of them is a pencil)
	npc_cv_kit = { look = { figure = "masculine", beard = "none", hair = "k_messy", hairDye = "chestnut", face = "curious", build = "slim", skin = "warm", extra = "round_glasses", topColor = "sand", trim = "forest" }, piece = "acc_windleaf" },
	-- (broad, a ginger moustache, the whistle on its cord)
	npc_cv_moss = { look = { figure = "masculine", beard = "moustache", hair = "k_crew", hairDye = "ginger", face = "smile", build = "heavy", skin = "fair", topColor = "teal", trim = "gold", marks = "none" }, piece = "extra:lanyard" },
	-- (a shaved head, white thread down the sleeves)
	npc_cv_sen = { look = { figure = "feminine", beard = "none", hair = "k_buzz", hairDye = "jet", face = "resolute", build = "athletic", skin = "umber", topColor = "charcoal", trim = "white", headwear = "none" }, piece = "acc_mender_ribbon" },
	-- (dark freckles, a scarf of scraps)
	npc_cv_pell = { look = { figure = "masculine", beard = "none", hair = "k_shaggy", hairDye = "dark_brown", face = "smirk", build = "slim", skin = "tan", marks = "freckles", topColor = "plum", trim = "teal", headwear = "none" }, piece = "extra:scarf" },
	-- (thin gold frames, ink on her thumb)
	npc_cv_ona = { look = { figure = "feminine", beard = "none", hair = "k_bun_low", hairDye = "dark_brown", face = "soft", build = "slim", skin = "honey", extra = "glasses", topColor = "cream", trim = "gold" }, piece = "acc_ink_bracelet" },

	-- ══ THE SHATTERED SKY'S SIX (Games/BitLeveling/SkyStoryPeople.luau) ══════════════
	-- (your age, quick, a yellow band and a green one)
	npc_sy_kessa = { look = { figure = "feminine", beard = "none", hair = "k_braid", hairDye = "ginger", face = "smile", build = "slim", skin = "warm", marks = "freckles", topColor = "forest", trim = "gold", headwear = "none" }, piece = "acc_windleaf" },
	-- (white hair and brows, a rope belt)
	npc_sy_varo = { look = { figure = "masculine", beard = "full", hair = "k_crew", hairDye = "silver", face = "calm", build = "regular", skin = "tan", topColor = "navy", trim = "sand", headwear = "none" }, piece = "extra:lanyard" },
	-- (broad, soot on one cheek)
	npc_sy_tovan = { look = { figure = "masculine", beard = "boxed", hair = "k_buzz", hairDye = "jet", face = "stern", build = "heavy", skin = "umber", marks = "burn", topColor = "charcoal", trim = "orange", headwear = "none" }, piece = "acc_ember_bracelet" },
	-- (red braids, green work clothes)
	npc_sy_miri = { look = { figure = "feminine", beard = "none", hair = "k_braid", hairDye = "auburn", face = "soft", build = "regular", skin = "honey", topColor = "forest", trim = "cream", headwear = "none" }, piece = "acc_mender_ribbon" },
	-- (a shaved head, a blue scarf)
	npc_sy_nel = { look = { figure = "feminine", beard = "none", hair = "k_buzz", hairDye = "dark_brown", face = "calm", build = "slim", skin = "bronze", topColor = "sky", trim = "white", headwear = "none" }, piece = "extra:scarf" },
	-- (ink on both cuffs)
	npc_sy_rusk = { look = { figure = "masculine", beard = "none", hair = "k_curtain", hairDye = "ash_blonde", face = "focused", build = "slim", skin = "fair", extra = "round_glasses", topColor = "slate", trim = "cream", headwear = "none" }, piece = "acc_ink_bracelet" },

	-- ══ THE GUILD QUARTER'S MASTERS (GuildList.luau) ════════════════════════════
	["guild:skyforge:Taegyun Seok"] = { look = { hair = "k_topknot", hairDye = "dark_brown", face = "stern", build = "heavy", marks = "burn", trim = "orange" }, piece = "acc_ember_bracelet", also = { "acc_steel_torc" } },
	["guild:ironvale:Seungwoo Baek"] = { look = { hair = 9244021842, hairDye = "dark_brown", face = "stern", extra = "earpiece", topColor = "slate", trim = "silver" }, piece = "acc_steel_torc" },
	["guild:azure_tide:Jiah Pyeon"] = { look = { hair = "k_long_wavy", hairDye = "navy", face = "calm", topColor = "royal", trim = "sky" }, piece = "acc_moonstone_locket" },
	["guild:silver_lynx:Narae Gu"] = { look = { hair = "k_pixie", hairDye = "silver", face = "smirk", build = "slim" }, piece = "acc_onyx_cuff" },
	["guild:morning_star:Eunbi Ha"] = { look = { hair = "k_curtain", hairDye = "auburn", face = "soft", topColor = "ivory", trim = "gold" }, piece = "acc_dawn_diadem" },
	["guild:crimson_kite:Junseo Tak"] = { look = { hair = "k_locs", hairDye = "jet", face = "focused", topColor = "crimson" }, piece = "acc_hawk_feather" },

	-- ══ RE-PICKED (salt): two of the ~120 guilds' people drew the same look as someone else ════
	["guild:interchange:Selena Novak"] = { salt = 1 },
	["guild:kanda_works:Kaito Tamura"] = { salt = 1 },
}

return PersonLooks
