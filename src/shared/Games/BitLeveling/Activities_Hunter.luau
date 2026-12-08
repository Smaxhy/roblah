--[[
	A HUNTER'S YEAR, OUTSIDE THE GATES (BitLeveling, ORIGINAL GAME CONTENT): sparring, gear,
	crystal trading, mentoring a rookie, interviews and endorsements, charity raids, teaching at
	the academy, and a guild's duties for its members (flag gd_member, Guilds.luau). Cards in
	Events/Act_Hunter.luau. Money in million won. [MP] is the Mana stat.

	CHAINS: a rookie of your own (mentor, then their first raid); a name in the press
	(interview, TV, an endorsement, ad shoots); charity raids, then the gala's circlet; teaching,
	then head instructor. Each ends in the Journal (JourneyQuests, arc "life").
]]
local MP = "willpower" -- the Mana stat (MP)
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
local D_UP = { "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
local C_UP = { "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

local list = {}
local function add(a)
	table.insert(list, a)
end

-- ── staying sharp ──
add({ id = "ac_spar_hall", category = "training", icon = "act.swords", name = "Spar at the hall", desc = "Hunter against Hunter. Nobody gets hurt on purpose.", minAge = 16, cooldown = 1, when = { form = HUNTERS, flags = { "licensed" } }, result = { trigger = "acx_spar", log = "You went to the practice hall." } })
add({ id = "ac_gear_upkeep", category = "training", icon = "act.wrench", name = "Gear upkeep", desc = "Sharpen, oil and re-strap your gear.", minAge = 16, cost = 1, cooldown = 1, when = { form = HUNTERS },
	result = { strength = { 0, 1 }, agility = { 0, 1 }, luck = { 0, 1 }, log = { "Your blade sang when you tested the edge.", "You re-stitched a strap that would have snapped mid-raid." } } })
add({ id = "ac_mana_retreat", category = "training", icon = "act.mana", name = "Mana retreat", desc = "A silent week at a mountain temple.", minAge = 16, cost = 2, cooldown = 2, when = { form = HUNTERS },
	result = { [MP] = { 2, 4 }, intelligence = { 0, 1 }, log = "A week of silence, and your mana ran deeper than before." } })
add({ id = "ac_mana_clinic", category = "health", icon = "act.scan", name = "Mana clinic check", desc = "Scans for strain on your mana channels.", minAge = 16, cost = 2, cooldown = 2, when = { form = HUNTERS },
	result = { vitality = { 4, 8 }, [MP] = { 1, 2 }, log = "The scan was clean, and the doctor gave you a sticker anyway." } })

-- ── the Hunter's trade ──
add({ id = "ac_crystal_trade", category = "hunter", icon = "act.crystal", name = "Trade crystals", desc = "Sell your crystals the smart way.", minAge = 18, cooldown = 1, when = { form = HUNTERS, flags = { "licensed" } }, result = { trigger = "acx_crystals", log = "You took your crystals to market." } })
add({ id = "ac_gate_survey", category = "hunter", icon = "act.map", name = "Survey a cleared Gate site", desc = "Check a closed site for leftover mana.", minAge = 18, cooldown = 1, when = { form = HUNTERS, flags = { "licensed" } },
	result = { intelligence = { 1, 2 }, money = { 1, 2 }, codex = { "lx_gates_closing" }, log = "The site was quiet, and your report was the shortest of the year." } })
add({ id = "ac_escort", category = "hunter", icon = "act.shield", name = "Guard a research team", desc = "Keep scientists safe near an open Gate.", minAge = 18, cooldown = 1, when = { form = HUNTERS, flags = { "licensed" } },
	result = { money = { 2, 5 }, vitality = { -3, 0 }, intelligence = { 0, 1 }, log = { "A goblin wandered out, and you sent it back fast.", "The scientists measured everything, including you." } } })
add({ id = "ac_mentor_rookie", category = "hunter", icon = "act.whistle", name = "Mentor a rookie", desc = "A new E-rank needs someone to show them.", minAge = 21, cooldown = 1, when = { form = D_UP, flags = { "licensed" } }, result = { trigger = "acx_mentor", log = "A rookie asked for your help." } })
add({ id = "ac_rookie_raid", category = "hunter", icon = "act.gate", name = "Your rookie's first raid", desc = "Take your rookie into a small Gate.", minAge = 21, cooldown = 1, when = { form = HUNTERS, flags = { "ac_mentoring" }, notFlags = { "ac_mentor_done" } }, result = { trigger = "acx_rookie_raid", log = "You took your rookie to a Gate." } })
add({ id = "ac_charity_raid", category = "hunter", icon = "act.ribbon", name = "Charity raid", desc = "Clear a Gate and give the crystals away.", minAge = 18, cooldown = 2, when = { form = HUNTERS, flags = { "licensed" } }, result = { trigger = "acx_charity", log = "You signed up for a charity raid." } })
add({ id = "ac_charity_gala", category = "hunter", icon = "act.trophy", name = "Charity gala", desc = "The shelters want to thank you.", minAge = 18, cooldown = 1, when = { flags = { "ac_charity" }, notFlags = { "ac_charity_done" } }, result = { trigger = "acx_gala", log = "The shelters invited you to their gala." } })
add({ id = "ac_teach_academy", category = "hunter", icon = "act.chalk", name = "Teach at the academy", desc = "Show cadets how Hunters stay alive.", minAge = 28, cooldown = 1, when = { form = C_UP, flags = { "licensed" } },
	result = { money = { 3, 6 }, intelligence = { 0, 1 }, charisma = { 1, 2 }, setFlags = { "ac_teaching" }, log = { "Your cadets finally held a formation for a whole minute.", "A cadet asked a question you couldn't answer, and you loved it." } } })
add({ id = "ac_head_instructor", category = "hunter", icon = "act.trophy", name = "Apply for head instructor", desc = "Lead the academy's field training.", minAge = 34, cooldown = 1, when = { form = C_UP, flags = { "ac_teaching" }, notFlags = { "ac_instructor" } }, result = { trigger = "acx_instructor", log = "You applied to lead field training." } })
add({ id = "ac_hunter_talk", category = "hunter", icon = "act.chalk", name = "Speak at a school", desc = "Tell kids what a Hunter's life is really like.", minAge = 40, cooldown = 2, when = { flags = { "licensed" } },
	result = { charisma = { 1, 2 }, money = { 1, 2 }, log = "A kid asked if you were scared, and you said yes, every time." } })

-- ── a name in the news ──
add({ id = "ac_interview", category = "hunter", icon = "act.mic", name = "Give an interview", desc = "A reporter wants your view on the raids.", minAge = 18, cooldown = 1, when = { form = C_UP, flags = { "licensed" } }, result = { trigger = "acx_interview", log = "A reporter came to talk to you." } })
add({ id = "ac_tv_show", category = "hunter", icon = "act.tv", name = "Guest on a TV show", desc = "Bright lights and a chatty host.", minAge = 18, cooldown = 2, when = { form = HUNTERS, flags = { "ac_media" } }, result = { trigger = "acx_tvshow", log = "A TV show booked you as a guest." } })
add({ id = "ac_fan_meet", category = "social", icon = "act.pen", name = "Hold a fan meeting", desc = "Sign autographs for young fans.", minAge = 18, cooldown = 2, when = { form = HUNTERS, flags = { "ac_media" } },
	result = { charisma = { 1, 3 }, log = { "A kid showed you a drawing of you with six arms.", "You signed two hundred cards, and one forehead." } } })
add({ id = "ac_endorse_sign", category = "work", icon = "act.star", name = "Sign an endorsement", desc = "A brand wants your face on its ads.", minAge = 18, cooldown = 1, when = { flags = { "ac_endorse_offer" }, notFlags = { "ac_endorse" } }, result = { trigger = "acx_endorse", log = "A brand sent you a contract." } })
add({ id = "ac_endorse_shoot", category = "work", icon = "act.star", name = "Ad shoot", desc = "Smile, pose, hold the product. Again.", minAge = 18, cooldown = 1, when = { flags = { "ac_endorse" } },
	result = { money = { 4, 10 }, charisma = { 0, 1 }, log = { "You smiled at a sports drink for nine hours.", "Your face went up on a bus, and your mother rode it twice." } } })

-- ── a guild's duties (members: Guilds.luau sets gd_member) ──
add({ id = "ac_guild_patrol", category = "guild", icon = "act.patrol", name = "Guild patrol shift", desc = "Walk the guild's district, watching for Gates.", minAge = 17, cooldown = 1, when = { flags = { "gd_member" } },
	result = { agility = { 1, 2 }, strength = { 0, 1 }, money = { 1, 2 }, log = { "A quiet patrol, a hot snack, and a long walk home.", "You spotted a Gate forming and called it in first." } } })
add({ id = "ac_guild_recruits", category = "guild", icon = "act.whistle", name = "Train guild recruits", desc = "Run drills for the newest members.", minAge = 20, cooldown = 1, when = { flags = { "gd_member" }, form = D_UP },
	result = { charisma = { 1, 2 }, strength = { 0, 1 }, log = "The recruits groaned through your drills and thanked you later." } })
add({ id = "ac_guild_plan", category = "guild", icon = "act.map", name = "Raid planning meeting", desc = "Maps, routes and one loud officer.", minAge = 17, cooldown = 1, when = { flags = { "gd_member" } }, result = { trigger = "acx_guild_plan", log = "You sat in on a raid planning meeting." } })
add({ id = "ac_guild_openday", category = "guild", icon = "act.flag", name = "Guild open day", desc = "Show the public around the guild hall.", minAge = 17, cooldown = 2, when = { flags = { "gd_member" } }, result = { trigger = "acx_openday", log = "The guild opened its doors to the public." } })
add({ id = "ac_guild_dinner", category = "guild", icon = "act.bowl", name = "Guild team dinner", desc = "Barbecue with your strike team.", minAge = 17, cost = 1, cooldown = 1, when = { flags = { "gd_member" } },
	result = { charisma = { 1, 2 }, meet = { text = "a guildmate at a team dinner", hunter = true, rank = "near" }, log = "The strike team argued about the best raid ever until closing." } })
add({ id = "ac_own_books", category = "guild", icon = "act.ledger", name = "Balance the guild books", desc = "Your guild, your money, your problem.", minAge = 18, cooldown = 1, when = { flags = { "sgg_own" } },
	result = { intelligence = { 1, 2 }, money = { 1, 3 }, log = "You found two million won the guild had forgotten it had." } })

return list
