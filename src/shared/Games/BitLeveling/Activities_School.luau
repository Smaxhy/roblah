--[[
	THE SCHOOL YEARS, AND AFTER (BitLeveling, ORIGINAL GAME CONTENT): the DO tab from 12 to 18,
	and the university and the Hunter academy after it. Their cards are in Events/Act_Clubs.luau
	and Events/Act_School.luau. Money in million won. [MP] is the Mana stat.

	THE CLUBS: one club at a time. Join, practise (and try out for the team), win the district
	tournament, then the regional final: its trophy gives a perk (Activities_Perks) and the
	Journal's "Club Champion" (JourneyQuests, arc "life").
	THE COUNCIL: run for council, do its duties, run for president.
	PART-TIME WORK as the age allows: chores from 12, flyers from 13, a café from 15 (shift
	lead, then manager), tutoring and deliveries.
]]
local MP = "willpower" -- the Mana stat (MP)
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

local list = {}
local function add(a)
	table.insert(list, a)
end

-- ── the clubs ──
local CLUBS = {
	{ key = "kendo", icon = "act.kendo", stat = "strength",
		join = { "Join kendo club", "Bamboo swords, loud shouts and hard floors.", "You joined kendo club and got a dented helmet." },
		practice = { "Kendo practice", "Strikes, footwork and a lot of shouting." },
		cup = { "Kendo tournament", "Schools from across the district, one mat." },
		final = { "Kendo regional final", "The region's best fencers. One trophy." } },
	{ key = "archery", icon = "act.bow", stat = "agility",
		join = { "Join archery club", "Bows, targets and a lot of patience.", "You joined archery club and missed every target all week." },
		practice = { "Archery practice", "Draw, hold, breathe, release. Again." },
		cup = { "Archery meet", "Every school's best archers on one field." },
		final = { "Archery regional final", "Wind, nerves and one golden ring." } },
	{ key = "robotics", icon = "act.robot", stat = "intelligence",
		join = { "Join robotics club", "Wires, motors and robots that mostly work.", "You joined robotics club and soldered your first wire." },
		practice = { "Robot build night", "Late nights in the lab with a soldering iron." },
		cup = { "Robotics contest", "Robots race through a maze in the gym." },
		final = { "Robotics regional final", "Your robot against the region's best." } },
	{ key = "art", icon = "act.palette", stat = "intelligence",
		join = { "Join art club", "Paint, clay and a teacher who loves mess.", "You joined art club and got paint everywhere." },
		practice = { "Art club session", "Sketch, paint, and try something new." },
		cup = { "Enter an art contest", "Your best piece, on a gallery wall." },
		final = { "Regional art prize", "The region's young artists. One prize." } },
	{ key = "music", icon = "act.music", stat = "charisma",
		join = { "Join music club", "Choir, band, and a piano nobody tunes.", "You joined music club and picked an instrument." },
		practice = { "Music rehearsal", "Scales, songs and one more run-through." },
		cup = { "School concert", "Play for the whole school. No pressure." },
		final = { "Regional music contest", "A real stage, real judges, real nerves." } },
	{ key = "broadcast", icon = "act.mic", stat = "charisma",
		join = { "Join broadcast club", "Morning news, school radio, one microphone.", "You joined broadcast club and read your first headline." },
		practice = { "Broadcast shift", "Write the news, read it, don't stumble." },
		cup = { "Broadcast contest", "School news teams compete for best report." },
		final = { "Regional broadcast final", "Your report airs on real local radio." } },
}
local allClubFlags = { "ac_club" }
for _, c in CLUBS do
	table.insert(allClubFlags, "ac_club_" .. c.key)
end
for _, c in CLUBS do
	local k = c.key
	add({ id = "ac_club_" .. k, category = "school", icon = c.icon, name = c.join[1], desc = c.join[2], minAge = 12, maxAge = 17, cooldown = 1, when = { notFlags = { "ac_club" } },
		result = { setFlags = { "ac_club", "ac_club_" .. k }, [c.stat] = 1, log = c.join[3] } })
	add({ id = "ac_" .. k .. "_practice", category = "school", icon = c.icon, name = c.practice[1], desc = c.practice[2], minAge = 12, maxAge = 18, cooldown = 1, when = { flags = { "ac_club_" .. k } },
		result = { trigger = "acx_" .. k .. "_practice", log = "You went to club practice." } })
	add({ id = "ac_" .. k .. "_cup", category = "school", icon = "act.medal", name = c.cup[1], desc = c.cup[2], minAge = 12, maxAge = 18, cooldown = 1, when = { flags = { "ac_club_" .. k, "ac_team_" .. k }, notFlags = { "ac_cup_" .. k } },
		result = { trigger = "acx_" .. k .. "_cup", log = "Tournament day came." } })
	add({ id = "ac_" .. k .. "_final", category = "school", icon = "act.trophy", name = c.final[1], desc = c.final[2], minAge = 12, maxAge = 18, cooldown = 1, when = { flags = { "ac_club_" .. k, "ac_cup_" .. k }, notFlags = { "ac_trophy_" .. k } },
		result = { trigger = "acx_" .. k .. "_final", log = "The regional final came." } })
end
add({ id = "ac_club_quit", category = "school", icon = "act.door", name = "Quit your club", desc = "Try a different club next year.", minAge = 12, maxAge = 17, cooldown = 1, when = { flags = { "ac_club" } },
	result = { clearFlags = allClubFlags, [MP] = { 0, 1 }, log = "You handed back your club jacket and felt oddly free." } })

-- ── classes, exams, the school's days ──
add({ id = "ac_study_group", category = "school", icon = "act.group", name = "Join a study group", desc = "Quiz each other after class.", minAge = 12, maxAge = 24, cooldown = 1,
	result = { intelligence = { 1, 3 }, charisma = { 0, 1 }, log = { "You traded notes and jokes in equal amounts.", "Your study group aced the pop quiz.", "Someone brought snacks, and nobody studied for an hour." } } })
add({ id = "ac_cram", category = "school", icon = "act.book", name = "Go to cram school", desc = "Evening classes until ten at night.", minAge = 12, maxAge = 18, cost = 1, cooldown = 1,
	result = { intelligence = { 2, 4 }, vitality = { -2, 0 }, log = "You learned a lot and slept very little." } })
add({ id = "ac_exams", category = "school", icon = "act.exam", name = "Sit your exams", desc = "A week of tests. Everyone is nervous.", minAge = 12, maxAge = 18, cooldown = 1, result = { trigger = "acx_exams", log = "Exam week arrived." } })
add({ id = "ac_language", category = "school", icon = "act.globe", name = "Learn a language", desc = "Japanese, English or Hindi, twice a week.", minAge = 12, cost = 1, cooldown = 1,
	result = { intelligence = { 1, 2 }, charisma = { 0, 1 }, log = { "You can order food in a new language now.", "You watched a foreign raid report with no subtitles, almost." } } })
add({ id = "ac_debate", category = "school", icon = "act.podium", name = "Join a debate", desc = "Argue a side you don't even agree with.", minAge = 12, maxAge = 24, cooldown = 1,
	result = { intelligence = { 0, 1 }, charisma = { 1, 2 }, log = "You argued so well you almost convinced yourself." } })
add({ id = "ac_science_fair", category = "school", icon = "act.flask", name = "Science fair project", desc = "Build something that might fizz or flash.", minAge = 12, maxAge = 18, cooldown = 2, result = { trigger = "acx_sciencefair", log = "You signed up for the science fair." } })
add({ id = "ac_sports_day", category = "school", icon = "act.medal", name = "School sports day", desc = "Relays, tug of war, and too much sun.", minAge = 12, maxAge = 18, cooldown = 1, result = { trigger = "acx_sportsday", log = "Sports day came around." } })
add({ id = "ac_festival", category = "school", icon = "act.festival", name = "School festival", desc = "Your class needs a plan for the festival.", minAge = 12, maxAge = 18, cooldown = 1, result = { trigger = "acx_festival", log = "The school festival is coming." } })
add({ id = "ac_field_trip", category = "school", icon = "act.bus", name = "Go on a field trip", desc = "A whole day out of the classroom.", minAge = 12, maxAge = 18, cooldown = 2, result = { trigger = "acx_fieldtrip", log = "Your class went on a field trip." } })
add({ id = "ac_council_run", category = "school", icon = "act.vote", name = "Run for student council", desc = "Posters, a speech, and shaky hands.", minAge = 13, maxAge = 17, cooldown = 1, when = { notFlags = { "ac_council" } }, result = { trigger = "acx_council_run", log = "You put your name forward for council." } })
add({ id = "ac_council_duty", category = "school", icon = "act.gavel", name = "Council duties", desc = "Meetings, budgets and a broken vending machine.", minAge = 13, maxAge = 18, cooldown = 1, when = { flags = { "ac_council" } }, result = { trigger = "acx_council_duty", log = "The council met after class." } })
add({ id = "ac_president_run", category = "school", icon = "act.crown", name = "Run for president", desc = "Lead the whole student council.", minAge = 15, maxAge = 17, cooldown = 1, when = { flags = { "ac_council" }, notFlags = { "ac_president" } }, result = { trigger = "acx_president", log = "You ran for student president." } })

-- ── Gates and Hunters, as a kid sees them ──
add({ id = "ac_mana_screen", category = "school", icon = "act.scan", name = "School mana screening", desc = "Everyone gets checked for mana. Hold still.", minAge = 12, maxAge = 18, cooldown = 2, when = { form = "human" }, result = { trigger = "acx_screening", log = "The school held its mana screening." } })
add({ id = "ac_hunter_cards", category = "hobby", icon = "act.cards", name = "Collect Hunter cards", desc = "Shiny cards of Hunters. Trade them at lunch.", minAge = 10, maxAge = 40, cost = 1, cooldown = 1, result = { trigger = "acx_cards", log = "You bought a few Hunter cards." } })
add({ id = "ac_card_set", category = "hobby", icon = "act.cards", name = "Finish your card set", desc = "One rare card left to find.", minAge = 10, cooldown = 1, when = { flags = { "ac_card_rare" }, notFlags = { "ac_card_set" } }, result = { trigger = "acx_card_set", log = "You went looking for the last card." } })
add({ id = "ac_raid_stream", category = "hunter", icon = "act.tv", name = "Watch a raid broadcast", desc = "Live footage from outside a Gate.", minAge = 10, cooldown = 1,
	result = { intelligence = { 0, 1 }, [MP] = { 0, 1 }, codex = { "lore_ranks" }, log = { "You watched a raid team walk out of a Gate, cheering with the whole room.", "The broadcast cut out just as the boss room opened.", "You learned how a Tanker holds a doorway." } } })
add({ id = "ac_museum", category = "city", icon = "act.museum", name = "Association museum", desc = "Old Gate maps, broken weapons, a gift shop.", minAge = 8, cost = 1, cooldown = 2,
	result = { intelligence = { 1, 3 }, codex = { "lx_history_first_year" }, log = { "You stood under a giant monster skeleton for a long time.", "You bought a keyring shaped like a Gate." } } })
add({ id = "ac_fan_signing", category = "social", icon = "act.pen", name = "Hunter fan signing", desc = "Meet a real Hunter. Bring a pen.", minAge = 10, maxAge = 40, cost = 1, cooldown = 2, result = { trigger = "acx_signing", log = "You queued at a Hunter's signing." } })

-- ── part-time work, as the age allows ──
add({ id = "ac_chores", category = "work", icon = "act.broom", name = "Neighborhood chores", desc = "Walk dogs, carry bags, wash cars.", minAge = 12, maxAge = 15, cooldown = 1,
	result = { money = { 0, 1 }, strength = { 0, 1 }, log = { "The lady upstairs paid you in coins and fruit.", "You washed four cars and one very surprised cat." } } })
add({ id = "ac_flyers", category = "work", icon = "act.paper", name = "Hand out flyers", desc = "Stand on a corner, smile, repeat.", minAge = 13, maxAge = 17, cooldown = 1,
	result = { money = { 0, 1 }, charisma = { 0, 1 }, log = "You handed out a thousand flyers and kept one." } })
add({ id = "ac_tutor", category = "work", icon = "act.pencil", name = "Tutor younger kids", desc = "Help kids with homework for some pay.", minAge = 15, maxAge = 30, cooldown = 1, when = { min = { intelligence = 30 } },
	result = { money = { 1, 2 }, intelligence = { 0, 1 }, charisma = { 0, 1 }, log = "Your student finally got fractions, and so did you." } })
add({ id = "ac_delivery", category = "work", icon = "act.bike", name = "Delivery rider gig", desc = "Food deliveries all over the district.", minAge = 16, maxAge = 45, cooldown = 1,
	result = { money = { 1, 3 }, agility = { 0, 1 }, vitality = { -2, 0 }, log = { "You learned every shortcut in the district.", "You delivered noodles to a guild hall and got a big tip." } } })
add({ id = "ac_cafe_job", category = "work", icon = "act.coffee", name = "Get a café job", desc = "Aprons, milk foam and early mornings.", minAge = 15, maxAge = 30, cooldown = 1, when = { notFlags = { "ac_cafe" } },
	result = { setFlags = { "ac_cafe" }, money = 1, log = "A small café hired you and handed you an apron." } })
add({ id = "ac_cafe_shift", category = "work", icon = "act.coffee", name = "Café shifts", desc = "Take orders, make drinks, smile a lot.", minAge = 15, maxAge = 40, cooldown = 1, when = { flags = { "ac_cafe" }, notFlags = { "ac_cafe_lead" } }, result = { trigger = "acx_cafe_shift", log = "You worked a shift at the café." } })
add({ id = "ac_cafe_promo", category = "work", icon = "act.badge", name = "Ask to be shift lead", desc = "Run the shift when the manager is out.", minAge = 16, maxAge = 40, cooldown = 1, when = { flags = { "ac_cafe", "ac_cafe_star" }, notFlags = { "ac_cafe_lead" } }, result = { trigger = "acx_cafe_promo", log = "You asked to lead the shift." } })
add({ id = "ac_cafe_lead", category = "work", icon = "act.badge", name = "Lead café shifts", desc = "Train new staff and handle the rush.", minAge = 16, cooldown = 1, when = { flags = { "ac_cafe_lead" }, notFlags = { "ac_cafe_mgr" } },
	result = { money = { 2, 4 }, charisma = { 1, 2 }, log = "You ran the morning rush without dropping a single cup." } })
add({ id = "ac_cafe_mgr", category = "work", icon = "act.key", name = "Apply for café manager", desc = "The owner wants a manager. Why not you?", minAge = 19, maxAge = 55, cooldown = 1, when = { flags = { "ac_cafe_lead" }, notFlags = { "ac_cafe_mgr" } }, result = { trigger = "acx_cafe_mgr", log = "You applied to manage the café." } })
add({ id = "ac_cafe_run", category = "work", icon = "act.key", name = "Manage the café", desc = "Schedules, stock and happy regulars.", minAge = 19, cooldown = 1, when = { flags = { "ac_cafe_mgr" } },
	result = { money = { 3, 6 }, intelligence = { 0, 1 }, charisma = { 0, 1 }, log = { "The café had its best month ever.", "You hired a shy kid who reminded you of you." } } })

-- ── after school: university and the Hunter academy ──
add({ id = "ac_uni_apply", category = "school", icon = "act.letter", name = "Apply to university", desc = "Entrance exams and a stack of forms.", minAge = 17, maxAge = 35, cooldown = 1, when = { notFlags = { "ac_uni", "ac_uni_grad" } }, result = { trigger = "acx_uni_apply", log = "You applied to university." } })
add({ id = "ac_lectures", category = "school", icon = "act.lecture", name = "Attend lectures", desc = "Big halls, long notes, strong coffee.", minAge = 17, cooldown = 1, when = { flags = { "ac_uni" } },
	result = { intelligence = { 2, 4 }, log = { "You filled a whole notebook in one week.", "A professor read your essay out loud, and it was good." } } })
add({ id = "ac_campus", category = "social", icon = "act.campus", name = "Campus club night", desc = "Find your people at a campus club.", minAge = 17, cooldown = 1, when = { flags = { "ac_uni" } },
	result = { charisma = { 1, 2 }, meet = { text = "someone from a campus club" }, log = "You joined the hiking society, mostly for the snacks." } })
add({ id = "ac_thesis", category = "school", icon = "act.cap", name = "Finish your degree", desc = "One last project, then the gown.", minAge = 20, cooldown = 1, when = { flags = { "ac_uni" }, notFlags = { "ac_uni_grad" } }, result = { trigger = "acx_graduation", log = "Your last year of university began." } })
add({ id = "ac_academy_exam", category = "school", icon = "act.academy", name = "Hunter academy exam", desc = "Awakened people can test into the academy.", minAge = 14, maxAge = 30, cooldown = 1, when = { form = HUNTERS, notFlags = { "ac_academy", "ac_academy_grad" } }, result = { trigger = "acx_academy_exam", log = "You sat the Hunter academy's exam." } })
add({ id = "ac_academy_class", category = "training", icon = "act.academy", name = "Academy classes", desc = "Tactics, formations and mana theory.", minAge = 14, cooldown = 1, when = { flags = { "ac_academy" } }, result = { trigger = "acx_academy_class", log = "You went to academy classes." } })
add({ id = "ac_academy_grad", category = "school", icon = "act.cap", name = "Academy field test", desc = "Pass the field test and graduate.", minAge = 16, cooldown = 1, when = { flags = { "ac_academy" }, notFlags = { "ac_academy_grad" } }, result = { trigger = "acx_academy_grad", log = "You took the academy's field test." } })

return list
