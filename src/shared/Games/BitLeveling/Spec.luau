--[[
	BITLEVELING: a life in the world of Solo Leveling (non-commercial fan game).

	Canon reference: the original Solo Leveling webtoon/manhwa (Chugong, DUBU / Redice
	Studio, h-goon), main story and side story. The anime (A-1 Pictures), the game Solo
	Leveling: Arise and the sequel Ragnarok are NOT used as canon. The research notes this
	content was written from are in docs/BITLEVELING_CANON.md, with a confidence label on every
	fact and a list of popular claims that are NOT canon (colour-coded Gate ranks, a fixed
	seven-day break timer, calendar years...).

	Every piece of content here is one of two things, and the docs say which:
		CANON                  established by the manhwa (Gate ranks, Red Gates, the Jeju
		                       break, the Hunters Association, the National Level Hunters...)
		ORIGINAL GAME CONTENT  this game's own, written to fit the canon without contradicting
		                       it (the player's life, the odds, the incidents in your city,
		                       every number the manhwa never gives)

	The player is never Sung Jinwoo, never the Shadow Monarch's vessel, never chosen. The
	System is his; nobody else has one. Canon characters appear only where they canonically
	would, and mostly the way ordinary people meet them: on the news.

	THE CALENDAR: canon gives no calendar year for anything. Years here count from the first
	Gates ("Gate Year 0"). The story begins about ten years after (Gate Year 10, canon); the
	relative years of the big public events follow the canon brief, approximate where canon is.
]]

local Skills = require(script.Parent:WaitForChild("Skills"))
-- the Hunter's Chapters' own Gates (Events/Chapter_*.luau; server/HunterLive/Dungeon reads them)
local StoryDungeons = require(script.Parent:WaitForChild("StoryDungeons"))

-- ── family names (the Family Name spin; server/Surnames.luau) and the HOUSES behind them
-- (Houses.luau: six tiers, hundreds of names; every name above Common is a house with its own
-- crest, words, history, perk and stories). A rolled name goes on every new life. Rolls are
-- earned by playing, never sold. No house is a canon character's family. ──
local Houses = require(script.Parent:WaitForChild("Houses"))
for id, def in Houses.traits do
	if Skills.traits[id] == nil then
		Skills.traits[id] = def
		table.insert(Skills.traits.order, id)
	end
end
-- (the Hunter's Journey) every relic a quest gives is a trait (JourneyQuests.luau)
for id, def in require(script.Parent:WaitForChild("JourneyQuests")).traits do
	if Skills.traits[id] == nil then
		Skills.traits[id] = def
		table.insert(Skills.traits.order, id)
	end
end
-- the small perks an everyday chain ends in (a club's trophy, a marathon...: Activities_Perks.luau)
do
	local Perks = require(script.Parent:WaitForChild("Activities_Perks"))
	for _, id in Perks.order do
		if Skills.traits[id] == nil then
			Skills.traits[id] = Perks.traits[id]
			table.insert(Skills.traits.order, id)
		end
	end
end
local SURNAMES = Houses.surnames
-- (v0.19) bonds with everyone you meet, and a party of NPCs (Interactions.luau, Engine/Party)
local Interactions = require(script.Parent:WaitForChild("Interactions"))
-- the game's named NPCs (Roster.luau), when the game has one: an empty list until then
local Roster = (function(): { any }
	local m = script.Parent:FindFirstChild("Roster")
	return if m then require(m :: any) else {}
end)()

local function gateYear(y: number): string
	if y < 0 then
		return "Gate Year " .. tostring(y)
	end
	return "Gate Year " .. tostring(y)
end

-- the everyday places (Places.luau): a street, an alley, a room, an office... each standing in for
-- the stock sets made for the City pack, which a BitLeveling session never builds
local EverydayPlaces = require(script.Parent:WaitForChild("Places"))

local spec = {
	id = "BitLeveling",
	-- a fan work: the Robux store stays off (Config.store.sellInFanPacks)
	fanWork = true,

	meta = {
		title = "BitLeveling",
		tagline = "The Gates opened. The world changed. This is one life in it.",
		about = "Be born before the Gates or under them. Grow up, maybe awaken, maybe not. Raid, work, run, hide, rebuild. The world has its own story, and you are not its hero. You are someone who was there.",
		currency = "million won",
		lanternName = "Hunter Record",
		ledgerName = "The Association Archive",
		glowName = "Mana",
		premiumName = "Crystals",
		districtWord = "City",
		actionsPerYear = 4,
		socialPerYear = 3,
		adultAge = 18,
		birthHint = "Where you're born, and when, is up to the dice. Whether you ever awaken is up to the world.",
		releaseVerb = "File it",
		releaseToast = "The record goes into the Association Archive.",
		dailyTitle = "Daily reward",
		arrivalName = "city",
		emptyLedger = "Every life that ends is filed here, Hunter or not. Yours is still going.",
		maxLogEntries = 400,
		-- the fan-work line under the menu and in Settings (the kit's own names the City pack)
		fanNote = "A non-commercial fan game set in the world of the Solo Leveling manhwa. Not affiliated with its creators.",
	},

	-- Gate Year 0 = the first Gates (canon: about ten years before the story begins)
	calendar = {
		startYear = -14,
		startJitter = 2,
		rollEra = true,
		label = gateYear,
		eras = {

			{
				id = "first_gen",
				name = "The First Generation",
				years = "Born 11 years before the first Gates",
				-- (eleven when they open, so the Association is there to read you, and license you, at twelve)
				year = -11,
				jitter = 0,
				weight = 4,
				desc = "The same generation as the story's own Hunters. You're eleven when the Gates come, a young adult when the world's story begins, and you live through all of it.",
				has = { "The Gates when you're eleven", "Awakening while it's new", "The whole canon story as an adult" },
				opening = { "The world is ordinary, for now.", "In eleven years the sky will open.", "You are born." },
			},
			{
				id = "gate_year",
				name = "The Year of the Gates",
				years = "Born the year the first Gates opened",
				year = 0,
				jitter = 0,
				weight = 2,
				desc = "You arrive in the same year as the Gates. Your parents remember the world before; you never will. You grow up with the Hunter world and are a child when the story's years begin.",
				has = { "Born the year the sky opened", "A childhood as the world changes", "The story's years as a child" },
				opening = { "This year, the sky opened.", "Nobody knows what comes next.", "You are born." },
			},
			{
				id = "under",
				name = "Born under the Gates",
				years = "Born 10 years after the first Gates",
				year = 10,
				jitter = 0,
				weight = 2,
				desc = "Gates are something that has always been. Hunters are on the news every night. You're a baby when the world's story begins, and you grow up in whatever it leaves behind.",
				has = { "A childhood with Gates in it", "The Hunter world as normal life", "The story's years as a baby" },
				opening = { "The Gates have been open for ten years.", "Hunters are on the news every night.", "You are born." },
			},

		},
	},

	-- THE STATS: Health and MP, and five more (the System's stat window is Jinwoo's alone)
	stats = {
		health = { id = "vitality", name = "Vitality", short = "VIT", color = { 214, 96, 88 }, desc = "Your body. At zero, you die. Awakening makes a body much harder to break: the higher your rank, the more it holds." },
		fight = { id = "strength", name = "Strength", short = "STR", color = { 232, 142, 70 }, desc = "How hard you hit. Your power in every fight, and how far a Hunter's mana takes it." },
		speed = { id = "agility", name = "Agility", short = "AGI", color = { 96, 206, 196 }, desc = "How fast you move: the exchanges you can afford to lose in a fight, and who strikes first." },
		work = { id = "intelligence", name = "Intelligence", short = "INT", color = { 120, 170, 226 }, desc = "Study, skill and work. For a Mage, how well mana answers." },
		charm = { id = "charisma", name = "Charisma", short = "CHA", color = { 226, 126, 178 }, desc = "How people take to you. Raid parties follow a voice they trust." },
		luck = { id = "luck", name = "Luck", short = "LCK", color = { 136, 204, 110 }, desc = "Dealt at birth, hard to change. Tilts every exchange a little your way, and leans an awakening a little higher.", birth = { 1, 22 } },
		-- MANA (id "willpower": the stat every card that trained the mind still trains). There is no
		-- Willpower and no Composure in this game: a Hunter has Health and MP (Mana.luau).
		will = { id = "willpower", name = "MP", short = "MP", color = { 96, 150, 255 }, desc = "Raises your maximum MP and helps resist pressure from stronger hunters." },
		mood = { name = "Composure" },
	},

	-- the four ways a fight goes, in plain words (fights are fought in the world: nobody picks one
	-- off a list, and nothing here is a coin; `plain` words the stat perks that way too)
	fighting = {
		plain = true,
		fight = { name = "Hit hard" },
		speed = { name = "Move fast" },
		work = { name = "Think fast" },
		charm = { name = "Talk" },
	},

	world = {
		sides = {
			{ id = "central", name = "Central", short = "Central", desc = "Near the guild towers and the Association branch. Patrols, sirens that come fast, and rent that hurts.", costMult = 1.8, payMult = 1.2, danger = 0.6, hazardChance = 0.1, evictOnDebt = true, evictGrace = 1, color = { 180, 210, 255 } },
			{ id = "outer", name = "Outer Districts", short = "Outer", desc = "Old apartment blocks, factories and night markets. Cheaper, louder, and further from help.", costMult = 0.7, payMult = 0.95, danger = 1, hazardChance = 0.24, wear = 1, color = { 160, 150, 170 } },
		},
		-- every city: its country (who answers its Gates), where Gates open there, and how
		-- many Hunters it has. placeNames are real streets; incidents there are this game's own.
		districts = {
			{
				id = "seoul_gangnam", name = "Seoul · Gangnam", city = "Seoul", country = "korea", short = "Glass towers and big guild offices.", newsTone = "loud",
				desc = "Glass towers, guild headquarters and the most expensive Gate insurance in the country.",
				wealth = 1.5, danger = 0.8, cost = 34, charterCost = 900, charterShare = 0.4, population = 1.2, hunters = 1.4, gates = 1,
				places = { street = 4, plaza = 2, station = 3, parking = 2, construction = 1, park = 1, riverside = 1 },
				placeNames = {
					street = { "Teheran-ro", "the crossing outside Gangnam Station", "Seolleung-ro", "a side street off Apgujeong-ro" },
					plaza = { "the plaza in front of COEX", "a shopping-center forecourt in Samseong" },
					station = { "Gangnam Station's underground mall", "Seolleung Station", "Samseong Station's exit 5" },
					parking = { "a parking garage under an office tower", "a hotel car park in Yeoksam" },
					construction = { "a tower site in Samseong" },
					park = { "Seonjeongneung's grounds" },
					riverside = { "the Han River bank at Jamwon" },
				},
			},
			{
				id = "seoul_mapo", name = "Seoul · Mapo", city = "Seoul", country = "korea", short = "Music, food and narrow alleys.", newsTone = "calm",
				desc = "Universities, live music, street food, and Gates in alleys too narrow for an Association truck.",
				wealth = 1.1, danger = 1, cost = 24, charterCost = 600, charterShare = 0.3, population = 1.1, hunters = 1.1, gates = 1,
				places = { street = 4, residential = 3, station = 2, park = 1, riverside = 2, parking = 1 },
				placeNames = {
					street = { "Hongdae's main street", "a lane behind Hapjeong", "Yeonnam-dong's cafe street" },
					residential = { "an apartment complex in Mangwon", "the villas behind Sinchon" },
					station = { "Hongik University Station", "Hapjeong Station's transfer hall" },
					park = { "the Gyeongui Line Forest Park" },
					riverside = { "Mangwon Hangang Park", "the riverbank under Seogang Bridge" },
					parking = { "a market car park in Mangwon" },
				},
			},
			{
				id = "seoul_guro", name = "Seoul · Guro", city = "Seoul", country = "korea", short = "Cheap rooms and lots of new Hunters.", newsTone = "worried",
				desc = "Factories turned tech parks, cheap rooms, and a lot of low-rank Hunters who live close to the work.",
				wealth = 0.85, danger = 1.2, cost = 16, charterCost = 420, charterShare = 0.25, population = 1, hunters = 0.9, gates = 1.1,
				places = { industrial = 4, residential = 3, street = 2, station = 1, construction = 2, parking = 1 },
				placeNames = {
					industrial = { "the Guro Digital Complex", "a warehouse yard in Gasan", "a printing plant in Guro-dong" },
					residential = { "an old apartment block in Garibong", "a row of rooftop rooms in Guro-dong" },
					street = { "the market street by Guro Station" },
					station = { "Guro Station" },
					construction = { "a redevelopment site in Garibong" },
					parking = { "a delivery depot lot" },
				},
			},
			{
				id = "incheon", name = "Incheon", city = "Incheon", country = "korea", short = "The airport and the big port.", newsTone = "calm",
				desc = "The airport, the port and the container yards. Gates here have opened inside customs.",
				wealth = 1, danger = 1.1, cost = 18, charterCost = 480, charterShare = 0.25, population = 0.9, hunters = 0.8, gates = 1,
				places = { industrial = 3, coast = 2, street = 2, residential = 2, parking = 2 },
				placeNames = {
					industrial = { "the container terminal at Incheon port", "a cold-storage yard in Namdong" },
					coast = { "the mudflats past Songdo" },
					street = { "Chinatown's main gate street", "a shopping street in Bupyeong" },
					residential = { "a new-build complex in Songdo" },
					parking = { "a long-stay car park near the airport" },
				},
			},
			{
				id = "busan", name = "Busan", city = "Busan", country = "korea", short = "Beaches, fish markets and hills.", newsTone = "proud",
				desc = "The port city in the south-east. Beaches, fish markets, hills of houses, and its own guilds.",
				wealth = 1, danger = 1, cost = 18, charterCost = 480, charterShare = 0.28, population = 1, hunters = 0.85, gates = 1,
				places = { street = 3, coast = 2, residential = 3, industrial = 2, mountain = 1 },
				placeNames = {
					street = { "Seomyeon's crossroads", "the market lanes at Jagalchi" },
					coast = { "Haeundae beach", "the breakwater at Gwangalli" },
					residential = { "the hillside houses of Gamcheon" },
					industrial = { "the shipyards at Yeongdo" },
					mountain = { "a trail on Geumjeongsan" },
				},
			},
			{
				id = "gwangju", name = "Gwangju (Honam)", city = "Gwangju", country = "korea", short = "The big city of the south-west.", newsTone = "proud",
				desc = "The south-west's big city. Honam's Hunters answer to the Fame Guild as much as the Association.",
				wealth = 0.95, danger = 1, cost = 15, charterCost = 400, charterShare = 0.25, population = 0.8, hunters = 0.9, gates = 1,
				places = { street = 2, residential = 3, farmland = 2, mountain = 2, industrial = 1 },
				placeNames = {
					street = { "Geumnam-ro", "the arcade at Chungjang-ro" },
					residential = { "an apartment block in Sangmu" },
					farmland = { "rice fields outside the city" },
					mountain = { "the slopes of Mudeungsan" },
					industrial = { "an auto parts plant in Hanam" },
				},
			},
			{
				id = "daegu", name = "Daegu", city = "Daegu", country = "korea", short = "Hot summers and Gates in the hills.", newsTone = "calm",
				desc = "Inland, hot in summer, surrounded by hills. Gates in the mountains are found late.",
				wealth = 0.95, danger = 1.05, cost = 15, charterCost = 400, charterShare = 0.25, population = 0.85, hunters = 0.8, gates = 1.05,
				places = { street = 2, residential = 3, mountain = 3, industrial = 2 },
				placeNames = {
					street = { "Dongseong-ro's shopping street", "the herbal medicine market" },
					residential = { "an apartment estate in Suseong" },
					mountain = { "a trail on Palgongsan", "the forest behind Apsan" },
					industrial = { "a textile works in Seo-gu" },
				},
			},
			{
				id = "jeju", name = "Jeju Island", city = "Jeju", country = "korea", short = "The volcano island.", newsTone = "worried",
				desc = "The island. Volcanic stone, tangerine farms and tourists. In canon, an S-rank Gate here broke about four years before the story began, and the island was abandoned.",
				wealth = 1, danger = 1, cost = 16, charterCost = 420, charterShare = 0.25, population = 0.6, hunters = 0.6, gates = 0.9, canLose = true,
				places = { coast = 3, farmland = 2, mountain = 2, street = 1 },
				placeNames = {
					coast = { "the black-sand beach at Samyang", "the cliffs at Jusangjeolli" },
					farmland = { "a tangerine farm near Seogwipo" },
					mountain = { "the lower trails of Hallasan" },
					street = { "Jeju City's old market" },
				},
			},
			{
				id = "tokyo", name = "Tokyo", city = "Tokyo", country = "japan", short = "Japan's giant capital.", newsTone = "official",
				desc = "Japan's capital, and in canon the city an S-rank Dungeon Break nearly ended.",
				wealth = 1.3, danger = 1, cost = 28, charterCost = 800, charterShare = 0.35, population = 1.3, hunters = 1, gates = 1,
				places = { street = 4, station = 3, plaza = 2, residential = 2, riverside = 1 },
				placeNames = {
					street = { "a street behind Shinjuku Station", "Shibuya's scramble crossing", "a back lane in Shimokitazawa" },
					station = { "Shinjuku Station's west exit", "Ikebukuro Station" },
					plaza = { "the plaza under the Tocho towers" },
					residential = { "a danchi estate in Nerima" },
					riverside = { "the Sumida riverbank" },
				},
			},
			{
				id = "us_west", name = "California Coast", city = "Los Angeles", country = "usa", short = "Beaches and freeways.", newsTone = "loud",
				desc = "The US West Coast, where canon's first S-rank Gate opened about eight years before the story.",
				wealth = 1.3, danger = 1, cost = 30, charterCost = 850, charterShare = 0.35, population = 1, hunters = 1.2, gates = 1,
				places = { street = 3, parking = 3, coast = 2, residential = 2, industrial = 2 },
				placeNames = {
					street = { "a boulevard downtown", "a strip-mall street in the Valley" },
					parking = { "a stadium parking lot", "a mall lot off the freeway" },
					coast = { "the beach at Santa Monica" },
					residential = { "a suburb in the hills" },
					industrial = { "a rail yard by the river" },
				},
			},
			{
				id = "new_york", name = "New York", city = "New York", country = "usa", short = "Skyscrapers and subway tunnels.", newsTone = "loud",
				desc = "Skyscrapers, subway tunnels and guilds with more money than some countries.",
				wealth = 1.5, danger = 0.9, cost = 34, charterCost = 950, charterShare = 0.4, population = 1.4, hunters = 1.3, gates = 1,
				places = { street = 4, station = 3, plaza = 2, park = 2, riverside = 1 },
				placeNames = {
					street = { "an avenue in Midtown", "a block in Brooklyn" },
					station = { "a subway platform under Union Square" },
					plaza = { "a plaza in the Financial District" },
					park = { "a meadow in Central Park" },
					riverside = { "the Hudson riverfront" },
				},
			},
			{
				id = "beijing", name = "Beijing", city = "Beijing", country = "china", short = "China's capital. The state moves fast.", newsTone = "official",
				desc = "China's capital. Its Hunters answer to the state, and the state answers fast.",
				wealth = 1.1, danger = 0.95, cost = 20, charterCost = 600, charterShare = 0.3, population = 1.3, hunters = 1.1, gates = 1,
				places = { street = 3, plaza = 2, residential = 3, industrial = 2, park = 1 },
				placeNames = {
					street = { "a hutong lane near Gulou", "Wangfujing's shopping street" },
					plaza = { "a square outside a shopping center in Chaoyang" },
					residential = { "a high-rise estate in Haidian" },
					industrial = { "a factory zone in Daxing" },
					park = { "a lake in Chaoyang Park" },
				},
			},
			{
				id = "mumbai", name = "Mumbai", city = "Mumbai", country = "india", short = "The most crowded city of all.", newsTone = "worried",
				desc = "The most crowded city on the list. A Gate here is never far from people.",
				wealth = 0.9, danger = 1.15, cost = 14, charterCost = 380, charterShare = 0.25, population = 1.5, hunters = 0.85, gates = 1.05,
				places = { street = 4, station = 3, residential = 3, coast = 1, industrial = 1 },
				placeNames = {
					street = { "a market street in Dadar", "a lane off Colaba Causeway" },
					station = { "a suburban rail platform at Andheri" },
					residential = { "a chawl block in Lower Parel" },
					coast = { "Juhu beach" },
					industrial = { "the docks at Mazagaon" },
				},
			},
			-- ── the rest of the Hunter world: cities a life can be born in (the creator's
			-- WHERE step). `birthWeight` keeps a rolled birth mostly Korean; `newsTone` is how
			-- the local news sounds (Countries.tones); `short` is the WHERE card's line.
			{
				id = "osaka", name = "Osaka", city = "Osaka", country = "japan", short = "Canals, neon signs and street food.", newsTone = "loud",
				desc = "Japan's kitchen: canals, neon, street food, and a merchant city that haggles with its guilds.",
				wealth = 1.15, danger = 1, cost = 22, charterCost = 650, charterShare = 0.3, population = 1.1, birthWeight = 0.1, hunters = 0.9, gates = 1,
				places = { street = 4, station = 2, riverside = 2, industrial = 1, plaza = 1 },
				placeNames = {
					street = { "the covered arcade at Shinsaibashi", "a food street in Dotonbori" },
					station = { "Umeda Station's underground maze", "Tennoji Station" },
					riverside = { "the canal walk at Dotonbori", "the riverbank under Tenma Bridge" },
					industrial = { "the steel yards on the bay" },
					plaza = { "the lawn at Namba Parks" },
				},
			},
			{
				id = "sapporo", name = "Sapporo", city = "Sapporo", country = "japan", short = "Snow festivals and ski slopes.", newsTone = "calm",
				desc = "Hokkaido's city of snow festivals and ski slopes. In winter, Gates here freeze over.",
				wealth = 1, danger = 0.95, cost = 16, charterCost = 450, charterShare = 0.25, population = 0.7, birthWeight = 0.1, hunters = 0.7, gates = 0.95,
				places = { street = 2, park = 2, mountain = 3, residential = 2, farmland = 1 },
				placeNames = {
					street = { "Tanukikoji's covered arcade", "the ramen alley in Susukino" },
					park = { "Odori Park, under the TV tower" },
					mountain = { "the ski slopes on Mount Moiwa", "a forest road toward Jozankei" },
					residential = { "a snowy housing estate in Kita-ku" },
					farmland = { "the potato fields outside the city" },
				},
			},
			{
				id = "fukuoka", name = "Fukuoka", city = "Fukuoka", country = "japan", short = "Food stalls by the river, close to Korea.", newsTone = "calm",
				desc = "A friendly port on Japan's west coast, an hour's flight from Busan. Food stalls line the river every night.",
				wealth = 1.05, danger = 1, cost = 18, charterCost = 500, charterShare = 0.27, population = 0.8, birthWeight = 0.1, hunters = 0.75, gates = 1,
				places = { street = 3, coast = 2, riverside = 2, station = 2, residential = 1 },
				placeNames = {
					street = { "the shopping street at Tenjin", "a lane of food stalls in Nakasu" },
					coast = { "the beach at Momochi" },
					riverside = { "the Naka River at night" },
					station = { "Hakata Station's concourse" },
					residential = { "an apartment block in Sawara" },
				},
			},
			{
				id = "shanghai", name = "Shanghai", city = "Shanghai", country = "china", short = "Towers, river lights and a giant port.", newsTone = "official",
				desc = "China's biggest city: towers on one bank, old stone houses on the other, and the busiest port on earth.",
				wealth = 1.35, danger = 0.95, cost = 28, charterCost = 820, charterShare = 0.35, population = 1.4, birthWeight = 0.1, hunters = 1.1, gates = 1,
				places = { street = 3, plaza = 2, riverside = 2, industrial = 2, station = 2 },
				placeNames = {
					street = { "Nanjing Road's shopping street", "a plane-tree lane in the old French Concession" },
					plaza = { "the plaza under the Lujiazui towers" },
					riverside = { "the Bund, along the Huangpu" },
					industrial = { "the container port at Yangshan" },
					station = { "People's Square metro station" },
				},
			},
			{
				id = "guangzhou", name = "Guangzhou", city = "Guangzhou", country = "china", short = "Markets, river boats and warm rain.", newsTone = "loud",
				desc = "The southern trade city. Markets, dim sum, river boats, and Gates that open in the damp heat.",
				wealth = 1.1, danger = 1.05, cost = 20, charterCost = 560, charterShare = 0.28, population = 1.1, birthWeight = 0.1, hunters = 0.9, gates = 1.05,
				places = { street = 3, industrial = 3, riverside = 2, residential = 2 },
				placeNames = {
					street = { "the market lanes at Shangxiajiu", "a wholesale street near the old station" },
					industrial = { "a factory district in Panyu", "an electronics market's warehouse" },
					riverside = { "the Pearl River promenade" },
					residential = { "a tower estate in Tianhe" },
				},
			},
			{
				id = "chengdu", name = "Chengdu", city = "Chengdu", country = "china", short = "Tea houses, pandas and mountains.", newsTone = "calm",
				desc = "A slow, green city of tea houses and spicy food, with mountains to the west where Gates hide.",
				wealth = 1, danger = 1, cost = 16, charterCost = 450, charterShare = 0.25, population = 1, birthWeight = 0.1, hunters = 0.85, gates = 1.05,
				places = { street = 2, park = 2, residential = 2, mountain = 3 },
				placeNames = {
					street = { "Jinli's old street", "a lane of tea houses in Kuanzhai" },
					park = { "the tea garden in People's Park" },
					residential = { "a high-rise estate in Gaoxin" },
					mountain = { "the forest trails on Qingcheng Mountain", "a bamboo valley toward the panda reserve" },
				},
			},
			{
				id = "chicago", name = "Chicago", city = "Chicago", country = "usa", short = "Lake winds and trains on stilts.", newsTone = "loud",
				desc = "The windy city on the lake. Trains on stilts, big shoulders, and guilds that own whole blocks.",
				wealth = 1.2, danger = 1, cost = 26, charterCost = 760, charterShare = 0.32, population = 1.1, birthWeight = 0.1, hunters = 1, gates = 1,
				places = { street = 3, station = 2, industrial = 2, riverside = 2, park = 1 },
				placeNames = {
					street = { "Michigan Avenue", "a block in Pilsen" },
					station = { "an elevated platform on the Loop" },
					industrial = { "the old stockyards on the South Side", "a rail yard by the canal" },
					riverside = { "the riverwalk downtown" },
					park = { "the lakefront in Lincoln Park" },
				},
			},
			{
				id = "houston", name = "Houston", city = "Houston", country = "usa", short = "Highways, heat and the space center.", newsTone = "proud",
				desc = "A sprawling Texas city of highways, oil towers and the space center. Gates open in parking lots the size of towns.",
				wealth = 1.15, danger = 1.05, cost = 20, charterCost = 600, charterShare = 0.3, population = 1, birthWeight = 0.1, hunters = 1, gates = 1.05,
				places = { parking = 3, industrial = 3, street = 2, residential = 2, coast = 1 },
				placeNames = {
					parking = { "the lot outside a rodeo arena", "a mall lot off the beltway" },
					industrial = { "the refineries along the ship channel" },
					street = { "a street in Montrose" },
					residential = { "a suburb on the west side" },
					coast = { "the bay at Galveston" },
				},
			},
			{
				id = "delhi", name = "Delhi", city = "Delhi", country = "india", short = "Old forts and very busy roads.", newsTone = "official",
				desc = "India's capital: old forts, wide avenues, and the busiest roads you have ever seen.",
				wealth = 1, danger = 1.1, cost = 15, charterCost = 420, charterShare = 0.27, population = 1.4, birthWeight = 0.1, hunters = 0.95, gates = 1.05,
				places = { street = 4, plaza = 2, residential = 3, station = 2, park = 1 },
				placeNames = {
					street = { "the lanes of Chandni Chowk", "a market street in Lajpat Nagar" },
					plaza = { "the open ground near India Gate" },
					residential = { "a housing colony in Dwarka" },
					station = { "New Delhi Railway Station" },
					park = { "Lodhi Garden" },
				},
			},
			{
				id = "bengaluru", name = "Bengaluru", city = "Bengaluru", country = "india", short = "Gardens, lakes and tech parks.", newsTone = "calm",
				desc = "The garden city and India's tech hub. Lakes, parks, start-ups and traffic jams.",
				wealth = 1.05, danger = 1, cost = 15, charterCost = 430, charterShare = 0.26, population = 1.1, birthWeight = 0.1, hunters = 0.85, gates = 1,
				places = { street = 3, industrial = 2, park = 3, residential = 2 },
				placeNames = {
					street = { "MG Road", "a food street in VV Puram" },
					industrial = { "a tech park in Whitefield" },
					park = { "Cubbon Park", "the botanical garden at Lalbagh" },
					residential = { "an apartment block in Koramangala" },
				},
			},
			{
				id = "london", name = "London", city = "London", country = "uk", short = "Red buses and the Underground.", newsTone = "loud",
				desc = "A huge old city on the Thames. Red buses, the Underground, and guilds older than some countries' Associations.",
				wealth = 1.4, danger = 0.95, cost = 32, charterCost = 900, charterShare = 0.38, population = 1.3, birthWeight = 0.1, hunters = 1.1, gates = 1,
				places = { street = 4, station = 3, riverside = 2, park = 2, plaza = 1 },
				placeNames = {
					street = { "Oxford Street", "a market street in Camden" },
					station = { "King's Cross", "a deep platform on the Northern line" },
					riverside = { "the South Bank, by the Thames" },
					park = { "Hyde Park" },
					plaza = { "Trafalgar Square" },
				},
			},
			{
				id = "manchester", name = "Manchester", city = "Manchester", country = "uk", short = "Old mills, football and rain.", newsTone = "proud",
				desc = "Old mills turned into flats, two football clubs, and a lot of rain. Northern Hunters, and proud of it.",
				wealth = 1.05, danger = 1.05, cost = 18, charterCost = 500, charterShare = 0.27, population = 0.9, birthWeight = 0.1, hunters = 0.85, gates = 1.05,
				places = { street = 3, industrial = 3, residential = 2, station = 1, park = 1 },
				placeNames = {
					street = { "a street in the Northern Quarter" },
					industrial = { "the old mills at Ancoats", "a warehouse by the ship canal" },
					residential = { "a terrace of red-brick houses in Salford" },
					station = { "Piccadilly Station" },
					park = { "Heaton Park" },
				},
			},
			{
				id = "edinburgh", name = "Edinburgh", city = "Edinburgh", country = "uk", short = "A castle on a rock, and hills.", newsTone = "calm",
				desc = "Scotland's capital: a castle on a rock, steep stone streets, and hills right in the middle of the city.",
				wealth = 1.1, danger = 0.95, cost = 20, charterCost = 560, charterShare = 0.28, population = 0.6, birthWeight = 0.1, hunters = 0.7, gates = 0.95,
				places = { street = 3, mountain = 2, coast = 1, park = 2, residential = 1 },
				placeNames = {
					street = { "the Royal Mile", "a steep close off the Grassmarket" },
					mountain = { "the crags of Arthur's Seat" },
					coast = { "the beach at Portobello" },
					park = { "Princes Street Gardens" },
					residential = { "a stone tenement in Leith" },
				},
			},
			{
				id = "paris", name = "Paris", city = "Paris", country = "france", short = "River bridges and the Metro.", newsTone = "proud",
				desc = "The city of light: wide avenues, river bridges, cafes, and the Metro under everything.",
				wealth = 1.4, danger = 0.95, cost = 32, charterCost = 880, charterShare = 0.37, population = 1.3, birthWeight = 0.1, hunters = 1.05, gates = 1,
				places = { street = 4, station = 3, riverside = 2, park = 2, plaza = 1 },
				placeNames = {
					street = { "the Champs-Elysees", "a lane in Montmartre" },
					station = { "Gare du Nord", "a Metro platform at Chatelet" },
					riverside = { "the banks of the Seine" },
					park = { "the Luxembourg Garden" },
					plaza = { "the square in front of the city hall" },
				},
			},
			{
				id = "marseille", name = "Marseille", city = "Marseille", country = "france", short = "An old port in the sun.", newsTone = "loud",
				desc = "France's old port on the Mediterranean. Fish markets, white cliffs and a loud, sunny city.",
				wealth = 0.95, danger = 1.1, cost = 16, charterCost = 440, charterShare = 0.25, population = 0.9, birthWeight = 0.1, hunters = 0.8, gates = 1.05,
				places = { coast = 3, street = 3, industrial = 2, residential = 2 },
				placeNames = {
					coast = { "the Old Port's quays", "the white cliffs of the Calanques" },
					street = { "La Canebiere" },
					industrial = { "the ferry docks at La Joliette" },
					residential = { "a hillside block in the north of the city" },
				},
			},
			{
				id = "lyon", name = "Lyon", city = "Lyon", country = "france", short = "Two rivers and secret passages.", newsTone = "calm",
				desc = "Two rivers, the old silk-weavers' hidden passages, and the best food in France, people say.",
				wealth = 1.1, danger = 1, cost = 19, charterCost = 520, charterShare = 0.27, population = 0.7, birthWeight = 0.1, hunters = 0.75, gates = 1,
				places = { street = 3, riverside = 3, residential = 2, park = 1 },
				placeNames = {
					street = { "a covered passage in the old town", "the slopes of Croix-Rousse" },
					riverside = { "the quays of the Rhone", "the point where the two rivers meet" },
					residential = { "a silk-weavers' building in Croix-Rousse" },
					park = { "the Parc de la Tete d'Or" },
				},
			},
			{
				id = "berlin", name = "Berlin", city = "Berlin", country = "germany", short = "Big parks and trains on time.", newsTone = "official",
				desc = "Germany's capital: big parks, old walls, new glass, and trains that come on time.",
				wealth = 1.2, danger = 0.95, cost = 24, charterCost = 700, charterShare = 0.32, population = 1.2, birthWeight = 0.1, hunters = 1, gates = 1,
				places = { street = 3, station = 3, park = 2, plaza = 1, riverside = 1 },
				placeNames = {
					street = { "Unter den Linden", "a street in Kreuzberg" },
					station = { "Alexanderplatz station", "the glass hall of the central station" },
					park = { "the Tiergarten", "the old airfield at Tempelhof" },
					plaza = { "the square at the Brandenburg Gate" },
					riverside = { "the Spree, by the museum island" },
				},
			},
			{
				id = "munich", name = "Munich", city = "Munich", country = "germany", short = "Rich streets, Alps on the horizon.", newsTone = "calm",
				desc = "A rich southern city with the Alps on the horizon. Gates in the mountains are found by hikers.",
				wealth = 1.35, danger = 0.95, cost = 28, charterCost = 820, charterShare = 0.35, population = 0.8, birthWeight = 0.1, hunters = 0.85, gates = 0.95,
				places = { street = 3, park = 2, mountain = 3, residential = 1 },
				placeNames = {
					street = { "the shopping streets off Marienplatz", "a street in Schwabing" },
					park = { "the English Garden" },
					mountain = { "an Alpine trail south of the city", "a lake shore below the mountains" },
					residential = { "a quiet estate in Pasing" },
				},
			},
			{
				id = "hamburg", name = "Hamburg", city = "Hamburg", country = "germany", short = "A harbor of canals and bridges.", newsTone = "proud",
				desc = "A great harbor city of canals and bridges. More bridges than Venice, the locals like to tell you.",
				wealth = 1.25, danger = 1, cost = 24, charterCost = 700, charterShare = 0.32, population = 0.9, birthWeight = 0.1, hunters = 0.85, gates = 1,
				places = { coast = 2, industrial = 3, riverside = 2, street = 2 },
				placeNames = {
					coast = { "the river beach at Blankenese" },
					industrial = { "the container terminals on the Elbe", "the old warehouse district" },
					riverside = { "the Alster lake promenade" },
					street = { "a shopping street in Ottensen" },
				},
			},
			{
				id = "moscow", name = "Moscow", city = "Moscow", country = "russia", short = "Grand squares and palace-like metro stations.", newsTone = "official",
				desc = "Russia's capital. Grand squares, metro stations like palaces, and winters that freeze Gates solid.",
				wealth = 1.2, danger = 1, cost = 22, charterCost = 650, charterShare = 0.3, population = 1.3, birthWeight = 0.1, hunters = 1.05, gates = 1.05,
				places = { street = 3, plaza = 2, station = 3, residential = 2, park = 1 },
				placeNames = {
					street = { "Tverskaya Street", "the old Arbat" },
					plaza = { "the square outside the Bolshoi Theater" },
					station = { "Komsomolskaya metro station", "a deep platform on the ring line" },
					residential = { "a tower block in the south of the city" },
					park = { "Gorky Park" },
				},
			},
			{
				id = "st_petersburg", name = "St Petersburg", city = "St Petersburg", country = "russia", short = "Canals, palaces and white nights.", newsTone = "calm",
				desc = "A city of canals and palaces on the Baltic. In summer the sun barely sets.",
				wealth = 1.1, danger = 1, cost = 18, charterCost = 500, charterShare = 0.27, population = 0.9, birthWeight = 0.1, hunters = 0.85, gates = 1,
				places = { street = 3, riverside = 3, residential = 2, coast = 1 },
				placeNames = {
					street = { "Nevsky Prospect" },
					riverside = { "the Neva embankment", "a canal bridge by the cathedral" },
					residential = { "a courtyard building on Vasilyevsky Island" },
					coast = { "the Gulf shore at Kronstadt" },
				},
			},
			{
				id = "vladivostok", name = "Vladivostok", city = "Vladivostok", country = "russia", short = "A Pacific port in the fog.", newsTone = "worried",
				desc = "Russia's Pacific port, closer to Seoul than to Moscow. Hills, long bridges and sea fog.",
				wealth = 0.9, danger = 1.15, cost = 13, charterCost = 360, charterShare = 0.22, population = 0.5, birthWeight = 0.1, hunters = 0.6, gates = 1.1,
				places = { coast = 3, industrial = 2, forest = 2, street = 1 },
				placeNames = {
					coast = { "the Golden Horn bay", "a pebble beach on Russky Island" },
					industrial = { "the naval docks" },
					forest = { "the taiga north of the city" },
					street = { "Svetlanskaya Street" },
				},
			},
			{
				id = "sao_paulo", name = "Sao Paulo", city = "Sao Paulo", country = "brazil", short = "An ocean of towers.", newsTone = "loud",
				desc = "South America's biggest city: an ocean of towers, helicopters on the roofs, and guilds as big as companies.",
				wealth = 1.15, danger = 1.1, cost = 20, charterCost = 580, charterShare = 0.28, population = 1.4, birthWeight = 0.1, hunters = 1, gates = 1.05,
				places = { street = 3, residential = 3, industrial = 2, station = 2, park = 1 },
				placeNames = {
					street = { "Avenida Paulista", "the market streets of Liberdade" },
					residential = { "a tower estate in Moema", "a neighborhood on the city's edge" },
					industrial = { "the factories of the ABC suburbs" },
					station = { "Luz Station" },
					park = { "Ibirapuera Park" },
				},
			},
			{
				id = "rio", name = "Rio de Janeiro", city = "Rio de Janeiro", country = "brazil", short = "Beaches and mountains in the city.", newsTone = "loud",
				desc = "Beaches, green mountains in the middle of the city, and the loudest Hunters' parade in the world.",
				wealth = 1, danger = 1.15, cost = 17, charterCost = 470, charterShare = 0.25, population = 1.1, birthWeight = 0.1, hunters = 0.9, gates = 1.1,
				places = { coast = 3, mountain = 2, residential = 2, street = 2 },
				placeNames = {
					coast = { "Copacabana beach", "the bay at Botafogo" },
					mountain = { "the forest trails of Tijuca" },
					residential = { "a hillside neighborhood above the beach" },
					street = { "a samba street in Lapa" },
				},
			},
			{
				id = "toronto", name = "Toronto", city = "Toronto", country = "canada", short = "A tall tower on a great lake.", newsTone = "calm",
				desc = "Canada's biggest city, on a great lake. A tall tower, many languages, and long cold winters.",
				wealth = 1.25, danger = 0.95, cost = 24, charterCost = 700, charterShare = 0.32, population = 1, birthWeight = 0.1, hunters = 0.95, gates = 1,
				places = { street = 3, station = 2, coast = 2, residential = 2, park = 1 },
				placeNames = {
					street = { "Yonge Street", "a street in Kensington Market" },
					station = { "Union Station" },
					coast = { "the lakeshore by the islands" },
					residential = { "a condo tower in North York" },
					park = { "High Park" },
				},
			},
			{
				id = "vancouver", name = "Vancouver", city = "Vancouver", country = "canada", short = "Mountains and sea in one city.", newsTone = "calm",
				desc = "Mountains, sea and rain forest all in one city. Gates open on the ski hills.",
				wealth = 1.3, danger = 0.95, cost = 26, charterCost = 760, charterShare = 0.33, population = 0.7, birthWeight = 0.1, hunters = 0.8, gates = 0.95,
				places = { coast = 2, forest = 2, mountain = 2, street = 2 },
				placeNames = {
					coast = { "the seawall around Stanley Park" },
					forest = { "the cedar forest in Stanley Park" },
					mountain = { "the ski runs on Grouse Mountain" },
					street = { "Granville Street" },
				},
			},
			{
				id = "montreal", name = "Montreal", city = "Montreal", country = "canada", short = "French streets and an underground city.", newsTone = "proud",
				desc = "A French-speaking island city with a mountain in the middle, and streets underground for the winter.",
				wealth = 1.1, danger = 1, cost = 19, charterCost = 520, charterShare = 0.27, population = 0.8, birthWeight = 0.1, hunters = 0.8, gates = 1,
				places = { street = 3, station = 2, mountain = 1, residential = 2, riverside = 1 },
				placeNames = {
					street = { "Rue Sainte-Catherine", "the old town's cobbled streets" },
					station = { "the underground city below downtown" },
					mountain = { "the trails up Mount Royal" },
					residential = { "a row of houses with outdoor stairs in the Plateau" },
					riverside = { "the Old Port on the St Lawrence" },
				},
			},
		},
	},

	origins = {
		{ id = "ordinary", name = "Ordinary Family", desc = "Two working parents, a small apartment, and dinner at the same time every night.", birth = "You were born to two working parents in {zone}.", money = 4, family = { mother = true, father = true, siblings = { 0, 2 } }, glowCost = 0 },
		{ id = "single", name = "Single Parent", desc = "One parent working two jobs, and a lot of evenings on your own.", birth = "You were born in {zone}. It was always the two of you.", money = 1, side = "outer", stats = { willpower = 3 }, family = { mother = true, siblings = { 0, 1 } }, glowCost = 0 },
		{ id = "shop", name = "Shopkeepers' Kid", desc = "Your family runs a corner restaurant. You grow up in the back of it.", birth = "You were born above your parents' restaurant in {zone}.", money = 6, stats = { charisma = 3 }, flags = { "origin_shop" }, family = { mother = true, father = true, siblings = { 0, 2 } }, glowCost = 0 },
		{ id = "military", name = "Military Family", desc = "A parent in uniform, moves every few years, and early mornings.", birth = "You were born on a base outside {district}. Your father was on duty.", money = 5, stats = { strength = 2, willpower = 2 }, family = { mother = true, father = true, siblings = { 0, 1 } }, glowCost = 1 },
		{ id = "doctor", name = "Doctors' Child", desc = "Two parents at the hospital, and a house full of medical books.", birth = "You were born at the hospital where both your parents work, in {zone}.", money = 9, side = "central", stats = { intelligence = 4 }, family = { mother = true, father = true, siblings = { 0, 1 } }, glowCost = 1 },
		{ id = "wealthy", name = "Old Money", desc = "A family company, a driver, and a grandfather who decides everything. (Original: not any canon family.)", birth = "You were born into money in {zone}. The family company sent flowers.", money = 40, side = "central", stats = { charisma = 2, intelligence = 2 }, family = { mother = true, father = true, siblings = { 0, 2 } }, glowCost = 3 },
		{ id = "grandparents", name = "Raised by Grandparents", desc = "Your parents are gone; your grandmother raises you on a pension and stubbornness.", birth = "You were raised by your grandmother in {zone}.", money = 1, side = "outer", stats = { willpower = 3, charisma = 1 }, flags = { "origin_gran" }, family = { siblings = { 0, 1 } }, glowCost = 1 },
		-- (the owner: every life felt like the last one. Three families were all that a life could be born into without
		-- paying: now there are eight, and none of the last three lives' comes again)
		{ id = "harbor", name = "Harbor Family", desc = "Your dad is at sea for weeks. When the boat is in, the whole street eats.", birth = "You were born in {zone} while your father's boat was still two days out.", money = 3, side = "outer", stats = { vitality = 6, luck = 1 }, family = { mother = true, father = true, siblings = { 1, 2 } }, glowCost = 0 },
		{ id = "crowd", name = "The Loud House", desc = "Too many kids, one bathroom, and never a quiet minute.", birth = "You were born into a very full house in {zone}. Somebody small was already sitting on you.", money = 2, stats = { agility = 2, charisma = 2 }, family = { mother = true, father = true, siblings = { 3, 4 } }, glowCost = 0 },
		{ id = "father", name = "Just You and Dad", desc = "Your dad drives nights and learned to braid hair from a library book.", birth = "You were born in {zone}. Your dad drove home at walking speed.", money = 2, side = "outer", stats = { strength = 1, willpower = 2 }, family = { father = true, siblings = { 0, 1 } }, glowCost = 0 },
		{ id = "road", name = "Traveling Players", desc = "Your parents have a van, a stage that folds, and a new town every month.", birth = "You were born in the back of a van, parked in {zone}. There was applause.", money = 2, stats = { charisma = 3, agility = 1 }, family = { mother = true, father = true, siblings = { 0, 1 } }, glowCost = 0 },
		{ id = "porter", name = "Porters' Kid", desc = "Your mom carries loads for other people's teams. You know every stair in the city.", birth = "You were born in {zone}, a week early. Your mother had carried a piano that morning.", money = 2, side = "outer", stats = { strength = 2, vitality = 4 }, family = { mother = true, father = true, siblings = { 0, 2 } }, glowCost = 0 },
	},

	-- what a life is: unawakened, or a Hunter of a rank. The rank you measure at is the rank
	-- you keep (canon); `hunterRank` is read by Engine/HunterWorld, `wage` scales Hunter pay,
	-- capBonus is how far training can take each stat (ORIGINAL numbers).
	forms = {
		human = { name = "Unawakened", desc = "No mana, no rank. Most of the world. A Gate is a disaster you watch on the news, or run from." },
		hunter_e = { name = "E-rank Hunter", desc = "Awakened, barely. Stronger and harder to kill than you were, and weaker than almost every other Hunter. The work is low-rank raids and mining crews.", hunterRank = 1, wage = 1, capBonus = { all = 25 }, clash = { base = 1 }, headsFloor = 10, color = { 150, 160, 170 } },
		hunter_d = { name = "D-rank Hunter", desc = "A working Hunter. D-rank Gates are yours; above that, you're support.", hunterRank = 2, wage = 1.7, capBonus = { all = 55 }, clash = { base = 3, coinPower = 1 }, headsFloor = 12, color = { 120, 200, 150 } },
		hunter_c = { name = "C-rank Hunter", desc = "Guilds call you by name. You lead low-rank raids and fill out the ranks of big ones.", hunterRank = 3, wage = 3.2, capBonus = { all = 95 }, clash = { base = 6, coinPower = 1 }, headsFloor = 14, color = { 110, 170, 255 } },
		hunter_b = { name = "B-rank Hunter", desc = "A real asset. A guild builds strike teams around Hunters like you.", hunterRank = 4, wage = 6.5, capBonus = { all = 150 }, clash = { base = 10, coinPower = 2 }, headsFloor = 16, color = { 190, 120, 255 } },
		hunter_a = { name = "A-rank Hunter", desc = "One of a few hundred in the country. Guild officer, raid leader, someone the Association phones first.", hunterRank = 5, wage = 15, capBonus = { all = 230 }, clash = { base = 15, coinPower = 3 }, headsFloor = 18, color = { 255, 170, 70 } },
		hunter_s = { name = "S-rank Hunter", desc = "A national asset. Korea, in canon, recognized ten in the story's whole history. Guilds bid in billions; the news follows you home.", hunterRank = 6, wage = 60, capBonus = { all = 380 }, clash = { base = 24, coinPower = 5, coins = 1 }, headsFloor = 22, color = { 255, 90, 90 },
			-- (the LIMIT BREAK: an S-rank's stats can go past the normal cap, up to this; Engine/Body)
			limitBreak = 999 },
	},

	-- (ride: a way round the city, faster on foot's legs in the walked city: Gear.luau citySpeed)
	gear = { slots = { "weapon", "armor", "charm", "ride" }, items = {} },

	-- the look (client/UI/Theme.luau): the Hunter style is the title screen's, everywhere: deep
	-- navy panels, mana-blue glow, bold Gotham type, Hunter rank colors, dark cards
	theme = {
		style = "hunter",
	},
	-- behind the UI: BitLeveling's own Hunter city (client/BackdropSkyline: a Seoul-like skyline
	-- with the Association tower, guild towers, Gates in the sky; its hour, weather and moods follow
	-- the life). Never the City pack's skyline.
	backdrop = "skyline",
	-- the shared avatar catalog without the looks drawn from the City (its uniforms, Nest suits,
	-- E.G.O coats, Bloodfiend reds: Base/Cosmetics `city = true`). Clothes.luau adds BitLeveling's
	-- own tops, bottoms and shoes.
	cityLooks = false,

	-- where a card with no `art` of its own is, by its words (checked in this order, before the
	-- places' own words): each is a place client/UI/HunterScenes builds for the card's banner
	artWords = {
		{ "cordon", "gate_street" }, { "police line", "gate_street" },
		{ "academy", "hunter_school" }, { "classroom", "school" }, { "class trip", "school" }, { "homework", "school" },
		{ "nursery", "school" }, { "kindergarten", "school" }, { "school", "school" }, { "teacher", "school" },
		{ "hospital", "clinic" }, { "ward", "clinic" }, { "nurse", "clinic" }, { "infirmary", "clinic" }, { "healer", "clinic" },
		{ "kitchen", "home" }, { "living room", "home" }, { "bedroom", "home" }, { "your room", "home" }, { "dinner table", "home" },
		{ "upstairs", "home" }, { "your pet", "home" }, { "pet", "home" }, { "grandmother", "home" }, { "grandfather", "home" },
		{ "studio", "studio" }, { "broadcast", "studio" }, { "on air", "studio" }, { "camera crew", "studio" }, { "talk show", "studio" },
		{ "cafe", "cafe" }, { "café", "cafe" }, { "coffee", "cafe" }, { "bakery", "cafe" }, { "tea shop", "cafe" },
		{ "gym", "gym" }, { "dojo", "gym" }, { "sparring", "gym" }, { "training hall", "gym" },
		{ "concert", "theater" }, { "rehearsal", "theater" }, { "audition", "theater" }, { "auditions", "theater" }, { "on stage", "theater" },
		{ "gig", "theater" }, { "recital", "theater" },
		{ "park", "park" }, { "playground", "park" }, { "swings", "park" }, { "picnic", "park" },
		{ "supermarket", "market" }, { "the mall", "market" }, { "market", "market" },
		{ "night bus", "night_bus" }, { "bus stop", "bus" }, { "bus", "bus" }, { "subway", "hunter_subway" }, { "metro", "hunter_subway" }, { "train station", "train" },
		{ "rooftop", "rooftop" }, { "river", "hunter_riverside" }, { "harbour", "hunter_riverside" }, { "harbor", "hunter_riverside" },
		{ "port", "hunter_riverside" }, { "mountain", "outskirts" }, { "ridge", "outskirts" }, { "farm", "outskirts" },
		{ "village", "outskirts" }, { "countryside", "outskirts" }, { "library", "library" }, { "bookshop", "library" },
		{ "restaurant", "diner" }, { "canteen", "diner" }, { "noodles", "diner" },
	},

	-- the 3D sets fights and cutscenes happen in (client/UI/Stage.luau). Fights with monsters
	-- (fights = "nest") are dealt among these; a scuffle in the street is dealt among the
	-- everyday places (Places.luau, appended at the end of this file: fights = "street").
	places = {
		{
			id = "gate_street",
			time = "dusk",
			ground = { color = { 70, 72, 78 }, material = "asphalt" },
			skyline = true,
			parts = {
				{ "row", "building", from = -40, to = 40, step = 10, z = -20, jitter = 2 },
				{ "row", "lamp", from = -20, to = 20, step = 10, z = -5 },
				-- the Gate itself, standing open in the road: its blue face, its dark heart, its halo
				{ "ball", 0, 7, -14, 11, { 40, 110, 255 }, "neon", 0.35 },
				{ "ball", 0, 7, -14.3, 7.5, { 8, 16, 52 }, "neon", 0.1 },
				{ "ball", 0, 7, -14, 15, { 90, 160, 255 }, "neon", 0.86 },
				{ "glow", 0, -11, 18, { 80, 150, 255 } },
				-- the cordon, a patrol car, the road torn up where it opened
				{ "box", -10, 0.6, -7, 5, 1.2, 0.5, { 232, 196, 60 }, "plastic" },
				{ "box", 10, 0.6, -7, 5, 1.2, 0.5, { 232, 196, 60 }, "plastic" },
				{ "box", -17, 1.1, -3, 4.6, 1.4, 2.2, { 30, 40, 72 }, "metal" },
				{ "box", -17, 2.2, -3, 2.6, 0.9, 2, { 22, 26, 40 }, "glass" },
				{ "box", -17, 2.75, -3, 1.2, 0.25, 0.6, { 255, 50, 50 }, "neon" },
				{ "ball", 4, 0.4, -9.5, 1.3, { 84, 84, 90 }, "slate" },
				{ "ball", -3.5, 0.3, -11, 0.9, { 84, 84, 90 }, "slate" },
				{ "box", 6, 0.2, -12, 2.2, 0.4, 1.4, { 58, 58, 64 }, "concrete" },
				{ "box", -5, 0.03, -12.5, 7, 0.06, 0.8, { 18, 18, 24 }, "slate" },
			},
			-- (a plain "street" card gets the everyday street, Places.luau: this is the one with a
			-- Gate in it)
			words = { "gate", "crossing", "dungeon break" },
			fights = "nest",
		},
		{
			id = "gate_cave",
			time = "inside",
			ground = { color = { 60, 56, 52 }, material = "slate" },
			parts = {
				{ "row", "pillar", from = -24, to = 24, step = 8, z = -13, color = { 92, 86, 80 } },
				-- the back wall, and the boss room's door in it, lit from the far side
				{ "box", 0, 6, -21, 70, 14, 2, { 50, 46, 42 }, "slate" },
				{ "box", -4, 4, -19.8, 1.5, 8, 1.5, { 64, 58, 52 }, "slate" },
				{ "box", 4, 4, -19.8, 1.5, 8, 1.5, { 64, 58, 52 }, "slate" },
				{ "box", 0, 8.6, -19.8, 9.5, 1.4, 1.5, { 64, 58, 52 }, "slate" },
				{ "box", 0, 4, -20, 6.5, 7, 0.3, { 255, 120, 60 }, "neon", 0.5 },
				-- the crystals the Gate grows, in clusters, and the light they throw on the floor
				{ "box", -8, 1.5, -9, 1, 3, 1, { 90, 170, 255 }, "neon" },
				{ "box", -7, 1, -8.4, 0.7, 2, 0.7, { 120, 200, 255 }, "neon" },
				{ "box", 9, 2, -10, 1.2, 4, 1.2, { 90, 170, 255 }, "neon" },
				{ "box", 10.1, 1, -9.3, 0.8, 2, 0.8, { 120, 200, 255 }, "neon" },
				{ "ball", 0, 1.5, -15, 3, { 90, 170, 255 }, "neon" },
				{ "glow", -8, -9, 7, { 120, 200, 255 } },
				{ "glow", 9, -10, 8, { 120, 200, 255 } },
				-- fallen rock, and the roof's teeth
				{ "ball", -14, 1, -6, 3, { 72, 68, 62 }, "slate" },
				{ "ball", 15, 1.2, -7, 3.6, { 72, 68, 62 }, "slate" },
				{ "ball", 3, 0.5, -7, 1.4, { 72, 68, 62 }, "slate" },
				{ "cyl", -5, 9.5, -10, 1, 3, { 70, 66, 60 }, "slate" },
				{ "cyl", 5, 9.8, -12, 0.8, 2.5, { 70, 66, 60 }, "slate" },
				{ "cyl", 0, 10, -8, 0.6, 2, { 70, 66, 60 }, "slate" },
			},
			words = { "raid", "dungeon", "cave", "crystal", "boss room" },
			fights = "nest",
		},
		{
			id = "red_gate",
			time = "night",
			ground = { color = { 210, 220, 232 }, material = "ice" },
			parts = {
				{ "row", "tree", from = -36, to = 36, step = 9, z = -18, jitter = 3, color = { 60, 74, 70 } },
				-- the Gate gone red, and the light it bleeds on the snow
				{ "ball", 0, 7, -15, 11, { 220, 30, 40 }, "neon", 0.3 },
				{ "ball", 0, 7, -15.3, 7.5, { 40, 0, 6 }, "neon", 0.05 },
				{ "ball", 0, 7, -15, 15, { 255, 60, 60 }, "neon", 0.86 },
				{ "glow", 0, -12, 18, { 255, 60, 60 } },
				-- drifts, ice that grew where it shouldn't, red crystal, rock
				{ "ball", -10, -0.5, -8, 5, { 236, 242, 250 }, "ice" },
				{ "ball", 12, -0.6, -10, 6, { 236, 242, 250 }, "ice" },
				{ "ball", 4, -0.8, -5, 3, { 236, 242, 250 }, "ice" },
				{ "box", -6, 1.5, -11, 1, 3, 1, { 200, 230, 255 }, "ice", 0.2 },
				{ "box", 7, 2, -12, 1.2, 4, 1.2, { 200, 230, 255 }, "ice", 0.2 },
				{ "box", -3, 1, -12.5, 0.6, 2, 0.6, { 255, 60, 70 }, "neon" },
				{ "box", 3, 0.8, -13, 0.5, 1.6, 0.5, { 255, 60, 70 }, "neon" },
				{ "ball", -16, 1, -12, 3, { 80, 84, 96 }, "slate" },
				{ "ball", 16, 1, -13, 3.5, { 80, 84, 96 }, "slate" },
			},
			-- (only a Red Gate: a card about snow in the street is the street, snowed under)
			words = { "red gate" },
			fights = "nest",
		},
	},

	-- the seven fight statuses, renamed for mana and monsters
	vfx = {
		statuses = {
			burn = { name = "Mana Burn", color = { 255, 140, 60 } },
			bleed = { name = "Bleed", color = { 214, 40, 52 } },
			tremor = { name = "Stagger", color = { 220, 190, 120 } },
			rupture = { name = "Armor Break", color = { 120, 220, 255 } },
			sinking = { name = "Fear", color = { 120, 90, 220 } },
			poise = { name = "Focus", color = { 160, 230, 255 } },
			charge = { name = "Mana Charge", color = { 90, 160, 255 } },
		},
	},

	-- the guide's tabs in this world's words (server/Guide.luau)
	guide = {
		sections = {
			gear = { intro = "One weapon, one armor and one charm. Buy them in shops; the best drop from bosses." },
			books = { intro = "Found in Gates, fights and odd shops. Reading one (an activity) teaches its skill for good. Unread books pass to your heir." },
			expeditions = { name = "Gate raids", intro = "Raids from Activities. Go alone or with your team; every Hunter with you makes the fights easier." },
		},
	},

	intro = {
		lines = {
			"About ten years before the story everyone knows, the sky opened.",
			"Gates. Doors to somewhere else, with monsters behind them.",
			"Then people began to wake up with power nobody could explain.",
			"The world calls them Hunters. You might become one. You might not.",
			"You're about to be born.",
		},
		-- the skyline's camera shot under each line (client/BackdropSkyline/Plan.luau SHOTS)
		shots = { "sky", "street", "rooftop", "association", "dawn" },
	},

	-- HOW HARD, picked on the start screen (the owner's four, Dec 24):
	--   lives      how many times this life can fall before it's over (a natural death always ends it)
	--   loot       money, crystals, weapons and gear out of Gates, times this
	--   upgrades   how many class upgrades a life can take: the SS+ and the Monarch need Hard or Extreme
	--   world      which world's Gates it is born into (pack.hunterWorld.modes)
	--   foe        a walked Gate's monsters: Health and blows, times this (the hardest difficulty of
	--              everyone inside decides: Dungeon's G.harden). bossHp, bossDmg: a boss's, on top;
	--              bossTilt: a boss's blows again, by the Gate's rank;
	--              cunning: a Gate's boss fights smarter (server/HunterLive/BossCunning: less warning, two
	--              marks at once, an answer to a roll, a killing string at each new phase);
	--              wounds: a Healer's heals on themself, times this;
	--              pierce: this share of what armour stops of a boss's blows comes through all the same
	-- (Medium and Hard keep the ids of the two worlds there were before: saved lives stay as they are)
	-- (a new life never ends the one you have: it waits in its own place, the title's MY LIVES)
	keepLives = true,
	difficulties = {
		order = { "easy", "normal", "crisis", "extreme" },
		default = "normal",
		easy = {
			name = "Easy",
			desc = "2 lives, weaker monsters and 0.75x loot, but no Monarch. Fall once and you get back up. The higher class upgrades need Hard.",
			lethality = 0.8, foeBase = -1, hazard = 0.8, hardness = 0.75, score = 0.6, color = { 110, 210, 140 },
			lives = 2, loot = 0.75, upgrades = 1, world = "normal", foe = { hp = 0.8, dmg = 0.75 },
		},
		normal = {
			name = "Medium",
			desc = "1 life and normal loot, but no Monarch. The world as the story tells it. The higher class upgrades need Hard.",
			lethality = 1, foeBase = 0, hazard = 1, score = 1, color = { 92, 160, 255 },
			lives = 1, loot = 1, upgrades = 1, world = "normal",
		},
		crisis = {
			name = "Hard",
			desc = "1 life, 1.25x loot, and the way to Monarch. More Gates open, more of them break, and help comes late.",
			lethality = 1.3, foeBase = 1, hazard = 1.35, hardness = 1.25, score = 1.6, color = { 240, 150, 60 },
			lives = 1, loot = 1.25, world = "crisis", foe = { hp = 1.15, dmg = 1.12 },
		},
		extreme = {
			name = "Extreme",
			desc = "1 life, 2x loot, and the way to Monarch. Monsters hit far harder, and bosses answer how you move.",
			lethality = 1.6, foeBase = 2, hazard = 1.6, hardness = 1.6, score = 2.4, color = { 230, 70, 70 },
			lives = 1, loot = 2, world = "crisis", foe = { hp = 1.6, dmg = 1.5, bossHp = 1.3, bossDmg = 1.25, bossTilt = { 1.4, 1.12, 1.16, 1, 0.79, 0.84 }, pierce = 0.85, wounds = 0.55, cunning = true },
		},
	},

	tuning = {
		lethality = 1.2,
		youthLethality = 1,
		childHazard = 0.4,
		hardness = { fromAge = 16, cardBase = 0, dangerBase = 1, dangerCoins = 0, match = { from = 70, every = 50, max = 3 }, dangerWeight = 1.3, dreadWeight = 2, dread = { fromAge = 18, chance = 0.08, byAge = { { from = 24, chance = 0.12 }, { from = 50, chance = 0.08 } }, focusMult = 0.5 } },
		clash = { coinsEvery = 30, maxCoins = 4, extraCoinsAt = { 220, 380 }, baseEvery = 12, powerEvery = 45, foeGrowth = { fromAge = 18, everyYears = 10, maxBase = 3 }, fightBase = 0 },
		-- what a harder raid pays on top (million won): tiers come from the strongest clash (base + coins)
		expeditionPay = {
			tiers = { 12, 18, 26, 36 },
			[2] = { money = 1.2, stats = 1.15, renown = 1.2 },
			[3] = { money = 1.4, stats = 1.3, renown = 1.5, bonus = { money = { 4, 12 } } },
			[4] = { money = 1.6, stats = 1.5, renown = 2, bonus = { money = { 20, 60 } } },
			[5] = { money = 1.8, stats = 1.8, renown = 2.5, bonus = { money = { 80, 240 } } },
		},
		eventsPerYear = { { upTo = 0, n = 0 }, { upTo = 3, n = 1 }, { upTo = 12, n = 1.2 }, { upTo = 59, n = 1.3 }, { upTo = 999, n = 1.1 } },
	},

	names = {
		first = {
			"Minjun", "Seojun", "Doyun", "Jiho", "Hajun", "Eunwoo", "Siwoo", "Junseo", "Taeyang", "Hyunwoo", "Dongha", "Jaewon", "Sungmin", "Kyungho",
			"Seoyeon", "Jiwoo", "Haeun", "Sua", "Yuna", "Chaewon", "Jiyoon", "Minseo", "Dahyun", "Soyeon", "Hayoung", "Eunji", "Yerin", "Nari",
			"Haruto", "Ren", "Yui", "Aoi", "Mei", "Daniel", "Grace", "Marcus", "Elena", "Wei", "Lin", "Arjun", "Priya", "Sofia",
		},
		last = {
			"Kim", "Lee", "Park", "Choi", "Jung", "Kang", "Cho", "Yoon", "Jang", "Lim", "Han", "Oh", "Seo", "Shin", "Kwon", "Hwang", "Ahn", "Song", "Jeon", "Hong",
			"Yamada", "Sato", "Tanaka", "Walker", "Reyes", "Chen", "Wang", "Sharma", "Patel",
		},
	},

	-- the ending lines a Hunter Record can close on
	deathCauses = {
		wounds = "Died of their wounds",
		woundsFrom = "Died of wounds from %s",
		oldAge = { "Died in their sleep, an old person", "Died of old age, with family close", "Died peacefully, years after the last Gate they saw" },
	},

	-- (v0.19) everyone you meet, what you can do with them, and the party's own cards
	people = Interactions.people,
	events = Interactions.cards,

	-- THE DO TAB (Activities.luau and its Activities_*.luau lists): ten headings, each activity
	-- with its own icon (act.*). The kit's own activities are re-filed there under these
	-- headings, with prices in million won, so the kit's versions are dropped here.
	dropActivities = { "train", "drills", "study", "mingle", "reflect", "healer", "shop", "treat", "odd_jobs", "double_shift", "risky_job", "visit_family", "move_up", "move_down", "move_away" },
	-- ...and of those, the DO tab LISTS only a few under four headings (DoList.luau: grow,
	-- hunter, life, health); the rest stay in the content, unlisted
	doList = require(script.Parent:WaitForChild("DoList")),
	activityCategories = {
		order = { "school", "training", "hunter", "guild", "work", "social", "family", "hobby", "city", "health" },
		school = "School",
		training = "Training",
		hunter = "Hunter Life",
		guild = "Guild",
		work = "Work",
		social = "Friends & Helping",
		family = "Family & Home",
		hobby = "Hobbies",
		city = "Out & About",
		health = "Health",
	},

	pack = {
		-- the DO tab's headings (spec.activityCategories), each with an emblem today's client
		-- already draws (Engine/View: an activity's `emblem`, beside its own `icon`, act.*)
		activityEmblems = {
			school = "stat.intelligence", training = "stat.strength", hunter = "misc.fight", guild = "tab.crew", work = "tab.work",
			social = "tab.friends", family = "tab.people", hobby = "misc.star", city = "tab.city", health = "stat.health",
			-- (the DO list's own headings, DoList.luau)
			grow = "stat.strength", life = "tab.people",
		},
		-- (v0.19) the party (Engine/Party.luau) and the game's named NPCs (Roster.luau)
		party = Interactions.party,
		roster = Roster,
		-- the Family Name spin (server/Surnames.luau)
		surnames = SURNAMES,
		-- fights are raids (Engine/Battle's raid mode): nobody picks a way of fighting off a
		-- list. A Gate is walked in the live city; where it isn't, it is fought in TURNS
		-- (turns = true, Engine/FightTurns): each turn the Hunter attacks, uses a class skill,
		-- guards, drinks a potion, gives the party an order or pulls out, with a timing tap on
		-- each blow and a minigame at an end boss's phase change. The engine fights each
		-- exchange the way that Hunter fights best.
		raid = { auto = true, turns = true },
		-- no Sanity meter: nothing moves one, shows one, or leans a fight on one (Engine/Sim)
		noSanity = true,
		-- the walked dungeon of a chapter's Gate, and what's said in it (a raid choice's `story`)
		-- (the world's arcs and disasters walk their own Gates too: WorldStoryDungeons.luau)
		storyDungeons = (function()
			local all = table.clone(StoryDungeons)
			for id, d in require(script.Parent:WaitForChild("WorldStoryDungeons")) do
				all[id] = all[id] or d
			end
			-- (the class trials' sealed Gates: TrialGates.luau)
			for id, d in require(script.Parent:WaitForChild("TrialGates")) do
				all[id] = all[id] or d
			end
			-- (the main stories' own: MainGates.luau)
			for id, d in require(script.Parent:WaitForChild("MainGates")) do
				all[id] = all[id] or d
			end
			-- (the Night Carnival's two: CarnivalGate.luau)
			for id, d in (require(script.Parent:WaitForChild("CarnivalGate")) :: any).gates do
				all[id] = all[id] or d
			end
			-- (the chase and the den of the one that got away: GotAwayCards.luau)
			for id, d in (require(script.Parent:WaitForChild("GotAwayCards")) :: any).gates do
				all[id] = all[id] or d
			end
			-- (the exams for D, C and B: RankExams.luau)
			for id, d in (require(script.Parent:WaitForChild("RankExams")) :: any).gates do
				all[id] = all[id] or d
			end
			-- (after the crown: CrownGates.luau)
			for id, d in (require(script.Parent:WaitForChild("CrownGates")) :: any).gates do
				all[id] = all[id] or d
			end
			-- (each Monarch's own: MonarchTales.luau)
			for id, d in (require(script.Parent:WaitForChild("MonarchTales")) :: any).gates do
				all[id] = all[id] or d
			end
			-- (only for an heir of the Authority: HeirTrials.luau)
			for id, d in (require(script.Parent:WaitForChild("HeirTrials")) :: any).gates do
				all[id] = all[id] or d
			end
			-- (the Monarchs against the Measure: MeasureArc.luau)
			for id, d in (require(script.Parent:WaitForChild("MeasureArc")) :: any).gates do
				all[id] = all[id] or d
			end
			return all
		end)(),
		-- no flat pictures: a card's place is built from parts (client/UI/Stage.diorama)
		noFlatArt = true,
		-- this world's own card scenes and fight sets (client/UI/HunterScenes, HunterCuts): a
		-- snowy street, a classroom, a Gate behind police tape, a dungeon room...
		sceneKit = "hunter",
		-- the Association's practice Gates: safe story Gates (server/HunterLive/Dungeon)
		practiceGates = require(script.Parent:WaitForChild("PracticeGates")),
		-- class skills and birth talents (Skills.luau): talents lean to Hunter classes
		traits = Skills.traits,
		talents = Skills.talents,
		affinities = Skills.affinities,
		affinityResonance = 3,
		affinityWord = "classes",
		affinityTab = "Class",
		affinityLabel = "Class",
		-- the kit's words in this world's (server/init say()): friends who play together are a
		-- team with a leader (the party is the NPCs beside you), and expeditions are raids
		kitWords = {
			crew = "team", crews = "teams", crewmate = "teammate", crewmates = "teammates",
			captain = "leader", captains = "leaders", expedition = "raid", expeditions = "raids",
		},
		traitPicks = 0, -- no traits are picked at birth: skills are learned, talents are dealt

		-- the archive of lore (kept across lives): canon facts marked CANON, this game's own marked ORIGINAL
		codex = {
			categories = {
				{ id = "gates", name = "Gates and Dungeons" },
				{ id = "hunters", name = "Hunters" },
				{ id = "orgs", name = "Associations and Guilds" },
				{ id = "history", name = "What Happened" },
				{ id = "beyond", name = "Beyond the Gates" },
				{ id = "bestiary", name = "Bestiary" },
				{ id = "houses", name = "The Houses" },
				{ id = "game", name = "How This World Works (game)" },
			},
			-- Lore.luau, and the Archive's further entries (LoreExtra.luau: history, the Association,
			-- guild economics, Gate science, Hunter culture, the world abroad, ordinary life)
			entries = (function()
				local list = table.clone(require(script.Parent:WaitForChild("Lore")))
				local extra = script.Parent:FindFirstChild("LoreExtra")
				for _, e in (if extra then require(extra :: any) else {}) do
					table.insert(list, e)
				end
				-- every house's page (Houses.luau), opened by living a life under its name
				for _, e in Houses.codex do
					table.insert(list, e)
				end
				return list
			end)(),
		},

		-- max Vitality by rank (an awakened body holds far more)
		vitalMax = {
			base = 100,
			perStrength = 0.25,
			strengthFrom = 60,
			forms = { hunter_e = 25, hunter_d = 60, hunter_c = 120, hunter_b = 210, hunter_a = 360, hunter_s = 650 },
		},
		-- ── THE GATES (Engine/HunterWorld.luau) ──────────────────────────────
		hunterWorld = {
			firstYear = 0,
			-- the endings a life can be filed under (Fates.luau and FatesStory.luau; Engine/HunterWorld.fateOf)
			fates = require(script.Parent:WaitForChild("Fates")),
			-- the kinds of place behind a Gate (DungeonTypes.luau: 50 and more; Engine/HunterWorld picks
			-- one for every incident, and the walked dungeon is built as that place)
			dungeons = require(script.Parent:WaitForChild("DungeonTypes")),
			-- canon: an uncleared Gate breaks; the figure usually cited is about seven days,
			-- but canon's Tokyo Gate broke in about three. Seven is typical here, not fixed
			-- (ORIGINAL: the spread is this game's).
			breakDays = 7,
			-- how a Hunter gets into Gates (Events/Incidents.luau: the three kinds of raid card).
			-- A guild master buys licences; a guild's Hunters go where the guild bought; everyone
			-- else signs the Association's roster.
			affiliation = function(_sim: any, life: any): string
				if life.flags.sgg_own then
					return "own"
				end
				local career = life.career and life.career.id
				if career == "guild_hunter" or career == "elite_guild" then
					return "guild"
				end
				return "roster"
			end,
			-- what the Association asks for a Gate's licence, by rank (million won)
			licence = { 1, 2, 8, 30, 150, 1800 },
			-- the NPC guilds: who holds each Gate's licence, access, the Hunter app's alerts, the
			-- licence auction, joining a guild (Guilds.luau, GuildList.luau, Events/Guild_*.luau)
			guilds = require(script.Parent:WaitForChild("Guilds")),
			tokens = require(script.Parent:WaitForChild("Guilds")).TOKENS,
			-- the news's words for a Gate: pools of headlines and blurbs by outcome (NewsLines.luau)
			news = require(script.Parent:WaitForChild("NewsLines")),
			defaultMode = "normal",
			rewriteForm = "human",
			minCardAge = 12, -- nobody younger is put in an incident card (Roblox: children are never shown hurt)
			-- the bestiary's families at each rank (Hunter/Monsters): a life that fights at a Gate
			-- learns one of its rank's families (a Bestiary codex page, lore_beast_<family>)
			bestiary = {
				{ "anglers", "aquatic", "beetles", "boars", "carnival", "cinderfolk", "constructs", "demons", "driftjellies", "elementals", "foldwings", "forest_elves", "glassborn", "glimmersnails", "gloomhorns", "goblins", "golems", "gourdlings", "great_cats", "gremlins", "hermits", "kobolds", "marionettes", "masques", "orreries", "plants", "rimemoths", "rollbacks", "skyrays", "slimes", "spiders", "sporefolk", "totems", "undead", "vermin", "wasps", "wolves", "woolhorns" },
				{ "anglers", "ants", "aquatic", "basilisks", "bears", "beetles", "boars", "carnival", "centipedes", "cinderfolk", "constructs", "demons", "driftjellies", "dwarves", "foldwings", "forest_elves", "glassborn", "glimmersnails", "gloomhorns", "goblins", "golems", "gourdlings", "great_cats", "gremlins", "harpies", "hermits", "hounds", "kobolds", "lizardfolk", "mantises", "marionettes", "masques", "orcs", "orreries", "plants", "rimemoths", "rollbacks", "scorpions", "shellbacks", "skyrays", "slimes", "spiders", "sporefolk", "totems", "trolls", "undead", "vermin", "wasps", "wolves", "woolhorns" },
				{ "anglers", "ants", "aquatic", "bears", "beetles", "boars", "carnival", "centaurs", "cinderfolk", "constructs", "dark_elves", "drakes", "driftjellies", "dwarves", "elementals", "foldwings", "forest_elves", "glassborn", "glimmersnails", "gloomhorns", "golems", "gourdlings", "great_cats", "gremlins", "harpies", "hermits", "ice_elves", "lizardfolk", "mantises", "marionettes", "masques", "naga", "orcs", "orreries", "rimemoths", "rollbacks", "scorpions", "shellbacks", "skyrays", "slimes", "spiders", "sporefolk", "totems", "trolls", "undead", "wasps", "wolves", "woolhorns" },
				{ "anglers", "ants", "aquatic", "basilisks", "bears", "carnival", "centaurs", "centipedes", "cinderfolk", "constructs", "dark_elves", "demons", "drakes", "driftjellies", "dwarves", "elementals", "foldwings", "forest_elves", "giants", "glassborn", "glimmersnails", "gloomhorns", "golems", "gourdlings", "great_cats", "gremlins", "harpies", "hermits", "high_orcs", "hounds", "ice_elves", "lizardfolk", "lycans", "mantises", "marionettes", "masques", "minotaurs", "naga", "ogres", "orcs", "orreries", "plants", "rimemoths", "rollbacks", "scorpions", "shellbacks", "skyrays", "slimes", "spiders", "sporefolk", "totems", "trolls", "undead", "wasps", "wolves", "woolhorns" },
				{ "anglers", "ants", "basilisks", "bears", "carnival", "centaurs", "cinderfolk", "constructs", "dark_elves", "demons", "dragonkin", "drakes", "driftjellies", "dwarves", "elementals", "foldwings", "forest_elves", "giants", "glassborn", "glimmersnails", "gloomhorns", "golems", "gourdlings", "great_cats", "harpies", "hermits", "high_orcs", "ice_elves", "lycans", "mantises", "marionettes", "masques", "minotaurs", "naga", "ogres", "orreries", "plants", "rimemoths", "rollbacks", "scorpions", "shellbacks", "skyrays", "sporefolk", "totems", "undead", "wasps", "wolves", "woolhorns" },
				{ "anglers", "aquatic", "basilisks", "carnival", "centipedes", "cinderfolk", "dark_elves", "demons", "dragonkin", "drakes", "driftjellies", "dwarves", "elementals", "foldwings", "giants", "glassborn", "glimmersnails", "gloomhorns", "golems", "gourdlings", "hermits", "hounds", "ice_elves", "marionettes", "masques", "minotaurs", "orreries", "rimemoths", "rollbacks", "shellbacks", "skyrays", "totems", "undead", "woolhorns" },
			},
			headlineRank = 4,
			modes = {
				normal = { name = "Medium" },
				crisis = { name = "Hard" },
			},
			-- how busy the Gates are as the story goes on (ORIGINAL numbers on canon's arc:
			-- the first years, the long middle, the story's escalation, the war)
			-- (the owner: "too many high rank gates open") what an era's lean adds to B, A and
			-- S: the story still escalates, but most Gates stay E to C
			eraRank = { 0.3, 0.1, 0.04 },
			eras = {
				{ from = 0, mult = 0.55, high = 0 },
				{ from = 1, mult = 0.8, high = 0 },
				{ from = 3, mult = 1, high = 0.5 },
				{ from = 8, mult = 1.05, high = 1.5 },
				{ from = 10, mult = 1.15, high = 3 },
				{ from = 11, mult = 1.3, high = 6 },
				{ from = 12, mult = 1.7, high = 12 },
				{ from = 13, mult = 1.15, high = 3 },
			},
			places = {
				street = { name = "a street", urban = true, pop = 0.9, vis = 1 },
				plaza = { name = "a plaza", urban = true, pop = 1, vis = 1 },
				parking = { name = "a parking lot", urban = true, pop = 0.6, vis = 0.9 },
				station = { name = "a subway station", urban = true, pop = 1, vis = 1 },
				industrial = { name = "an industrial park", urban = true, pop = 0.35, vis = 0.6 },
				residential = { name = "a residential block", urban = true, pop = 0.85, vis = 0.95 },
				park = { name = "a park", urban = true, pop = 0.5, vis = 0.8 },
				construction = { name = "a construction site", urban = true, pop = 0.3, vis = 0.7 },
				riverside = { name = "the riverside", urban = true, pop = 0.45, vis = 0.75 },
				forest = { name = "a forest", urban = false, pop = 0.05, vis = 0.2 },
				mountain = { name = "a mountainside", urban = false, pop = 0.03, vis = 0.15 },
				farmland = { name = "farmland", urban = false, pop = 0.12, vis = 0.45 },
				coast = { name = "a stretch of coast", urban = false, pop = 0.15, vis = 0.4 },
			},
			-- inside: environments and monsters (ORIGINAL pools; goblins, orcs, high orcs and
			-- ice bears appear in canon Gates; Jeju's ants and Tokyo's giants stay with their
			-- canon incidents; steel-fanged lycans were the System's, so they're not here).
			-- The families are the bestiary's (Hunter/Bestiary.luau): ice elves, lizardmen,
			-- naga, golems, wyverns, dragon-kin, demons and undead-like knights are canon TYPES;
			-- kobolds, dwarves, forest and dark elves, treants and the rest are this game's own.
			envs = {
				"a limestone cave", "a dark forest under a second sky", "a sunken ruin", "a frozen cavern", "a swamp that smells of copper",
				"a maze of black stone", "a crystal-lined mine", "a desert of red sand", "a fortress of rotted timber",
				"a snowfield under a white sun", "a flooded temple", "a volcanic cavern", "a crypt under a dead kingdom",
				"a rune-carved hall under a mountain", "a forest of mushrooms taller than houses", "a castle of black iron",
				"a labyrinth that moves when nobody watches", "a plain of floating rocks", "a jungle under a green sky",
			},
			monsters = {
				E = { "goblins", "goblins and their shaman", "kobold miners", "giant rats", "cave bats", "mana slimes", "cave crawlers", "skeleton soldiers", "screaming mandrakes", "a mud golem", "mana wisps", "gremlin tinkers", "a ring of sporelings", "wasp drones", "tin soldiers", "bristle piglets" },
				D = { "hobgoblins", "goblin wolf riders", "kobolds and their foreman", "armored beetles", "giant spiders", "dire wolves", "dwarf miners", "lizardman skirmishers", "skeleton archers", "acid slimes", "razorback boars", "a mimic in a treasure room", "orc raiders and their war-drummer", "a dwarf shield wall", "trapdoor spiders", "moss tortoises", "a clay golem", "imp firestarters" },
				C = { "orcs", "an orc war band with a shaman", "lizardmen", "naga", "cave trolls", "forest elf rangers", "a dwarf shield wall", "blade mantises", "sand scorpions", "harpies", "fire elementals", "gaunt ghouls", "centaur skirmishers", "orc boar riders", "ice elf trappers", "forest elf thornblades", "dark elf poisoners", "ember widows", "a crypt bellringer and its dead", "snapping turtles" },
				B = { "ice bears", "ogres", "high orcs", "naga sirens", "dark elf stalkers", "frost trolls", "iron golems", "wraiths", "treants", "kraken spawn", "minotaur raiders", "a dwarf runesmith's hall", "two-headed hounds", "storm wolves", "barrow wights", "hornet guards", "a gremlin ringleader and its gang", "dwarf stonebreakers", "forest elf hawkcallers" },
				A = { "high orcs and a shaman", "stone golems", "wyverns", "ice elf hunters", "a dwarf forge-lord's hall", "dark elf sorceresses", "minotaurs", "grave knights", "demon knights", "a basilisk", "thunder tigers", "centaur lancers", "ice elf sentinels", "a dwarf thane's war band", "a wasp matriarch's hive", "forest elf moonbows", "dark elf shadowdancers", "ember tortoises" },
				S = { "a horde led by something that spoke", "dragon-kin", "something nobody had a name for", "a lich and its grave knights", "a demon noble's host", "an abyssal serpent", "a three-headed warhound", "a colossus", "a dwarf deep-king and its hall", "an ice elf rimesinger", "a cinder giant", "a tortoise with an island on its back", "a dark elf inquisitor" },
			},
			countries = {
				korea = {
					name = "Korea", association = "the Korean Hunters Association", capacity = 1,
					guilds = { "a mid-size guild", "a small local guild", "an Association-assembled public raid", "a guild's second strike team" },
					topGuilds = { "the Hunters Guild", "the White Tiger Guild", "the Fame Guild", "a coalition of the major guilds" },
				},
				japan = {
					name = "Japan", association = "the Japanese Hunters Association", capacity = 0.9,
					guilds = { "a Tokyo guild", "an Association raid team", "a regional guild" },
					topGuilds = { "the Draw Sword Guild", "Japan's top guilds" },
				},
				usa = {
					name = "the United States", association = "the Hunter Bureau", capacity = 1.25,
					guilds = { "a city guild", "a Bureau-contracted raid team", "a private guild" },
					topGuilds = { "the Scavenger Guild", "one of the big American guilds" },
				},
				china = {
					name = "China", association = "China's Hunter authorities", capacity = 1.05,
					guilds = { "a state raid team", "a provincial guild" },
					topGuilds = { "the state's elite Hunters" },
				},
				india = {
					name = "India", association = "India's Hunter Association", capacity = 0.85,
					guilds = { "a Mumbai guild", "an Association raid team" },
					topGuilds = { "India's strongest Hunters" },
				},
				-- (the rest of the Hunter world a life can be born in: Countries.luau. Their
				-- Associations and guilds are this game's own; canon names none of them)
				uk = {
					name = "the United Kingdom", association = "the British Hunter Association", capacity = 0.95,
					guilds = { "a London guild", "an Association raid team", "a city guild" },
					topGuilds = { "Britain's top guilds" },
				},
				france = {
					name = "France", association = "the French Hunter Bureau", capacity = 0.9,
					guilds = { "a Paris guild", "a Bureau raid team", "a regional guild" },
					topGuilds = { "France's strongest guilds" },
				},
				germany = {
					name = "Germany", association = "the German Hunter Office", capacity = 1,
					guilds = { "a city guild", "an Office raid team", "a regional guild" },
					topGuilds = { "Germany's top guilds" },
				},
				russia = {
					name = "Russia", association = "Russia's Hunter Directorate", capacity = 1,
					guilds = { "a state raid team", "a city guild" },
					topGuilds = { "the Directorate's elite Hunters" },
				},
				brazil = {
					name = "Brazil", association = "Brazil's Hunter Association", capacity = 0.85,
					guilds = { "a Sao Paulo guild", "an Association raid team", "a city guild" },
					topGuilds = { "Brazil's biggest guilds" },
				},
				canada = {
					name = "Canada", association = "the Canadian Hunter Association", capacity = 0.9,
					guilds = { "a Toronto guild", "an Association raid team", "a provincial guild" },
					topGuilds = { "Canada's top guilds" },
				},
			},
			cards = { cityGate = "hw_city_", raid = "hw_raid_", breakOut = "hw_break_", red = "hw_red_", double = "hw_double_" },

			-- AWAKENING (ORIGINAL odds: canon gives none, only that it seems random, can happen at
			-- any age, and that rank is normally fixed for life; reawakening is extremely rare)
			awakening = {
				card = "aw_wake_",
				reawakenCard = "aw_reawaken_",
				minAge = 12,
				maxAge = 44,
				byAge = { { from = 12, p = 0.02 }, { from = 15, p = 0.05 }, { from = 19, p = 0.045 }, { from = 26, p = 0.025 }, { from = 34, p = 0.012 } },
				firstWave = 2.2,
				firstWaveYears = 1,
				rankWeights = { 27, 26, 24.5, 21, 1, 0.5 },
				-- (no more second awakenings by chance: a rank goes up only through an earned
				-- RE-ASSESSMENT, below. The old cards stay for saves that had one waiting.)
				reawaken = 0,
				-- canon counts Korea's S-ranks: the 10th (Gate Year 10) was the first since the
				-- 9th (about Year 8). A Korean life measures A at most until the story's start
				-- has passed; after that, an S-rank would be Korea's 11th or later.
				rankCaps = { { country = "korea", untilYear = 10, max = 5 } },
				reawakenMaxAge = 50,
				-- RANK DAY (the user: "Rank Day at age 12 is mandatory: the child goes to the
				-- Association's exam centre, touches the orb, a cutscene reveals the rank; everyone
				-- gets a rank, E common, S very rare"). Every life is tested once: at 12, or, for
				-- a life already older when the Association opened (Gate Year 1), that year. A
				-- Korean life still can't read S before canon's 10th S-rank (rankCaps above).
				rankDay = {
					age = 12,
					fromYear = 1,
					card = "aw_rankday_",
					-- (the owner: "it's too hard to become B or C; only A and S should be on the rarer
					-- side: S once every 200 lives, A 1 in 100". E, D, C and B are all common and
					-- close to even; luck leans C and B a little, never A or S)
					weights = { 27, 26, 24.5, 21, 1, 0.5 },
					-- THE LEVELER: about 1 life in 250, the orb can't read at all (Events/RankDay)
					leveler = 0.004,
					levelerCard = "aw_leveler",
					-- THE LICENCE comes with the rank, in the same card, at one press (Events/RankDay). A
					-- life with a rank and no licence that was never asked gets rd_licence once, on
					-- its next birthday; GET MY LICENCE is on the life screen from this age on
					-- (Engine/HunterWorld.canLicence, getLicence).
					licenceAge = 12,
					licenceCard = "rd_licence",
				},
				-- RE-ASSESSMENT: a rank goes up only when it's earned. A life whose Gate record
				-- (raids, in all) and main stat have outgrown its rank is called in and measured one
				-- rank higher. Up to `sure` the letter comes the moment it's earned: D is a few
				-- Gates, C a real step, B is work (the owner: "it's too hard to become B or C",
				-- "better early game progression"). A and S stay rare: a chance a year, as they were.
				-- The Leveler is called in far more readily and climbs all the way to S.
				reassess = {
					card = "aw_reassess_",
					maxAge = 55,
					chance = 0.07,
					sure = 4, -- (a rank under this goes up for sure)
					raids = { 3, 9, 22, 30, 40 }, -- by the current rank, E .. A
					stat = { 25, 60, 120, 280, 380 },
					-- TWO RANKS AT ONCE, by the current rank (E, D, C): so many stars, and the best stat. A Gate
					-- won over your rank gives `above` stars, a clear graded A or S gives `clean`, a dare won `dare`. Once in a life
					leap = { card = "aw_double_", stars = { 6, 12, 20 }, stat = { 45, 100, 220 }, above = 2, clean = 1, dare = 1 },
					leveler = { chance = 0.5, raids = { 3, 6, 9, 13, 18 }, stat = { 40, 70, 110, 160, 230 } },
				},
				-- the Hunter classes the manhwa uses (Fighter, Mage, Assassin, Tanker, Ranger,
				-- Healer); the weights and the stat leanings are this game's
				classes = {
					{ id = "fighter", name = "Fighter", weight = 30, stats = { strength = 4, vitality = 2 } },
					{ id = "mage", name = "Mage", weight = 18, stats = { intelligence = 5, willpower = 1 } },
					{ id = "assassin", name = "Assassin", weight = 14, stats = { agility = 5, luck = 1 } },
					{ id = "tanker", name = "Tanker", weight = 14, stats = { vitality = 6, willpower = 1 } },
					{ id = "ranger", name = "Ranger", weight = 12, stats = { agility = 3, intelligence = 2 } },
					{ id = "healer", name = "Healer", weight = 12, stats = { willpower = 3, charisma = 3 } },
				},
			},

			-- THE CANON TIMELINE (the public events of the manhwa, by Gate Year; years are
			-- relative and approximate where canon is: see docs/BITLEVELING_CANON.md). Public
			-- ones reach everyone on the news; people who are there live them (firsthand).
			-- Secret events (the Double Dungeon's System, the Architect, the Monarchs' plots)
			-- are never reported: nobody in the world could know them.
			canon = {
				{ id = "first_gates", year = 0, minAge = 5, headline = "Gates are opening all over the world: tears in the air with something on the other side. Nobody knows what they are.", tone = "strange", firsthand = "cn_first_gates" },
				{ id = "awakenings", year = 0, untilYear = 1, headline = "People are waking up with strength nobody can explain. The papers have started calling them Hunters.", tone = "strange" },
				{ id = "associations", year = 1, untilYear = 2, headline = "Governments are founding Hunter Associations to license Hunters, measure Gates and sell the rights to raid them.", country = "korea", abroad = "Governments are founding Hunter Associations to license Hunters and measure Gates.", tone = "plain" },
				{ id = "kamish", year = 2, headline = "The first S-rank Gate has broken on the US West Coast. Something the news can only call a dragon. Over a hundred Hunters fought it; a handful survived.", tone = "danger", firsthand = "cn_kamish", district = "us_west", effect = { damage = { us_west = 60 } } },
				{ id = "national_level", year = 2, untilYear = 3, headline = "The survivors of the dragon are being called National Level Hunters, each worth as much as an army: America's Thomas Andre and Christopher Reed, China's Liu Zhigang, India's Siddharth Bachchan, and one more.", tone = "plain" },
				{ id = "jeju_falls", year = 6, headline = "S-rank Gate on Jeju Island: the raid failed and the Gate broke. Monsters, ants the size of cars, have overrun the island. Jeju is being evacuated.", country = "korea", abroad = "An S-rank Dungeon Break has overrun South Korea's Jeju Island.", tone = "danger", firsthand = "cn_jeju_falls", district = "jeju", effect = { lose = "jeju" } },
				{ id = "jeju_raid2", year = 7, headline = "Another raid on Jeju Island has failed. The island stays in the ants' hands.", country = "korea", abroad = "A second attempt to retake Jeju Island has failed.", tone = "danger" },
				{ id = "cha_haein", year = 8, headline = "The Association registers Korea's 9th S-rank Hunter: Cha Hae-In, a swordswoman, who joins the Hunters Guild.", country = "korea", abroad = "South Korea has registered a new S-rank Hunter, its ninth.", tone = "good" },
				{ id = "jeju_raid3", year = 9, headline = "The third raid on Jeju Island has failed. An S-rank Hunter is among the dead.", country = "korea", abroad = "A third raid on Jeju Island has failed, at the cost of an S-rank Hunter.", tone = "danger" },
				{ id = "tenth_s", year = 10, headline = "The Association confirms Korea's 10th S-rank Hunter: Sung Jinwoo, re-evaluated after years as an E-rank once called the weakest Hunter of all mankind.", country = "korea", abroad = "South Korea has registered a 10th S-rank Hunter after a rare re-evaluation.", tone = "strange" },
				{ id = "jeju_fourth", year = 11, headline = "The fourth Jeju raid, a joint Korea-Japan operation, has killed the Ant King. Eight S-rank Hunters died, among them Japan's Goto Ryuji and Korean healer Min Byung-gu. Jeju is free.", country = "korea", abroad = "A Korea-Japan raid has retaken Jeju Island. Eight S-rank Hunters are dead.", tone = "danger", effect = { restore = "jeju" } },
				{ id = "ahjin", year = 11, headline = "Sung Jinwoo founds the Ahjin Guild, with Yoo Jinho as vice-master.", country = "korea", abroad = "Korea's newest S-rank Hunter has founded a guild of his own.", tone = "plain" },
				{ id = "tokyo", year = 11, headline = "An S-rank Dungeon Break in Tokyo: giants are walking through Shinjuku. Japan is asking the world for Hunters.", country = "japan", abroad = "An S-rank Dungeon Break in Tokyo: giants in the streets. Japan is asking the world for help.", tone = "danger", firsthand = "cn_tokyo", district = "tokyo", effect = { damage = { tokyo = 70 } } },
				{ id = "tokyo_saved", year = 11, headline = "Tokyo's giants are dead. One Hunter from Korea is being credited with most of it.", tone = "good" },
				{ id = "igc", year = 11, headline = "At the International Guild Conference in the United States, National Level Hunter Christopher Reed has been found dead.", tone = "danger" },
				{ id = "go_gunhee", year = 12, headline = "Go Gunhee, chairman of the Korean Hunters Association, is dead. Woo Jinchul will lead the Association.", country = "korea", abroad = "The chairman of Korea's Hunter Association has died.", tone = "plain" },
				{ id = "seoul_gate", year = 12, headline = "The largest Gate ever recorded is hanging over Seoul. It has been opening for days. The city is being evacuated.", country = "korea", abroad = "A Gate larger than any on record has appeared over Seoul.", tone = "danger", firsthand = "cn_seoul_gate", district = { "seoul_gangnam", "seoul_mapo", "seoul_guro" }, effect = { damage = { seoul_gangnam = 30, seoul_mapo = 30, seoul_guro = 30 } } },
				{ id = "war", year = 12, headline = "Gates are opening everywhere at once. Armies of monsters, and things that command them. Every Hunter on Earth has been called up.", tone = "danger", firsthand = "cn_war", effect = { flag = "monarch_war" } },
				{ id = "rewrite", year = 12, untilYear = 13, minAge = 13, public = false, firsthand = "cn_rewrite", notIf = "world_line_kept",
					-- (a child was asked to answer the rescue team, at two)
					young = { flag = "world_line_kept", text = "For one second everything went white. Then it was a Tuesday again, and your toast was still warm." } },
			},

			-- the lines incident cards are written from ({g...} tokens; HW.tokens picks one
			-- of each, so the same kind of card reads differently every time). ORIGINAL.
			lines = {
				times = {
					"Just after the evening rush,", "At ten past two in the morning,", "In the middle of a weekday afternoon,", "On a wet Sunday morning,",
					"As the shops were closing,", "At lunchtime, with the streets full,", "Just before dawn,", "On the way home from work,",
					"During a school run,", "On a public holiday, with everyone out,",
				},
				short = true, -- (HunterWorld.tokens: one thing said about a Gate, not three)
				warnings = {
					civilian = { "You have no rank and no license. The tape is there for you.", "You're not a Hunter. Nobody expects more of you than to get clear." },
					below = { "Well under your rank. This should be routine.", "Beneath you, on paper. Most Hunters who die, die on paper." },
					even = { "It's your rank: a fair fight.", "It matches your license. This is the work you're for." },
					above = { "One rank above yours. You'd be the weakest one there.", "One rank above your license. Stay near the healers." },
					deadly = { "Two ranks or more above yours. Hunters your rank don't come back from this.", "Far beyond your rank. Everything you know says run." },
				},
				city = {
					scenes = {
						"the air in {gPlace} folded open: a Gate, {gRank}, hanging a foot off the ground like a hole in a photograph.",
						"a Gate opened in {gPlace}. A phone's reading put it at {gRank} before the police had even arrived.",
						"people in {gPlace} started screaming before anyone saw why. Then they saw it: a Gate, swirling, the height of a bus.",
					},
					byPlace = {
						station = { "the lights in {gPlace} flickered and a Gate opened on the platform, between a vending machine and the stairs. {gARank} reading." },
						plaza = { "a Gate opened in the middle of {gPlace}, beside the fountain. Tourists were photographing it before they understood." },
						parking = { "a Gate opened between two rows of cars in {gPlace}. The alarms on every car went off at once." },
						residential = { "a Gate opened in the courtyard of {gPlace}, under the laundry lines. The reading said {gRank}." },
						construction = { "a Gate opened in the foundation pit of {gPlace}. The workers were already running." },
						park = { "a Gate opened among the trees in {gPlace}. Birds went up all at once." },
					},
					crowd = {
						"Police are taping off the street. An Association measurement van is on its way. Most people are walking, fast, the way the drills taught them.",
						"Phones up, voices high, an officer with a megaphone. The emergency alert buzzes in every pocket at once.",
						"Shops are pulling their shutters down. Somebody's crying. Somebody else is livestreaming.",
					},
					crowdCrisis = {
						"There's no cordon yet. There aren't enough officers. The emergency alert says help is 'being dispatched'. People are running in every direction.",
						"It's the third Gate in the city this week and everyone knows the Association is stretched. Nobody waits for instructions; they just run.",
						"The emergency alert went out late. The crowd has become a crush at the crossing.",
					},
				},
				["break"] = {
					scenes = {
						"the Gate in {gPlace} broke before anyone got to it. {gMonster} came out of it into the street.",
						"sirens everywhere. A Gate in {gPlace} went unattended too long, and now {gMonster} are loose between the buildings.",
						"the ground shook, a Gate in {gPlace} split wide, and {gMonster} poured out.",
					},
					byPlace = {
						station = { "a Gate on the platforms under {gPlace} broke. {gMonster} are coming up the escalators." },
						residential = { "a Gate in the courtyard of {gPlace} broke. {gMonster} are in the stairwells." },
					},
					crowd = {
						"The emergency broadcast is on every screen: shelter in place or head away from the noise. Hunters are on their way.",
						"People are running past you. An officer is shouting directions nobody can hear.",
						"A car has been flipped across the road. You can hear Hunters' radios somewhere, but not close enough.",
					},
					crowdCrisis = {
						"No Hunters yet. The broadcast keeps repeating that teams are 'en route'. It has been repeating that for twenty minutes.",
						"The Association's response is spread over three incidents across the city. This street is not first on the list.",
						"Nobody is coming soon. The people around you seem to understand that at the same moment you do.",
					},
				},
				raid = {
					-- who called, by how the Hunter gets into Gates (hunterWorld.affiliation)
					byCall = {
						roster = {
							"{gAssoc} put {gARank} Gate at {gPlace} on the open roster. Nobody bought it, and there's room for your name.",
							"a text from {gAssoc}: {gARank} Gate at {gPlace}, and no guild wants it. Assembly at six.",
							"a new card on {gAssoc}'s board: {gPlace}, {gRank}. There's room at the bottom.",
						},
						guild = {
							"your guild bought {gARank} Gate at {gPlace}. Your name is on the strike list.",
							"the guild master outbid {gGuild} for a Gate in {gPlace}: {gRank}. Briefing at seven.",
							"the license came overnight: {gARank} Gate at {gPlace}. You're on the strike team.",
						},
						own = {
							"{gARank} Gate at {gPlace} is going for {gFee} million won. {gGuild} is circling it. Your people look at you.",
							"a Gate in {gPlace}, {gRank}: {gFee} million won for the license, until noon. Your money, your signature.",
							"your vice-master puts a printout on the desk: {gPlace}, {gRank}, {gFee} million. 'We can clear it.'",
						},
					},
					scenes = {
						"{gGuild} needs Hunters for {gARank} Gate in {gPlace}. Your phone buzzes: you're on the list.",
						"the Association posted a public raid: {gARank} Gate at {gPlace}, opened yesterday. They want licensed Hunters by morning.",
						"{gGuild} bought the raid rights to a Gate in {gPlace}, {gRank}, and they're short a few people. Their recruiter called you directly.",
					},
					crowd = {
						"Inside, the reports say: {gEnv}, and {gMonster}. Electronics die past the entrance, so the miners bring pickaxes.",
						"The briefing is short: {gEnv}, {gMonster}, the boss probably in the deepest chamber. The Gate closes about an hour after the boss dies.",
						"A healer, a tank, two mages and whoever else signs up. The collection team waits outside with crates for the mana crystals.",
					},
					crowdCrisis = {
						"The guild is sending fewer Hunters than it should; three other Gates are open this week. {gEnv}, {gMonster}.",
						"It's the fourth raid this month. Half the team is exhausted. {gEnv}, and {gMonster}.",
					},
				},
				red = {
					scenes = {
						"The raid went into {gPlace}'s Gate on an ordinary morning. Twenty minutes in, someone looked back and the entrance was gone, and the sky had turned the color of a wound.",
						"Snow. There wasn't supposed to be snow. Behind the raid party the Gate had gone red and closed.",
					},
					crowd = {
						"Time runs wrong in here: the old reports say a day inside for every hour outside.",
						"No radio, no signal. The cold is the first thing that starts killing people.",
					},
				},
				double = {
					scenes = {
						"The boss of {gPlace}'s Gate went down easily. Too easily. Behind its throne there's a second entrance, cut into the rock, older than the dungeon around it.",
						"The raid on {gPlace}'s Gate was finished. Then someone found a passage that wasn't on any map, and at the end of it, a door.",
					},
					crowd = {
						"Someone wants to go through: undiscovered rooms mean crystals nobody has claimed. Someone else wants to call the Association. Everyone is whispering.",
						"Nobody has heard of this happening outside rumors. The air through the door is cold and very still.",
					},
				},
			},
		},
	},
}

for _, place in EverydayPlaces do
	table.insert(spec.places, place)
end

return spec
