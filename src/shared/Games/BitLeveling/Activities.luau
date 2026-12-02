--[[
	ACTIVITIES of this game's own (the DO tab). Base adds training, study, rest and moving.
	Money in million won.
]]
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
-- anyone who isn't on a guild's payroll (Careers.luau): the Association's roster is theirs
local NOT_GUILD = { "none", "collection_crew", "freelance_hunter", "assoc_surveillance", "assoc_staff", "police", "paramedic", "office", "construction", "reporter", "researcher", "shop" }
local list = {
	{ id = "bl_register", category = "self", name = "Register with the Association", desc = "Get measured and licensed. Legal raids, guild work.", minAge = 12, when = { form = HUNTERS, flags = { "unregistered" } }, result = { setFlags = { "licensed" }, clearFlags = { "unregistered" }, codex = { "lore_kha" }, log = "You were measured and licensed. It's official now." } },
	{ id = "bl_hunter_gym", category = "self", name = "Train at a Hunter gym", desc = "Equipment built for people who can bench a car.", minAge = 14, cost = 1, when = { form = HUNTERS }, result = { strength = { 2, 4 }, vitality = { 1, 2 }, sanity = -1, log = "You trained until the machines complained." } },
	{ id = "bl_mana_control", category = "self", name = "Mana control drills", desc = "Meditation, breathing and the boring work that keeps a Hunter alive.", minAge = 14, when = { form = HUNTERS }, result = { willpower = { 1, 3 }, intelligence = 1, sanity = 2, log = "An hour of stillness. Your mana settled like silt." } },
	-- ── GETTING INTO A GATE (Events/Incidents.luau: the three kinds of raid card). A Hunter
	-- doesn't have to wait to be called: the roster desk, the guild's strike list and the
	-- licence desk are open every week. Each puts a real Gate's card in front of you
	-- (Engine/HunterWorld.seekRaid), and you go in or you don't. ──
	{ id = "bl_roster", category = "money", name = "Sign the Association's roster", desc = "Gates nobody bought are the Association's to clear. Put your name down for one of your rank; you're told where by morning.", minAge = 16, when = { form = HUNTERS, flags = { "licensed" }, notFlags = { "sgg_own" }, career = NOT_GUILD }, result = { raidCall = { offset = 0 }, log = "You signed under eleven other names. The clerk stamped it without looking up." } },
	{ id = "bl_roster_up", category = "money", name = "Sign for a Gate above your rank", desc = "The roster desk will let you. They'll also have you sign a second form, and read it to you.", minAge = 18, when = { form = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a" }, flags = { "licensed" }, notFlags = { "sgg_own" }, career = NOT_GUILD }, result = { raidCall = { offset = 1 }, sanity = -1, log = "The clerk read you the waiver in a flat voice, all of it, and watched you sign." } },
	{ id = "bl_guild_raid", category = "money", name = "Ask for a place on the strike list", desc = "Your guild buys Gate licences every week. Ask the raid office to put you on the next one of your rank.", minAge = 17, when = { form = HUNTERS, flags = { "licensed" }, career = { "guild_hunter", "elite_guild" } }, result = { raidCall = { offset = 0 }, log = "The raid officer ran a finger down the board, found a gap, and wrote your name in it." } },
	{ id = "bl_guild_raid_up", category = "money", name = "Volunteer for the guild's hardest Gate", desc = "There is always one licence the strike teams are quiet about. Volunteering for it gets you noticed, one way or the other.", minAge = 18, when = { form = { "hunter_d", "hunter_c", "hunter_b", "hunter_a" }, flags = { "licensed" }, career = { "guild_hunter", "elite_guild" } }, result = { raidCall = { offset = 1 }, charisma = 1, sanity = -1, log = "The room went quiet when you said it. The raid officer wrote your name down slowly, as if giving you time." } },
	{ id = "bl_licence", category = "money", name = "Go to the licence desk", desc = "The Association sells the right to raid every Gate it measures. See what's on offer at your guild's rank, and what it costs.", minAge = 18, when = { form = HUNTERS, flags = { "licensed", "sgg_own" } }, result = { raidCall = { offset = 0 }, log = "A clerk slid a folder across the counter: a location, a reading, a price." } },
	{ id = "bl_licence_up", category = "money", name = "Bid on a bigger Gate", desc = "A rank above what your guild has cleared. The big guilds bid on these; the fee alone could sink you.", minAge = 18, when = { form = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a" }, flags = { "licensed", "sgg_own" } }, result = { raidCall = { offset = 1 }, sanity = -2, log = "You put your guild's seal next to names with forty times your funds. Nobody at the counter laughed, which was worse." } },
	{ id = "bl_sell_crystals", category = "money", name = "Sell crystals to a broker", desc = "Whatever you brought out. Brokers pay less than the market and ask fewer questions.", minAge = 16, cooldown = 1, when = { form = HUNTERS }, result = { money = { 1, 6 }, log = "The broker weighed them, sniffed, and paid." } },
	{ id = "bl_gate_drill", category = "self", name = "Take a Gate safety course", desc = "Free from the district office: shelters, routes, what not to do.", minAge = 10, cooldown = 4, result = { willpower = 1, intelligence = 1, sanity = 1, log = "You learned where every shelter in your district is." } },
	{ id = "bl_watch_news", category = "self", name = "Catch up on Hunter news", desc = "Raids, breaks, rankings. Everyone does.", minAge = 8, result = { intelligence = 1, sanity = { -1, 1 }, log = "You read the news. The world kept going." } },
	{ id = "bl_part_time", category = "money", name = "Pick up shifts", desc = "Deliveries, a restaurant kitchen, a night counter.", minAge = 15, result = { money = { 1, 3 }, sanity = -1, log = "You worked a few shifts. It paid what it paid." } },
	{ id = "bl_healer", category = "self", name = "See a Hunter Healer", desc = "Expensive. Fast.", minAge = 6, cost = 6, result = { vitality = { 15, 35 }, log = "Twenty minutes of warm light and the pain was gone." } },
	{ id = "bl_clinic", category = "self", name = "Go to the district hospital", desc = "Slow and cheap.", minAge = 2, cost = 1, result = { vitality = { 4, 10 }, log = "Four hours in a plastic chair, ten minutes with a doctor. It did the job." } },
}
-- the class skills, one "Learn ..." at a time (Skills.luau)
for _, a in require(script.Parent:WaitForChild("Skills")).activities do
	table.insert(list, a)
end
return list
