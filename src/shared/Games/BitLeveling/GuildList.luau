--[[
	THE GUILDS (BitLeveling, ORIGINAL GAME CONTENT): the NPC guilds of the pack's countries
	and cities. Every one is this game's own: no canon guild (the manhwa's big guilds appear
	only on the canon news, as the pack's timeline has them) and no canon person. Nobody named
	here is S-rank: Korea's S-ranks are canon's to count, and the others stay under it too. A
	guild's `sRanks` counts the unnamed S-rank Hunters on its books; only a few top guilds
	abroad and in China have any, so most guilds in the world have none.

	About 120 guilds, a pyramid: 6 top, 14 major, 30 mid and 70 small. The first 22 are written
	by hand (below); the rest are made from short rows at the end of this file (ROWS), the same
	way every time, and carry `generated = true`.

	The six of the live city's Guild Quarter (server/HunterLive/Map.GUILDS: Skyforge, Azure
	Tide, Ironvale, Silver Lynx, Morning Star, Crimson Kite) are Seoul's, with the same names and
	colours, and their towers are Map.marks.guild_<id>. The others are the guilds Roster.luau's
	people already belong to (Ironvale, Gold Thread, Lantern Row, Red Kite Collection, Nine
	Wells, Saltgrass, Harbour Crane, Granite Bell, Tangerine, Kawasemi, Pacific Salvage, Hudson
	Line, the Western Hills Brigade, Monsoon), the Hunter's Chapters' Kestrel Guild, and three
	more abroad. A master or officer with `roster` is that Roster.luau person.

	The shape (Guilds.luau reads it):
		id, name ("the X Guild"), short, tier ("small" | "mid" | "major" | "top"), country,
		home (district id), districts (where it buys licences), founded (Gate Year), members,
		rep (0-100: how the public sees it), wealth (0-100: what it can pay at auction),
		specialty (Guilds.THEMES ids), color, color2 ({ r, g, b }), crest = { shape, mark },
		hq, motto, history, master, officers ({ name, born, rank 1..6, class, role, roster? }),
		entry = { rank, stats?, rep?, test = "test" | "interview" }, rivals (ids),
		open (false: it doesn't take applications; its door opens in a story),
		sRanks (unnamed S-rank Hunters on its books), generated (made from a row)
]]

local LIST = {
	-- ══ SEOUL: THE GUILD QUARTER'S SIX ═════════════════════════════════════════
	{
		id = "skyforge", name = "the Skyforge Guild", short = "Skyforge", tier = "top",
		country = "korea", home = "seoul_gangnam", districts = { "seoul_gangnam", "seoul_mapo", "seoul_guro", "incheon" },
		founded = 2, members = 1400, rep = 86, wealth = 96,
		specialty = { "mines", "fire" },
		color = { 255, 150, 60 }, color2 = { 44, 30, 22 }, crest = { shape = "shield", mark = "S" },
		hq = "The tallest tower in the Guild Quarter, its crown lit orange from dusk to dawn.",
		motto = "Strike while it burns.",
		history = "Three metalworkers who awakened in the same week founded Skyforge in a rented forge in Gate Year 2. They cracked the mine Gates nobody else could, sold the ore and the crystals both, and built the tallest tower in the Guild Quarter on it. Skyforge buys more A-rank licences than any guild in the country and wins most of the auctions it enters.",
		master = { name = "Taegyun Seok", born = -40, rank = 5, class = "tanker", role = "Skyforge's guild master, who still works the forge on Sundays" },
		officers = {
			{ name = "Minseo Hwang", born = -27, rank = 5, class = "mage", role = "Skyforge's vice master, a fire Mage who reads auction books like maps" },
			{ name = "Dohyun Gil", born = -24, rank = 4, class = "fighter", role = "Skyforge's strike captain" },
		},
		entry = { rank = 4, stats = { strength = 90 }, test = "test" },
		rivals = { "ironvale" },
	},
	{
		id = "ironvale", name = "the Ironvale Guild", short = "Ironvale", tier = "top",
		country = "korea", home = "seoul_gangnam", districts = { "seoul_gangnam", "seoul_mapo", "seoul_guro", "incheon", "daegu" },
		founded = 3, members = 1200, rep = 72, wealth = 92,
		specialty = { "orcs", "beasts" },
		color = { 196, 202, 214 }, color2 = { 30, 34, 44 }, crest = { shape = "diamond", mark = "I" },
		hq = "A steel-grey tower on the Guild Quarter's main crossing, with a strike team's lift that goes straight to the garage.",
		motto = "Iron holds.",
		history = "Ironvale was a security firm before it was a guild, and it still bids like one: early, hard, and sometimes at a loss, to keep a rival off a Gate. It is the guild other guilds complain about and the one they all measure themselves against. Its strike teams have the best clear record in Seoul.",
		master = { name = "Seungwoo Baek", born = -36, rank = 5, class = "fighter", role = "Ironvale's guild master, a former security chief" },
		officers = {
			{ name = "Kanghyun Yeom", born = -28, rank = 5, class = "fighter", role = "Ironvale's strike captain", roster = "npc_kanghyun_yeom" },
			{ name = "Jaehyuk Nam", born = -24, rank = 5, class = "mage", role = "Ironvale's auction lead, who has never lost a raid bid", roster = "npc_jaehyuk_nam" },
		},
		entry = { rank = 4, stats = { strength = 100 }, test = "test" },
		rivals = { "skyforge", "silver_lynx" },
	},
	{
		id = "azure_tide", name = "the Azure Tide Guild", short = "Azure Tide", tier = "major",
		country = "korea", home = "seoul_mapo", districts = { "seoul_mapo", "seoul_gangnam", "incheon" },
		founded = 3, members = 520, rep = 78, wealth = 74,
		specialty = { "water", "frost" },
		color = { 70, 170, 255 }, color2 = { 16, 32, 66 }, crest = { shape = "round", mark = "A" },
		hq = "A blue glass tower whose crown looks out over the Han.",
		motto = "The river remembers.",
		history = "Azure Tide began as a rescue team for the riverside Gates of Gate Year 1, when nobody knew how to raid a flooded dungeon. It still takes the sunken, the drowned and the frozen ones first, and its Healers run the city's only free water-rescue course.",
		master = { name = "Jiah Pyeon", born = -33, rank = 5, class = "mage", role = "Azure Tide's guild master, a water Mage who trained as a lifeguard" },
		officers = {
			{ name = "Taemin Oh", born = -22, rank = 4, class = "ranger", role = "Azure Tide's strike captain" },
			{ name = "Harin Yu", born = -25, rank = 4, class = "healer", role = "Azure Tide's head Healer" },
		},
		entry = { rank = 3, stats = { agility = 50 }, test = "test" },
		rivals = { "saltgrass" },
	},
	{
		id = "silver_lynx", name = "the Silver Lynx Guild", short = "Silver Lynx", tier = "major",
		country = "korea", home = "seoul_gangnam", districts = { "seoul_gangnam", "seoul_guro", "gwangju" },
		founded = 4, members = 440, rep = 74, wealth = 70,
		specialty = { "beasts", "elves" },
		color = { 200, 232, 255 }, color2 = { 36, 48, 62 }, crest = { shape = "hex", mark = "L" },
		hq = "A pale tower of glass and white stone, lit silver-blue at the top.",
		motto = "Quiet feet, clean exits.",
		history = "Silver Lynx is a guild of Assassins and Rangers who take the forest Gates and the beast dens the big strike teams make a mess of. It is small for a major guild and very proud of it. It never sends more Hunters than a Gate needs.",
		master = { name = "Narae Gu", born = -30, rank = 5, class = "assassin", role = "Silver Lynx's guild master, who has never been seen to run" },
		officers = {
			{ name = "Jun Byeon", born = -21, rank = 4, class = "ranger", role = "Silver Lynx's tracker" },
		},
		entry = { rank = 3, stats = { agility = 60 }, test = "test" },
		rivals = { "ironvale" },
	},
	{
		id = "morning_star", name = "the Morning Star Guild", short = "Morning Star", tier = "mid",
		country = "korea", home = "seoul_mapo", districts = { "seoul_mapo", "seoul_guro" },
		founded = 5, members = 150, rep = 80, wealth = 48,
		specialty = { "undead", "demons" },
		color = { 255, 222, 96 }, color2 = { 52, 40, 18 }, crest = { shape = "round", mark = "M" },
		hq = "A gold-crowned tower at the quiet end of the Guild Quarter, with a clinic on its ground floor.",
		motto = "Light the way out.",
		history = "Morning Star was founded by Healers who were tired of watching strike teams come out of crypt Gates carrying their own. It takes the undead and the dark places, and every one of its raids has a Healer for every three Hunters. The clinic on its ground floor treats anyone, guild or not.",
		master = { name = "Eunbi Ha", born = -34, rank = 4, class = "healer", role = "Morning Star's guild master, a Healer who still takes clinic shifts" },
		officers = {
			{ name = "Woojin Seol", born = -20, rank = 4, class = "fighter", role = "Morning Star's strike captain" },
		},
		entry = { rank = 2, stats = { willpower = 40 }, test = "interview" },
		rivals = {},
	},
	{
		id = "crimson_kite", name = "the Crimson Kite Guild", short = "Crimson Kite", tier = "major",
		country = "korea", home = "seoul_guro", districts = { "seoul_guro", "seoul_mapo", "seoul_gangnam", "incheon" },
		founded = 4, members = 380, rep = 70, wealth = 66,
		specialty = { "fliers", "strange" },
		color = { 232, 64, 84 }, color2 = { 40, 14, 22 }, crest = { shape = "banner", mark = "K" },
		hq = "A red-crowned tower at the Guild Quarter's north end, closest to the expressway.",
		motto = "Higher than the break.",
		history = "Crimson Kite trains for the Gates that go wrong: Red Gates, unstable readings, the odd ones. It buys the strange licences other guilds pass on and answers the Association's emergency calls first, which is why the public loves it and the insurers do not.",
		master = { name = "Junseo Tak", born = -31, rank = 5, class = "ranger", role = "Crimson Kite's guild master, who came out of a Red Gate in Gate Year 5" },
		officers = {
			{ name = "Bora Jin", born = -23, rank = 4, class = "tanker", role = "Crimson Kite's strike captain" },
		},
		entry = { rank = 3, stats = { willpower = 50 }, test = "test" },
		rivals = { "gold_thread" },
	},

	-- ══ SEOUL: THE OTHERS ══════════════════════════════════════════════════════
	{
		id = "gold_thread", name = "the Gold Thread Guild", short = "Gold Thread", tier = "mid",
		country = "korea", home = "seoul_gangnam", districts = { "seoul_gangnam", "seoul_mapo" },
		founded = 6, members = 120, rep = 64, wealth = 62,
		specialty = { "elves", "fliers" },
		color = { 240, 190, 80 }, color2 = { 80, 28, 60 }, crest = { shape = "diamond", mark = "G" },
		hq = "Three floors of a Gangnam office tower, one of them a filming studio.",
		motto = "Every raid on camera.",
		history = "Gold Thread is half a guild and half a media company: its raids are streamed, its Hunters have sponsors, and its licence bids go up when the ratings do. Its rivals call it a talent agency with swords. Its Hunters are better than its reputation.",
		master = { name = "Mina Cheon", born = -33, rank = 4, class = "mage", role = "Gold Thread's guild master, a former agency director" },
		officers = {
			{ name = "Yuri Bang", born = -17, rank = 4, class = "assassin", role = "Gold Thread's best-known streamer", roster = "npc_yuri_bang" },
		},
		entry = { rank = 2, stats = { charisma = 45 }, test = "interview" },
		rivals = { "crimson_kite" },
	},
	{
		id = "lantern_row", name = "the Lantern Row Guild", short = "Lantern Row", tier = "small",
		country = "korea", home = "seoul_mapo", districts = { "seoul_mapo" },
		founded = 4, members = 14, rep = 70, wealth = 14,
		specialty = { "vermin", "insects" },
		color = { 255, 170, 90 }, color2 = { 40, 30, 60 }, crest = { shape = "round", mark = "L" },
		hq = "A two-room office in a Mapo lane, with paper lanterns over the door and a pot always on.",
		motto = "Nobody walks home alone.",
		history = "Lantern Row takes the Gates in the alleys too narrow for an Association truck: goblin dens behind restaurants, kobold holes under the markets. It has never had a big licence and never wanted one. Its founder feeds everyone who walks in.",
		master = { name = "Okja Bong", born = -49, rank = 3, class = "tanker", role = "the founder of Lantern Row", roster = "npc_okja_bong" },
		officers = {
			{ name = "Boram Joo", born = -18, rank = 3, class = "ranger", role = "Lantern Row's best archer", roster = "npc_boram_joo" },
		},
		entry = { rank = 1, test = "interview" },
		rivals = {},
	},
	{
		id = "red_kite", name = "Red Kite Collection", short = "Red Kite", tier = "small",
		country = "korea", home = "seoul_guro", districts = { "seoul_guro", "incheon" },
		founded = 2, members = 36, rep = 58, wealth = 22,
		specialty = { "mines", "insects" },
		color = { 200, 70, 60 }, color2 = { 60, 50, 40 }, crest = { shape = "banner", mark = "R" },
		hq = "A warehouse in Guro with a crystal scale, a first-aid room and forty sets of overalls.",
		motto = "Every crystal, every porter.",
		history = "Red Kite began as a collection crew, the porters and miners who follow strike teams in, and it still runs crews for half the guilds in Guro. It buys small licences of its own now, mostly mines. Nobody on a Red Kite crew has ever been left in a Gate.",
		master = { name = "Gyeongsu Han", born = -44, rank = 3, class = "fighter", role = "Red Kite's master, who carried crates for ten years first" },
		officers = {
			{ name = "Daeho Choo", born = -26, rank = 2, class = "tanker", role = "the shield in front of Red Kite's crews", roster = "npc_daeho_choo" },
		},
		entry = { rank = 1, test = "interview" },
		rivals = {},
	},
	{
		id = "kestrel", name = "the Kestrel Guild", short = "Kestrel", tier = "small",
		country = "korea", home = "seoul_mapo", districts = { "seoul_mapo", "seoul_guro" },
		founded = 3, members = 9, rep = 60, wealth = 12,
		specialty = { "insects", "strange" },
		color = { 170, 120, 80 }, color2 = { 236, 226, 206 }, crest = { shape = "shield", mark = "K" },
		hq = "Two floors above a noodle shop: a trophy case with few trophies, and a long table.",
		motto = "We don't leave people behind.",
		history = "A small old guild with a bird on its patch. Kestrel lost a whole team, the Wren Team, in a Gate that kept changing, and it has never stopped looking for them. It takes people it knows.",
		master = { name = "Hyeongjun Seonu", born = -38, rank = 4, class = "tanker", role = "the Kestrel Guild's master" },
		officers = {
			{ name = "Areum Seonu", born = -20, rank = 4, class = "mage", role = "the Kestrel Guild's vice master" },
		},
		entry = { rank = 2, test = "interview" },
		rivals = {},
		open = false,
	},

	-- ══ KOREA: THE OTHER CITIES ════════════════════════════════════════════════
	{
		id = "saltgrass", name = "the Saltgrass Guild", short = "Saltgrass", tier = "mid",
		country = "korea", home = "incheon", districts = { "incheon" },
		founded = 4, members = 110, rep = 62, wealth = 44,
		specialty = { "water", "insects" },
		color = { 120, 200, 190 }, color2 = { 26, 58, 66 }, crest = { shape = "round", mark = "S" },
		hq = "A converted customs shed on the Incheon docks.",
		motto = "The tide pays twice.",
		history = "Saltgrass holds the port: the container-yard Gates, the mudflat ones, the ones that open inside customs. It negotiates with the port authority as hard as it fights, and the port has learned to call it first.",
		master = { name = "Gayoung Pi", born = -37, rank = 4, class = "ranger", role = "Saltgrass's guild master" },
		officers = {
			{ name = "Hyukjae Ong", born = -29, rank = 4, class = "fighter", role = "Saltgrass's vice master", roster = "npc_hyukjae_ong" },
		},
		entry = { rank = 2, test = "test" },
		rivals = { "azure_tide" },
	},
	{
		id = "harbour_crane", name = "the Harbour Crane Guild", short = "Harbour Crane", tier = "mid",
		country = "korea", home = "busan", districts = { "busan" },
		founded = 3, members = 160, rep = 76, wealth = 50,
		specialty = { "water", "mines" },
		color = { 240, 200, 60 }, color2 = { 30, 50, 90 }, crest = { shape = "shield", mark = "H" },
		hq = "A brick hall by the Yeongdo shipyards, under a crane painted yellow.",
		motto = "Lift together.",
		history = "Busan's biggest guild was founded by dockworkers who awakened and kept working the docks. It clears the shipyard Gates and the coast, and it still pays its porters the same day rate as its strikers.",
		master = { name = "Kiho Dong", born = -36, rank = 5, class = "tanker", role = "the Harbour Crane Guild's master", roster = "npc_kiho_dong" },
		officers = {},
		entry = { rank = 2, stats = { strength = 40 }, test = "test" },
		rivals = {},
	},
	{
		id = "granite_bell", name = "the Granite Bell Guild", short = "Granite Bell", tier = "mid",
		country = "korea", home = "gwangju", districts = { "gwangju" },
		founded = 4, members = 130, rep = 66, wealth = 46,
		specialty = { "mines", "orcs" },
		color = { 176, 172, 160 }, color2 = { 86, 58, 40 }, crest = { shape = "hex", mark = "G" },
		hq = "A stone hall at the foot of Mudeungsan, with an old temple bell by the door.",
		motto = "Ring once, hold forever.",
		history = "Granite Bell takes the mountain Gates of Honam: trolls in the passes, golems in the old quarries. It rings its bell once for every raid that comes home whole.",
		master = { name = "Sungmin Gwak", born = -39, rank = 4, class = "tanker", role = "Granite Bell's guild master" },
		officers = {
			{ name = "Nayeon Kal", born = -19, rank = 4, class = "ranger", role = "Granite Bell's lead archer", roster = "npc_nayeon_kal" },
		},
		entry = { rank = 2, stats = { strength = 40 }, test = "test" },
		rivals = {},
	},
	{
		id = "nine_wells", name = "the Nine Wells Guild", short = "Nine Wells", tier = "small",
		country = "korea", home = "daegu", districts = { "daegu" },
		founded = 5, members = 22, rep = 64, wealth = 16,
		specialty = { "beasts", "orcs" },
		color = { 90, 150, 110 }, color2 = { 230, 230, 210 }, crest = { shape = "round", mark = "N" },
		hq = "A farmhouse office on the edge of Daegu, the trailhead to every mountain Gate.",
		motto = "Take the hard road first.",
		history = "Nine Wells takes the mountain Gates nobody else wants: a day's walk in, no road for the trucks, found late. It is small and always short of money, and it has never left a Gate to break.",
		master = { name = "Sujin Ko", born = -30, rank = 4, class = "tanker", role = "the master of Nine Wells", roster = "npc_sujin_ko" },
		officers = {},
		entry = { rank = 1, test = "interview" },
		rivals = { "ironvale" },
	},
	{
		id = "tangerine", name = "the Tangerine Guild", short = "Tangerine", tier = "small",
		country = "korea", home = "jeju", districts = { "jeju", "busan" },
		founded = 2, members = 18, rep = 68, wealth = 12,
		specialty = { "water", "elves" },
		color = { 255, 150, 40 }, color2 = { 50, 110, 60 }, crest = { shape = "round", mark = "T" },
		hq = "A farm office near Seogwipo (in exile in Busan while the island is lost).",
		motto = "Home is the island.",
		history = "Jeju's own guild, founded by farmers' children. When the island fell it went to Busan with its flag in a plastic bag, and it has bid on every raid on Jeju since.",
		master = { name = "Haeun Bu", born = -35, rank = 3, class = "ranger", role = "the Tangerine Guild's master" },
		officers = {},
		entry = { rank = 1, test = "interview" },
		rivals = {},
	},

	-- ══ JAPAN ══════════════════════════════════════════════════════════════════
	{
		id = "kawasemi", name = "the Kawasemi Guild", short = "Kawasemi", tier = "major",
		country = "japan", home = "tokyo", districts = { "tokyo" },
		founded = 3, members = 480, rep = 72, wealth = 76,
		specialty = { "water", "frost" },
		color = { 40, 160, 200 }, color2 = { 240, 120, 60 }, crest = { shape = "round", mark = "K" },
		hq = "A tower by the Sumida river with a kingfisher painted ten storeys high.",
		motto = "Dive once, come up with it.",
		history = "Kawasemi is a Tokyo guild that also buys raid rights in Korea, which neither country's guilds enjoy. It is famous for clean, fast raids and for paying its contractors on time.",
		master = { name = "Daichi Hayashi", born = -33, rank = 5, class = "tanker", role = "the master of Kawasemi", roster = "npc_daichi_hayashi" },
		officers = {},
		entry = { rank = 3, stats = { agility = 50 }, test = "test" },
		rivals = { "tsubame" },
	},
	{
		id = "tsubame", name = "the Tsubame Line Guild", short = "Tsubame Line", tier = "mid",
		country = "japan", home = "tokyo", districts = { "tokyo" },
		founded = 5, members = 140, rep = 60, wealth = 40,
		specialty = { "insects", "strange" },
		color = { 60, 64, 96 }, color2 = { 230, 60, 60 }, crest = { shape = "banner", mark = "T" },
		hq = "Offices over a closed station in Shinjuku, where it trains in the old tunnels.",
		motto = "The last train out is ours.",
		history = "Tsubame Line takes the subway Gates: platforms, tunnels, the maintenance halls under the stations. Its Hunters know every line in Tokyo by heart, including the ones that were never finished.",
		master = { name = "Haruka Kise", born = -29, rank = 4, class = "ranger", role = "Tsubame Line's guild master" },
		officers = {},
		entry = { rank = 2, test = "test" },
		rivals = { "kawasemi" },
	},

	-- ══ THE UNITED STATES ══════════════════════════════════════════════════════
	{
		id = "pacific_salvage", name = "the Pacific Salvage Guild", short = "Pacific Salvage", tier = "major",
		country = "usa", home = "us_west", districts = { "us_west" },
		founded = 2, members = 600, rep = 70, wealth = 80,
		specialty = { "water", "fliers" },
		color = { 240, 120, 50 }, color2 = { 30, 70, 110 }, crest = { shape = "shield", mark = "P" },
		hq = "A hangar on the Los Angeles waterfront with two scout planes inside.",
		motto = "Nothing left behind but the Gate.",
		history = "Pacific Salvage started as a salvage company and found the Gates paid better. It maps Gates from the air before anyone else is on the ground, and it buys the coast licences before the Bureau has finished its reading.",
		master = { name = "Renata Cole", born = -37, rank = 5, class = "fighter", role = "Pacific Salvage's guild master" },
		officers = {
			{ name = "Marisol Vega", born = -27, rank = 5, class = "ranger", role = "Pacific Salvage's air scout", roster = "npc_marisol_vega" },
		},
		entry = { rank = 3, test = "test" },
		rivals = { "brightwater" },
	},
	{
		id = "hudson_line", name = "the Hudson Line Guild", short = "Hudson Line", tier = "major",
		country = "usa", home = "new_york", districts = { "new_york" },
		founded = 3, members = 520, rep = 74, wealth = 72,
		specialty = { "undead", "insects" },
		color = { 60, 120, 200 }, color2 = { 210, 210, 220 }, crest = { shape = "hex", mark = "H" },
		hq = "A brownstone hall over a disused subway entrance in Manhattan.",
		motto = "Hold the line under the city.",
		history = "Hudson Line holds New York's tunnels: subway Gates, sewer Gates, the ones under the river. Its Tankers are the best in the city at fighting where there is no room to fight.",
		master = { name = "Celeste Marlow", born = -35, rank = 5, class = "mage", role = "Hudson Line's guild master" },
		officers = {
			{ name = "Tobias Greene", born = -28, rank = 4, class = "tanker", role = "Hudson Line's tunnel captain", roster = "npc_tobias_greene" },
		},
		entry = { rank = 3, test = "test" },
		rivals = { "brightwater" },
	},
	{
		id = "brightwater", name = "the Brightwater Company", short = "Brightwater", tier = "top",
		country = "usa", home = "new_york", districts = { "new_york", "us_west" },
		founded = 2, members = 1800, rep = 68, wealth = 98, sRanks = 2,
		specialty = { "demons", "fire" },
		color = { 230, 232, 240 }, color2 = { 20, 40, 80 }, crest = { shape = "diamond", mark = "B" },
		hq = "Forty floors of a Midtown tower, with its own Gate-measurement lab.",
		motto = "First in, paid in full.",
		history = "The richest guild on the coast, run like a bank with a strike team. Brightwater buys the A and S licences on both coasts, and it pays contractors very well to do the dangerous parts.",
		master = { name = "August Hale", born = -42, rank = 5, class = "fighter", role = "the Brightwater Company's chief" },
		officers = {
			{ name = "Imani Brooks", born = -30, rank = 5, class = "healer", role = "Brightwater's head of raids" },
		},
		entry = { rank = 4, stats = { strength = 100 }, test = "test" },
		rivals = { "pacific_salvage", "hudson_line" },
	},

	-- ══ CHINA, INDIA ═══════════════════════════════════════════════════════════
	{
		id = "western_hills", name = "the Western Hills Brigade", short = "Western Hills", tier = "top",
		country = "china", home = "beijing", districts = { "beijing" },
		founded = 1, members = 2000, rep = 76, wealth = 94, sRanks = 1,
		specialty = { "orcs", "demons" },
		color = { 200, 40, 40 }, color2 = { 240, 200, 80 }, crest = { shape = "shield", mark = "W" },
		hq = "A state compound in the hills west of Beijing.",
		motto = "The hills do not move.",
		history = "Not quite a guild: a state brigade that buys its licences from its own government. The Western Hills Brigade takes the big Gates around the capital, and it takes them fast.",
		master = { name = "Wei Jiang", born = -40, rank = 5, class = "tanker", role = "the Western Hills Brigade's commander" },
		officers = {
			{ name = "Lifen Guo", born = -26, rank = 5, class = "fighter", role = "a Brigade Hunter assigned to joint raids", roster = "npc_lifen_guo" },
		},
		entry = { rank = 3, stats = { strength = 70 }, test = "test" },
		rivals = {},
	},
	{
		id = "monsoon", name = "the Monsoon Guild", short = "Monsoon", tier = "major",
		country = "india", home = "mumbai", districts = { "mumbai" },
		founded = 3, members = 640, rep = 82, wealth = 64,
		specialty = { "water", "beasts" },
		color = { 60, 130, 200 }, color2 = { 250, 200, 60 }, crest = { shape = "round", mark = "M" },
		hq = "A tower in Lower Parel with a free ward on its first two floors.",
		motto = "We come with the rain.",
		history = "Mumbai's biggest guild clears the Gates that open in the monsoon, when the city floods and nobody else can get through. Its free ward treats Gate injuries for anyone through the rains.",
		master = { name = "Kavya Iyer", born = -34, rank = 5, class = "mage", role = "the Monsoon Guild's master" },
		officers = {
			{ name = "Priya Nair", born = -27, rank = 5, class = "healer", role = "Monsoon's head Healer", roster = "npc_priya_nair" },
		},
		entry = { rank = 3, test = "test" },
		rivals = {},
	},
}

-- ══ THE REST OF THE WORLD'S GUILDS (made from the rows below) ═══════════════════
-- A realistic pyramid: a handful at the top, a good number of major and mid-size guilds and a
-- great many small ones. Each row is a guild's own: its name, tier, city, what it takes, the
-- year it was founded, its colour, how it began and the kind of outfit it is. Everything else
-- (members, reputation, wealth, a crest, a motto, a history, a master and officers with
-- original names, what it takes to get in, rivals) is made from the row the same way every
-- time (a hash of its id, never a random roll). Only the top guilds keep S-rank Hunters on their
-- books (sRanks: they are the world's, not people the story names); no person named here is S.
-- { id, short, tier, home, spec = { a, b }, year, color, kind, origin, s? (S-ranks), name? }
local ROWS = {
	-- Seoul · Gangnam
	{ id = "glasswing", short = "Glasswing", tier = "mid", home = "seoul_gangnam", spec = { "fliers", "elves" }, year = 6, color = "cyan", kind = "agency", origin = "a drone-camera crew that filmed other guilds' raids from the air" },
	{ id = "northgate", short = "Northgate", tier = "mid", home = "seoul_gangnam", spec = { "mines", "orcs" }, year = 4, color = "grey", kind = "security", origin = "the site guard of a building company whose sites kept opening Gates" },
	{ id = "origami", short = "Origami", tier = "small", home = "seoul_gangnam", spec = { "strange", "fliers" }, year = 7, color = "white", kind = "scholars", origin = "three architecture students who mapped a maze Gate on paper and walked out of it" },
	{ id = "blue_hour", short = "Blue Hour", tier = "small", home = "seoul_gangnam", spec = { "undead", "demons" }, year = 6, color = "indigo", kind = "watch", origin = "night-shift taxi drivers who drove Hunters to the Gates after midnight" },
	{ id = "copper_fox", short = "Copper Fox", tier = "small", home = "seoul_gangnam", spec = { "beasts", "vermin" }, year = 5, color = "orange", kind = "family", origin = "an animal clinic whose vets awakened in the same month" },
	{ id = "late_shift", short = "Late Shift", tier = "small", home = "seoul_gangnam", spec = { "vermin", "insects" }, year = 8, color = "amber", kind = "workers", origin = "the cleaning crews of an office tower, who found the first Gate in its basement" },
	-- Seoul · Mapo
	{ id = "riverlight", short = "Riverlight", tier = "mid", home = "seoul_mapo", spec = { "water", "undead" }, year = 4, color = "teal", kind = "workers", origin = "the Han's ferry pilots, who knew the river's currents better than any Gate map" },
	{ id = "inkstone", short = "Inkstone", tier = "mid", home = "seoul_mapo", spec = { "strange", "elves" }, year = 6, color = "violet", kind = "scholars", origin = "a university reading group that catalogued Gate readings for fun" },
	{ id = "alley_cat", short = "Alley Cat", tier = "small", home = "seoul_mapo", spec = { "vermin", "beasts" }, year = 5, color = "pink", kind = "watch", origin = "a neighbourhood watch that chased goblins out of Hapjeong's back lanes" },
	{ id = "stop_nine", short = "Stop Nine", tier = "small", home = "seoul_mapo", spec = { "vermin", "insects" }, year = 7, color = "lime", kind = "crew", origin = "the regulars of one bus stop, who walked into a Gate together and walked out with a guild" },
	{ id = "market_guard", short = "Market Guard", tier = "small", home = "seoul_mapo", spec = { "vermin", "water" }, year = 4, color = "gold", kind = "family", origin = "the stallholders of Mangwon market, who were tired of waiting for the Association" },
	{ id = "rooftop_garden", short = "Rooftop Garden", tier = "small", home = "seoul_mapo", spec = { "elves", "fliers" }, year = 8, color = "green", kind = "club", origin = "a rooftop gardening club whose members awakened one by one" },
	{ id = "small_hours", short = "Small Hours", tier = "small", home = "seoul_mapo", spec = { "undead", "vermin" }, year = 6, color = "navy", kind = "rescue", origin = "night-shift nurses who took the Gates that open after midnight" },
	-- Seoul · Guro
	{ id = "gasan_works", short = "Gasan Works", tier = "mid", home = "seoul_guro", spec = { "mines", "insects" }, year = 3, color = "brown", kind = "workers", origin = "the night shift of an electronics plant whose loading dock opened onto a mine Gate" },
	{ id = "steel_sparrow", short = "Steel Sparrow", tier = "mid", home = "seoul_guro", spec = { "fliers", "mines" }, year = 5, color = "blue", kind = "club", origin = "a factory football team that kept playing after half the squad awakened" },
	{ id = "night_freight", short = "Night Freight", tier = "small", home = "seoul_guro", spec = { "insects", "vermin" }, year = 6, color = "amber", kind = "workers", origin = "delivery riders who knew which warehouses had Gates before the Association did" },
	{ id = "blue_overalls", short = "Blue Overalls", tier = "small", home = "seoul_guro", spec = { "mines", "insects" }, year = 3, color = "blue", kind = "crew", origin = "a porters' collective that grew tired of carrying other guilds' crystals" },
	{ id = "railyard_crew", short = "Railyard Crew", tier = "small", home = "seoul_guro", spec = { "orcs", "mines" }, year = 5, color = "brown", kind = "workers", origin = "the maintenance crew of a rail depot, who kept their tools and found a new use for them" },
	{ id = "lunchbox", short = "Lunchbox", tier = "small", home = "seoul_guro", spec = { "vermin", "beasts" }, year = 7, color = "red", kind = "family", origin = "a lunch-box kitchen that fed Hunters at the cordons until its cooks awakened too" },
	{ id = "circuit", short = "Circuit", tier = "small", home = "seoul_guro", spec = { "strange", "mines" }, year = 8, color = "cyan", kind = "scholars", origin = "three engineers who wired a Gate with sensors and learned to read it" },
	{ id = "good_neighbours", short = "Good Neighbours", tier = "small", home = "seoul_guro", spec = { "vermin", "insects" }, year = 4, color = "green", kind = "watch", origin = "the residents' committee of an old apartment block in Garibong" },
	-- Incheon
	{ id = "tideline", short = "Tideline", tier = "mid", home = "incheon", spec = { "water", "insects" }, year = 3, color = "teal", kind = "workers", origin = "the dredging crews of the Incheon port" },
	{ id = "runway", short = "Runway", tier = "mid", home = "incheon", spec = { "fliers", "strange" }, year = 5, color = "white", kind = "security", origin = "the airport's own emergency team, spun off when the airlines stopped paying for it" },
	{ id = "mudlark", short = "Mudlark", tier = "small", home = "incheon", spec = { "water", "insects" }, year = 4, color = "brown", kind = "crew", origin = "clam diggers on the Songdo flats who found the first mudflat Gate" },
	{ id = "container_nine", short = "Container Nine", tier = "small", home = "incheon", spec = { "mines", "insects" }, year = 6, color = "orange", kind = "workers", origin = "a crane crew from berth nine of the container terminal" },
	{ id = "harbour_lights", short = "Harbour Lights", tier = "small", home = "incheon", spec = { "water", "undead" }, year = 7, color = "gold", kind = "watch", origin = "the lighthouse keepers' families of the islands off Incheon" },
	{ id = "ferry_crew", short = "Ferry Crew", tier = "small", home = "incheon", spec = { "water", "beasts" }, year = 5, color = "navy", kind = "workers", origin = "the crews of the island ferries, who carried Hunters out to the island Gates" },
	-- Busan
	{ id = "seawall", short = "Seawall", tier = "major", home = "busan", spec = { "water", "orcs" }, year = 2, color = "blue", kind = "workers", origin = "the harbour engineers who built a wall around the first Gate on the beach and held it" },
	{ id = "bridgelight", short = "Bridgelight", tier = "mid", home = "busan", spec = { "water", "fliers" }, year = 5, color = "violet", kind = "rescue", origin = "the rescue teams of Busan's long bridges" },
	{ id = "painted_steps", short = "Painted Steps", tier = "mid", home = "busan", spec = { "vermin", "strange" }, year = 6, color = "pink", kind = "family", origin = "the artists of a hillside village of painted houses" },
	{ id = "breakwater", short = "Breakwater", tier = "small", home = "busan", spec = { "water", "frost" }, year = 4, color = "grey", kind = "workers", origin = "the breakwater crews of the outer harbour" },
	{ id = "shipwright", short = "Shipwright", tier = "small", home = "busan", spec = { "mines", "water" }, year = 3, color = "brown", kind = "workers", origin = "the shipyard welders of Yeongdo" },
	{ id = "seafoam", short = "Seafoam", tier = "small", home = "busan", spec = { "water", "elves" }, year = 7, color = "cyan", kind = "club", origin = "a surf school that started taking the beach Gates when the tourists stopped coming" },
	{ id = "night_tug", short = "Night Tug", tier = "small", home = "busan", spec = { "water", "insects" }, year = 6, color = "navy", kind = "crew", origin = "the tugboat crews who towed broken boats out of the harbour Gates" },
	{ id = "fortress_trail", short = "Fortress Trail", tier = "small", home = "busan", spec = { "beasts", "orcs" }, year = 5, color = "green", kind = "club", origin = "a hiking club from the old mountain fortress trail above the city" },
	-- Gwangju
	{ id = "red_pine", short = "Red Pine", tier = "major", home = "gwangju", spec = { "beasts", "elves" }, year = 3, color = "red", kind = "veterans", origin = "a reserve mountain-rescue unit that never stood down" },
	{ id = "green_bamboo", short = "Green Bamboo", tier = "mid", home = "gwangju", spec = { "elves", "insects" }, year = 5, color = "lime", kind = "club", origin = "a kendo club from the bamboo groves outside the city" },
	{ id = "paddy_watch", short = "Paddy Watch", tier = "small", home = "gwangju", spec = { "insects", "beasts" }, year = 4, color = "gold", kind = "family", origin = "rice farmers whose fields kept opening small Gates every spring" },
	{ id = "arcade_five", short = "Arcade Five", tier = "small", home = "gwangju", spec = { "vermin", "strange" }, year = 7, color = "pink", kind = "club", origin = "five regulars of a downtown game arcade who awakened in the same week" },
	{ id = "mountain_spring", short = "Mountain Spring", tier = "small", home = "gwangju", spec = { "beasts", "frost" }, year = 6, color = "teal", kind = "rescue", origin = "the volunteers who ran first aid on the mountain trails" },
	{ id = "autoworks", short = "Autoworks", tier = "small", home = "gwangju", spec = { "mines", "orcs" }, year = 4, color = "grey", kind = "workers", origin = "the night shift of an auto parts plant in Hanam" },
	-- Daegu
	{ id = "orchard", short = "Orchard", tier = "mid", home = "daegu", spec = { "elves", "beasts" }, year = 4, color = "red", kind = "family", origin = "an apple-growing family whose orchards backed onto a forest Gate" },
	{ id = "furnace", short = "Furnace", tier = "mid", home = "daegu", spec = { "fire", "mines" }, year = 3, color = "orange", kind = "workers", origin = "the foundry workers of the city's oldest ironworks" },
	{ id = "herb_market", short = "Herb Market", tier = "small", home = "daegu", spec = { "vermin", "elves" }, year = 5, color = "green", kind = "family", origin = "the herb sellers of the old medicine market" },
	{ id = "eastern_ridge", short = "Eastern Ridge", tier = "small", home = "daegu", spec = { "beasts", "orcs" }, year = 6, color = "brown", kind = "club", origin = "a ridge-running club that kept finding Gates on the eastern peaks" },
	{ id = "textile_row", short = "Textile Row", tier = "small", home = "daegu", spec = { "insects", "vermin" }, year = 7, color = "violet", kind = "workers", origin = "the dyers and weavers of a textile street in Seo-gu" },
	{ id = "westgate", short = "Westgate", tier = "small", home = "daegu", spec = { "vermin", "undead" }, year = 5, color = "grey", kind = "watch", origin = "the night watch of a market by the old west gate" },
	-- Jeju (in Busan while the island is lost)
	{ id = "basalt", short = "Basalt", tier = "small", home = "jeju", spec = { "water", "fire" }, year = 3, color = "black", kind = "family", origin = "the divers' families of the north shore, who went to Busan with everything they could carry" },
	{ id = "island_wind", short = "Island Wind", tier = "small", home = "jeju", spec = { "fliers", "water" }, year = 5, color = "cyan", kind = "club", origin = "a paragliding school from the island's west coast" },
	-- Tokyo
	{ id = "kurogane", short = "Kurogane", tier = "top", home = "tokyo", spec = { "orcs", "mines" }, year = 1, color = "black", kind = "security", s = 1, origin = "a steel company's security division that awakened in the first year and never went back to guarding steel" },
	{ id = "hayate", short = "Hayate", tier = "major", home = "tokyo", spec = { "fliers", "frost" }, year = 3, color = "cyan", kind = "club", origin = "a university track team that turned out to be just as fast inside a Gate" },
	{ id = "asagao", short = "Asagao", tier = "mid", home = "tokyo", spec = { "elves", "undead" }, year = 4, color = "violet", kind = "rescue", origin = "the Healers of a hospital garden, who took the Gates nobody wanted to walk into" },
	{ id = "kanda_works", short = "Kanda Works", tier = "mid", home = "tokyo", spec = { "mines", "fire" }, year = 3, color = "brown", kind = "workers", origin = "the bladesmiths and machinists of the Kanda back streets" },
	{ id = "fukurou", short = "Fukurou", tier = "mid", home = "tokyo", spec = { "undead", "strange" }, year = 5, color = "indigo", kind = "watch", origin = "a night patrol that kept the Ikebukuro lanes safe after the last trains" },
	{ id = "back_lane", short = "Back Lane", tier = "small", home = "tokyo", spec = { "vermin", "strange" }, year = 7, color = "pink", kind = "club", origin = "a theatre troupe whose rehearsal hall had a Gate in the cellar" },
	{ id = "danchi_watch", short = "Danchi Watch", tier = "small", home = "tokyo", spec = { "vermin", "insects" }, year = 5, color = "grey", kind = "watch", origin = "the residents of a housing estate in Nerima" },
	{ id = "nekomichi", short = "Nekomichi", tier = "small", home = "tokyo", spec = { "beasts", "vermin" }, year = 6, color = "amber", kind = "family", origin = "a cat cafe whose owners chased the first goblins out of their lane with brooms" },
	{ id = "yatai", short = "Yatai", tier = "small", home = "tokyo", spec = { "vermin", "insects" }, year = 4, color = "red", kind = "family", origin = "the stall cooks of a night food street" },
	{ id = "arakawa", short = "Arakawa", tier = "small", home = "tokyo", spec = { "water", "insects" }, year = 5, color = "teal", kind = "workers", origin = "the river works crews of the Arakawa embankments" },
	{ id = "ten_petals", short = "Ten Petals", tier = "small", home = "tokyo", spec = { "elves", "fliers" }, year = 8, color = "pink", kind = "club", origin = "ten classmates who made a promise under a cherry tree, and then awakened" },
	{ id = "loop_line", short = "Loop Line", tier = "small", home = "tokyo", spec = { "strange", "undead" }, year = 6, color = "green", kind = "crew", origin = "the station staff of a loop line, who knew which platforms had gone wrong" },
	-- Los Angeles
	{ id = "sierra_watch", short = "Sierra Watch", tier = "major", home = "us_west", spec = { "beasts", "fire" }, year = 2, color = "amber", kind = "rescue", origin = "the wildfire crews of the hills, who found that a fire Gate burns like any other fire" },
	{ id = "sunset_rescue", short = "Sunset Rescue", tier = "mid", home = "us_west", spec = { "water", "fliers" }, year = 4, color = "orange", kind = "rescue", origin = "the lifeguards of the city's beaches" },
	{ id = "valley_steel", short = "Valley Steel", tier = "mid", home = "us_west", spec = { "mines", "orcs" }, year = 5, color = "grey", kind = "workers", origin = "a steel fabricator in the Valley that forged its own Hunters' armor first" },
	{ id = "interchange", short = "Interchange", tier = "small", home = "us_west", spec = { "vermin", "strange" }, year = 6, color = "lime", kind = "watch", origin = "freeway patrol volunteers who answered the Gates on the overpasses" },
	{ id = "surfside", short = "Surfside", tier = "small", home = "us_west", spec = { "water", "elves" }, year = 5, color = "cyan", kind = "club", origin = "a surf club that went into the first sea Gate to bring a friend out" },
	{ id = "union_yard", short = "Union Yard", tier = "small", home = "us_west", spec = { "orcs", "insects" }, year = 4, color = "brown", kind = "workers", origin = "the rail yard crews by the river" },
	{ id = "canyon_run", short = "Canyon Run", tier = "small", home = "us_west", spec = { "beasts", "fire" }, year = 7, color = "red", kind = "club", origin = "a desert trail-running club" },
	{ id = "coyote_hills", short = "Coyote Hills", tier = "small", home = "us_west", spec = { "beasts", "elves" }, year = 6, color = "gold", kind = "family", origin = "a ranch family from the hills above the city" },
	{ id = "studio_lot", short = "Studio Lot", tier = "small", home = "us_west", spec = { "strange", "fliers" }, year = 8, color = "violet", kind = "agency", origin = "a film studio's stunt team, whose back lot opened a Gate in the middle of a shoot" },
	-- New York
	{ id = "lexington_guard", short = "Lexington Guard", tier = "major", home = "new_york", spec = { "undead", "demons" }, year = 2, color = "navy", kind = "security", origin = "a private security firm that guarded the city's oldest banks" },
	{ id = "brooklyn_ironworks", short = "Brooklyn Ironworks", tier = "mid", home = "new_york", spec = { "mines", "orcs" }, year = 3, color = "brown", kind = "workers", origin = "the ironworkers who built the bridges and towers of Brooklyn" },
	{ id = "east_river", short = "East River", tier = "mid", home = "new_york", spec = { "water", "insects" }, year = 4, color = "teal", kind = "rescue", origin = "the harbour divers of the East River" },
	{ id = "bodega_watch", short = "Bodega Watch", tier = "small", home = "new_york", spec = { "vermin", "insects" }, year = 6, color = "amber", kind = "family", origin = "the corner-shop owners of one block in the Bronx" },
	{ id = "fire_escape", short = "Fire Escape", tier = "small", home = "new_york", spec = { "fliers", "vermin" }, year = 7, color = "red", kind = "club", origin = "a parkour club that took the rooftop Gates" },
	{ id = "pilot_boat", short = "Pilot Boat", tier = "small", home = "new_york", spec = { "water", "frost" }, year = 5, color = "blue", kind = "workers", origin = "the harbour pilots who bring ships in through the Narrows" },
	{ id = "uptown_six", short = "Uptown Six", tier = "small", home = "new_york", spec = { "beasts", "undead" }, year = 5, color = "green", kind = "crew", origin = "six doormen of uptown apartment buildings" },
	{ id = "pinstripe", short = "Pinstripe", tier = "small", home = "new_york", spec = { "insects", "strange" }, year = 7, color = "grey", kind = "agency", origin = "tailors from the garment district who now sew armor for half the city's guilds" },
	{ id = "meadow_watch", short = "Meadow Watch", tier = "small", home = "new_york", spec = { "elves", "beasts" }, year = 6, color = "lime", kind = "rescue", origin = "the park's own rangers, who took the meadow Gates in Central Park" },
	-- Beijing
	{ id = "jade_bridge", short = "Jade Bridge", tier = "major", home = "beijing", spec = { "water", "demons" }, year = 2, color = "jade", kind = "scholars", origin = "the city's canal engineers, who mapped the water Gates under the old bridges" },
	{ id = "drum_tower", short = "Drum Tower", tier = "mid", home = "beijing", spec = { "undead", "strange" }, year = 4, color = "red", kind = "watch", origin = "the night watch of the old city's lanes" },
	{ id = "coal_hill", short = "Coal Hill", tier = "mid", home = "beijing", spec = { "mines", "orcs" }, year = 3, color = "black", kind = "workers", origin = "the miners of a closed colliery west of the city" },
	{ id = "courtyard", short = "Courtyard", tier = "small", home = "beijing", spec = { "vermin", "elves" }, year = 6, color = "gold", kind = "family", origin = "the families of one courtyard house in the hutongs" },
	{ id = "lakeside", short = "Lakeside", tier = "small", home = "beijing", spec = { "water", "frost" }, year = 5, color = "cyan", kind = "club", origin = "a winter swimming club that braved the frozen Gates first" },
	{ id = "scholars_lamp", short = "Scholar's Lamp", tier = "small", home = "beijing", spec = { "strange", "undead" }, year = 7, color = "amber", kind = "scholars", origin = "graduate students who read Gate measurements for the Association" },
	{ id = "red_wall", short = "Red Wall", tier = "small", home = "beijing", spec = { "orcs", "demons" }, year = 5, color = "crimson", kind = "veterans", origin = "retired soldiers from a garrison outside the city" },
	{ id = "ring_road", short = "Ring Road", tier = "small", home = "beijing", spec = { "vermin", "insects" }, year = 6, color = "grey", kind = "workers", origin = "the night-bus drivers of the third ring road" },
	{ id = "snow_peak", short = "Snow Peak", tier = "small", home = "beijing", spec = { "frost", "beasts" }, year = 7, color = "white", kind = "club", origin = "a mountaineering club from the hills north of the city" },
	-- Mumbai
	{ id = "vajra", short = "Vajra", tier = "top", home = "mumbai", spec = { "demons", "orcs" }, year = 1, color = "gold", kind = "veterans", s = 1, name = "the Vajra Corps", origin = "the city's first emergency Hunter corps, which went private and grew into the biggest guild on the coast" },
	{ id = "konkan", short = "Konkan", tier = "major", home = "mumbai", spec = { "water", "beasts" }, year = 3, color = "jade", kind = "workers", origin = "the fishing co-operatives of the Konkan coast" },
	{ id = "tiffin_line", short = "Tiffin Line", tier = "mid", home = "mumbai", spec = { "vermin", "insects" }, year = 4, color = "red", kind = "crew", origin = "the lunch-box carriers who know every lane and every train in the city" },
	{ id = "queens_necklace", short = "Queen's Necklace", tier = "mid", home = "mumbai", spec = { "water", "fliers" }, year = 5, color = "white", kind = "rescue", origin = "the lifeguards of the seafront promenade" },
	{ id = "chawl_watch", short = "Chawl Watch", tier = "small", home = "mumbai", spec = { "vermin", "insects" }, year = 5, color = "orange", kind = "watch", origin = "the residents of an old chawl block in Lower Parel" },
	{ id = "paper_boats", short = "Paper Boats", tier = "small", home = "mumbai", spec = { "water", "vermin" }, year = 7, color = "cyan", kind = "family", origin = "friends who grew up racing paper boats in the monsoon gutters, and awakened together" },
	{ id = "dock_five", short = "Dock Five", tier = "small", home = "mumbai", spec = { "water", "mines" }, year = 4, color = "brown", kind = "workers", origin = "the stevedores of dock five at Mazagaon" },
	{ id = "fast_local", short = "Fast Local", tier = "small", home = "mumbai", spec = { "strange", "vermin" }, year = 6, color = "lime", kind = "crew", origin = "the commuters of one morning fast train, who walked out of a Gate that opened in their carriage" },
	{ id = "spice_lane", short = "Spice Lane", tier = "small", home = "mumbai", spec = { "beasts", "fire" }, year = 5, color = "amber", kind = "family", origin = "the spice traders of a market lane in Dadar" },
	{ id = "sandbar", short = "Sandbar", tier = "small", home = "mumbai", spec = { "water", "elves" }, year = 7, color = "pink", kind = "club", origin = "a beach football team from Juhu" },
	-- ── the rest of the Hunter world (Countries.luau): a guild or two in every birth city ──
	-- Japan
	{ id = "dotonbori_lantern", short = "Dotonbori Lantern", tier = "mid", home = "osaka", spec = { "water", "vermin" }, year = 3, color = "orange", kind = "family", origin = "the food-stall families of the canal street, who closed a Gate under their own lanterns" },
	{ id = "kitchen_town", short = "Kitchen Town", tier = "small", home = "osaka", spec = { "fire", "beasts" }, year = 6, color = "red", kind = "crew", origin = "the knife and pot sellers of the city's kitchenware street" },
	{ id = "snow_lantern", short = "Snow Lantern", tier = "small", home = "sapporo", spec = { "frost", "beasts" }, year = 5, color = "white", kind = "club", origin = "the volunteers who build the city's snow festival every winter" },
	{ id = "yatai_row", short = "Yatai Row", tier = "small", home = "fukuoka", spec = { "water", "vermin" }, year = 6, color = "amber", kind = "family", origin = "the owners of the riverside food stalls, who roll their carts clear of every Gate" },
	-- China
	{ id = "huangpu_pilot", short = "Huangpu Pilot", tier = "mid", home = "shanghai", spec = { "water", "strange" }, year = 3, color = "blue", kind = "workers", origin = "the river pilots who guide the big ships up the Huangpu" },
	{ id = "longtang", short = "Longtang", tier = "small", home = "shanghai", spec = { "vermin", "undead" }, year = 6, color = "grey", kind = "watch", origin = "the neighbours of one old block of lane houses" },
	{ id = "pearl_river_porters", short = "Pearl River Porters", tier = "small", home = "guangzhou", spec = { "water", "insects" }, year = 5, color = "teal", kind = "crew", origin = "the porters of the riverside wholesale halls" },
	{ id = "bamboo_teahouse", short = "Bamboo Teahouse", tier = "small", home = "chengdu", spec = { "elves", "beasts" }, year = 6, color = "green", kind = "family", origin = "a teahouse owner and her regulars, who argue about tea between raids" },
	-- the States
	{ id = "lakefront_works", short = "Lakefront Works", tier = "mid", home = "chicago", spec = { "water", "mines" }, year = 3, color = "navy", kind = "workers", origin = "the steelworkers of the old South Side mills" },
	{ id = "elevated", short = "Elevated", tier = "small", home = "chicago", spec = { "fliers", "vermin" }, year = 6, color = "grey", kind = "crew", origin = "the train crews of the city's elevated lines" },
	{ id = "launch_pad", short = "Launch Pad", tier = "small", home = "houston", spec = { "strange", "fire" }, year = 5, color = "white", kind = "scholars", origin = "engineers from the space centre, who count down to every raid like a launch" },
	{ id = "bayou", short = "Bayou", tier = "small", home = "houston", spec = { "water", "beasts" }, year = 6, color = "green", kind = "rescue", origin = "the flood-rescue boat crews of the bayous" },
	-- India
	{ id = "old_fort_watch", short = "Old Fort Watch", tier = "mid", home = "delhi", spec = { "undead", "demons" }, year = 3, color = "red", kind = "watch", origin = "the night guards of the old city's monuments" },
	{ id = "chai_stall", short = "Chai Stall", tier = "small", home = "delhi", spec = { "vermin", "fire" }, year = 6, color = "amber", kind = "family", origin = "tea sellers from the busiest railway platform in the city" },
	{ id = "garden_city", short = "Garden City", tier = "small", home = "bengaluru", spec = { "strange", "elves" }, year = 5, color = "lime", kind = "scholars", origin = "programmers who wrote the first app to track Gate readings" },
	-- the United Kingdom
	{ id = "thameside", short = "Thameside", tier = "major", home = "london", spec = { "water", "undead" }, year = 2, color = "navy", kind = "security", origin = "the river police and the lifeboat crews of the Thames" },
	{ id = "deep_line", short = "Deep Line", tier = "mid", home = "london", spec = { "strange", "vermin" }, year = 4, color = "red", kind = "workers", origin = "the night engineers who keep the Underground running" },
	{ id = "camden_lock", short = "Camden Lock", tier = "small", home = "london", spec = { "vermin", "beasts" }, year = 6, color = "violet", kind = "club", origin = "stallholders from the canal-side market" },
	{ id = "mill_town", short = "Mill Town", tier = "small", home = "manchester", spec = { "mines", "orcs" }, year = 5, color = "brown", kind = "workers", origin = "the families who kept the last cotton mill running" },
	{ id = "raincoat", short = "Raincoat", tier = "small", home = "manchester", spec = { "water", "undead" }, year = 7, color = "cyan", kind = "club", origin = "a five-a-side football team that has never once called off a match for rain" },
	{ id = "castle_rock", short = "Castle Rock", tier = "small", home = "edinburgh", spec = { "undead", "strange" }, year = 5, color = "grey", kind = "scholars", origin = "the guides who walk visitors through the old city's vaults" },
	-- France
	{ id = "seine_boatmen", short = "Seine Boatmen", tier = "major", home = "paris", spec = { "water", "fliers" }, year = 2, color = "blue", kind = "veterans", origin = "the fire brigade's river divers and the crews of the river boats" },
	{ id = "montmartre", short = "Montmartre", tier = "small", home = "paris", spec = { "strange", "fliers" }, year = 6, color = "pink", kind = "agency", origin = "street painters from the hill, who sketch every Gate before they go in" },
	{ id = "old_port", short = "Old Port", tier = "mid", home = "marseille", spec = { "water", "fire" }, year = 4, color = "orange", kind = "workers", origin = "the fish sellers and boat crews of the old harbour" },
	{ id = "calanques", short = "Calanques", tier = "small", home = "marseille", spec = { "water", "beasts" }, year = 6, color = "teal", kind = "club", origin = "a climbing club from the white cliffs" },
	{ id = "silk_passage", short = "Silk Passage", tier = "small", home = "lyon", spec = { "strange", "insects" }, year = 5, color = "violet", kind = "family", origin = "the grandchildren of the silk weavers, who know every hidden passage in the old town" },
	-- Germany
	{ id = "spree_guard", short = "Spree Guard", tier = "major", home = "berlin", spec = { "undead", "strange" }, year = 2, color = "black", kind = "security", origin = "the city's transit police and its bridge engineers" },
	{ id = "tempelhof", short = "Tempelhof", tier = "small", home = "berlin", spec = { "fliers", "vermin" }, year = 6, color = "cyan", kind = "club", origin = "kite flyers and skaters from the old airfield" },
	{ id = "alpine", short = "Alpine", tier = "mid", home = "munich", spec = { "frost", "beasts" }, year = 3, color = "white", kind = "rescue", origin = "the mountain rescue teams of the Alps south of the city" },
	{ id = "english_garden", short = "English Garden", tier = "small", home = "munich", spec = { "elves", "water" }, year = 6, color = "green", kind = "club", origin = "the river surfers who ride the standing wave in the city park" },
	{ id = "warehouse_row", short = "Warehouse Row", tier = "small", home = "hamburg", spec = { "water", "vermin" }, year = 5, color = "brown", kind = "workers", origin = "the dock workers of the old brick warehouses" },
	{ id = "elbe_pilot", short = "Elbe Pilot", tier = "small", home = "hamburg", spec = { "water", "frost" }, year = 6, color = "blue", kind = "crew", origin = "the river pilots who bring the big ships up the Elbe" },
	-- Russia
	{ id = "metro_lantern", short = "Metro Lantern", tier = "major", home = "moscow", spec = { "undead", "frost" }, year = 2, color = "crimson", kind = "veterans", origin = "the engineers who keep the deep metro running through the winters" },
	{ id = "snowplough", short = "Snowplough", tier = "small", home = "moscow", spec = { "frost", "vermin" }, year = 6, color = "white", kind = "workers", origin = "the drivers of the city's winter snowplough fleet" },
	{ id = "white_nights", short = "White Nights", tier = "mid", home = "st_petersburg", spec = { "strange", "water" }, year = 4, color = "indigo", kind = "scholars", origin = "museum keepers from the palace on the river" },
	{ id = "drawbridge", short = "Drawbridge", tier = "small", home = "st_petersburg", spec = { "water", "undead" }, year = 6, color = "teal", kind = "crew", origin = "the night workers who raise the river bridges so the ships can pass" },
	{ id = "golden_horn", short = "Golden Horn", tier = "small", home = "vladivostok", spec = { "water", "frost" }, year = 5, color = "gold", kind = "crew", origin = "the crews of the port's icebreakers" },
	-- Brazil
	{ id = "paulista", short = "Paulista", tier = "major", home = "sao_paulo", spec = { "orcs", "insects" }, year = 2, color = "green", kind = "agency", origin = "a security firm that guarded the towers on the city's great avenue" },
	{ id = "liberdade", short = "Liberdade", tier = "small", home = "sao_paulo", spec = { "vermin", "strange" }, year = 6, color = "red", kind = "family", origin = "the shopkeepers of the lantern-lit market streets" },
	{ id = "sugarloaf", short = "Sugarloaf", tier = "mid", home = "rio", spec = { "fliers", "water" }, year = 4, color = "amber", kind = "club", origin = "the cable-car crews and climbers of the city's famous rock" },
	{ id = "samba_school", short = "Samba School", tier = "small", home = "rio", spec = { "beasts", "fire" }, year = 6, color = "pink", kind = "family", origin = "a samba school whose drummers lead every Hunters' parade" },
	-- Canada
	{ id = "maple_shield", short = "Maple Shield", tier = "major", home = "toronto", spec = { "frost", "beasts" }, year = 2, color = "red", kind = "veterans", origin = "the city's ice-rescue teams, who went private when the Gates came" },
	{ id = "streetcar", short = "Streetcar", tier = "small", home = "toronto", spec = { "vermin", "undead" }, year = 6, color = "crimson", kind = "crew", origin = "the drivers of the red streetcars" },
	{ id = "cedar_coast", short = "Cedar Coast", tier = "small", home = "vancouver", spec = { "elves", "water" }, year = 5, color = "jade", kind = "rescue", origin = "the coast guard volunteers of the inlet" },
	{ id = "mount_royal", short = "Mount Royal", tier = "small", home = "montreal", spec = { "frost", "elves" }, year = 5, color = "navy", kind = "club", origin = "a cross-country ski club from the mountain park" },
	{ id = "underground_city", short = "Underground City", tier = "small", home = "montreal", spec = { "vermin", "strange" }, year = 6, color = "grey", kind = "watch", origin = "the shopkeepers of the tunnels under downtown" },
}

-- ── what a row is made into ─────────────────────────────────────────────────
local COUNTRY_OF = {
	seoul_gangnam = "korea", seoul_mapo = "korea", seoul_guro = "korea", incheon = "korea", busan = "korea", gwangju = "korea",
	daegu = "korea", jeju = "korea", tokyo = "japan", us_west = "usa", new_york = "usa", beijing = "china", mumbai = "india",
	osaka = "japan",
	sapporo = "japan",
	fukuoka = "japan",
	shanghai = "china",
	guangzhou = "china",
	chengdu = "china",
	chicago = "usa",
	houston = "usa",
	delhi = "india",
	bengaluru = "india",
	london = "uk",
	manchester = "uk",
	edinburgh = "uk",
	paris = "france",
	marseille = "france",
	lyon = "france",
	berlin = "germany",
	munich = "germany",
	hamburg = "germany",
	moscow = "russia",
	st_petersburg = "russia",
	vladivostok = "russia",
	sao_paulo = "brazil",
	rio = "brazil",
	toronto = "canada",
	vancouver = "canada",
	montreal = "canada",
}
local CITY_OF = {
	seoul_gangnam = "Seoul", seoul_mapo = "Seoul", seoul_guro = "Seoul", incheon = "Incheon", busan = "Busan", gwangju = "Gwangju",
	daegu = "Daegu", jeju = "Jeju", tokyo = "Tokyo", us_west = "Los Angeles", new_york = "New York", beijing = "Beijing", mumbai = "Mumbai",
	osaka = "Osaka",
	sapporo = "Sapporo",
	fukuoka = "Fukuoka",
	shanghai = "Shanghai",
	guangzhou = "Guangzhou",
	chengdu = "Chengdu",
	chicago = "Chicago",
	houston = "Houston",
	delhi = "Delhi",
	bengaluru = "Bengaluru",
	london = "London",
	manchester = "Manchester",
	edinburgh = "Edinburgh",
	paris = "Paris",
	marseille = "Marseille",
	lyon = "Lyon",
	berlin = "Berlin",
	munich = "Munich",
	hamburg = "Hamburg",
	moscow = "Moscow",
	st_petersburg = "St Petersburg",
	vladivostok = "Vladivostok",
	sao_paulo = "Sao Paulo",
	rio = "Rio de Janeiro",
	toronto = "Toronto",
	vancouver = "Vancouver",
	montreal = "Montreal",
}
local COUNTRY_NAME = {
	korea = "Korea", japan = "Japan", usa = "the States", china = "China", india = "India",
	uk = "Britain", france = "France", germany = "Germany", russia = "Russia", brazil = "Brazil", canada = "Canada",
}
-- where its hall can be (a district's own neighbourhoods)
local PLACES = {
	seoul_gangnam = { "Gangnam", "Samseong-dong", "Yeoksam" },
	seoul_mapo = { "Mapo", "Hapjeong", "Mangwon" },
	seoul_guro = { "Guro", "Gasan", "Garibong" },
	incheon = { "Incheon", "Bupyeong", "Namdong" },
	busan = { "Busan", "Seomyeon", "Yeongdo" },
	gwangju = { "Gwangju", "Sangmu", "Hanam" },
	daegu = { "Daegu", "Suseong", "Seo-gu" },
	jeju = { "Busan" },
	tokyo = { "Shinjuku", "Nerima", "Kanda", "Asakusa" },
	us_west = { "Los Angeles", "the Valley", "Long Beach" },
	new_york = { "Brooklyn", "Queens", "Midtown" },
	beijing = { "Chaoyang", "Haidian", "Daxing" },
	mumbai = { "Dadar", "Andheri", "Colaba" },
	osaka = { "Namba", "Umeda", "Tennoji" },
	sapporo = { "Susukino", "Odori", "Kita-ku" },
	fukuoka = { "Hakata", "Tenjin", "Nakasu" },
	shanghai = { "Pudong", "Jing'an", "Xuhui" },
	guangzhou = { "Tianhe", "Yuexiu", "Panyu" },
	chengdu = { "Jinjiang", "Wuhou", "Gaoxin" },
	chicago = { "the Loop", "Pilsen", "the South Side" },
	houston = { "Montrose", "Midtown", "the Heights" },
	delhi = { "Old Delhi", "Karol Bagh", "Dwarka" },
	bengaluru = { "Koramangala", "Indiranagar", "Whitefield" },
	london = { "Southwark", "Camden", "Whitechapel" },
	manchester = { "Ancoats", "Salford", "the Northern Quarter" },
	edinburgh = { "Leith", "the Old Town", "Morningside" },
	paris = { "Montmartre", "Belleville", "the Marais" },
	marseille = { "the Old Port", "Le Panier", "La Joliette" },
	lyon = { "Croix-Rousse", "Vieux Lyon", "Confluence" },
	berlin = { "Kreuzberg", "Mitte", "Neukolln" },
	munich = { "Schwabing", "Haidhausen", "Pasing" },
	hamburg = { "Altona", "the Speicherstadt", "Ottensen" },
	moscow = { "Arbat", "Zamoskvorechye", "Sokolniki" },
	st_petersburg = { "Vasilyevsky Island", "the Petrograd Side", "Kolomna" },
	vladivostok = { "the Golden Horn", "Russky Island", "Pervaya Rechka" },
	sao_paulo = { "Liberdade", "Moema", "Pinheiros" },
	rio = { "Lapa", "Botafogo", "Tijuca" },
	toronto = { "Kensington Market", "North York", "Leslieville" },
	vancouver = { "Gastown", "Kitsilano", "Mount Pleasant" },
	montreal = { "the Plateau", "Old Montreal", "Mile End" },
}
-- the districts a guild works besides its home (a mid guild takes the first, a major two)
local NEAR = {
	seoul_gangnam = { "seoul_mapo", "seoul_guro" },
	seoul_mapo = { "seoul_gangnam", "seoul_guro" },
	seoul_guro = { "seoul_mapo", "incheon" },
	incheon = { "seoul_guro", "seoul_mapo" },
	busan = { "daegu", "jeju" },
	gwangju = { "daegu" },
	daegu = { "busan", "gwangju" },
	jeju = { "busan" },
	tokyo = {},
	us_west = { "new_york" },
	new_york = { "us_west" },
	beijing = {},
	mumbai = {},
	osaka = { "fukuoka" },
	sapporo = {},
	fukuoka = { "osaka" },
	shanghai = { "guangzhou" },
	guangzhou = { "shanghai" },
	chengdu = {},
	chicago = { "new_york" },
	houston = { "us_west" },
	delhi = { "mumbai" },
	bengaluru = { "mumbai" },
	london = { "manchester", "edinburgh" },
	manchester = { "london" },
	edinburgh = { "manchester" },
	paris = { "lyon", "marseille" },
	marseille = { "lyon" },
	lyon = { "paris", "marseille" },
	berlin = { "hamburg", "munich" },
	munich = { "berlin" },
	hamburg = { "berlin" },
	moscow = { "st_petersburg" },
	st_petersburg = { "moscow" },
	vladivostok = {},
	sao_paulo = { "rio" },
	rio = { "sao_paulo" },
	toronto = { "montreal" },
	vancouver = {},
	montreal = { "toronto" },
}
local PALETTE = {
	red = { 220, 70, 62 }, crimson = { 204, 44, 72 }, orange = { 245, 142, 54 }, amber = { 255, 184, 64 }, gold = { 240, 204, 86 },
	lime = { 172, 222, 84 }, green = { 92, 190, 112 }, jade = { 62, 176, 132 }, teal = { 52, 184, 180 }, cyan = { 112, 212, 240 },
	blue = { 74, 142, 240 }, navy = { 70, 100, 190 }, indigo = { 108, 96, 226 }, violet = { 168, 108, 234 }, pink = { 240, 124, 172 },
	white = { 228, 232, 242 }, grey = { 156, 162, 176 }, brown = { 178, 126, 84 }, black = { 96, 100, 116 },
}
local FIELD = { { 20, 26, 44 }, { 44, 20, 30 }, { 16, 42, 38 }, { 46, 36, 18 }, { 30, 22, 54 }, { 236, 228, 210 }, { 24, 36, 60 }, { 52, 28, 20 } }
local SHAPES = { "shield", "diamond", "round", "hex", "banner", "star", "tower", "ring", "leaf", "cross" }
-- first names and family names by country (ordinary names; none is a canon person's)
local NAMES = {
	korea = {
		first = { "Dahye", "Seojun", "Minji", "Hyunwoo", "Jiwon", "Taeyang", "Soyeon", "Junho", "Yerin", "Dohun", "Gaeun", "Siwoo", "Hana", "Joonki", "Eunji", "Kyungmin", "Sora", "Wonjae", "Haneul", "Inho", "Yuna", "Mirae", "Daeun", "Chanwoo", "Bomi", "Hyejin", "Geonwoo", "Nari", "Jaemin", "Sihyun", "Yejun", "Dasol", "Kangmin", "Seulgi", "Hojun", "Ara", "Jisoo", "Minkyu", "Sejin", "Okhee" },
		last = { "Seo", "Jang", "Kwon", "Yoon", "Shin", "Ahn", "Jeon", "Hong", "Moon", "Yang", "Son", "Bae", "Jo", "Heo", "Noh", "Kwak", "Sim", "Won", "Byun", "Chun", "Ok", "Do", "Ra", "Ryu", "Eom", "Gong", "Yeo", "Hyun", "Myung", "Seok", "Ki", "Pyo", "Maeng", "Ji", "Cheon", "Yook" },
	},
	japan = {
		first = { "Aoi", "Ren", "Yui", "Haruto", "Mei", "Sota", "Hina", "Kaito", "Rin", "Yuto", "Saki", "Daisuke", "Emi", "Kenta", "Nanami", "Shun", "Ayaka", "Takumi", "Mio", "Riku", "Kazuha", "Tomoya" },
		last = { "Mori", "Fujita", "Ogawa", "Kondo", "Ishikawa", "Nakano", "Endo", "Aoki", "Sakai", "Kudo", "Hirano", "Tamura", "Kubo", "Noguchi", "Ueno", "Sasaki", "Yoshida", "Murata", "Taniguchi", "Okada" },
	},
	usa = {
		first = { "Dana", "Marcus", "Elena", "Theo", "Rosa", "Calvin", "Nadia", "Owen", "Lena", "Felix", "June", "Desmond", "Iris", "Wesley", "Carmen", "Rhys", "Tess", "Hugo", "Maya", "Jasper", "Selena", "Victor", "Paige", "Malik", "Nora", "Simon" },
		last = { "Okafor", "Brennan", "Castillo", "Whitaker", "Huang", "Delgado", "Pruitt", "Lindqvist", "Mercer", "Abara", "Novak", "Quinlan", "Reyes", "Holloway", "Dumont", "Kessler", "Vance", "Ortega", "Fairchild", "Byrne", "Tran", "Solis", "Grady", "Moreau" },
	},
	china = {
		first = { "Mei", "Jun", "Xiaoyu", "Hao", "Lan", "Yifan", "Rui", "Ning", "Bo", "Qing", "Shu", "Tao", "Ying", "Kai", "Xin", "Peng", "Yue", "Lei", "Fang", "Zhen" },
		last = { "Zhao", "Sun", "Zhou", "Wu", "Zheng", "Feng", "Chen", "Xu", "He", "Gao", "Lin", "Luo", "Tang", "Cao", "Deng", "Xie", "Yan", "Pan" },
	},
	india = {
		first = { "Arjun", "Meera", "Rohan", "Ananya", "Vikram", "Isha", "Kabir", "Tara", "Nikhil", "Sana", "Dev", "Lakshmi", "Aditya", "Neha", "Ravi", "Pooja", "Sameer", "Divya", "Kiran", "Anil" },
		last = { "Rao", "Desai", "Kulkarni", "Menon", "Joshi", "Pillai", "Shetty", "Banerjee", "Reddy", "Kapoor", "Chawla", "Patil", "Gupta", "Bose", "Mehta", "Sinha", "Naidu", "Thakur", "Varma", "Dutta" },
	},
}
-- how a kind of outfit lives: its hall, a line about its master, the classes its master leans
-- to, and how it tests people
local KINDS = {
	crew = {
		hq = { "A warehouse in {place} with a crystal scale by the door.", "A depot in {place} full of carts, ropes and lamps.", "Two floors over a loading bay in {place}." },
		master = { "who carried crates for years first", "who still counts every crystal twice" },
		classes = { "tanker", "fighter", "ranger" }, test = "interview",
	},
	workers = {
		hq = { "Its old workplace in {place}: the same building, with a raid board where the time clock used to be.", "A converted works canteen in {place}.", "The offices over a yard in {place} where most of its Hunters once clocked in." },
		master = { "who still wears the old work jacket", "who was a shift foreman before the Gates" },
		classes = { "tanker", "fighter", "fighter" }, test = "test",
	},
	club = {
		hq = { "A club room in {place} with trophies from before anyone awakened.", "A rented gym in {place}, mats on the floor and Gate maps on the walls." },
		master = { "who captained the club before it was a guild", "who still runs the morning drills" },
		classes = { "fighter", "ranger", "assassin" }, test = "test",
	},
	rescue = {
		hq = { "A former clinic in {place}, still with its emergency door.", "A station house in {place} with a red light over the door." },
		master = { "who was a paramedic before awakening", "who still takes night shifts on the ward" },
		classes = { "healer", "healer", "tanker" }, test = "interview",
	},
	agency = {
		hq = { "Two floors of an office block in {place}, one of them a studio.", "A glass-fronted office in {place} with the guild's raids on a screen in the window." },
		master = { "a former producer who reads a room like a Gate", "who signed half the guild personally" },
		classes = { "mage", "assassin", "ranger" }, test = "interview",
	},
	security = {
		hq = { "A grey tower in {place} with a lift that goes straight down to the strike teams' garage.", "A walled compound in {place} with a training hall of its own." },
		master = { "a former security chief", "who plans every raid like an operation" },
		classes = { "fighter", "tanker", "fighter" }, test = "test",
	},
	family = {
		hq = { "A house in {place} that is the guild hall, the family home and the canteen all at once.", "A shop front in {place} with the guild hall behind it." },
		master = { "who took the guild over from a parent", "who feeds everyone who walks in" },
		classes = { "tanker", "healer", "fighter" }, test = "interview",
	},
	veterans = {
		hq = { "An old drill hall in {place}, its floor worn smooth.", "A barracks block in {place} that the guild bought and repainted." },
		master = { "a retired officer who never really retired", "who keeps the guild on a drill schedule" },
		classes = { "fighter", "tanker", "ranger" }, test = "test",
	},
	scholars = {
		hq = { "A library annexe in {place} full of Gate readings going back years.", "A research building in {place} with a measurement lab in the basement." },
		master = { "who measured Gates for the Association first", "who has read every raid report the guild ever filed" },
		classes = { "mage", "mage", "healer" }, test = "interview",
	},
	watch = {
		hq = { "A ground-floor office in {place} with a lamp that stays on all night.", "A corner unit in {place} where the night patrols start and finish." },
		master = { "who started the night patrols alone", "who knows every alley in {place}" },
		classes = { "ranger", "assassin", "fighter" }, test = "interview",
	},
}
-- what it takes: the first theme is what it's known for, the second what it also does
local THEME_LINE = {
	strange = "the Gates that read wrong: mazes, floating halls, rooms that move",
	demons = "the dark Gates: demons, black iron and the halls under them",
	undead = "the crypt Gates: skeletons, ghouls and the cold halls they keep",
	frost = "the frozen Gates: ice caves, snowfields and what lives in them",
	fire = "the hot Gates: red sand, ash and volcanic halls",
	fliers = "the Gates with a sky in them: harpies, wyverns and drakes",
	water = "the flooded Gates: sunken halls, swamps and the serpents in them",
	insects = "the nest Gates: spiders, beetles and the tunnels they dig",
	mines = "the mine Gates: golems, dwarves and crystal seams",
	vermin = "the small Gates nobody else wants: goblin dens, kobold holes and rat warrens",
	orcs = "the brute Gates: orcs, trolls and now and then a giant",
	beasts = "the den Gates: wolves, boars and bigger things",
	elves = "the old-forest Gates: elves, treants and mushroom halls",
}
local THEME_SHORT = {
	strange = "the odd readings", demons = "demon halls", undead = "crypts", frost = "ice caves", fire = "fire Gates", fliers = "anything with wings",
	water = "flooded halls", insects = "nests", mines = "mines", vermin = "goblin dens", orcs = "orc camps", beasts = "beast dens", elves = "forest Gates",
}
local SIZE_LINE = {
	small = {
		"It is small, and it knows every street it works.",
		"It has never bought a licence above C-rank, and says it never will.",
		"Most of its Hunters still have day jobs.",
		"It is short of money every winter and still pays its porters first.",
		"It fits in one minibus, and it has never left anyone behind in a Gate.",
	},
	mid = {
		"It buys B-rank licences when it can afford them, and never leaves one half-cleared.",
		"It is big enough to bid at the Association and small enough that the master knows every name.",
		"Its strike teams train together every morning before the city wakes.",
	},
	major = {
		"It buys A-rank licences now, and it has the strike teams to raid them.",
		"Its strike teams are among the best in {country}, and its contracts pay on time.",
		"It is the guild the small ones in {city} measure themselves against.",
	},
	top = {
		"It buys the biggest licences in {country} and wins most of the auctions it enters.",
		"Its strike teams answer the Gates other guilds back away from.",
	},
}
local MOTTOS = {
	"Nobody left behind.", "In first, out last.", "Every Gate closes.", "We hold the line.", "Steady hands, clear halls.", "Light the dark ones.",
	"No Gate too small.", "The city sleeps; we don't.", "Carry the light.", "Ask once, answer always.", "Map it, clear it, close it.",
	"Shoulder to shoulder.", "Quick in, clean out.", "Earned, not given.", "Hold fast.", "From the ground up.", "Mind the step.",
	"Fear is a reading, not a reason.", "The work is the reward.", "Paid in full, every time.", "Bring everyone home.", "We read the Gate twice.",
	"Patience clears halls.", "Calm head, steady hands.", "First light, first in.", "Lift each other.", "Our street, our Gate.",
	"No hall unmapped.", "Strong roots, long reach.", "Wings over the break.", "Quiet work.", "The tide turns.", "Clean exits.",
	"Stand where it matters.", "Keep the lamps lit.", "Every porter counts.", "One more hall.", "We know the way back.",
	"Hard road, good company.", "The long watch.", "Sharp eyes, safe streets.", "Small Gates, steady work.", "Go together.",
	"Out of the dark, into the work.", "The map is never finished.", "Measure twice, raid once.", "Neighbours first.", "Ready at the bell.",
	"Hands that build, hands that hold.", "We were here first.", "Every hall a lesson.", "Nobody walks home alone.", "Plain work, done well.",
	"The road is ours.", "Not loud, just there.", "Keep the river kind.", "Tools down, guards up.", "We open the way.",
	"Mind the gap, close the Gate.", "Hold the bridge.", "Count the crew twice.", "From the shore, for the shore.", "Quiet feet.",
	"Rise with the tide.", "Small and sure.", "Good work keeps.", "The night shift never ends.", "Strong backs, warm hearts.",
	"Sweep the lanes.", "Here for the hard ones.", "Patience is a blade.", "Every lamp a promise.", "The harbour holds.",
	"Wind at our backs.", "Rooted, not rooted out.", "Bring a map, bring a friend.", "On time, every time.", "Clean steel.",
	"Light feet, sharp eyes.", "We stay till it's closed.", "The work is the way.", "One block at a time.", "The bell rings, we go.",
	"Always the long way home.", "A hall for every hand.", "Built to last.", "Ready, steady, through.", "We keep the light on.",
	"Our city, our watch.", "Deep water, steady hands.", "The mountain waits.", "Fast and fair.", "No shortcut through a Gate.",
	"Higher, and home again.", "Pull together.", "The garden grows back.", "The kettle's always on.", "First to the cordon.",
	"Keep the line moving.", "The coast is ours.", "Under every bridge, a watch.", "The forge never cools.",
}
-- (the rest of the Hunter world: Countries.luau's ordinary names)
local COUNTRY_NAMES = require(script.Parent:WaitForChild("Countries")).names()
local OFFICER_ROLES = { "vice master", "strike captain", "head Healer", "scout", "quartermaster" }
local STAT_OF = { fighter = "strength", tanker = "strength", mage = "intelligence", healer = "willpower", ranger = "agility", assassin = "agility" }

-- a hash of a string (the same everywhere: djb2, kept under 2^31)
local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
local function pick(list: { any }, seed: string): any
	return list[hash(seed) % #list + 1]
end
local function between(lo: number, hi: number, seed: string): number
	return lo + hash(seed) % (hi - lo + 1)
end
local function fill(text: string, t: { [string]: string }): string
	return (string.gsub(text, "{(%w+)}", function(k)
		return t[k] or ("{" .. k .. "}")
	end))
end

-- names and mottos already taken (the hand-written guilds', then each made one's as it's made)
local usedNames: { [string]: boolean } = {}
local usedMottos: { [string]: boolean } = {}
for _, g in LIST do
	usedNames[g.master.name] = true
	for _, o in g.officers do
		usedNames[o.name] = true
	end
	usedMottos[g.motto] = true
end
local function personName(country: string, seed: string): string
	local pool = NAMES[country] or COUNTRY_NAMES[country] or NAMES.korea
	for i = 0, 400 do
		local name = pick(pool.first, seed .. ":f" .. i) .. " " .. pick(pool.last, seed .. ":l" .. i)
		if not usedNames[name] then
			usedNames[name] = true
			return name
		end
	end
	return pick(pool.first, seed) .. " " .. pick(pool.last, seed .. "x")
end

local TIER_N = {
	small = { members = { 6, 60 }, rep = { 40, 78 }, wealth = { 6, 30 }, entry = 1, near = 0, officers = 0 },
	mid = { members = { 70, 260 }, rep = { 50, 82 }, wealth = { 30, 60 }, entry = 2, near = 1, officers = 1 },
	major = { members = { 280, 760 }, rep = { 58, 86 }, wealth = { 60, 84 }, entry = 3, near = 2, officers = 2 },
	top = { members = { 1100, 2400 }, rep = { 70, 90 }, wealth = { 90, 97 }, entry = 4, near = 0, officers = 2 },
}
local CLASSES = { "fighter", "tanker", "ranger", "healer", "mage", "assassin" }

local made = {}
for _, r in ROWS do
	local id = r.id
	local country = COUNTRY_OF[r.home]
	local n = TIER_N[r.tier]
	local kind = KINDS[r.kind] or KINDS.crew
	local place = pick(PLACES[r.home], id .. ":place")
	-- where it buys licences: its home and (by tier) the districts near it; a top guild works
	-- its whole country
	local districts = { r.home }
	if r.tier == "top" then
		local others = {}
		for d, c in COUNTRY_OF do
			if c == country and d ~= r.home and d ~= "jeju" then
				table.insert(others, d)
			end
		end
		table.sort(others)
		for _, d in others do
			table.insert(districts, d)
		end
	else
		for i = 1, n.near do
			local d = NEAR[r.home][i]
			if d and not table.find(districts, d) then
				table.insert(districts, d)
			end
		end
	end
	-- (Jeju's guilds are in Busan while the island is lost)
	if r.home == "jeju" and not table.find(districts, "busan") then
		table.insert(districts, "busan")
	end
	-- its master: an original name of the country; their rank by the guild's size
	local mClass = pick(kind.classes, id .. ":class")
	local mRank = 5
	if r.tier == "small" then
		local roll = hash(id .. ":rank") % 100
		mRank = 1
		if roll < 50 then
			mRank = 3
		elseif roll < 85 then
			mRank = 2
		end
	elseif r.tier == "mid" then
		local roll = hash(id .. ":rank") % 100
		mRank = 5
		if roll < 10 then
			mRank = 3
		elseif roll < 88 then
			mRank = 4
		end
	end
	local master = {
		name = personName(country, id .. ":master"),
		born = -between(26, 50, id .. ":born"),
		rank = mRank,
		class = mClass,
		role = fill(string.format("%s's guild master, %s", r.short, pick(kind.master, id .. ":mrole")), { place = place }),
	}
	local officers = {}
	local nOff = n.officers
	if r.tier == "small" then
		nOff = 0
		if hash(id .. ":off") % 100 < 40 then
			nOff = 1
		end
	end
	for i = 1, nOff do
		local oClass = pick(CLASSES, id .. ":oclass" .. i)
		local role = OFFICER_ROLES[(hash(id .. ":orole") + i) % #OFFICER_ROLES + 1]
		if oClass == "healer" then
			role = "head Healer"
		elseif role == "head Healer" then
			role = "scout"
		end
		-- (the first officer is the master's rank, the next one under; a small guild's are one under)
		local drop = 0
		if i > 1 then
			drop += 1
		end
		if r.tier == "small" then
			drop += 1
		end
		local officerRank = math.clamp(mRank - drop, 1, 5)
		table.insert(officers, {
			name = personName(country, id .. ":officer" .. i),
			born = -between(18, 34, id .. ":oborn" .. i),
			rank = officerRank,
			class = oClass,
			role = string.format("%s's %s", r.short, role),
		})
	end
	-- its words
	local base = hash(id .. ":motto")
	local motto = MOTTOS[base % #MOTTOS + 1]
	for i = 1, #MOTTOS do
		if not usedMottos[motto] then
			break
		end
		motto = MOTTOS[(base + i) % #MOTTOS + 1]
	end
	usedMottos[motto] = true
	local words = { country = COUNTRY_NAME[country] or country, city = CITY_OF[r.home], place = place, short = r.short }
	local history = string.format("%s began as %s, in Gate Year %d. It takes %s. It has a name for %s too. %s", r.short, r.origin, r.year, THEME_LINE[r.spec[1]], THEME_SHORT[r.spec[2]], fill(pick(SIZE_LINE[r.tier], id .. ":size"), words))
	if r.s == 1 then
		history ..= " It keeps an S-rank Hunter on its books, which very few guilds in the world can say."
	elseif r.s and r.s > 1 then
		history ..= string.format(" It keeps %d S-rank Hunters on its books, which very few guilds in the world can say.", r.s)
	end
	local hq = fill(pick(kind.hq, id .. ":hq"), words)
	if r.home == "jeju" then
		history ..= " Since the island fell it has worked out of Busan, and it bids on every raid on Jeju."
		hq = (string.gsub(hq, "%.$", ", in exile from Jeju while the island is lost."))
	end
	-- what it takes to get in
	local entry: { [string]: any } = { rank = n.entry, test = kind.test }
	if r.tier == "top" then
		entry.stats = { [STAT_OF[mClass] or "strength"] = between(80, 100, id .. ":stat") }
	elseif r.tier == "major" then
		entry.stats = { [STAT_OF[mClass] or "strength"] = between(45, 70, id .. ":stat") }
	end
	local short = r.short
	local plain = string.find(short, "Crew$") or string.find(short, "Watch$") or string.find(short, "[Ww]orks$") or string.find(short, "Guard$")
	local fullName = "the " .. short .. " Guild"
	if plain then
		fullName = "the " .. short
	end
	local c = PALETTE[r.color] or PALETTE.grey
	table.insert(made, {
		id = id,
		name = r.name or fullName,
		short = short,
		tier = r.tier,
		country = country,
		home = r.home,
		districts = districts,
		founded = r.year,
		members = between(n.members[1], n.members[2], id .. ":members"),
		rep = between(n.rep[1], n.rep[2], id .. ":rep"),
		wealth = between(n.wealth[1], n.wealth[2], id .. ":wealth"),
		sRanks = r.s,
		specialty = { r.spec[1], r.spec[2] },
		color = { c[1], c[2], c[3] },
		color2 = pick(FIELD, id .. ":field"),
		crest = { shape = pick(SHAPES, id .. ":shape"), mark = string.upper(string.sub(short, 1, 1)) },
		hq = hq,
		motto = motto,
		history = history,
		master = master,
		officers = officers,
		entry = entry,
		rivals = {},
		generated = true,
	})
end

-- rivals: guilds of the same city and (nearly) the same size pair off in the order they're listed
local TIER_ORDER = { small = 1, mid = 2, major = 3, top = 4 }
for i, g in made do
	if #g.rivals == 0 then
		for j = i + 1, #made do
			local o = made[j]
			if o.home == g.home and #o.rivals == 0 and math.abs(TIER_ORDER[o.tier] - TIER_ORDER[g.tier]) <= 1 then
				g.rivals = { o.id }
				o.rivals = { g.id }
				break
			end
		end
	end
end
-- (the odd one out in a city takes a hand-written guild of about its size there)
for _, g in made do
	if #g.rivals == 0 then
		for _, o in LIST do
			if o.home == g.home and math.abs(TIER_ORDER[o.tier] - TIER_ORDER[g.tier]) <= 1 then
				g.rivals = { o.id }
				break
			end
		end
	end
end

for _, g in made do
	table.insert(LIST, g)
end

-- THE REST OF EACH GUILD'S PEOPLE (g.people): with its master and officers, six to twelve named
-- Hunters a guild, the same ones in every life. The first are its strike team, the last its
-- newest recruit; their classes go round, so a team has a Tanker and a Healer in it.
local PEOPLE_N = { small = { 6, 7 }, mid = { 7, 9 }, major = { 9, 11 }, top = { 10, 12 } }
local MEMBER_ROLES = { "scout", "porter", "crystal cutter", "line fighter", "watch keeper", "mapper", "gear keeper" }
for _, g in LIST do
	local span = PEOPLE_N[g.tier] or PEOPLE_N.small
	local n = between(span[1], span[2], g.id .. ":people") - 1 - #g.officers
	local low = math.max(1, ((g.entry and g.entry.rank) or 1) - (if g.tier == "top" then 1 else 0))
	local high = math.max(low, (g.master.rank or 1) - 1)
	local strike = if g.tier == "small" then 1 elseif g.tier == "mid" then 2 else 3
	local turn = hash(g.id .. ":classes")
	g.city = CITY_OF[g.home]
	g.people = {}
	for i = 1, n do
		local part = if i <= strike then "strike" elseif i == n then "recruit" else "member"
		table.insert(g.people, {
			name = personName(g.country, g.id .. ":member" .. i),
			born = -(if part == "recruit" then between(17, 21, g.id .. ":mborn" .. i) else between(20, 41, g.id .. ":mborn" .. i)),
			rank = if part == "strike" then high elseif part == "recruit" then low else math.clamp(high - 1 - (i - strike) // 3, low, high),
			class = CLASSES[(turn + i) % #CLASSES + 1],
			part = part,
			role = if part == "strike" then "strike team" elseif part == "recruit" then "newest recruit" else MEMBER_ROLES[(turn + i) % #MEMBER_ROLES + 1],
		})
	end
end

return LIST
