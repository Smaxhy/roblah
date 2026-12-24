--[[
	THE HUNTER'S JOURNEY: THE QUESTS (BitLeveling, ORIGINAL GAME CONTENT). Data only: the
	Journal's main and side quests, the titles, relics, wearables and starting perks they give.
	Journey.luau runs them; Legacy.luau and Collection.luau read the same tables.

	Canon stays where it is: the player is never Sung Jinwoo, the System or the Shadow Monarch;
	no canon person or guild is anyone's party member, rival or boss here; canon events stay in
	the news. The six national crises (arc "crisis") are this game's own Gate disasters in canon's
	background: the player is one of the many who answered, never the one who changed canon.

	A QUEST:
		id, kind ("main" | "side"), arc (D.ARCS), band (0 youth, 1..6 the Gate ranks E..S,
		7 twilight: where it sits in the Journal), title, text (the briefing),
		goals = { { key, arg?, n, label } }   every one must hold (Journey.measure: the keys)
		open = { ... }                        when it shows up in the Journal (all must hold):
		    age, maxAge (it lapses after), rank (minimum Gate rank: 0 none), maxRank, civilian
		    (never awakened), licensed, awakened, reawakened, class, guild, after = { ids },
		    flags = { ... }, gateYear, notRewritten
		reward = { ... }                      money (million won), stats, title, relic, weapon
		    ({ base, stars } or "@class"), wearable, houseRep, favour, perk, codex, mats
		    ({ crystals, core = rank, cores = n }), choice ({ { label, reward } ... }),
		    bonus ({ flag, label, reward }: more when that flag is set)
		card = true                           its own story card waits on flag jr_on_<id>
		lapse = "<flag>"                      an active quest lapses when this flag is set

	REWARDS GROW WITH THE LIFE: youth and E-rank give small things (a stat point, some won, a
	codex page, a title); the middle ranks give choices (a class's legendary arm, or a relic, or
	a perk for the next life); A and S give the showpieces (legendary arms, mantles, relics).
]]

local D = {}
-- money in words (Engine/Money): "10 billion won"
local HoldMoney = require(script.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("Money"))

D.BANDS = { [0] = "Youth", "E-rank", "D-rank", "C-rank", "B-rank", "A-rank", "S-rank", "Twilight" }
D.LETTER = { "E", "D", "C", "B", "A", "S" }
D.ARCS = {
	youth = { name = "Growing Up", kind = "main" },
	licence = { name = "The Licence", kind = "main" },
	trials = { name = "Gate Trials", kind = "main" },
	second = { name = "The Second Measure", kind = "main" },
	guild = { name = "Guild Ranks", kind = "main" },
	fame = { name = "A Name of Your Own", kind = "main" },
	crisis = { name = "National Crises", kind = "main" },
	twilight = { name = "Twilight", kind = "main" },
	civilian = { name = "Without a Licence", kind = "main" },
	class = { name = "Your Class", kind = "side" },
	themes = { name = "Gate Lore", kind = "side" },
	people = { name = "People", kind = "side" },
	places = { name = "Places", kind = "side" },
	archive = { name = "The Archive", kind = "side" },
	arms = { name = "Arms and Spoils", kind = "side" },
	gates = { name = "Strange Gates", kind = "side" },
	bosses = { name = "Boss Rooms", kind = "side" },
	auction = { name = "Rivals and Auctions", kind = "side" },
	forge = { name = "The Forge", kind = "side" },
	fortune = { name = "Fortune", kind = "side" },
	city = { name = "The Live City", kind = "side" },
	chapters = { name = "The Hunter's Chapters", kind = "side" },
	training = { name = "Training", kind = "side" },
	atlas = { name = "The Deep Atlas", kind = "side" },
	life = { name = "Everyday Life", kind = "side" },
}
D.ARC_ORDER = { "youth", "licence", "trials", "second", "guild", "fame", "crisis", "civilian", "twilight", "class", "themes", "people", "places", "archive", "arms", "gates", "bosses", "auction", "forge", "fortune", "city", "chapters", "training", "atlas", "life" }

-- ── RELICS: story items with an effect (each is a trait, "relic_<id>", merged in Spec) ─────
D.RELICS = {
	first_card = { name = "The First Licence Card", desc = "Your first licence, laminated and cracked from a hundred Gate checkpoints.", color = { 120, 180, 255 }, effect = { stats = { willpower = 2, charisma = 2 } } },
	full_vial = { name = "The Untouched Vial", desc = "A potion you carried through a whole Gate and never opened. You keep it as proof.", color = { 120, 230, 160 }, effect = { stats = { vitality = 6 }, toughness = 0.98 } },
	cracked_core = { name = "A Cracked Boss Core", desc = "The core of your first D-rank boss, split clean through. It still hums when Gates are near.", color = { 255, 170, 80 }, effect = { stats = { strength = 3, agility = 2 } } },
	trial_seal = { name = "The Trial Seal", desc = "A wax seal from the Association's C-rank examiners, pressed into a coin of crystal.", color = { 200, 160, 255 }, effect = { fight = { base = 1 }, stats = { intelligence = 2 } } },
	strike_badge = { name = "Strike Team Badge", desc = "The badge of a team that went in first, worn smooth by the thumb of whoever wore it before you.", color = { 230, 120, 90 }, effect = { heads = 1, stats = { strength = 3 } } },
	vanguard_horn = { name = "The Vanguard's Horn", desc = "A horn carved from an A-rank boss's tusk. Blown once at the start of a raid, for luck and for courage.", color = { 255, 200, 120 }, effect = { stats = { charisma = 5, willpower = 4 }, heads = 1 } },
	pillar_stone = { name = "A Pillar Stone", desc = "A chip of the Association's first measuring stone, given to those it measured at the top.", color = { 255, 90, 90 }, effect = { fight = { base = 1 }, stats = { vitality = 12 }, toughness = 0.97 } },
	second_dawn = { name = "The Second Dawn Ribbon", desc = "The ribbon tied on a re-measured Hunter's wrist. It's supposed to come off after a week. Yours never did.", color = { 255, 240, 200 }, effect = { growth = 1.03, stats = { willpower = 3 } } },
	guild_seal = { name = "A Guild Seal Ring", desc = "Your guild's crest in silver. Officers notice it before they notice you.", color = { 210, 210, 230 }, effect = { stats = { charisma = 4 } } },
	city_key = { name = "Key to the City", desc = "Brass, heavy and purely ceremonial. Doors open anyway.", color = { 255, 210, 90 }, effect = { stats = { charisma = 6, luck = 3 } } },
	mentors_whistle = { name = "The Mentor's Whistle", desc = "Every rookie you trained knows its note. Half of them still flinch at it.", color = { 200, 220, 255 }, effect = { stats = { willpower = 4, intelligence = 3 } } },
	witness_diary = { name = "A Witness's Diary", desc = "Twenty years of Gates, written down by someone who never went in. The Archive asked for a copy.", color = { 220, 200, 160 }, effect = { stats = { intelligence = 4, willpower = 4 } } },
	unbroken_whetstone = { name = "The Unbroken Whetstone", desc = "A fighter's whetstone, worn to a curve. Edges sharpened on it hold through a whole raid.", color = { 180, 180, 190 }, effect = { stats = { strength = 5 }, heads = 1 } },
	quiet_lens = { name = "The Quiet Lens", desc = "A mage's reading glass ground from a crystal that never stops being cold.", color = { 160, 200, 255 }, effect = { stats = { intelligence = 6 }, heads = 1 } },
	ghost_thread = { name = "Ghost Thread", desc = "Grey cord that swallows sound. Wrapped around a grip, it makes the hand forget to hesitate.", color = { 160, 160, 170 }, effect = { stats = { agility = 6 }, heads = 1 } },
	door_nail = { name = "The Door Nail", desc = "A nail from a shelter door that held all night. A tanker's keepsake, and a promise.", color = { 150, 130, 110 }, effect = { stats = { vitality = 14 }, toughness = 0.97 } },
	far_feather = { name = "A Far-Flight Feather", desc = "Fletching from an arrow that crossed a whole boss hall. Rangers argue about the distance.", color = { 160, 230, 200 }, effect = { stats = { agility = 4, intelligence = 2 }, heads = 1 } },
	warm_hands = { name = "Warm Hands Charm", desc = "A knitted charm a patient's child made for you. Healers say it works. It does.", color = { 255, 200, 200 }, effect = { stats = { willpower = 6 }, toughness = 0.98 } },
	red_lantern = { name = "The Red Lantern", desc = "A lantern that glows red near a Gate that has closed behind its raiders. You have learned to read it.", color = { 230, 60, 70 }, effect = { stats = { luck = 4, willpower = 3 }, toughness = 0.98 } },
	bridge_ice = { name = "Bridge Ice", desc = "A shard of the one bridge that didn't fall in the Seven-Bridge Freeze. It doesn't melt.", color = { 170, 230, 255 }, effect = { stats = { vitality = 10, willpower = 3 } } },
	tide_shell = { name = "The Tidewall Shell", desc = "A shell from the flood Gate's high-water line. Hold it to your ear and the harbour is quiet.", color = { 120, 200, 220 }, effect = { stats = { willpower = 5, agility = 3 } } },
	iron_carapace = { name = "Iron Carapace Plate", desc = "One plate from the Iron Tide, polished. It turned a blow meant for a stranger.", color = { 140, 140, 150 }, effect = { toughness = 0.96, stats = { vitality = 8 } } },
	lamp_wick = { name = "The Last Wick", desc = "The wick of the last lamp still burning in the Lamplight Siege. It relights itself.", color = { 255, 220, 140 }, effect = { stats = { willpower = 6, charisma = 3 }, heads = 1 } },
	glass_leaf = { name = "A Glass Leaf", desc = "A leaf from the Glasswood Bloom. It rings like a bell when danger is near.", color = { 170, 255, 210 }, effect = { stats = { agility = 4, luck = 4 }, heads = 1 } },
	hollow_shard = { name = "Shard of the Hollow Court", desc = "What was left of the Hollow Court's throne. Empty, and finally quiet.", color = { 150, 110, 220 }, effect = { fight = { base = 1 }, stats = { intelligence = 4, strength = 4 } } },
	keeper_quill = { name = "The Journal Keeper's Pen", desc = "The pen that filled the last page. Your house will want it.", color = { 230, 200, 140 }, effect = { stats = { intelligence = 3, willpower = 3, charisma = 3 } } },
	breaker_chain = { name = "The Breaker's Chain", desc = "A length of chain from a Dungeon Break barricade. You held the line it was part of.", color = { 200, 100, 80 }, effect = { stats = { strength = 3, vitality = 8 } } },
	strike_order = { name = "The First Strike Order", desc = "The paper order that sent your guild's strike team in first, with your name typed at the top.", color = { 230, 120, 90 }, effect = { stats = { strength = 3, willpower = 2 } } },
	red_stone = { name = "A Red Gate Stone", desc = "A pebble from a Red Gate, where the sky was the wrong colour. It is still warm, years later.", color = { 235, 80, 80 }, effect = { stats = { willpower = 4 }, toughness = 0.98 } },
	armoury_key = { name = "The Armoury Key", desc = "The key to the glass case that holds your house's legendary arms. It has never been lost, though it has been looked for.", color = { 200, 200, 220 }, effect = { stats = { strength = 2, agility = 2, luck = 2 } } },
	atlas_page = { name = "A Page of the Deep Atlas", desc = "One page of a hand-drawn atlas of the places behind Gates. You drew half of it yourself.", color = { 120, 200, 170 }, effect = { stats = { intelligence = 4, luck = 2 } } },
	nine_keys = { name = "The Ring of Nine Keys", desc = "One key for every kind of Gate you've closed. None of them open anything. All of them mean something.", color = { 210, 190, 120 }, effect = { stats = { luck = 5 }, heads = 1 } },
}
D.RELIC_ORDER = {}
for id in D.RELICS do
	table.insert(D.RELIC_ORDER, id)
end
table.sort(D.RELIC_ORDER)

-- every relic is a trait (Spec merges these into the pack's traits)
D.traits = {}
for _, id in D.RELIC_ORDER do
	local r = D.RELICS[id]
	local def: any = { name = "Relic: " .. r.name, desc = r.desc, relic = true, flags = { "relic", "relic_" .. id } }
	for k, v in r.effect do
		def[k] = v
	end
	D.traits["relic_" .. id] = def
end

-- ── WEARABLES by id. The catalog is another helper's (Hunter/Wearables or
-- Games/BitLeveling/Wearables); until an id is in it, the reward is PENDING: the life keeps it
-- and the collection book shows it with this name, marked "arrives soon". ───────────────
D.WEARABLES = {
	-- (slots as the wearables catalog names them: head, face, neck, ear, wrists, hands, waist,
	-- back, ring)
	jr_roster_armband = { name = "Roster Armband", slot = "wrists", desc = "The band the Association hands out on raid mornings. You never gave yours back." },
	jr_guild_pin = { name = "Guild Collar Pin", slot = "neck", desc = "Your guild's crest, small enough to wear to dinner." },
	jr_press_scarf = { name = "Press-Night Scarf", slot = "neck", desc = "What you wore the night the evening news ran your name. It still smells of camera flash." },
	jr_vanguard_mantle = { name = "Vanguard Mantle", slot = "back", desc = "A short mantle in A-rank orange, given to those who passed the A-rank trial." },
	jr_pillar_cloak = { name = "Pillar Cloak", slot = "back", desc = "A long cloak in S-rank red. The Association has made very few." },
	jr_second_dawn_gloves = { name = "Second-Dawn Gloves", slot = "hands", desc = "One plain, one bright, like the blade they were made to go with." },
	jr_elders_shawl = { name = "Elder's Shawl", slot = "back", desc = "Knitted by three generations. Each one added a row." },
	jr_warden_belt = { name = "Warden's Belt", slot = "waist", desc = "Hi-vis webbing with a torch, a whistle and a first-aid pouch. The evacuation wardens' only uniform." },
	jr_fighter_crest = { name = "Fighter's Crest", slot = "head", desc = "A plain headband with a steel plate. Fighters who reach the top wear it to train." },
	jr_mage_circlet = { name = "Mage's Circlet", slot = "head", desc = "A thin silver circlet set with a cold blue crystal." },
	jr_assassin_hood = { name = "Ghost-Step Hood", slot = "head", desc = "Grey, light, and quieter than it has any right to be." },
	jr_tanker_bracers = { name = "Door-Holder Bracers", slot = "wrists", desc = "Two heavy bracers, scuffed flat on the outside. Tankers say they're for leaning on doors." },
	jr_ranger_quiver = { name = "Long-Shot Quiver", slot = "back", desc = "A quiver with a tally carved down its side." },
	jr_healer_sash = { name = "Mender's Sash", slot = "waist", desc = "White with one green stripe for every hundred people patched up." },
	jr_crisis_medal = { name = "Crisis Medal", slot = "neck", desc = "A medal on a plain ribbon, with a bar for every national crisis you answered." },
	jr_crown_circlet = { name = "Circlet of the Hollow Court", slot = "head", desc = "A circlet with no gem. The gem is in a museum. The circlet is yours." },
	jr_house_banner = { name = "House Banner Cape", slot = "back", desc = "Your house's colours, worn on a raid. Your grandparents would be insufferable about it." },
	jr_journal_satchel = { name = "Journal Satchel", slot = "waist", desc = "A worn satchel with your Journal in it, every page full." },
}

-- ── TITLES are names a quest gives (the Journal shows the best you hold; the collection book
-- counts every one). Built from the quests below.

-- ── STARTING PERKS for the next life (Legacy.luau applies the ones a player chose) ────────
D.PERKS = {
	perk_early_drills = { name = "Gate Drills from Six", desc = "The next life starts with +3 Strength and +3 Agility.", start = { stats = { strength = 3, agility = 3 } } },
	perk_book_learning = { name = "A House Full of Books", desc = "The next life starts with +5 Intelligence.", start = { stats = { intelligence = 5 } } },
	perk_quiet_mind = { name = "A Quiet Mind", desc = "The next life starts with +5 Mana.", start = { stats = { willpower = 5 } } },
	perk_family_savings = { name = "Family Savings", desc = "The next life starts with 20 million won put aside.", start = { money = 20 } },
	perk_hunter_blood = { name = "Hunter Blood", desc = "The next life starts with +12 Vitality.", start = { stats = { vitality = 12 } } },
	perk_known_name = { name = "A Known Name", desc = "The next life starts with +5 Charisma.", start = { stats = { charisma = 5 } } },
	perk_lucky_star = { name = "Born Under a Lucky Star", desc = "The next life starts with +4 Luck.", start = { stats = { luck = 4 } } },
	perk_crystal_trust = { name = "Crystal Trust", desc = "The next life starts with 60 mana crystals for the Forge.", start = { crystals = 60 } },
	perk_archive_key = { name = "The Archive Key", desc = "The next life starts with the Journal's own Archive pages open.", start = { codex = { "lx_jr_journal", "lx_jr_trials", "lx_jr_legacy" } } },
	perk_guild_letter = { name = "A Letter of Introduction", desc = "When the next life joins a guild, it starts with 15 more favour.", start = { flags = { "lg_guild_letter" } } },
	perk_house_stories = { name = "House Stories", desc = "The next life grows up on the house's stories: +2 to every stat.", start = { stats = { strength = 2, agility = 2, intelligence = 2, willpower = 2, charisma = 2, luck = 2 } } },
	perk_atlas = { name = "The House Atlas", desc = "The next life starts with the Deep Atlas's first pages and a page of it as a relic: +4 Intelligence, +2 Luck.", start = { relic = "atlas_page", codex = { "lx_jr_atlas" } } },
	perk_steady_hands = { name = "Steady Hands", desc = "The next life starts with The Untouched Vial, a relic: +6 Vitality, and a little harder to hurt.", start = { relic = "full_vial" } },
}
D.PERK_ORDER = { "perk_early_drills", "perk_book_learning", "perk_quiet_mind", "perk_family_savings", "perk_hunter_blood", "perk_known_name", "perk_lucky_star", "perk_crystal_trust", "perk_archive_key", "perk_guild_letter", "perk_atlas", "perk_house_stories", "perk_steady_hands" }

-- a class's legendary arm (the "@class" weapon reward)
D.CLASS_ARMS = {
	fighter = "jr_redline_gauntlets",
	tanker = "jr_tollgate_halberd",
	assassin = "jr_quietstep_tanto",
	ranger = "jr_heronwatch_bow",
	mage = "jr_smallhours_quill",
	healer = "jr_wardens_lamp",
}

-- ── THE QUESTS ───────────────────────────────────────────────────────────────────────────
D.list = {}
local function Q(q: any): any
	table.insert(D.list, q)
	return q
end
local function G(key: string, arg: any, n: number, label: string): any
	return { key, arg, n, label }
end

-- ══ YOUTH ════════════════════════════════════════════════════════════════════════════════
Q({ id = "m_y_page", kind = "main", arc = "youth", band = 0, title = "The First Page",
	text = "Every Hunter's journal starts the same way: with a child who doesn't know what a Gate is yet. Grow up a little.",
	goals = { G("age", nil, 4, "Turn four") }, open = {},
	reward = { stats = { luck = 1 }, codex = { "lx_jr_journal" } } })
Q({ id = "m_y_news", kind = "main", arc = "youth", band = 0, title = "The Gate on the Evening News",
	text = "Grown-ups go quiet when the news shows a Gate. Notice one for yourself.",
	goals = { G("witnessed", nil, 1, "See a Gate incident") }, open = { age = 5, after = { "m_y_page" } },
	reward = { stats = { willpower = 1 } } })
Q({ id = "m_y_class", kind = "main", arc = "youth", band = 0, title = "Top of the Class",
	text = "The Association recruits from schools that teach Gate science. Study hard enough to be noticed.",
	goals = { G("stat", "intelligence", 40, "Reach 40 Intelligence") }, open = { age = 7, maxAge = 22, after = { "m_y_page" } },
	reward = { stats = { intelligence = 2 }, title = "Star Pupil" } })
Q({ id = "m_y_runner", kind = "main", arc = "youth", band = 0, title = "Fastest in the Schoolyard",
	text = "In every drill, someone gets to the shelter first. Make it you.",
	goals = { G("stat", "agility", 35, "Reach 35 Agility") }, open = { age = 7, maxAge = 22, after = { "m_y_page" } },
	reward = { stats = { agility = 2 } } })
Q({ id = "m_y_friend", kind = "main", arc = "youth", band = 0, title = "Someone to Walk Home With",
	text = "A friend who waits at the school gate for you. Find one.",
	goals = { G("friends", nil, 1, "Have a close friend") }, open = { age = 6, after = { "m_y_page" } },
	reward = { stats = { charisma = 2 } } })
Q({ id = "m_y_drills", kind = "main", arc = "youth", band = 0, title = "Gate Drills",
	text = "Sirens, lines, the walk to the shelter. By now you could lead it.",
	goals = { G("witnessed", nil, 3, "See three Gate incidents"), G("age", nil, 10, "Turn ten") }, open = { age = 8, after = { "m_y_news" } },
	reward = { stats = { willpower = 2 }, title = "Drill Leader" } })
Q({ id = "m_y_strong", kind = "main", arc = "youth", band = 0, title = "Carry Your Own Bag",
	text = "Hunters carry everything. Start with your own school bag, and then everyone else's.",
	goals = { G("stat", "strength", 40, "Reach 40 Strength") }, open = { age = 9, maxAge = 22, after = { "m_y_page" } },
	reward = { stats = { strength = 2 } } })
Q({ id = "m_y_adult", kind = "main", arc = "youth", band = 0, title = "Coming of Age",
	text = "Eighteen. The Association's measuring rooms take walk-ins now.",
	goals = { G("age", nil, 18, "Turn eighteen") }, open = { age = 14, after = { "m_y_page" } },
	reward = { money = 2, codex = { "lx_jr_trials" } } })
Q({ id = "m_y_measure", kind = "main", arc = "youth", band = 0, title = "The Measuring Room",
	text = "Some people wake up one morning with strength that wasn't there the night before. Most never do. Live, and find out which you are.",
	goals = { G("awakened", nil, 1, "Awaken") }, open = { age = 15, maxAge = 30, after = { "m_y_page" } },
	reward = { money = 3, title = "Awakened" } })

-- ══ THE LICENCE ═════════════════════════════════════════════════════════════════════════
Q({ id = "m_l_licence", kind = "main", arc = "licence", band = 1, title = "Licence in Hand",
	text = "Awakened is not the same as licensed. Get measured, get registered, get the card.",
	goals = { G("licensed", nil, 1, "Hold a Hunter's licence") }, open = { awakened = true },
	reward = { money = 3, relic = "first_card", codex = { "lx_jr_licence" } } })
Q({ id = "m_l_first", kind = "main", arc = "licence", band = 1, title = "Your First Gate",
	text = "The first one is never the hardest. It's the one you remember.",
	goals = { G("clears", 0, 1, "Clear a Gate") }, open = { licensed = true, after = { "m_l_licence" } },
	reward = { weapon = { "jr_licence_blade", 1 }, title = "Rookie" } })
Q({ id = "m_l_party", kind = "main", arc = "licence", band = 1, title = "Someone at Your Back",
	text = "Nobody raids alone for long. Bring someone along who'll come again.",
	goals = { G("party", nil, 1, "Have a party member") }, open = { licensed = true, after = { "m_l_licence" } },
	reward = { stats = { charisma = 2 }, money = 2 } })
Q({ id = "m_l_kit", kind = "main", arc = "licence", band = 1, title = "Kitted Out",
	text = "The Association's loaner sword won't do forever. Carry something better.",
	goals = { G("wpower", nil, 30, "Carry a weapon of power 30 or more") }, open = { licensed = true, after = { "m_l_licence" } },
	reward = { mats = { crystals = 20 } } })
Q({ id = "m_l_roster", kind = "main", arc = "licence", band = 1, title = "The Morning Roster",
	text = "Sign up, show up, go in. Again.",
	goals = { G("raids", nil, 5, "Go on five raids") }, open = { licensed = true, after = { "m_l_first" } },
	reward = { money = 3, wearable = "jr_roster_armband" } })

-- ══ GATE TRIALS: three a rank, one rank above your own at most ══════════════════════════
local TRIAL_NAMES = {
	{ "Gate Rookie", "E" }, { "Dungeon Regular", "D" }, { "Raid Veteran", "C" },
	{ "Strike Leader", "B" }, { "Vanguard", "A" }, { "Pillar of the Gates", "S" },
}
local MASTERY_N = { 8, 8, 6, 6, 5, 4 }
local TRIAL_TEXT = {
	{ "The Association's instructors start every rookie the same way: E-rank Gates, goblins and slimes, until it's boring. Boring is the point.",
		"Three E-rank Gates cleared, and one of them without opening a potion. Prove you can do it clean.",
		"An E-rank Gate shouldn't be able to surprise you any more. Clear enough of them that it can't." },
	{ "D-rank Gates have bosses that fight back properly. Take one down.",
		"Three D-rank Gates, and one with every potion still corked. The examiners will want to see your kit.",
		"Plenty of Hunters spend their whole careers in D-rank Gates. Be the one the others call when it goes wrong." },
	{ "C-rank Gates are where guilds start watching. Clear one.",
		"Prove yourself at a C-rank Gate: clear three, one without a potion.",
		"A C-rank Hunter is the backbone of a big raid. Clear enough that the backbone is you." },
	{ "B-rank Gates are a strike team's work. Go in with one.",
		"Three B-rank Gates and one of them clean. The strike captains talk about this kind of thing.",
		"A B-rank Gate is a business decision for a guild. Make yourself the sure thing." },
	{ "Only a few hundred Hunters in the country are A-rank. A-rank Gates are why. Clear one.",
		"Three A-rank Gates and one clean. People will tell this story at your retirement.",
		"Keep clearing A-rank Gates until the Association stops asking whether you can." },
	{ "An S-rank Gate is a national event. Walk into one and come back out.",
		"Three S-rank Gates, and one without a single potion. Nobody will believe you. Do it anyway.",
		"There is no trial after this one. There are only the Gates, and you." },
}
local TRIAL_REWARDS = {
	-- E
	{ { money = 2, mats = { crystals = 15 } }, { title = "Gate Rookie", stats = { vitality = 4 } }, { relic = "full_vial", money = 3 } },
	-- D
	{ { money = 4, mats = { crystals = 25, core = 2, cores = 1 } }, { title = "Dungeon Regular", relic = "cracked_core" }, { money = 8, perk = "perk_hunter_blood", stats = { strength = 2, agility = 2 } } },
	-- C: the middle ranks give a choice
	{ { money = 15, mats = { crystals = 40, core = 3, cores = 1 } }, { title = "Raid Veteran", relic = "trial_seal" },
		{ choice = {
			{ label = "Your class's legendary arm", reward = { weapon = "@class" } },
			{ label = "The Strike Team Badge (relic)", reward = { relic = "strike_badge" } },
			{ label = "A perk for your next life: A House Full of Books", reward = { perk = "perk_book_learning", money = 20 } },
		} } },
	-- B
	{ { money = 50, mats = { crystals = 60, core = 4, cores = 1 } }, { title = "Strike Leader", houseRep = 10 },
		{ choice = {
			{ label = "The Houseguard Katana (legendary arm)", reward = { weapon = { "jr_houseguard_katana", 2 } } },
			{ label = "The Red Lantern (relic)", reward = { relic = "red_lantern", houseRep = 5 } },
			{ label = "A perk for your next life: Crystal Trust", reward = { perk = "perk_crystal_trust", mats = { crystals = 200 } } },
		} } },
	-- A: the showpieces start
	{ { money = 200, mats = { crystals = 90, core = 5, cores = 1 } }, { title = "Vanguard", wearable = "jr_vanguard_mantle", houseRep = 15 }, { relic = "vanguard_horn", houseRep = 20, money = 300 } },
	-- S
	{ { money = 1500, mats = { crystals = 140, core = 6, cores = 1 } }, { title = "Pillar of the Gates", weapon = { "jr_eventide_scythe", 2 }, wearable = "jr_pillar_cloak", houseRep = 30 },
		{ weapon = { "jr_comet_chakrams", 3 }, relic = "pillar_stone", houseRep = 50 } },
}
for r = 1, 6 do
	local L = D.LETTER[r]
	local names = { "First Light", "Proven", "Mastery" }
	for i = 1, 3 do
		local goals
		-- (a Gate of this rank or harder counts: a D-rank Hunter is rarely sent into E-rank Gates)
		local orUp = if r < 6 then " or harder" else ""
		if i == 1 then
			goals = { G("clearsUp", r, 1, "Clear " .. (if r == 1 then "an" else "a") .. " " .. L .. "-rank Gate" .. orUp) }
		elseif i == 2 then
			goals = { G("clearsUp", r, 3, "Clear three " .. L .. "-rank Gates" .. orUp), G("cleanUp", r, 1, "One without a potion") }
		else
			goals = { G("clearsUp", r, MASTERY_N[r], string.format("Clear %d %s-rank Gates%s", MASTERY_N[r], L, orUp)), G("bosses", nil, ({ 6, 12, 20, 30, 45, 60 })[r], string.format("Beat %d bosses in all", ({ 6, 12, 20, 30, 45, 60 })[r])) }
		end
		local after = nil
		if i > 1 then
			after = { string.format("m_t%d_%d", r, i - 1) }
		elseif r > 1 then
			after = { string.format("m_t%d_2", r - 1) }
		else
			after = { "m_l_licence" }
		end
		Q({ id = string.format("m_t%d_%d", r, i), kind = "main", arc = "trials", band = r,
			title = string.format("%s-Rank Trial %s: %s", L, ({ "I", "II", "III" })[i], names[i]),
			text = TRIAL_TEXT[r][i],
			goals = goals,
			open = { licensed = true, rank = math.max(1, r - 1), after = after },
			reward = TRIAL_REWARDS[r][i] })
	end
end
local _ = TRIAL_NAMES

-- ══ THE SECOND MEASURE (the very few who are re-measured) ════════════════════════════════
Q({ id = "m_r_measured", kind = "main", arc = "second", band = 3, title = "Measured Twice",
	text = "It almost never happens. The Association has a form for it anyway, three pages long, and nobody at the desk has filled one in before.",
	goals = { G("reawakened", nil, 1, "Be re-measured") }, open = { reawakened = true },
	reward = { title = "Twice-Measured", codex = { "lx_jr_second" }, money = 10 } })
Q({ id = "m_r_weight", kind = "main", arc = "second", band = 3, title = "New Weight",
	text = "Your hands don't know how strong they are yet. Learn them in a Gate of your new rank.",
	goals = { G("clearsMine", nil, 2, "Clear two Gates of your new rank") }, open = { reawakened = true, after = { "m_r_measured" } },
	reward = { stats = { strength = 3, agility = 3, intelligence = 3 } } })
Q({ id = "m_r_friends", kind = "main", arc = "second", band = 3, title = "The Ones Who Knew You Before",
	text = "Some people treat you differently now. Keep the ones who don't.",
	goals = { G("friends", nil, 3, "Have three close friends") }, open = { reawakened = true, after = { "m_r_measured" } },
	reward = { stats = { charisma = 4 }, houseRep = 5 } })
Q({ id = "m_r_proof", kind = "main", arc = "second", band = 4, title = "Proof Beyond the First Measure",
	text = "The rumours say it's a measuring error. Clear a Gate of your new rank without a single potion and let them say it again.",
	goals = { G("cleanMine", nil, 1, "Clear a Gate of your new rank without a potion") }, open = { reawakened = true, after = { "m_r_weight" } },
	reward = { relic = "second_dawn" } })
Q({ id = "m_r_dawn", kind = "main", arc = "second", band = 5, title = "The Second Dawn",
	text = "Twice measured, twice proven. There is a blade the Association keeps for people like you, and gloves to go with it.",
	goals = { G("clearsMine", nil, 6, "Clear six Gates of your new rank"), G("bosses", nil, 25, "Beat 25 bosses in all") }, open = { reawakened = true, after = { "m_r_proof" } },
	reward = { weapon = { "jr_second_dawn_odachi", 2 }, wearable = "jr_second_dawn_gloves", houseRep = 25 } })

-- ══ GUILD RANKS ══════════════════════════════════════════════════════════════════════════
Q({ id = "m_g_find", kind = "main", arc = "guild", band = 2, title = "A Guild of Your Own",
	text = "Freelancers live on the Association's roster. Guild Hunters live on a guild's. Find one that will have you.",
	goals = { G("guild", nil, 1, "Join a guild") }, open = { licensed = true, after = { "m_l_first" } },
	reward = { favour = 10, title = "Guild Hunter" } })
Q({ id = "m_g_member", kind = "main", arc = "guild", band = 2, title = "Full Member",
	text = "Recruits carry. Members get a say. Earn your place.",
	goals = { G("grank", nil, 2, "Reach Member in your guild") }, open = { after = { "m_g_find" } },
	reward = { money = 6, wearable = "jr_guild_pin" } })
Q({ id = "m_g_strike", kind = "main", arc = "guild", band = 3, title = "The Strike Team",
	text = "The strike team goes in first. Get picked.",
	goals = { G("grank", nil, 3, "Join your guild's strike team") }, open = { after = { "m_g_member" } },
	reward = { stats = { strength = 2, agility = 2 }, favour = 10, relic = "strike_order" } })
Q({ id = "m_g_favour", kind = "main", arc = "guild", band = 3, title = "In Good Standing",
	text = "A guild remembers who turned up when it counted.",
	goals = { G("favour", nil, 60, "Reach 60 favour with your guild") }, open = { after = { "m_g_find" } },
	reward = { relic = "guild_seal" } })
Q({ id = "m_g_officer", kind = "main", arc = "guild", band = 4, title = "An Officer's Seat",
	text = "Officers decide which Gates the guild bids on and who goes in. It's more paperwork than you'd think.",
	goals = { G("grank", nil, 4, "Become an officer") }, open = { after = { "m_g_strike" } },
	reward = { choice = {
		{ label = "The Bannerfall Glaive (legendary arm)", reward = { weapon = { "jr_bannerfall_glaive", 2 } } },
		{ label = "Guild funds and favour", reward = { money = 120, favour = 15 } },
	}, title = "Guild Officer" } })
Q({ id = "m_g_trust", kind = "main", arc = "guild", band = 4, title = "The Master's Trust",
	text = "The guild master asks your opinion before the meeting, not during it.",
	goals = { G("favour", nil, 90, "Reach 90 favour with your guild") }, open = { after = { "m_g_favour" } },
	reward = { perk = "perk_guild_letter", houseRep = 10 } })
Q({ id = "m_g_vice", kind = "main", arc = "guild", band = 5, title = "Vice Master",
	text = "Second chair of a whole guild. The first chair is somebody else's to fill.",
	goals = { G("grank", nil, 5, "Become vice master") }, open = { after = { "m_g_officer" } },
	reward = { weapon = { "jr_vicemaster_warfan", 2 }, title = "Vice Master", houseRep = 20 } })

-- ══ A NAME OF YOUR OWN ═══════════════════════════════════════════════════════════════════
Q({ id = "m_f_local", kind = "main", arc = "fame", band = 2, title = "A Local Name",
	text = "Save a few people and the corner shop starts giving you a discount.",
	goals = { G("saved", nil, 3, "Save people at three incidents") }, open = { age = 16 },
	reward = { title = "Neighbourhood Hunter", houseRep = 5 } })
Q({ id = "m_f_news", kind = "main", arc = "fame", band = 3, title = "On the Evening News",
	text = "The same news you watched as a child, with your name in it.",
	goals = { G("saved", nil, 8, "Save people at eight incidents"), G("rank", nil, 3, "Be C-rank or above") }, open = { after = { "m_f_local" }, rank = 2 },
	reward = { wearable = "jr_press_scarf", houseRep = 10 } })
Q({ id = "m_f_country", kind = "main", arc = "fame", band = 5, title = "A Name the Country Knows",
	text = "Taxi drivers recognise you. Your mother has started a scrapbook. It's getting heavy.",
	goals = { G("saved", nil, 18, "Save people at eighteen incidents"), G("clearsUp", 4, 10, "Clear ten Gates of B-rank or above") }, open = { after = { "m_f_news" }, rank = 4 },
	reward = { weapon = { "jr_daybreak_scepter", 2 }, title = "Known Nationwide", houseRep = 25 } })
Q({ id = "m_f_legend", kind = "main", arc = "fame", band = 6, title = "Living Legend",
	text = "Children play at being you in the schoolyard. Some of them get the details wrong. You let them.",
	goals = { G("saved", nil, 35, "Save people at 35 incidents"), G("rank", nil, 5, "Be A-rank or above") }, open = { after = { "m_f_country" } },
	reward = { relic = "city_key", title = "Living Legend", houseRep = 40 } })

-- ══ NATIONAL CRISES (original Gate disasters in canon's background) ══════════════════════
local CRISES = {
	{ id = "sevenbridge", name = "The Seven-Bridge Freeze", rank = 5, minRank = 4, gateYear = 4,
		text = "An A-rank Gate has opened under the river and frozen it solid in an hour. Seven bridges are icing over with traffic on them. Every A-rank and B-rank in the region is being called in.",
		reward = { relic = "bridge_ice", houseRep = 20, money = 150 }, bonus = { weapon = { "jr_sevenbridge_greatsword", 2 } } },
	{ id = "irontide", name = "The Iron Tide", rank = 5, minRank = 4, gateYear = 5, after = "sevenbridge",
		text = "A Gate in the industrial port has broken, and what came out is a tide of iron-shelled beetles rolling inland. The line is being drawn at the ring road.",
		reward = { relic = "iron_carapace", houseRep = 20, money = 180 }, bonus = { weapon = { "jr_irontide_rampart", 2 } } },
	{ id = "tidewall", name = "The Tidewall Flood", rank = 5, minRank = 4, gateYear = 6, after = "irontide",
		text = "A flood Gate is pouring seawater into a harbour town faster than it can drain, and something with wings is nesting above it. The town needs eleven hours to get out.",
		reward = { relic = "tide_shell", houseRep = 25, money = 220 }, bonus = { weapon = { "jr_tidewall_trident", 2 } } },
	{ id = "lamplight", name = "The Lamplight Siege", rank = 6, minRank = 5, gateYear = 7, after = "tidewall",
		text = "An S-rank Gate has opened over a city's power station, and every light within forty kilometres has gone out. The dead are walking in the dark. The national strike teams are on their way; the city needs people to hold until they arrive.",
		reward = { relic = "lamp_wick", houseRep = 35, money = 900 }, bonus = { weapon = { "jr_lamplight_vessel", 3 } } },
	{ id = "glasswood", name = "The Glasswood Bloom", rank = 6, minRank = 5, gateYear = 8, after = "lamplight",
		text = "A forest Gate is spreading. Every tree it touches turns to glass, and something old and scaled is circling over the canopy. The Association has drawn a line on the map and asked who will stand on it.",
		reward = { relic = "glass_leaf", houseRep = 35, money = 1100 }, bonus = { weapon = { "jr_glasswood_longbow", 3 } } },
	{ id = "hollowcourt", name = "The Hollow Court", rank = 6, minRank = 5, gateYear = 9, after = "glasswood",
		text = "A palace has appeared inside a Gate in the capital's old quarter, and its king sits on an empty throne. Every Hunter who went in has come out unable to remember the way. The country is asking for its best.",
		reward = { relic = "hollow_shard", houseRep = 50, money = 2500, wearable = "jr_crisis_medal" }, bonus = { weapon = { "jr_crownless_codex", 3 }, wearable = "jr_crown_circlet" } },
}
D.CRISES = CRISES
for _, c in CRISES do
	local qid = "m_cr_" .. c.id
	Q({ id = qid, kind = "main", arc = "crisis", band = c.rank, title = "Crisis: " .. c.name,
		text = c.text,
		goals = { G("flag", "jra_" .. c.id, 1, "Answer the call") },
		open = { licensed = true, rank = c.minRank, gateYear = c.gateYear, notRewritten = true, after = if c.after then { "m_cr_" .. c.after } else nil },
		card = true,
		lapse = "jrx_" .. c.id,
		reward = c.reward,
		bonus = { flag = "jrw_" .. c.id, label = "Win the boss room", reward = c.bonus } })
end

-- ══ WITHOUT A LICENCE (a life that never awakens) ════════════════════════════════════════
Q({ id = "m_c_life", kind = "main", arc = "civilian", band = 1, title = "A Life Without a Licence",
	text = "Most people never awaken. The Gates are still their world too. Make a life in it.",
	goals = { G("age", nil, 27, "Turn 27 without awakening") }, open = { civilian = true, age = 26 },
	reward = { stats = { willpower = 3 }, codex = { "lx_jr_civilian" } } })
Q({ id = "m_c_warden", kind = "main", arc = "civilian", band = 2, title = "Evacuation Warden",
	text = "When the sirens go, someone has to open the shelter and count heads. Volunteer.",
	goals = { G("witnessed", nil, 8, "Be there for eight Gate incidents") }, open = { civilian = true, after = { "m_c_life" } },
	reward = { wearable = "jr_warden_belt", stats = { charisma = 2 } } })
Q({ id = "m_c_hero", kind = "main", arc = "civilian", band = 3, title = "Civilian Hero",
	text = "No licence, no weapon, no Mana. Just you, going back in for someone.",
	goals = { G("saved", nil, 3, "Save people at three incidents") }, open = { civilian = true, after = { "m_c_life" } },
	reward = { title = "Civilian Hero", houseRep = 10, weapon = { "jr_wardens_lamp", 1 } } })
Q({ id = "m_c_trade", kind = "main", arc = "civilian", band = 2, title = "Gate-Side Trade",
	text = "Crystals, cores, repairs, insurance, noodles for raid parties at 3 a.m. Somebody gets rich off the Gates. Why not you?",
	goals = { G("peak", nil, 60, "Hold 60 million won at once") }, open = { civilian = true, after = { "m_c_life" } },
	reward = { money = 10, perk = "perk_family_savings" } })
Q({ id = "m_c_table", kind = "main", arc = "civilian", band = 3, title = "The Family Table",
	text = "Gates come and go. The people around your table are what lasts.",
	goals = { G("friends", nil, 4, "Have four close friends") }, open = { civilian = true, after = { "m_c_life" } },
	reward = { houseRep = 10, perk = "perk_quiet_mind" } })
Q({ id = "m_c_witness", kind = "main", arc = "civilian", band = 4, title = "Witness to an Age",
	text = "You've seen more Gates than most Hunters. Write it down. Somebody should.",
	goals = { G("witnessed", nil, 20, "Be there for twenty Gate incidents"), G("age", nil, 45, "Turn 45") }, open = { civilian = true, after = { "m_c_warden" } },
	reward = { relic = "witness_diary", houseRep = 15 } })

-- ══ TWILIGHT ═════════════════════════════════════════════════════════════════════════════
Q({ id = "m_tw_teach", kind = "main", arc = "twilight", band = 7, title = "Teach the Next Ones",
	text = "The rookies call you by your rank now, not your name. Show them how you stayed alive.",
	goals = { G("age", nil, 45, "Turn 45"), G("friends", nil, 4, "Have four close friends"), G("clears", 0, 15, "Clear fifteen Gates in all") }, open = { licensed = true, age = 40 },
	reward = { relic = "mentors_whistle", perk = "perk_early_drills" } })
Q({ id = "m_tw_hang", kind = "main", arc = "twilight", band = 7, title = "Hang Up the Blade",
	text = "One last look at the weapon rack. The Association sends a plaque.",
	goals = { G("age", nil, 58, "Turn 58"), G("clears", 0, 25, "Clear 25 Gates in all") }, open = { licensed = true, age = 50 },
	reward = { title = "Retired with Honours", houseRep = 15 } })
Q({ id = "m_tw_elder", kind = "main", arc = "twilight", band = 7, title = "Elder of the House",
	text = "The family comes to you with its arguments now. You've learned to listen first.",
	goals = { G("age", nil, 70, "Turn 70") }, open = { age = 60 },
	reward = { houseRep = 20, perk = "perk_house_stories" } })
Q({ id = "m_tw_journal", kind = "main", arc = "twilight", band = 7, title = "A Full Journal",
	text = "Page after page. Somebody in the family will read every one.",
	goals = { G("quests", nil, 60, "Complete 60 quests in this life") }, open = { age = 30 },
	reward = { relic = "keeper_quill", wearable = "jr_journal_satchel", title = "Keeper of the Journal", houseRep = 30 } })
Q({ id = "m_tw_winters", kind = "main", arc = "twilight", band = 7, title = "Ninety Winters",
	text = "Ninety years of Gates, or of a world that forgot them. Either way, you saw it.",
	goals = { G("age", nil, 90, "Turn 90") }, open = { age = 80 },
	reward = { wearable = "jr_elders_shawl", houseRep = 25 } })
Q({ id = "m_tw_banner", kind = "main", arc = "twilight", band = 7, title = "Raise the House Banner",
	text = "Your house's colours have been on raids, on the news and on a plaque. Have a banner made.",
	goals = { G("houseRep", nil, 80, "Earn 80 house renown in this life") }, open = { age = 25 },
	reward = { wearable = "jr_house_banner", perk = "perk_known_name" } })

-- ══ YOUR CLASS (side) ════════════════════════════════════════════════════════════════════
local CLASS_Q = {
	fighter = { stat = "strength", word = "Strength",
		{ "Front of the Line", "Fighters stand where the hall narrows. Get strong enough to be the one standing there.", "relic", nil },
		{ "The Unbroken Edge", "Three clears of C-rank or above, every potion still corked. The edge held. So did you.", "unbroken_whetstone" },
		{ "Fighter's Peak", "The other Fighters in the gym stop to watch you train.", "jr_fighter_crest" } },
	mage = { stat = "intelligence", word = "Intelligence",
		{ "Steady Spell", "Spells cast in a panic go wide. Study until yours don't.", "relic", nil },
		{ "The Quiet Mind", "Three clears of C-rank or above with no potions: the Mana never ran dry.", "quiet_lens" },
		{ "Archmage's Study", "Your notes are being photocopied at the Association's academy.", "jr_mage_circlet" } },
	assassin = { stat = "agility", word = "Agility",
		{ "Light Feet", "Get where you need to be before the monster knows it needs to turn round.", "relic", nil },
		{ "Ghost Step", "Three clears of C-rank or above without a single potion. Nothing touched you.", "ghost_thread" },
		{ "The Unseen Hand", "Scouts trade stories about you. None of them saw you do it.", "jr_assassin_hood" } },
	tanker = { stat = "vitality", word = "Vitality",
		{ "Shoulders Like a Door", "Tankers take the hit so nobody else does. Get big enough to take it.", "relic", nil },
		{ "Hold the Door", "Three clean clears of C-rank or above. Everybody walked out behind you.", "door_nail" },
		{ "The Wall", "Strike teams ask for you by name when the Gate is ugly.", "jr_tanker_bracers" } },
	ranger = { stat = "agility", word = "Agility",
		{ "Steady Aim", "Rangers shoot past their friends. Train until that never worries anyone.", "relic", nil },
		{ "The Long Shot", "Three clean clears of C-rank or above. Nothing ever reached you.", "far_feather" },
		{ "Eyes of the Raid", "Strike captains want you on the high ground, calling what you see.", "jr_ranger_quiver" } },
	healer = { stat = "willpower", word = "Mana",
		{ "Warm Hands", "Healers spend their Mana on everyone else. Grow enough to spare.", "relic", nil },
		{ "No One Left Behind", "Three clean clears of C-rank or above. Everybody you went in with walked out.", "warm_hands" },
		{ "The Mender", "There's a waiting list for raids you heal. You never see it.", "jr_healer_sash" } },
}
local CLASS_ORDER = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
for _, cls in CLASS_ORDER do
	local c = CLASS_Q[cls]
	local t1, t2, t3 = c[1], c[2], c[3]
	local high = if c.stat == "vitality" then { 150, 320 } else { 80, 160 }
	Q({ id = "s_cl_" .. cls .. "_1", kind = "side", arc = "class", band = 2, title = t1[1], text = t1[2],
		goals = { G("stat", c.stat, high[1], string.format("Reach %d %s", high[1], c.word)) }, open = { class = cls, licensed = true },
		reward = { stats = { [c.stat] = if c.stat == "vitality" then 8 else 3 }, money = 5 } })
	Q({ id = "s_cl_" .. cls .. "_2", kind = "side", arc = "class", band = 3, title = t2[1], text = t2[2],
		goals = { G("cleanUp", 3, 3, "Three clean clears of C-rank or above") }, open = { class = cls, after = { "s_cl_" .. cls .. "_1" } },
		reward = { relic = t2[3] } })
	Q({ id = "s_cl_" .. cls .. "_3", kind = "side", arc = "class", band = 5, title = t3[1], text = t3[2],
		goals = { G("stat", c.stat, high[2], string.format("Reach %d %s", high[2], c.word)), G("bosses", nil, 40, "Beat 40 bosses in all") }, open = { class = cls, after = { "s_cl_" .. cls .. "_2" } },
		reward = { wearable = t3[3], houseRep = 10 } })
end

-- ══ GATE LORE: the thirteen kinds of Gate (Guilds.THEMES) ════════════════════════════════
local THEMES = {
	{ "strange", "Strange Places", "Mazes, floating halls, rooms that weren't there a minute ago.", "Mazewise" },
	{ "demons", "Demons and Dark Elves", "Black iron, red eyes and a tower that goes up forever.", "Demon-Facer" },
	{ "undead", "The Undead", "Crypts and bone halls. The quiet ones are the worst.", "Bone-Quiet" },
	{ "frost", "Ice and Snow", "Your breath freezes before it leaves your mouth.", "Frostwalker" },
	{ "fire", "Fire and Ash", "Red sand, lava light and heat that gets through any armour.", "Ember-Proof" },
	{ "fliers", "Wings", "Harpies, wyverns and drakes: everything comes from above.", "Wingcutter" },
	{ "water", "Water and Swamp", "Sunken temples, flooded halls and things that wait under the surface.", "Deep Diver" },
	{ "insects", "Insects and Crawlers", "Hives, tunnels and a sound like rain that isn't rain.", "Hive-Breaker" },
	{ "mines", "Mines and Golems", "Crystal seams, rune-lit forges and stone that gets up.", "Stone-Sure" },
	{ "vermin", "Goblins and Vermin", "Every rookie's first Gate. Never only one goblin.", "Pest Warden" },
	{ "orcs", "Orcs, Trolls and Giants", "Everything is bigger in there, including the doors.", "Giant-Feller" },
	{ "beasts", "Beasts", "Wolves, boars and bears that remember being hunted.", "Packbreaker" },
	{ "elves", "Elves and Old Forests", "Trees taller than towers, and archers in every one.", "Old-Forest Friend" },
}
D.THEMES = THEMES
for _, t in THEMES do
	local id, name, flavour, title = t[1], t[2], t[3], t[4]
	Q({ id = "s_th_" .. id .. "_1", kind = "side", arc = "themes", band = 2, title = "Gate Lore: " .. name,
		text = flavour .. " Clear two of these Gates and the Archive will want your notes.",
		goals = { G("theme", id, 2, "Clear two Gates of this kind") }, open = { licensed = true },
		reward = { mats = { crystals = 25 }, favourTheme = id } })
	Q({ id = "s_th_" .. id .. "_2", kind = "side", arc = "themes", band = 4, title = name .. ": Specialist",
		text = "Guilds that specialise in these Gates ask for you by name.",
		goals = { G("theme", id, 8, "Clear eight Gates of this kind") }, open = { after = { "s_th_" .. id .. "_1" } },
		reward = { title = title, money = 25, favourTheme = id } })
end

-- ══ PEOPLE ═══════════════════════════════════════════════════════════════════════════════
Q({ id = "s_p_circle", kind = "side", arc = "people", band = 1, title = "A Circle of Your Own",
	text = "Three people who'd pick up the phone at 3 a.m.", goals = { G("friends", nil, 3, "Have three close friends") }, open = { age = 16 },
	reward = { stats = { charisma = 2 } } })
Q({ id = "s_p_district", kind = "side", arc = "people", band = 3, title = "Half the District Knows You",
	text = "You can't buy groceries without three conversations.", goals = { G("friends", nil, 6, "Have six close friends") }, open = { after = { "s_p_circle" } },
	reward = { stats = { charisma = 4 }, houseRep = 5 } })
Q({ id = "s_p_bond", kind = "side", arc = "people", band = 2, title = "Closer Than Family",
	text = "Someone who knows exactly what you're going to say.", goals = { G("bestBond", nil, 90, "Reach a bond of 90 with someone") }, open = { age = 12 },
	reward = { stats = { willpower = 3 } } })
Q({ id = "s_p_party3", kind = "side", arc = "people", band = 3, title = "A Full Party",
	text = "Three people at your back who know the plan before you say it.", goals = { G("party", nil, 3, "Have three party members") }, open = { licensed = true },
	reward = { stats = { charisma = 3 }, money = 10 } })
Q({ id = "s_p_meet", kind = "side", arc = "people", band = 2, title = "Faces in the Guild Quarter",
	text = "Hunters, porters, examiners, shopkeepers. Get to know the people the Gates run on.", goals = { G("people", nil, 15, "Know fifteen people") }, open = { age = 18 },
	reward = { stats = { charisma = 2 }, money = 3 } })

-- ══ PLACES ═══════════════════════════════════════════════════════════════════════════════
Q({ id = "s_pl_move", kind = "side", arc = "places", band = 1, title = "New Streets",
	text = "Live somewhere you weren't born.", goals = { G("districts", nil, 2, "Live in two districts") }, open = { age = 18 },
	reward = { stats = { luck = 2 } } })
Q({ id = "s_pl_four", kind = "side", arc = "places", band = 3, title = "Pins on the Map",
	text = "Four districts, four sets of Gates, four favourite noodle places.", goals = { G("districts", nil, 4, "Live in four districts") }, open = { after = { "s_pl_move" } },
	reward = { stats = { luck = 2, intelligence = 2 }, money = 5 } })
Q({ id = "s_pl_abroad", kind = "side", arc = "places", band = 3, title = "Gates Abroad",
	text = "Every country measures its Gates a little differently. Live in another one.", goals = { G("countries", nil, 2, "Live in two countries") }, open = { age = 18 },
	reward = { stats = { intelligence = 3 }, codex = { "lx_jr_abroad" } } })

-- ══ THE ARCHIVE ══════════════════════════════════════════════════════════════════════════
for i, n in { 15, 40, 80, 140 } do
	Q({ id = "s_a_codex_" .. i, kind = "side", arc = "archive", band = math.min(6, i + 1), title = ({ "Reader", "Researcher", "Archivist", "Keeper of Records" })[i],
		text = ({ "The Archive has pages on everything. Read some.", "You've started correcting the Archive's footnotes.", "The Archive's staff know your face.", "There's a reading room with your name on a little brass plate." })[i],
		goals = { G("codex", nil, n, string.format("Open %d Archive pages", n)) }, open = if i > 1 then { after = { "s_a_codex_" .. (i - 1) } } else { age = 8 },
		reward = if i == 4 then { title = "Keeper of Records", perk = "perk_archive_key" } elseif i == 3 then { stats = { intelligence = 4 }, title = "Archivist" } else { stats = { intelligence = i + 1 } } })
end

-- ══ ARMS AND SPOILS ══════════════════════════════════════════════════════════════════════
Q({ id = "s_w_loot1", kind = "side", arc = "arms", band = 1, title = "Spoils", text = "Something worth carrying, out of a Gate.",
	goals = { G("loot", nil, 1, "Bring a weapon out of a Gate") }, open = { licensed = true }, reward = { mats = { crystals = 10 } } })
Q({ id = "s_w_loot10", kind = "side", arc = "arms", band = 2, title = "A Rack of Blades", text = "The stash is getting crowded.",
	goals = { G("loot", nil, 10, "Bring ten weapons out of Gates") }, open = { after = { "s_w_loot1" } }, reward = { money = 6, mats = { crystals = 30 } } })
Q({ id = "s_w_loot40", kind = "side", arc = "arms", band = 4, title = "The Armoury", text = "Forty weapons out of the Gates. Brokers call you first.",
	goals = { G("loot", nil, 40, "Bring forty weapons out of Gates") }, open = { after = { "s_w_loot10" } }, reward = { money = 40, title = "Armourer" } })
Q({ id = "s_w_shiny1", kind = "side", arc = "arms", band = 2, title = "It Shimmers", text = "About one weapon in sixty comes out with the mana soaked right into it.",
	goals = { G("shiny", nil, 1, "Find a Shiny weapon") }, open = { licensed = true }, reward = { stats = { luck = 3 }, title = "Lucky Find" } })
Q({ id = "s_w_shiny3", kind = "side", arc = "arms", band = 4, title = "Three Shimmers", text = "Lightning keeps striking. The brokers think you know something.",
	goals = { G("shiny", nil, 3, "Find three Shiny weapons") }, open = { after = { "s_w_shiny1" } }, reward = { stats = { luck = 4 }, mats = { crystals = 80 } } })
Q({ id = "s_w_stars3", kind = "side", arc = "arms", band = 3, title = "A Masterwork", text = "Three stars. The balance is perfect, the edge is perfect, and it knows it.",
	goals = { G("stars", nil, 3, "Own a ★★★ weapon") }, open = { licensed = true }, reward = { money = 10, title = "Masterwork Bearer" } })
Q({ id = "s_w_unique1", kind = "side", arc = "arms", band = 2, title = "One of a Kind", text = "There is exactly one of it in the world, and it's yours.",
	goals = { G("uniques", nil, 1, "Own a legendary arm") }, open = { licensed = true }, reward = { houseRep = 5 } })
Q({ id = "s_w_unique3", kind = "side", arc = "arms", band = 4, title = "A Hall of Legends", text = "Three legendary arms on the wall. Visitors stop talking when they see them.",
	goals = { G("uniques", nil, 3, "Own three legendary arms") }, open = { after = { "s_w_unique1" } }, reward = { houseRep = 15, title = "Collector of Legends" } })
Q({ id = "s_w_unique6", kind = "side", arc = "arms", band = 6, title = "The House Armoury", text = "Six legendary arms in one life. The museum has written to ask.",
	goals = { G("uniques", nil, 6, "Own six legendary arms") }, open = { after = { "s_w_unique3" } }, reward = { houseRep = 40, relic = "armoury_key" } })

-- ══ STRANGE GATES ════════════════════════════════════════════════════════════════════════
Q({ id = "s_g_red1", kind = "side", arc = "gates", band = 3, title = "Into the Red", text = "A Red Gate closes behind you and won't open until its boss is dead. Go in anyway, and come out.",
	goals = { G("red", nil, 1, "Come out of a Red Gate") }, open = { licensed = true, rank = 2 }, reward = { relic = "red_stone" } })
Q({ id = "s_g_red3", kind = "side", arc = "gates", band = 4, title = "Red Three Times", text = "Most Hunters never see one. You've walked out of three.",
	goals = { G("red", nil, 3, "Come out of three Red Gates") }, open = { after = { "s_g_red1" } }, reward = { title = "Red-Gate Survivor", houseRep = 10 } })
Q({ id = "s_g_double", kind = "side", arc = "gates", band = 3, title = "A Gate Inside a Gate", text = "Past the boss room, another door. Through it, another Gate. Come back from one.",
	goals = { G("double", nil, 1, "Come out of a Gate inside a Gate") }, open = { licensed = true, rank = 2 }, reward = { stats = { willpower = 4 }, title = "Second-Door Survivor" } })
Q({ id = "s_g_break1", kind = "side", arc = "gates", band = 2, title = "Hold the Break", text = "When a Gate breaks, the monsters walk out into the street. Hold the line.",
	goals = { G("breaks", nil, 1, "Hold a Dungeon Break") }, open = { age = 16 }, reward = { stats = { vitality = 6 } } })
Q({ id = "s_g_break5", kind = "side", arc = "gates", band = 4, title = "Breakwater", text = "Five Dungeon Breaks held. The street has your name on a mural.",
	goals = { G("breaks", nil, 5, "Hold five Dungeon Breaks") }, open = { after = { "s_g_break1" } }, reward = { relic = "breaker_chain", weapon = { "jr_redline_gauntlets", 2 } } })
Q({ id = "s_g_city1", kind = "side", arc = "gates", band = 1, title = "A Gate in the Street", text = "Not on the news. Right there, outside the bakery.",
	goals = { G("city", nil, 1, "Be there when a Gate opens in your city") }, open = { age = 10 }, reward = { stats = { willpower = 1 } } })
Q({ id = "s_g_city6", kind = "side", arc = "gates", band = 3, title = "First on the Scene", text = "Six Gates in your own streets. The local station has your number.",
	goals = { G("city", nil, 6, "Be there for six Gates in your city") }, open = { after = { "s_g_city1" } }, reward = { houseRep = 5, money = 5 } })
Q({ id = "s_g_raids25", kind = "side", arc = "gates", band = 3, title = "Regular on the Roster", text = "The examiners stop checking your licence. They just wave.",
	goals = { G("raids", nil, 25, "Go on 25 raids") }, open = { after = { "m_l_roster" } }, reward = { money = 15, stats = { vitality = 6 } } })
Q({ id = "s_g_raids60", kind = "side", arc = "gates", band = 5, title = "Sixty Gates Deep", text = "Sixty raids. You can tell what a Gate is from the smell of the air in front of it.",
	goals = { G("raids", nil, 60, "Go on 60 raids") }, open = { after = { "s_g_raids25" } }, reward = { money = 60, title = "Old Hand" } })
Q({ id = "s_g_kinds", kind = "side", arc = "gates", band = 5, title = "Every Kind of Gate", text = "Mazes, crypts, hives, forges, forests. Clear one of every kind the Archive lists.",
	goals = { G("themes", nil, 13, "Clear a Gate of all thirteen kinds") }, open = { licensed = true, rank = 2 }, reward = { relic = "nine_keys", houseRep = 20, title = "Gate Cartographer" } })

-- ══ THE DEEP ATLAS: the kinds of dungeon behind the Gates (DungeonTypes: every place a Gate
-- can open onto). A Gate cleared counts its place; so does a walked Gate in the live city.
for i, n in { 3, 8, 15, 25, 40 } do
	Q({ id = "s_dg_" .. n, kind = "side", arc = "atlas", band = ({ 1, 2, 3, 4, 5 })[i],
		title = ({ "Three Kinds of Dark", "The Atlas Opens", "Fifteen Places", "A Wider World Inside", "The Deep Atlas" })[i],
		text = ({
			"Caves, cellars, a forest under a ceiling. Every Gate opens onto somewhere. Clear Gates in three different places.",
			"Eight places behind Gates, each with its own air. Start drawing them.",
			"Fifteen. The Association's mapping office asks to copy your notes.",
			"Twenty-five places nobody had a word for before the Gates. You do now.",
			"Forty. There are places in the atlas only you have drawn.",
		})[i],
		goals = { G("dungeonKinds", nil, n, string.format("Clear Gates in %d kinds of dungeon", n)) },
		open = if i == 1 then { licensed = true } else { after = { "s_dg_" .. ({ 3, 8, 15, 25, 40 })[i - 1] } },
		reward = ({
			{ money = 4, codex = { "lx_jr_atlas" } },
			{ mats = { crystals = 60 }, stats = { intelligence = 2 } },
			{ relic = "atlas_page", houseRep = 10 },
			{ money = 300, mats = { crystals = 400, core = 4, cores = 2 }, houseRep = 15 },
			{ title = "Atlas Keeper", houseRep = 35, perk = "perk_atlas" },
		})[i] })
end

-- ══ BOSS ROOMS ═══════════════════════════════════════════════════════════════════════════
for i, n in { 5, 20, 50, 100 } do
	Q({ id = "s_b_" .. n, kind = "side", arc = "bosses", band = ({ 1, 2, 4, 6 })[i], title = ({ "Boss Room", "Twenty Down", "Half a Hundred", "The Hundredth" })[i],
		text = ({ "The big one at the end. Bring it down.", "Twenty bosses. You've stopped counting the small ones.", "Fifty bosses. The Association asked for your notes.", "A hundred boss rooms walked out of. Statisticians would like a word." })[i],
		goals = { G("bosses", nil, n, string.format("Beat %d bosses", n)) }, open = if i > 1 then { after = { "s_b_" .. ({ 5, 20, 50 })[i - 1] } } else { licensed = true },
		reward = ({ { stats = { strength = 2 } }, { money = 10, stats = { vitality = 6 } }, { money = 50, title = "Boss Breaker" }, { houseRep = 30, title = "The Hundredth Door" } })[i] })
end
Q({ id = "s_b_kinds8", kind = "side", arc = "bosses", band = 3, title = "Know Your Enemy", text = "Eight different bosses. Every one fought a different way.",
	goals = { G("bossKinds", nil, 8, "Beat eight different bosses") }, open = { licensed = true }, reward = { stats = { intelligence = 3 }, codex = { "lx_jr_bosses" } } })
Q({ id = "s_b_kinds20", kind = "side", arc = "bosses", band = 5, title = "The Bestiary's Favourite", text = "Twenty kinds of boss. The Archive has started asking you to check its drawings.",
	goals = { G("bossKinds", nil, 20, "Beat twenty different bosses") }, open = { after = { "s_b_kinds8" } }, reward = { houseRep = 15, title = "Bestiary Hunter" } })

-- ══ RIVALS AND AUCTIONS (the guilds' Gate-rights auctions) ═══════════════════════════════
Q({ id = "s_au_bid", kind = "side", arc = "auction", band = 2, title = "Paddle Up", text = "Gate rights are sold at auction. Sit in the room when your guild bids.",
	goals = { G("gbids", nil, 1, "Be in on a guild bid") }, open = { after = { "m_g_find" } }, reward = { money = 4 } })
Q({ id = "s_au_won", kind = "side", arc = "auction", band = 3, title = "Sold, to Your Guild", text = "The gavel comes down and the Gate is yours.",
	goals = { G("gwon", nil, 1, "Win a Gate at auction") }, open = { after = { "s_au_bid" } }, reward = { favour = 8, money = 8 } })
Q({ id = "s_au_won5", kind = "side", arc = "auction", band = 4, title = "Auction Regular", text = "Five Gates won. Rival guilds send someone to watch your paddle.",
	goals = { G("gwon", nil, 5, "Win five Gates at auction") }, open = { after = { "s_au_won" } }, reward = { favour = 12, title = "Auction Hawk" } })
Q({ id = "s_au_rival", kind = "side", arc = "auction", band = 3, title = "A Rivalry", text = "Losing a Gate you wanted to a rival guild is how rivalries start. Lose three.",
	goals = { G("goutbid", nil, 3, "Be outbid by rivals three times") }, open = { after = { "s_au_bid" } }, reward = { stats = { willpower = 3 }, codex = { "lx_jr_rivals" } } })
Q({ id = "s_au_market", kind = "side", arc = "auction", band = 3, title = "Settling the Score", text = "Ten Gates won by your guild. The rivalry is yours now.",
	goals = { G("gwon", nil, 10, "Win ten Gates at auction") }, open = { after = { "s_au_won5" } }, reward = { favour = 15, houseRep = 10 } })

-- ══ THE FORGE ════════════════════════════════════════════════════════════════════════════
Q({ id = "s_f_ench1", kind = "side", arc = "forge", band = 2, title = "A First Enchant", text = "Crystals, a core and a smith who knows what she's doing.",
	goals = { G("enchants", nil, 1, "Carry an enchanted weapon") }, open = { licensed = true }, reward = { mats = { crystals = 30 } } })
Q({ id = "s_f_ench3", kind = "side", arc = "forge", band = 4, title = "Three on One Blade", text = "Three enchants on one weapon. The smith asks to keep a photo.",
	goals = { G("enchants", nil, 3, "Carry a weapon with three enchants") }, open = { after = { "s_f_ench1" } }, reward = { mats = { crystals = 120 }, title = "Runesmith's Friend" } })
Q({ id = "s_f_lv5", kind = "side", arc = "forge", band = 5, title = "The Fifth Level", text = "An enchant taken as far as it goes.",
	goals = { G("enchLv", nil, 5, "Carry an enchant at level V") }, open = { after = { "s_f_ench1" } }, reward = { mats = { crystals = 200 }, houseRep = 10 } })
Q({ id = "s_f_hoard", kind = "side", arc = "forge", band = 2, title = "A Crystal Hoard", text = "Two hundred mana crystals in a shoebox under the bed.",
	goals = { G("crystals", nil, 200, "Hold 200 mana crystals") }, open = { licensed = true }, reward = { money = 6 } })
Q({ id = "s_f_vault", kind = "side", arc = "forge", band = 5, title = "The Crystal Vault", text = "Two thousand crystals. You've had to rent a storage unit.",
	goals = { G("crystals", nil, 2000, "Hold 2,000 mana crystals") }, open = { after = { "s_f_hoard" } }, reward = { money = 80, title = "Crystal Baron" } })
Q({ id = "s_f_cores", kind = "side", arc = "forge", band = 3, title = "Core Collector", text = "Boss cores, every rank you've fought, lined up on a shelf.",
	goals = { G("cores", nil, 10, "Hold ten monster cores") }, open = { licensed = true }, reward = { mats = { crystals = 60 }, stats = { intelligence = 2 } } })

-- ══ FORTUNE ══════════════════════════════════════════════════════════════════════════════
for i, n in { 10, 100, 1000, 10000 } do
	Q({ id = "s_m_" .. n, kind = "side", arc = "fortune", band = ({ 1, 3, 5, 6 })[i],
		title = ({ "Rent Money", "Comfortable", "A Billionaire", "Gate Fortune" })[i],
		text = ({ "Enough in the bank to stop worrying about rent.", "A hundred million won. Your parents have stopped asking.", "A billion won. People start inviting you to things.", "Ten billion won. A guild would bid that for an S-rank Gate." })[i],
		goals = { G("peak", nil, n, "Hold " .. HoldMoney.say(n) .. " at once") },
		open = if i > 1 then { after = { "s_m_" .. ({ 10, 100, 1000 })[i - 1] } } else { age = 16 },
		reward = ({ { stats = { luck = 1 } }, { houseRep = 5 }, { houseRep = 15, perk = "perk_family_savings" }, { houseRep = 40, title = "Gate Tycoon" } })[i] })
end

-- ══ THE LIVE CITY (the walked city's own records, this life on) ══════════════════════════
local LIVE = {
	{ "gates", 1, "Walk Into a Gate", "Not a card, not a story: walk through a Gate's door in the city and clear it.", { mats = { crystals = 20 } } },
	{ "gates", 10, "Ten Doors", "Ten Gates walked into and cleared in the live city.", { money = 10 } },
	{ "gates", 40, "Gate Runner", "Forty Gates cleared on foot. You know every shortcut in the Guild Quarter.", { title = "Gate Runner", houseRep = 10 } },
	{ "kills", 100, "Hundred-Monster Day", "A hundred monsters down in the live city.", { stats = { strength = 2 } } },
	{ "kills", 1000, "A Thousand Down", "A thousand. The cleaning crews know your name.", { stats = { strength = 3, agility = 3 }, title = "Thousand-Down" } },
	{ "bosses", 5, "Boss of the Block", "Five bosses down in the live city's Gates.", { mats = { crystals = 40 } } },
	{ "bosses", 25, "City Champion", "Twenty-five bosses in the walked city.", { houseRep = 15 } },
	{ "practice", 3, "Practice Makes", "Three of the Association's practice Gates cleared.", { stats = { willpower = 2 } } },
	{ "helped", 5, "Helping Hand", "Help five people out of trouble in the streets.", { stats = { charisma = 2 } } },
	{ "breaks", 3, "Street Guard", "Hold three Dungeon Breaks in the live city.", { stats = { vitality = 8 } } },
}
for i, l in LIVE do
	Q({ id = "s_lc_" .. l[1] .. "_" .. l[2], kind = "side", arc = "city", band = math.clamp(i // 2, 1, 5), title = l[3], text = l[4],
		goals = { G("live", l[1], l[2], l[3]) }, open = { licensed = true }, reward = l[5], live = true })
end

-- ══ THE HUNTER'S CHAPTERS ════════════════════════════════════════════════════════════════
for i, n in { 1, 4, 8, 12 } do
	Q({ id = "s_ch_" .. n, kind = "side", arc = "chapters", band = math.clamp(math.ceil(n / 2), 1, 6),
		title = ({ "Chapter One", "Four Chapters In", "Eight Chapters Deep", "The Last Chapter" })[i],
		text = ({ "Your own story with the Kestrel Guild's people has begun. See its first chapter through.", "Four chapters of your own story told.", "Eight chapters. The mystery is coming apart in your hands.", "All twelve chapters, start to end." })[i],
		goals = { G("flag", "hc_done_" .. n, 1, "Finish chapter " .. n) }, open = { licensed = true },
		reward = ({ { money = 3 }, { stats = { willpower = 3 } }, { houseRep = 10 }, { houseRep = 30, title = "Chapter-Keeper" } })[i] })
end

-- ══ TRAINING ═════════════════════════════════════════════════════════════════════════════
Q({ id = "s_tr_all", kind = "side", arc = "training", band = 2, title = "Well Rounded", text = "Nothing under 50. The Association's fitness test barely counts as a warm-up.",
	goals = { G("minStat", nil, 50, "Every stat at 50 or more") }, open = { age = 16 }, reward = { stats = { luck = 2 }, money = 3 } })
Q({ id = "s_tr_sum", kind = "side", arc = "training", band = 4, title = "Peak Form", text = "Add your stats up. It's a big number.",
	goals = { G("statsum", nil, 700, "A stat total of 700") }, open = { licensed = true }, reward = { title = "Peak Form", stats = { vitality = 10 } } })
Q({ id = "s_tr_sum2", kind = "side", arc = "training", band = 6, title = "Beyond Measure", text = "The measuring machines needed a software update to fit you.",
	goals = { G("statsum", nil, 1400, "A stat total of 1,400") }, open = { after = { "s_tr_sum" } }, reward = { houseRep = 20, perk = "perk_lucky_star" } })
Q({ id = "s_tr_mana", kind = "side", arc = "training", band = 3, title = "Deep Mana", text = "Mana that doesn't run out halfway through a boss room.",
	goals = { G("stat", "willpower", 120, "Reach 120 Mana") }, open = { licensed = true }, reward = { stats = { willpower = 4 } } })
Q({ id = "s_tr_luck", kind = "side", arc = "training", band = 2, title = "Born Lucky", text = "Luck isn't trained. But you can notice it.",
	goals = { G("stat", "luck", 40, "Reach 40 Luck") }, open = { age = 14 }, reward = { stats = { luck = 2 } } })
Q({ id = "s_tr_charm", kind = "side", arc = "training", band = 3, title = "Good with People", text = "The examiners, the brokers, the guild masters: all of them like you.",
	goals = { G("stat", "charisma", 100, "Reach 100 Charisma") }, open = { age = 18 }, reward = { stats = { charisma = 3 }, favour = 5 } })

-- ══ EVERYDAY LIFE (the DO tab's chains: Activities_*.luau, their cards in Events/Act_*.luau) ═
-- { id, band, title, briefing, flag, goal label, open, reward }
local LIFE = {
	{ "club", 0, "Club Champion", "Join a school club, make the team, and win the regional final.", "ac_trophy", "Win a club's regional final", { age = 12, maxAge = 19 }, { stats = { charisma = 1 }, title = "Club Champion" } },
	{ "president", 0, "Head of the Council", "Get onto the student council, then win the race for president.", "ac_president", "Become student president", { age = 13, maxAge = 18 }, { stats = { charisma = 2 }, title = "Student President" } },
	{ "cards", 0, "The Complete Set", "Collect Hunter cards, find a rare one, then finish the set.", "ac_card_set", "Finish your Hunter card set", { age = 10 }, { stats = { luck = 1 }, title = "Card Collector" } },
	{ "story", 0, "The Family Story", "Ask a grandparent about the day the first Gate opened, and write it down.", "ac_family_story", "Write down the first-Gate story", { age = 8 }, { stats = { intelligence = 1 }, title = "Family Historian" } },
	{ "uni", 1, "Cap and Gown", "Get into university, sit the lectures, and graduate.", "ac_uni_grad", "Graduate from university", { age = 17 }, { stats = { intelligence = 2 }, title = "Graduate" } },
	{ "academy", 1, "Cadet No More", "Test into the Hunter academy and pass its field test.", "ac_academy_grad", "Graduate from the Hunter academy", { age = 14, awakened = true }, { stats = { strength = 1, willpower = 1 }, title = "Academy Graduate" } },
	{ "cafe", 1, "Keys to the Café", "Start with café shifts, lead the shift, then manage the place.", "ac_cafe_mgr", "Become a café manager", { age = 15 }, { money = 2, title = "Café Manager" } },
	{ "smith", 1, "Forge-Trained", "Win a place at a Forge, learn the steel, and pass the master's test.", "ac_smith_done", "Finish a Forge apprenticeship", { age = 17 }, { stats = { strength = 2 }, title = "Journeyman Smith" } },
	{ "clerk", 1, "The Branch's Thanks", "Intern at the Association's desk and catch the mistake nobody else saw.", "ac_clerk_done", "Finish an Association internship", { age = 18 }, { stats = { intelligence = 2 }, title = "Desk Legend" } },
	{ "intern", 1, "From Intern to Staff", "Intern at a guild, sit in on its briefings, and earn a real place.", "ac_gintern_done", "Finish a guild internship", { age = 18 }, { money = 2, title = "Guild Staffer" } },
	{ "rescue", 1, "The Orange Armband", "Help run your street's break drills, then pass the evacuation team's course.", "ac_rescue", "Earn the evacuation team's armband", { age = 16 }, { stats = { vitality = 6 }, title = "Orange Armband" } },
	{ "stall", 2, "Street Food Star", "Cook until the neighbours ask for more, then open a stall of your own.", "ac_stall", "Open your own food stall", { age = 16 }, { money = 2, title = "Street Cook" } },
	{ "comic", 2, "In Print", "Post a webcomic until it has readers, then print it as a real book.", "ac_comic_book", "Print your comic as a book", { age = 14 }, { stats = { intelligence = 1, charisma = 1 }, title = "Published Artist" } },
	{ "gig", 2, "On the Poster", "Learn guitar, busk until people stop to listen, then play a real gig.", "ac_gig_done", "Play a gig", { age = 16 }, { stats = { charisma = 2 }, title = "Headliner" } },
	{ "stream", 2, "Twelve Hours Live", "Grow a stream from twelve viewers to a milestone stream.", "ac_stream_big", "Run a milestone stream", { age = 14 }, { money = 2, title = "Streamer" } },
	{ "marathon", 2, "Forty-Two Kilometres", "Run a 5K, then a half marathon, then the full distance.", "ac_marathon", "Finish a marathon", { age = 14 }, { stats = { vitality = 8 }, title = "Marathoner" } },
	{ "pet", 2, "Best in Show", "Bring a pet home, teach it a trick, and win a ribbon at a pet show.", "ac_pet_show", "Win a pet show ribbon", { age = 10 }, { stats = { luck = 1 }, title = "Best in Show" } },
	{ "mentor", 2, "A Rookie of Your Own", "Take a new E-rank under your wing and see them through their first Gate.", "ac_mentor_done", "See your rookie through their first raid", { licensed = true }, { stats = { charisma = 2 }, title = "Rookie Whisperer" } },
	{ "charity", 3, "The Gala's Circlet", "Raid for charity, then accept the shelters' thanks at their gala.", "ac_charity_done", "Be honoured at the charity gala", { licensed = true }, { stats = { charisma = 2 }, title = "Benefactor" } },
	{ "endorse", 3, "Face of the Brand", "Give interviews, go on TV, and sign an endorsement.", "ac_endorse", "Sign an endorsement deal", { licensed = true }, { money = 5, title = "Brand Ambassador" } },
	{ "instructor", 4, "Head of Field Training", "Teach at the Hunter academy, then lead its field training.", "ac_instructor", "Become the academy's head instructor", { licensed = true, rank = 3 }, { stats = { intelligence = 2 }, title = "Head Instructor" } },
	{ "memoir", 7, "My Life, In Print", "Write your memoirs, then get them published.", "ac_memoir_out", "Publish your memoirs", { age = 50 }, { stats = { intelligence = 1, charisma = 1 }, title = "Memoirist" } },
	{ "shop", 7, "The Regulars", "Open a quiet shop of your own and get to know its regulars.", "ac_shop_known", "Know your shop's regulars", { age = 45 }, { stats = { charisma = 2 }, title = "Shopkeeper" } },
}
for _, l in LIFE do
	Q({ id = "s_lf_" .. l[1], kind = "side", arc = "life", band = l[2], title = l[3], text = l[4],
		goals = { G("flag", l[5], 1, l[6]) }, open = l[7], reward = l[8] })
end

-- ── derived: titles (name -> the quest that gives it), by id ───────────────────────────
D.byId = {}
D.TITLES = {}
D.TITLE_ORDER = {}
local function walkRewards(r: any, fn: (any) -> ())
	if type(r) ~= "table" then
		return
	end
	fn(r)
	for _, c in r.choice or {} do
		walkRewards(c.reward, fn)
	end
end
for _, q in D.list do
	D.byId[q.id] = q
	walkRewards(q.reward, function(r)
		if r.title and not D.TITLES[r.title] then
			D.TITLES[r.title] = q.id
			table.insert(D.TITLE_ORDER, r.title)
		end
	end)
	if q.bonus then
		walkRewards(q.bonus.reward, function(r)
			if r.title and not D.TITLES[r.title] then
				D.TITLES[r.title] = q.id
				table.insert(D.TITLE_ORDER, r.title)
			end
		end)
	end
end
D.walkRewards = walkRewards

return D
