--[[
	ACTIVITIES of this game's own (the DO tab). Money in million won.

	Every activity has a `category` (one of the ten below) and an `icon` key ("act.<thing>"), so
	the DO tab can show tidy icon sections. The categories' names and order are in Spec
	(activityCategories); the icon keys are listed in the report of this pass and in
	tests/activities_check.luau, which prints how many of each there are.

		school    classes, exams, clubs, festivals, university and the academy
		training  getting stronger: gyms, drills, sparring, the class skills
		hunter    the Hunter world: raids, crystals, media, teaching, fan things
		work      jobs, gigs, apprenticeships, a stall or a shop of your own
		social    friends, volunteering, people
		hobby     cooking, drawing, games, music, streaming, writing
		city      outings by district, travel, the city's places
		family    family, pets and home (family = true spends the year's time for people)
		guild     a guild's work, for its members and interns
		health    rest, doctors, fitness and races

	The rest of the DO tab, by theme: Activities_School (12 to 18, university, the academy),
	Activities_Work (jobs, apprenticeships, travel, volunteering), Activities_Hunter (licensed
	life and guild duties), Activities_Life (hobbies, city, health, family, pets, later years).
	Their cards are in Events/Act_*.luau. Perks the chains give are in Activities_Perks.

	THE STATS: there is no Willpower and no Sanity. The Mana stat (MP) still has the id
	"willpower" (Mana.luau), so every result here writes it as [MP].

	Base's own activities (train, study, the healer...) are dropped in Spec and come back here,
	sorted into these categories and priced in million won. Shop and moving house stay Base's.
]]
local MP = "willpower" -- the Mana stat (MP)
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
-- anyone who isn't on a guild's payroll (Careers.luau): the Association's roster is theirs
local NOT_GUILD = { "none", "collection_crew", "freelance_hunter", "assoc_surveillance", "assoc_staff", "police", "paramedic", "office", "construction", "reporter", "researcher", "shop" }
local BELOW_S = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a" }

local list = {
	-- ── the Hunter's own (raids, licences, the practice Gate) ──
	{ id = "bl_register", category = "hunter", icon = "act.licence", name = "Get my licence", desc = "No exam, no fee. It's in the Association's drawer.", minAge = 12, when = { form = HUNTERS, notFlags = { "licensed", "world_rewritten" } }, result = { setFlags = { "licensed" }, clearFlags = { "unregistered" }, codex = { "lore_kha" }, log = "You signed your name at the desk, and that made it official." } },
	{ id = "bl_hunter_gym", category = "training", icon = "act.dumbbell", name = "Hunter gym", desc = "Machines built for awakened muscles.", minAge = 14, cost = 1, when = { form = HUNTERS }, result = { strength = { 2, 4 }, vitality = { 1, 2 }, log = "You trained until the machines groaned." } },
	{ id = "bl_mana_control", category = "training", icon = "act.mana", name = "Mana control drills", desc = "Breathe, focus, and steady your mana.", minAge = 14, when = { form = HUNTERS }, result = { [MP] = { 1, 3 }, intelligence = 1, log = "Your mana settled like still water." } },
	-- GETTING INTO A GATE (Events/Incidents.luau: the three kinds of raid card). The roster desk,
	-- the guild's strike list and the licence desk each put a real Gate's card in front of you
	-- (Engine/HunterWorld.seekRaid), and you go in or you don't.
	{ id = "bl_roster", category = "hunter", icon = "act.roster", name = "Sign the raid roster", desc = "Put your name down for a Gate of your rank.", minAge = 16, when = { form = HUNTERS, flags = { "licensed" }, notFlags = { "sgg_own" }, career = NOT_GUILD }, result = { raidCall = { offset = 0 }, log = "You signed the roster, and a Gate will call." } },
	{ id = "bl_roster_up", category = "hunter", icon = "act.roster", name = "Sign for a harder Gate", desc = "A Gate above your rank. More risk, more reward.", minAge = 18, when = { form = BELOW_S, flags = { "licensed" }, notFlags = { "sgg_own" }, career = NOT_GUILD }, result = { raidCall = { offset = 1 }, log = "The clerk read you the waiver out loud, slowly." } },
	{ id = "bl_guild_raid", category = "guild", icon = "act.gate", name = "Join the strike list", desc = "Ask your guild for a spot on the next raid.", minAge = 17, when = { form = HUNTERS, flags = { "licensed" }, career = { "guild_hunter", "elite_guild" } }, result = { raidCall = { offset = 0 }, log = "The raid officer found a gap and wrote your name in." } },
	{ id = "bl_guild_raid_up", category = "guild", icon = "act.gate", name = "Volunteer for a hard Gate", desc = "Your guild's toughest Gate. You'll get noticed.", minAge = 18, when = { form = { "hunter_d", "hunter_c", "hunter_b", "hunter_a" }, flags = { "licensed" }, career = { "guild_hunter", "elite_guild" } }, result = { raidCall = { offset = 1 }, charisma = 1, log = "The room went quiet when you said it." } },
	-- FOUNDING YOUR OWN GUILD, when you choose to (it used to come only as a once-in-a-life card)
	{ id = "bl_found_guild", category = "guild", icon = "act.licence", name = "Found a guild", desc = "Your own guild: 50 to register, or an investor pays.", minAge = 20, when = { form = HUNTERS, flags = { "licensed" }, notFlags = { "sgg_on", "world_rewritten" }, career = NOT_GUILD }, result = { trigger = "sg_guild_found", log = "You asked the Association for the form." } },
	{ id = "bl_licence", category = "guild", icon = "act.licence", name = "Visit the licence desk", desc = "Buy the right to raid a Gate.", minAge = 18, when = { form = HUNTERS, flags = { "licensed", "sgg_own" } }, result = { raidCall = { offset = 0 }, log = "A clerk slid a Gate's folder across the desk." } },
	{ id = "bl_licence_up", category = "guild", icon = "act.licence", name = "Bid on a bigger Gate", desc = "A rank above your guild. The fee could sink you.", minAge = 18, when = { form = BELOW_S, flags = { "licensed", "sgg_own" } }, result = { raidCall = { offset = 1 }, log = "You signed your guild's seal next to much bigger guilds." } },
	-- (the Association's practice Gate, Events/Practice.luau: a safe walk-in Gate of your rank)
	{ id = "bl_practice_E", category = "training", icon = "act.gate", name = "Practice Gate", desc = "A real fight inside a safe Gate.", minAge = 12, when = { form = "hunter_e", flags = { "licensed" } }, result = { trigger = "bl_practice_E", log = "You showed your licence at the practice desk." } },
	{ id = "bl_practice_D", category = "training", icon = "act.gate", name = "Practice Gate", desc = "A real fight inside a safe Gate.", minAge = 12, when = { form = "hunter_d", flags = { "licensed" } }, result = { trigger = "bl_practice_D", log = "You showed your licence at the practice desk." } },
	{ id = "bl_practice_C", category = "training", icon = "act.gate", name = "Practice Gate", desc = "A real fight inside a safe Gate.", minAge = 12, when = { form = "hunter_c", flags = { "licensed" } }, result = { trigger = "bl_practice_C", log = "You showed your licence at the practice desk." } },
	{ id = "bl_practice_B", category = "training", icon = "act.gate", name = "Practice Gate", desc = "A real fight inside a safe Gate.", minAge = 12, when = { form = "hunter_b", flags = { "licensed" } }, result = { trigger = "bl_practice_B", log = "You showed your licence at the practice desk." } },
	{ id = "bl_practice_A", category = "training", icon = "act.gate", name = "Practice Gate", desc = "A real fight inside a safe Gate.", minAge = 12, when = { form = "hunter_a", flags = { "licensed" } }, result = { trigger = "bl_practice_A", log = "You showed your licence at the practice desk." } },
	{ id = "bl_practice_S", category = "training", icon = "act.gate", name = "Practice Gate", desc = "A real fight inside a safe Gate.", minAge = 12, when = { form = "hunter_s", flags = { "licensed" } }, result = { trigger = "bl_practice_S", log = "You showed your licence at the practice desk." } },
	-- (the class trials, Events/Trials.luau: shown once the server marks the life ready, up_ready_<n>)
	{ id = "bl_trial_1", category = "training", icon = "act.gate", name = "Class trial (S+)", desc = "The sealed Gate behind your first class upgrade.", minAge = 15, when = { flags = { "licensed", "up_ready_1" } }, result = { trigger = "bl_trial_1", log = "You showed your record at the Trial Hall." } },
	{ id = "bl_trial_2", category = "training", icon = "act.gate", name = "Class trial (SS+)", desc = "The second sealed Gate. Twice as hard.", minAge = 15, when = { flags = { "licensed", "up_ready_2" } }, result = { trigger = "bl_trial_2", log = "You showed your record at the Trial Hall." } },
	{ id = "bl_trial_3", category = "training", icon = "act.gate", name = "Class trial (SSS+)", desc = "The last sealed Gate. A Monarch's trial.", minAge = 15, when = { flags = { "licensed", "up_ready_3" } }, result = { trigger = "bl_trial_3", log = "You showed your record at the Trial Hall." } },
	-- (after the crown, Events/AfterCrown.luau: a Monarch's, once a year on the card; UPGRADE's panel has it any time)
	{ id = "bl_crown_gate", category = "training", icon = "act.gate", name = "The Crown Gate", desc = "One Gate a week, for Monarchs only, against the clock.", minAge = 15, when = { flags = { "licensed", "up_monarch" } }, result = { trigger = "bl_crown_gate", log = "You went down to the fourth door." } },
	{ id = "bl_sell_crystals", category = "hunter", icon = "act.crystal", name = "Sell to a broker", desc = "Brokers pay less, and ask fewer questions.", minAge = 16, cooldown = 1, when = { form = HUNTERS }, result = { money = { 1, 6 }, log = "The broker weighed your crystals and paid." } },
	{ id = "bl_gate_drill", category = "city", icon = "act.siren", name = "Gate safety course", desc = "Learn the shelters, the routes, and what not to do.", minAge = 10, cooldown = 4, result = { [MP] = 1, intelligence = 1, codex = { "lx_life_drills" }, log = "You learned where every shelter in your district is." } },
	{ id = "bl_watch_news", category = "hunter", icon = "act.tv", name = "Watch Hunter news", desc = "Raids, breaks and rankings. Everyone watches.", minAge = 8, cooldown = 1, result = { intelligence = 1, log = { "You caught up on the Hunter news.", "The news showed a raid team coming home, and you cheered.", "You learned two new Gate words from the news." } } },
	{ id = "bl_part_time", category = "work", icon = "act.apron", name = "Pick up shifts", desc = "Deliveries, kitchens, night counters.", minAge = 15, cooldown = 1, result = { money = { 1, 3 }, vitality = { -1, 0 }, log = "You worked a few shifts, and it paid what it paid." } },
	{ id = "bl_healer", category = "health", icon = "act.heal", name = "See a Hunter Healer", desc = "Expensive, but fast. Fixes one injury too.", minAge = 6, cost = 6, result = { vitality = { 15, 35 }, cure = "any", log = "Twenty minutes of warm light, and the pain was gone." } },
	{ id = "bl_clinic", category = "health", icon = "act.hospital", name = "District hospital", desc = "Slow and cheap.", minAge = 2, cost = 1, result = { vitality = { 4, 10 }, log = "Four hours waiting, ten minutes with a doctor, and it helped." } },

	-- ── Base's everyday activities, in this game's categories and money ──
	{ id = "train", category = "training", icon = "act.fist", name = "Train hard", desc = "Push-ups, pull-ups, and a punching bag.", minAge = 8, result = { strength = { 2, 4 }, vitality = { 0, 1 }, log = "You trained hard, and your hands remember it." } },
	{ id = "drills", category = "training", icon = "act.run", name = "Run drills", desc = "Sprints, footwork, getting out of the way.", minAge = 8, result = { agility = { 2, 4 }, log = "You ran until running felt like breathing." } },
	{ id = "study", category = "school", icon = "act.book", name = "Study at home", desc = "Books, notes, and a desk lamp.", minAge = 6, result = { intelligence = { 2, 4 }, log = "You studied until your eyes ached, and it stuck." } },
	{ id = "mingle", category = "social", icon = "act.chat", name = "Meet new people", desc = "Talk to strangers. Some become friends.", minAge = 10, cooldown = 1, result = { charisma = { 1, 3 }, meet = true, log = "You talked to new people, and some talked back." } },
	{ id = "reflect", category = "health", icon = "act.lotus", name = "A quiet hour", desc = "Sit somewhere still and let the noise go.", minAge = 4, result = { [MP] = { 1, 3 }, log = "You sat somewhere quiet until your head went still." } },
	{ id = "healer", category = "health", icon = "act.hospital", name = "See a doctor", desc = "Patch up the year, and treat one injury.", cost = 3, result = { vitality = { 6, 12 }, cure = "any", log = "A doctor patched you up and sent you home." } },
	{ id = "treat", category = "city", icon = "act.icecream", name = "Treat yourself", desc = "Something sweet, somewhere loud.", minAge = 6, cost = 1, cooldown = 1, result = { [MP] = { 0, 1 }, charisma = { 0, 1 }, log = "You treated yourself, and laughed at a stranger's joke." } },
	{ id = "odd_jobs", category = "work", icon = "act.broom", name = "Odd jobs", desc = "Carry, fetch, sweep. Richer places pay more.", minAge = 10, cooldown = 1, result = { vitality = { 0, 1 }, wage = { 0, 2 }, log = "You did odd jobs for a little money." } },
	{ id = "double_shift", category = "work", icon = "act.clock", name = "Work overtime", desc = "More pay, less of you.", when = { anyCareer = true }, cooldown = 1, result = { paycheck = 0.35, vitality = { -4, -1 }, log = "You worked late every night for a month." } },
	{
		id = "risky_job", category = "work", icon = "act.warning", name = "Take a risky job", minAge = 16, cooldown = 1,
		desc = "Good money for a job nobody wants. It can go wrong.",
		clash = { stat = "strength", foe = "A job that went wrong", coins = 2, base = 4, coinPower = 3, fight = true },
		win = { money = { 3, 8 }, strength = 1, log = "It went wrong, and you handled it, and the pay was good." },
		lose = { vitality = { -12, -5 }, log = "It went wrong, and you weren't ready.", cause = "A risky job that went wrong" },
	},
	{ id = "visit_family", category = "family", icon = "act.house", name = "Visit family", desc = "Sit with the people who knew you small.", minAge = 14, family = true, cooldown = 1, when = { hasRelation = { "mother", "father", "sibling", "child", "grandparent" } }, result = { [MP] = { 0, 1 }, relationBond = { kind = "family", amount = 6 }, log = "You spent an evening with family, and it helped." } },
	-- the base shop and moving house, filed under this game's categories
	{ id = "shop", category = "city", icon = "act.bag", name = "Visit the shops", desc = "Weapons, coats and charms. Browsing is free.", minAge = 10, shop = true },
	{ id = "move_up", category = "family", icon = "act.key", name = "Move to Central", desc = "Safer streets near the guild towers. Dear rent.", minAge = 18, move = "charter", result = { log = "You moved to Central, and the quiet kept you up the first night." } },
	{ id = "move_down", category = "family", icon = "act.key", name = "Move to the Outer Districts", desc = "Cheaper rent. Louder nights.", minAge = 16, move = "gutters", result = { log = "You moved to the Outer Districts: cheaper, and louder." } },
	{ id = "move_away", category = "family", icon = "act.suitcase", name = "Move to another city", desc = "Pack a bag and start over somewhere new.", minAge = 18, move = "district", cost = 8, result = { log = "You packed a bag and started over somewhere new." } },
}

-- the themed lists (each a plain list, same format)
for _, name in { "Activities_School", "Activities_Work", "Activities_Hunter", "Activities_Life", "Activities_Crown" } do
	for _, a in require(script.Parent:WaitForChild(name)) do
		table.insert(list, a)
	end
end

-- the class skills, one "Learn ..." at a time (Skills.luau): under Training
for _, a in require(script.Parent:WaitForChild("Skills")).activities do
	if a.category == nil or a.category == "self" then
		a.category = "training"
	end
	a.icon = a.icon or "act.skill"
	table.insert(list, a)
end
return list
