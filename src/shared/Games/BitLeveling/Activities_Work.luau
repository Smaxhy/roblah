--[[
	GROWN-UP WORK, TRAVEL AND HELPING OUT (BitLeveling, ORIGINAL GAME CONTENT): side gigs, the
	three apprenticeships (a Forge smith, an Association clerk, a guild intern), trips, and
	volunteering at shelters and break drills. Cards in Events/Act_Work.luau. Money in million
	won. [MP] is the Mana stat.

	THE APPRENTICESHIPS each run three steps (apply, work, the last test) and end with a real
	piece for the wardrobe (Hunter/Wearables' story pieces, given by result.gear), a mentor or a
	contact in the people list, and a line in the Journal (JourneyQuests, arc "life").
	THE ORANGE ARMBAND: break drills lead to the evacuation team's course.
]]
local MP = "willpower" -- the Mana stat (MP)

local list = {}
local function add(a)
	table.insert(list, a)
end

-- ── side gigs and jobs ──
add({ id = "ac_gig_editor", category = "work", icon = "act.laptop", name = "Edit raid videos", desc = "Cut Hunter footage for a video channel.", minAge = 16, maxAge = 55, cooldown = 1,
	result = { money = { 1, 3 }, intelligence = { 0, 1 }, log = { "Your edit of a goblin raid got a million views.", "You cut ten hours of footage into three exciting minutes." } } })
add({ id = "ac_gig_cleanup", category = "work", icon = "act.shovel", name = "Gate cleanup shift", desc = "Haul rubble after a raid. Hard work, good pay.", minAge = 18, maxAge = 55, cooldown = 1,
	result = { money = { 2, 4 }, strength = { 1, 2 }, vitality = { -3, -1 }, log = { "You hauled rubble until the street looked like a street again.", "You found a tiny crystal in the rubble and handed it in." } } })
add({ id = "ac_gig_translate", category = "work", icon = "act.globe", name = "Translate raid reports", desc = "Foreign Gate reports need clear words.", minAge = 18, cooldown = 1, when = { min = { intelligence = 40 } },
	result = { money = { 2, 3 }, intelligence = { 1, 2 }, log = "You translated a Tokyo raid report before lunch." } })
add({ id = "ac_gig_security", category = "work", icon = "act.shield", name = "Night security shifts", desc = "Quiet halls, a torch, a long night.", minAge = 18, maxAge = 65, cooldown = 1,
	result = { money = { 2, 3 }, vitality = { -2, 0 }, [MP] = { 0, 1 }, log = "You walked the same quiet halls all night, and nothing happened." } })
add({ id = "ac_night_stall", category = "work", icon = "act.stall", name = "Night market stall", desc = "Sell snacks to the late-night crowd.", minAge = 18, cost = 1, cooldown = 1,
	result = { money = { 0, 4 }, charisma = { 0, 1 }, log = { "You sold out of skewers by midnight.", "It rained, and you sold three snacks and talked to a lot of puddles." } } })
add({ id = "ac_job_fair", category = "work", icon = "act.briefcase", name = "Go to a job fair", desc = "Booths, handshakes and free pens.", minAge = 17, maxAge = 50, cooldown = 2, result = { trigger = "acx_jobfair", log = "You went to a job fair." } })
add({ id = "ac_ask_raise", category = "work", icon = "act.chart", name = "Ask for a raise", desc = "Make your case to the boss.", minAge = 18, cooldown = 2, when = { anyCareer = true }, result = { trigger = "acx_raise", log = "You asked your boss for a meeting." } })

-- ── the Forge ──
add({ id = "ac_forge_apply", category = "work", icon = "act.anvil", name = "Forge apprenticeship", desc = "Learn to work monster steel at a Forge.", minAge = 17, maxAge = 40, cooldown = 1, when = { notFlags = { "ac_smith", "ac_smith_done" } }, result = { trigger = "acx_forge_apply", log = "You knocked on a Forge's door." } })
add({ id = "ac_forge_work", category = "work", icon = "act.hammer", name = "Work at the Forge", desc = "Heat, sparks and a strict master.", minAge = 17, cooldown = 1, when = { flags = { "ac_smith" }, notFlags = { "ac_smith_done" } }, result = { trigger = "acx_forge_work", log = "Another day at the Forge." } })
add({ id = "ac_forge_test", category = "work", icon = "act.anvil", name = "The master's test", desc = "Forge a blade your master will accept.", minAge = 18, cooldown = 1, when = { flags = { "ac_smith", "ac_smith_blade" }, notFlags = { "ac_smith_done" } }, result = { trigger = "acx_forge_test", log = "Your master set you a test." } })
add({ id = "ac_forge_orders", category = "work", icon = "act.hammer", name = "Take Forge orders", desc = "Hunters pay well for good steel.", minAge = 18, cooldown = 1, when = { flags = { "ac_smith_done" } },
	result = { money = { 3, 6 }, strength = { 0, 1 }, log = { "A C-rank Hunter came back to thank you for her blade.", "You mended a guild's whole rack of spears." } } })

-- ── the Association's desk ──
add({ id = "ac_clerk_apply", category = "work", icon = "act.stamp", name = "Association internship", desc = "Every Gate needs paperwork. Start at the desk.", minAge = 18, maxAge = 35, cooldown = 1, when = { notFlags = { "ac_clerk", "ac_clerk_done" } }, result = { trigger = "acx_clerk_apply", log = "You applied at the Association branch." } })
add({ id = "ac_clerk_work", category = "work", icon = "act.stamp", name = "Clerk shifts", desc = "Files, stamps and Hunters in a hurry.", minAge = 18, cooldown = 1, when = { flags = { "ac_clerk" }, notFlags = { "ac_clerk_done" } }, result = { trigger = "acx_clerk_work", log = "You worked the clerk's desk." } })
add({ id = "ac_clerk_favour", category = "work", icon = "act.ring", name = "Fix the branch's mistake", desc = "A filing error only you have spotted.", minAge = 18, cooldown = 1, when = { flags = { "ac_clerk", "ac_clerk_noticed" }, notFlags = { "ac_clerk_done" } }, result = { trigger = "acx_clerk_favour", log = "You looked into a mistake in the logs." } })
add({ id = "ac_clerk_desk", category = "work", icon = "act.stamp", name = "Run the licence desk", desc = "The branch trusts you with its busiest desk.", minAge = 18, cooldown = 1, when = { flags = { "ac_clerk_done" } },
	result = { money = { 2, 4 }, intelligence = { 0, 1 }, charisma = { 0, 1 }, log = "You licensed a nervous new E-rank and told them they'd be fine." } })

-- ── a guild's intern ──
add({ id = "ac_gintern_apply", category = "guild", icon = "act.flag", name = "Guild internship", desc = "Guilds take interns, awakened or not.", minAge = 18, maxAge = 30, cooldown = 1, when = { notFlags = { "ac_gintern", "ac_gintern_done" } }, result = { trigger = "acx_gintern_apply", log = "You applied to intern at a guild." } })
add({ id = "ac_gintern_work", category = "guild", icon = "act.clipboard", name = "Intern errands", desc = "Coffee runs, crystal logs, raid briefings.", minAge = 18, cooldown = 1, when = { flags = { "ac_gintern" }, notFlags = { "ac_gintern_done" } }, result = { trigger = "acx_gintern_work", log = "Another day as a guild intern." } })
add({ id = "ac_gintern_offer", category = "guild", icon = "act.handshake", name = "Ask for a real place", desc = "You've earned a word with the officers.", minAge = 18, cooldown = 1, when = { flags = { "ac_gintern", "ac_gintern_brief" }, notFlags = { "ac_gintern_done" } }, result = { trigger = "acx_gintern_offer", log = "You asked the officers for a word." } })
add({ id = "ac_guild_office", category = "guild", icon = "act.clipboard", name = "Guild office work", desc = "Run the guild's schedules and crystal logs.", minAge = 18, cooldown = 1, when = { flags = { "ac_gintern_done" } },
	result = { money = { 2, 4 }, intelligence = { 0, 1 }, charisma = { 0, 1 }, log = "You got a strike team to its Gate on time, again." } })

-- ── trips ──
add({ id = "ac_weekend_trip", category = "city", icon = "act.train", name = "Take a weekend trip", desc = "Pack light and see somewhere new.", minAge = 16, cost = 2, cooldown = 2, result = { trigger = "acx_trip", log = "You packed for a weekend away." } })
add({ id = "ac_travel_abroad", category = "city", icon = "act.plane", name = "Travel abroad", desc = "A plane ticket and a whole week away.", minAge = 19, cost = 6, cooldown = 3, result = { trigger = "acx_abroad", log = "You flew abroad for a week." } })
add({ id = "ac_backpack", category = "city", icon = "act.backpack", name = "Backpack the countryside", desc = "Trains, hostels and long walks.", minAge = 18, maxAge = 40, cost = 3, cooldown = 4,
	result = { agility = { 1, 2 }, vitality = { 2, 4 }, charisma = { 0, 1 }, log = "You walked through ten villages and came home brown and happy." } })

-- ── helping out ──
add({ id = "ac_shelter", category = "social", icon = "act.heart", name = "Volunteer at a shelter", desc = "Help families who lost homes to Gates.", minAge = 14, cooldown = 1, result = { trigger = "acx_shelter", log = "You volunteered at a shelter." } })
add({ id = "ac_break_drill", category = "city", icon = "act.siren", name = "Help run a break drill", desc = "Guide your street to the shelter.", minAge = 16, cooldown = 1, result = { trigger = "acx_drill", log = "You helped run a break drill." } })
add({ id = "ac_rescue_course", category = "social", icon = "act.armband", name = "Evacuation team course", desc = "Train for the team's orange armband.", minAge = 16, cooldown = 1, when = { flags = { "ac_drill_lead" }, notFlags = { "ac_rescue" } }, result = { trigger = "acx_rescue", log = "You took the evacuation team's course." } })
add({ id = "ac_rescue_shift", category = "social", icon = "act.armband", name = "Evacuation team shift", desc = "Stand by when the sirens go.", minAge = 16, cooldown = 1, when = { flags = { "ac_rescue" } },
	result = { charisma = { 1, 2 }, vitality = { -1, 0 }, log = { "The sirens went off, and your street got out in four minutes.", "You carried an old man's cat down six flights of stairs." } } })
add({ id = "ac_soup", category = "social", icon = "act.bowl", name = "Cook for raid families", desc = "Hot meals for families waiting on news.", minAge = 16, cooldown = 1,
	result = { charisma = { 1, 2 }, [MP] = { 0, 1 }, log = "You ladled soup for families waiting outside a Gate, all night." } })
add({ id = "ac_riverside", category = "city", icon = "act.leaf", name = "Clean up the riverside", desc = "Bags, gloves and a lot of litter.", minAge = 12, cooldown = 1,
	result = { vitality = { 0, 1 }, charisma = { 0, 1 }, log = "You filled twelve bags, and a heron watched you do it." } })

return list
