--[[
	THE HOUSES (BitLeveling, ORIGINAL GAME CONTENT): every family name the Family Name spin can
	land (server/Surnames.luau), and what each one is.

	Six tiers. COMMON names are ordinary surnames from Korea and the rest of the world, each
	with a line of its own (what the name means, or what it is like to carry it). Every name in
	the five tiers above is a HOUSE, and no two houses are alike: each has a seat (where the
	family is from), its words, a crest, its own history, a perk nobody else has, a keepsake,
	an elder, and its own story cards that only a life carrying the name ever sees
	(Events/House_Stories.luau).

		Known          a family its neighbourhood or its trade knows        Houses_Known.luau
		Old House      a line older than the Gates, with centuries behind it Houses_Old.luau
		Hunter Family  a family the Gates remade                             Houses_Hunter.luau
		Storied        a name the whole country knows                        Houses_Storied.luau
		First Line     the families of the very first Gate Year              Houses_Storied.luau

	CANON. Solo Leveling names a few dozen people and no houses. Every house here is this
	game's own; none is a canon character's family, and none claims a canon event, guild or
	person. Common names can be anyone's (there are many Kims), and carry no trait. The Gate
	world's own facts in these histories are canon's: Gates, breaks, Hunter ranks E to S, the
	Association, mana crystals, raids. Who these families were inside that world is original.

	A house spec (the Houses_*.luau files return lists of them):
		{ "Name", "kind",
		  seat = "where", motto = "its words", crest = "shape:charge:field:ink",
		  elder = "who keeps the house", keepsake = "the thing it hands down", known = "what it is known for",
		  lore = "its history",
		  perk = { "Perk name", { effects } },
		  card = { title, age, era?, text, choices },      -- its own story, in childhood
		  later = { title, age, era?, text, choices },     -- the upper tiers: the name, tested
		}
	`kind` is one of Houses.kinds. A crest is a shape (round shield diamond hex banner arch
	square), a charge (client/UI/HouseCrest.luau draws them) and two colours of Houses.palette.

	What this module returns: { surnames = pack.surnames, traits = { [id] = def },
	cards = { ... }, codex = { ... }, list = { house... }, byName, kinds, palette, tiers }.
]]

local Houses = {}

-- ── tiers (ids stay what saved rolls already use; the weights are the odds, in percent) ──
Houses.tiers = {
	{ id = "common", name = "Common", weight = 60, color = { 190, 190, 196 }, desc = "An ordinary family name, with a line of its own. No perk." },
	{ id = "uncommon", name = "Known", weight = 24, color = { 120, 200, 140 }, desc = "A family its street or its trade knows. Every one has its own crest, words, history and a small perk." },
	{ id = "rare", name = "Old House", weight = 10.2, color = { 100, 160, 240 }, desc = "A line older than the Gates. Its own crest, words and history, a perk worth having, and a story of its own." },
	{ id = "epic", name = "Hunter Family", weight = 4.2, color = { 180, 110, 240 }, desc = "A family the Gates remade. A perk that matters in a fight, a keepsake, and two stories of its own." },
	{ id = "legendary", name = "Storied", weight = 1.3, color = { 255, 196, 80 }, desc = "A name the whole country knows. A strong perk, and a name that walks into the room before you do." },
	{ id = "mythic", name = "First Line", weight = 0.3, color = { 255, 110, 96 }, desc = "One of the families of the first Gate Year. The rarest names there are, with the strongest perks." },
}
Houses.pityAt = 10
Houses.pityTier = "rare"

-- how much a house's perk may be worth at each tier (tests/houses_check.luau adds a perk up:
-- 1 a stat point, 2 a million won of a start... see `worth` below)
Houses.budget = { uncommon = { 2, 4.5 }, rare = { 4, 7 }, epic = { 6.5, 11.5 }, legendary = { 11, 16 }, mythic = { 16, 22 } }

Houses.kinds = {
	scholar = "A house of scholars",
	martial = "A martial house",
	craft = "A house of makers",
	trade = "A trading family",
	healer = "A family of healers",
	land = "A family of the land",
	sea = "A family of the sea",
	shrine = "Keepers of an old place",
	office = "A family in public service",
	stage = "A family of performers",
	table = "A family that feeds people",
	road = "A family of the roads",
	hunter = "A Hunter family",
	porter = "A family of the raid lines",
	guild = "A guild family",
	rescue = "A family of rescuers",
	press = "A family of the news",
	works = "A family of engineers",
}

Houses.palette = {
	navy = { 34, 52, 98 }, azure = { 58, 126, 214 }, sky = { 132, 190, 236 }, teal = { 38, 134, 138 }, jade = { 78, 168, 124 },
	moss = { 96, 122, 62 }, pine = { 30, 82, 60 }, gold = { 226, 180, 72 }, amber = { 232, 142, 52 }, rust = { 172, 84, 48 },
	crimson = { 178, 44, 52 }, rose = { 220, 124, 142 }, plum = { 104, 54, 108 }, violet = { 140, 104, 214 }, slate = { 84, 94, 112 },
	ink = { 26, 28, 38 }, cream = { 240, 230, 206 }, silver = { 198, 204, 214 }, white = { 246, 246, 248 }, sand = { 204, 176, 128 },
}

--[[ COMMON NAMES: { name, its line, weight }. Korean names come up more often (the game is
	set in Seoul); the rest of the world's are the families that came for the Gates' work, or
	were always here. Meanings are the usual ones given for each name. ]]
local COMMON = {
	-- Korea
	{ "Kim", "'Gold'. One Korean in five. Nobody has ever asked you which Kims.", 9 },
	{ "Lee", "The plum tree's name. Half the class turned round when the teacher said it.", 9 },
	{ "Park", "From 'bak', a gourd, after a king who hatched from one. Every Park claims him.", 9 },
	{ "Choi", "'Lofty'. Said to be the most stubborn name in the country, by people who lost the argument.", 8 },
	{ "Jung", "An old state's name, carried by families who never saw it.", 8 },
	{ "Kang", "'Ginger'. Sharp, the saying goes, and good for you in small amounts.", 7 },
	{ "Cho", "A kingdom's name, a long way from home. The family tree fills a wall.", 7 },
	{ "Yoon", "'Governor'. Somebody upstream of you ran a province, and nobody since.", 7 },
	{ "Jang", "'To draw a bow'. An archer's name in a country that still wins at it.", 7 },
	{ "Lim", "'Forest'. Two trees side by side, when it's written the old way.", 7 },
	{ "Han", "The country's own name. Hard to misspell, impossible to stand out with.", 7 },
	{ "Oh", "An old southern kingdom's name. Shortest signature in the building.", 6 },
	{ "Seo", "'Unhurried'. The family is punctual out of spite.", 6 },
	{ "Shin", "'To report'. Fitting, in a city where everyone has the Association's number saved.", 6 },
	{ "Kwon", "'Authority', and before that the weight on a merchant's scale.", 6 },
	{ "Hwang", "'Yellow', the colour of the centre of the old maps.", 6 },
	{ "Ahn", "'Peace'. A name that has been said hopefully for two thousand years.", 6 },
	{ "Song", "A dynasty's name. The family motto is somewhere in a drawer.", 6 },
	{ "Jeon", "'Whole'. Your grandmother says the family always finishes what's on the plate.", 6 },
	{ "Hong", "'Flood'. A great deal of water, written with three strokes of it.", 6 },
	{ "Yoo", "'Willow'. Bends in the wind, your uncle says, and is still there after.", 6 },
	{ "Go", "'Tall'. No relation to anybody's height.", 5 },
	{ "Moon", "'Writing'. The family has produced four teachers and one terrible poet.", 5 },
	{ "Yang", "'Bridge beam'. Something that holds other things up and gets no thanks.", 5 },
	{ "Son", "'Grandchild'. Someone's descendants, which is true of everyone.", 5 },
	{ "Bae", "A name with one clan and a hundred branches, all of whom send cards.", 5 },
	{ "Baek", "'White'. The plain colour of the clothes the whole country once wore.", 5 },
	{ "Heo", "'To allow'. Your family says yes to things and regrets it by Thursday.", 5 },
	{ "Nam", "'South'. Somebody came up from there once, and the name stayed pointed back.", 5 },
	{ "Sim", "'Deep'. Quiet at the table. Remembers everything.", 5 },
	{ "Kwak", "'The outer wall'. The part of a city that meets trouble first.", 5 },
	{ "Sung", "'To accomplish'. A name that reads like a parent's expectations.", 4 },
	{ "Cha", "'Cart'. A family that has always been on its way somewhere.", 4 },
	{ "Joo", "'Vermilion', the red of seals and palace gates.", 4 },
	{ "Woo", "After a king who tamed a flood by working thirteen years without going home.", 4 },
	{ "Koo", "'To have what is needed'. The family garage agrees.", 4 },
	{ "Min", "A small clan with a long memory and one very good recipe.", 4 },
	{ "Ryu", "Also 'willow': the spelling that argues with the other spelling at reunions.", 4 },
	{ "Jin", "'To set out in order'. Shoes in a row by the door, always.", 4 },
	{ "Ji", "'Pond'. Still water. Your family does not raise its voice.", 4 },
	{ "Do", "'The capital'. A city family, as far back as anyone bothered to write down.", 4 },
	{ "Ma", "'Horse'. Fast walkers, every one of you.", 4 },
	{ "Hyun", "'Dark, deep'. The colour of the sky an hour before dawn.", 3 },
	{ "Cheon", "'A thousand'. A family that counts things.", 3 },
	{ "Won", "'The first, the source'. Also the money, which you hear about constantly.", 3 },
	{ "Sin", "The same name as Shin, spelled the way the passport office decided.", 2 },
	{ "Yi", "The same name as Lee, spelled the way a grandfather insisted on.", 2 },
	{ "Rhee", "Lee again, spelled by an ancestor who studied abroad and came back with opinions.", 2 },
	{ "Pak", "Park, without the r nobody pronounces anyway.", 2 },
	{ "Jeong", "Jung, by the official spelling. The family uses both and corrects each other.", 2 },
	{ "Chung", "Jung once more. Three spellings, one clan, a standing argument.", 2 },
	{ "Jo", "Cho, with the letter the consonant actually starts with.", 2 },
	{ "Yun", "Yoon, in three letters. Fits on any form.", 2 },
	{ "Im", "Lim, as the capital says it: the forest with its first letter worn off.", 2 },
	{ "Suh", "Seo, as an aunt in another country spells it on parcels.", 2 },
	{ "Ko", "Go, the old way. Still tall.", 2 },
	{ "Paik", "Baek, on a doctor's brass plate from sixty years ago.", 2 },
	-- Japan
	{ "Sato", "The most common name in Japan. Your family here runs to four.", 1 },
	{ "Suzuki", "'Bell tree'. The second most common name in Japan, and proud of second.", 1 },
	{ "Takahashi", "'High bridge'. Came over for a contract, stayed for the food.", 1 },
	{ "Tanaka", "'In the rice field'. The plainest name there is, your father says, and the best.", 1 },
	{ "Watanabe", "'The crossing'. A ferryman's name, a long way inland.", 1 },
	{ "Ito", "A wisteria name: one of the old families' many, many cousins.", 1 },
	{ "Yamamoto", "'The foot of the mountain'. Where sensible people build.", 1 },
	{ "Nakamura", "'The middle village'. Not the upper one, not the lower one.", 1 },
	{ "Kobayashi", "'Small forest'. Enough trees to get lost in if you try.", 1 },
	{ "Yoshida", "'Lucky rice field'. The luck is debated at every family dinner.", 1 },
	{ "Yamada", "'Mountain field'. The name on the sample form at every office in Japan.", 1 },
	{ "Sasaki", "A northern name. Your family calls Seoul winters 'mild'.", 1 },
	{ "Inoue", "'Above the well'. Whoever lived there knew everyone's business.", 1 },
	{ "Kimura", "'Tree village'. Carpenters, somewhere back there.", 1 },
	{ "Hayashi", "'Grove'. Lim's cousin across the water, written with the same two trees.", 1 },
	{ "Mori", "'Forest', the deep kind, with a shrine in it.", 1 },
	{ "Ishikawa", "'Stone river'. Patient people.", 1 },
	{ "Ogawa", "'Small river'. It gets where it's going.", 1 },
	-- China, Vietnam
	{ "Wang", "'King'. About a hundred million people share it, none of them royalty.", 1 },
	{ "Li", "The plum again: the commonest name on earth, give or take a Wang.", 1 },
	{ "Zhang", "'To draw a bow'. The same archer as the Jangs, a thousand years apart.", 1 },
	{ "Chen", "An old state's name. The family restaurant has had it over the door since before the Gates.", 1 },
	{ "Huang", "'Yellow', like the Hwangs: one character, read two ways.", 1 },
	{ "Zhao", "First in the old book of a hundred family names, and never lets anyone forget it.", 1 },
	{ "Wu", "The kingdom the Ohs are named for, in its own language.", 1 },
	{ "Zhou", "'All the way around'. A dynasty's name, eight hundred years of it.", 1 },
	{ "Xu", "'Unhurried', like the Seos: the same character, another shore.", 1 },
	{ "Sun", "'Grandchild'. Also a general who wrote the only book on war everyone quotes.", 1 },
	{ "Zhu", "'Vermilion'. An emperor's family name, once, and a noodle shop's now.", 1 },
	{ "Guo", "'The outer wall', like the Kwaks. Somebody has to stand there.", 1 },
	{ "Lin", "The forest, a third time. Three countries, one pair of trees.", 1 },
	{ "Gao", "'Tall'. See the Gos.", 1 },
	{ "Luo", "'A net for birds'. A family that catches things.", 1 },
	{ "Nguyen", "Four Vietnamese families in ten. The other six know a Nguyen.", 1 },
	{ "Tran", "A dynasty that turned back three invasions. Your family sells phone cases.", 1 },
	{ "Pham", "An old southern name. The pho place by the station is your aunt's.", 1 },
	-- the English-speaking world
	{ "Smith", "The metalworker. The commonest name in English, hammered flat by use.", 1 },
	{ "Jones", "'John's child'. Wales has more of you than sheep, the joke goes.", 1 },
	{ "Taylor", "A cutter of cloth. Your family cannot hem a trouser leg between them.", 1 },
	{ "Brown", "Named for somebody's hair, eight hundred years ago.", 1 },
	{ "Wilson", "'Will's child'. Which Will is lost to history.", 1 },
	{ "Walker", "A fuller: someone who trod new cloth in a trough to thicken it. Honest work.", 1 },
	{ "Wright", "A maker of things. Wheels, carts, ships; your family, spreadsheets.", 1 },
	{ "Clark", "'The clerk': the one in the village who could read.", 1 },
	{ "Baker", "Exactly what it says. The gift skipped your generation.", 1 },
	{ "Cooper", "A barrel maker. Nobody alive in the family has seen a barrel made.", 1 },
	{ "Carter", "A hauler of goods. The moving-van company is, in fact, yours.", 1 },
	{ "Miller", "Whoever ground the village's grain and was accused of keeping some.", 1 },
	{ "Turner", "A lathe worker. Things came out round.", 1 },
	{ "Parker", "A keeper of a lord's park. You have never owned a garden.", 1 },
	{ "Mason", "A worker of stone. Your family notices bad brickwork on holiday.", 1 },
	{ "Fletcher", "A maker of arrows. A trade the Gates, of all things, brought back.", 1 },
	{ "Chandler", "A candle maker. A good name to have in a blackout.", 1 },
	{ "Sawyer", "One end of a two-man saw. The other end's name is lost.", 1 },
	{ "Fisher", "It was that or 'Farmer'.", 1 },
	{ "Shepherd", "A keeper of sheep. Your mother says it explains her patience.", 1 },
	{ "Hall", "Somebody who worked at the big house and came home with the name.", 1 },
	{ "Green", "The family lived by the village green. That's the whole story.", 1 },
	{ "Young", "The younger of two men with one name, a very long time ago.", 1 },
	{ "Evans", "'John's child' again, the Welsh way round.", 1 },
	{ "Murphy", "'Sea warrior', in Irish. Your family gets seasick on ferries.", 1 },
	{ "Kelly", "'Bright-headed', or 'troublesome'. The family votes for the first.", 1 },
	{ "Campbell", "'Crooked mouth'. A nickname that outlived the man by nine centuries.", 1 },
	{ "Stewart", "A steward: the one who ran the household while the lord was away.", 1 },
	-- Spain, Latin America, Portugal, Brazil
	{ "Garcia", "So old nobody is sure what it meant. 'Bear', maybe. Maybe 'young'.", 1 },
	{ "Rodriguez", "'Rodrigo's child'. He must have had a great many.", 1 },
	{ "Martinez", "'Martin's child': a soldier's name passed down as a peaceful one.", 1 },
	{ "Lopez", "'Child of the wolf'. Nobody in the family has ever seen one.", 1 },
	{ "Hernandez", "'Hernando's child'. A traveller's name; it has been everywhere.", 1 },
	{ "Torres", "'Towers'. The family lived near some. Now it lives in one, eleventh floor.", 1 },
	{ "Flores", "'Flowers'. Your grandmother's balcony keeps the name honest.", 1 },
	{ "Rivera", "'The riverbank'. A family that settles near water wherever it lands.", 1 },
	{ "Reyes", "'Kings'. Given to children born on the feast of the three of them.", 1 },
	{ "Morales", "'Mulberry trees'. Silk farmers, somewhere far back.", 1 },
	{ "Castillo", "'Castle'. Somebody guarded one.", 1 },
	{ "Herrera", "'The ironworks'. Smiths, the Spanish way of saying it.", 1 },
	{ "Mendoza", "'Cold mountain', in Basque. The family has not been cold in generations.", 1 },
	{ "Molina", "'The mill'. Millers again: every language has them.", 1 },
	{ "Delgado", "'Slender'. A nickname. The family resemblance has not held.", 1 },
	{ "Cruz", "'The cross'. A family that lived at the crossroads.", 1 },
	{ "Romero", "A pilgrim who had been to Rome and would not stop mentioning it.", 1 },
	{ "Silva", "'The woods'. Portugal's most common name: a whole nation from the forest.", 1 },
	{ "Santos", "'Saints'. All of them at once, to be safe.", 1 },
	{ "Oliveira", "'The olive grove'. Your uncle has opinions about bottled oil.", 1 },
	{ "Pereira", "'The pear tree'. There was one by the door.", 1 },
	{ "Costa", "'The coast'. A family that keeps moving until it can see water.", 1 },
	{ "Ferreira", "'The iron mine'. Smiths, in Portuguese.", 1 },
	{ "Carvalho", "'Oak'. Slow to grow, your grandfather says, and hard to move.", 1 },
	-- France, Germany, Italy, the Low Countries
	{ "Martin", "France's commonest name: a soldier who cut his cloak in half for a stranger.", 1 },
	{ "Dubois", "'Of the wood'. The French forest family.", 1 },
	{ "Lefebvre", "'The smith', in old French. Spelled to be difficult.", 1 },
	{ "Fournier", "The keeper of the village oven. Everyone's bread, one fire.", 1 },
	{ "Mercier", "A seller of ribbons, thread and buttons. Small things, a good living.", 1 },
	{ "Fontaine", "'The spring'. Whoever lived by the water.", 1 },
	{ "Chevalier", "'Knight'. A nickname, the family admits, for a man with a big horse.", 1 },
	{ "Rousseau", "'Red-haired'. One cousin a generation still is.", 1 },
	{ "Schmidt", "The smith, in German. They are everywhere, in every tongue.", 1 },
	{ "Schneider", "'The cutter': a tailor. See the Taylors.", 1 },
	{ "Weber", "'Weaver'. The loom is long gone; the patience for knots is not.", 1 },
	{ "Meyer", "A steward of someone else's land. Careful with money ever since.", 1 },
	{ "Wagner", "A wagon maker. Your family judges other people's parking.", 1 },
	{ "Becker", "Baker, with a German accent.", 1 },
	{ "Schulz", "The village headman, who collected what was owed. Not a popular ancestor.", 1 },
	{ "Koch", "'Cook'. For once, the name still fits: ask about the dumplings.", 1 },
	{ "Richter", "'Judge'. The family settles its arguments by vote. He would be appalled.", 1 },
	{ "Zimmermann", "A carpenter: 'the room man'. He built them.", 1 },
	{ "Vogel", "'Bird'. For someone who sang, or someone who wouldn't stop talking.", 1 },
	{ "Keller", "The keeper of the cellar and its stores. Trusted with the keys.", 1 },
	{ "Rossi", "'The red-heads'. Italy's commonest name; mostly dark-haired by now.", 1 },
	{ "Ferrari", "'Smiths'. Yes, like the car. No, no relation.", 1 },
	{ "Esposito", "'Set down': the name given to foundlings in Naples. The family carries it with its chin up.", 1 },
	{ "Colombo", "'Dove'. A gentle name for a loud family.", 1 },
	{ "Ricci", "'Curly'. The hair comes and goes by generation.", 1 },
	{ "Marino", "'Of the sea'. A sailor, or someone who lived where he could watch them.", 1 },
	{ "Gallo", "'Rooster'. Up first, heard by everyone.", 1 },
	{ "Fontana", "'The fountain'. The Italian side of the Fontaines.", 1 },
	{ "De Vries", "'The Frisian'. Whoever came down from the north and never lost the accent.", 1 },
	{ "Jansen", "'Jan's child'. The Dutch Jones.", 1 },
	-- the north and the east of Europe
	{ "Johansson", "'Johan's child'. Sweden's Jones. There is one in every language.", 1 },
	{ "Andersson", "'Anders's child'. A name like a clean white wall.", 1 },
	{ "Hansen", "'Hans's child'. Denmark and Norway share it without quarrelling.", 1 },
	{ "Berg", "'Mountain'. One syllable, like the thing.", 1 },
	{ "Virtanen", "'Of the stream'. Finland's commonest name, and its quietest.", 1 },
	{ "Ivanov", "'Ivan's child'. The name on Russia's sample forms.", 1 },
	{ "Smirnov", "'The quiet one'. Named for a baby who slept through the night.", 1 },
	{ "Kuznetsov", "'The smith's child'. Them again.", 1 },
	{ "Sokolov", "'Falcon'. Someone kept one, or looked like one.", 1 },
	{ "Volkov", "'Wolf'. A name given to keep real ones away.", 1 },
	{ "Morozov", "'Frost'. A winter child. Your family thinks Seoul is a warm posting.", 1 },
	{ "Novak", "'The newcomer'. Whoever moved to the village last. It stuck for six centuries.", 1 },
	{ "Kowalski", "'The smith's'. Poland's entry in the long list.", 1 },
	{ "Horvat", "'The Croat'. A name you only get by leaving.", 1 },
	{ "Popescu", "'The priest's child'. Romania is full of them.", 1 },
	{ "Papadopoulos", "'The priest's child', in Greek, with every syllable intact.", 1 },
	{ "Nagy", "'Big'. Hungarians put the family name first too: you fit right in.", 1 },
	-- South Asia
	{ "Sharma", "'Comfort, shelter'. A scholar's name. Homework was never optional.", 1 },
	{ "Patel", "The village headman who kept the land records. Good with accounts since.", 1 },
	{ "Singh", "'Lion'. Taken as a name by millions so that no one could tell a man's rank by it.", 1 },
	{ "Kumar", "'Prince', or simply 'son'. The second half of a name that became a first.", 1 },
	{ "Gupta", "'Protected'. An old empire had the name; so does the shop on your corner.", 1 },
	{ "Khan", "'Leader'. A title that travelled from the steppe to everywhere.", 1 },
	{ "Das", "'One who serves'. A humble name, worn proudly.", 1 },
	{ "Mehta", "'The accountant'. Trusted with other people's ledgers.", 1 },
	{ "Verma", "'Armour'. A soldier's name that has been peaceful for some time.", 1 },
	{ "Joshi", "An astrologer: the one who read the calendar and named the lucky days.", 1 },
	{ "Rao", "'King', as a courtesy. Every Rao's ancestor was at least important locally.", 1 },
	{ "Desai", "The keeper of a district. A tidy family.", 1 },
	{ "Nair", "A soldiering name from the far south-west of India. Good posture runs in it.", 1 },
	{ "Fernando", "A Portuguese name that washed up in Sri Lanka and put down roots.", 1 },
	{ "Rahman", "'Merciful'. A name that asks something of the person carrying it.", 1 },
	{ "Chowdhury", "'Holder of four'. Landlords once. Tenants now, like everyone.", 1 },
	-- the Middle East, Turkey, Iran
	{ "Haddad", "'Blacksmith', in Arabic. The list never ends.", 1 },
	{ "Najjar", "'Carpenter'. Your grandfather could still cut a joint by eye.", 1 },
	{ "Mansour", "'The victorious'. A hopeful thing to name a family.", 1 },
	{ "Hakim", "'The wise', or 'the physician'. Either way, people asked him things.", 1 },
	{ "Sabbagh", "'The dyer'. Hands a different colour every week.", 1 },
	{ "Nasser", "'The helper'. A name with a job attached.", 1 },
	{ "Saleh", "'Upright'. No pressure.", 1 },
	{ "Khoury", "'Priest'. A village's one educated man, some generations back.", 1 },
	{ "Yilmaz", "'Undaunted'. Turkey's commonest name, chosen when names were handed out.", 1 },
	{ "Kaya", "'Rock'. Short, like most things that last.", 1 },
	{ "Demir", "'Iron'. Not a smith, for once: just the metal.", 1 },
	{ "Yildiz", "'Star'. Chosen from a list in 1934 by someone with good taste.", 1 },
	{ "Arslan", "'Lion'. The Singhs' cousin, by meaning.", 1 },
	{ "Karimi", "'The generous'. Guests do not leave your family's flat hungry.", 1 },
	{ "Hosseini", "A name that says who your people follow. Common as bread in Iran.", 1 },
	{ "Cohen", "'Priest', three thousand years running. The oldest job title still in use as a name.", 1 },
	{ "Mizrahi", "'From the east'. East of where depends on who was asking.", 1 },
	-- Africa
	{ "Adeyemi", "'The crown suits me', in Yoruba. A name with its shoulders back.", 1 },
	{ "Okonkwo", "A boy born on Nkwo market day. The family still shops on a schedule.", 1 },
	{ "Mensah", "'Third-born'. In Ghana, your name can be a head count.", 1 },
	{ "Nkosi", "'Chief'. A clan name, and a way of saying thank you.", 1 },
	{ "Ndlovu", "'Elephant'. A praise name: it means the family is hard to push over.", 1 },
	{ "Mwangi", "A Kikuyu name, one of the commonest in Kenya. Runners, your coach assumed.", 1 },
	{ "Otieno", "'Born at night'. Luo names tell you the hour.", 1 },
	{ "Abebe", "'He has flourished'. An Ethiopian father's name, carried as a family's.", 1 },
	{ "Tesfaye", "'My hope'. Somebody's, once, and yours to keep up.", 1 },
	{ "Diallo", "'Bold'. A Fula name found from Senegal to Sudan, and now Seoul.", 1 },
	{ "Traore", "A warrior clan's name from Mali. The stories come with it.", 1 },
	{ "Balogun", "'War chief'. A Yoruba title that became a surname and kept its volume.", 1 },
	{ "Eze", "'King', in Igbo. Your grandmother uses it as an instruction.", 1 },
	{ "Bello", "'Helper'. A Fula name, older than the borders it crosses.", 1 },
	{ "Kamau", "'Quiet warrior'. The quiet part is honoured more than the other.", 1 },
	{ "Dlamini", "A royal clan's name in Eswatini. Every Dlamini is, technically, somebody.", 1 },
	-- South-east Asia, the Pacific
	{ "Wijaya", "'Victory'. An Indonesian name with an empire behind it.", 1 },
	{ "Santoso", "'Peaceful'. Javanese, and meant.", 1 },
	{ "Kusuma", "'Flower'. A formal word for one, the kind used in poems.", 1 },
	{ "Hidayat", "'Guidance'. A name given as a wish.", 1 },
	{ "Bautista", "'The baptist'. A Filipino family, and a very large one.", 1 },
	{ "Aquino", "From a town in Italy, by way of Spain, by way of Manila.", 1 },
	{ "Dela Cruz", "'Of the cross'. The name on the Philippines' sample forms.", 1 },
	{ "Saetang", "'Of the Tang clan': a Chinese family that became a Thai one and kept the receipt.", 1 },
	{ "Tamati", "A Maori form of 'Thomas'. The family tree goes back to a canoe.", 1 },
	{ "Kealoha", "'The loved one', in Hawaiian. A name that is a greeting.", 1 },
	-- the rest of the Hunter world: names of the countries a life can be born in (Countries.luau)
	{ "Tremblay", "'Aspen grove', in old French. The commonest name in Quebec: every class had three.", 1 },
	{ "Gagnon", "Once a nickname for a guard dog. Loyal, stubborn, and very hard to wake.", 1 },
	{ "Roy", "'The king', in old French. The kingdom is a duplex with stairs on the outside.", 1 },
	{ "Bouchard", "A butcher's name, or a loudmouth's. The family argues about which, loudly.", 1 },
	{ "Cote", "'The hillside'. No Cote in living memory has lived on flat ground.", 1 },
	{ "Gauthier", "'Ruler of the army'. These days it runs a hockey team of nine-year-olds.", 1 },
	{ "Lavoie", "'The road'. Somebody lived beside it, and somebody always leaves on it.", 1 },
	{ "Bernard", "'Brave as a bear'. France's second name, which it takes personally.", 1 },
	{ "Petit", "'Small'. The family is, without one exception, very tall.", 1 },
	{ "Durand", "'The one who lasts'. Durands have outlived every car they ever owned.", 1 },
	{ "Leroy", "'The king's man'. Which king, and what for, nobody wrote down.", 1 },
	{ "Girard", "'Strong spear', in old Frankish. Now a family of librarians.", 1 },
	{ "Bonnet", "A cap. Somebody's best hat, eight hundred years ago, became a name.", 1 },
	{ "Lambert", "'Bright land'. The family farm is a window box, but it is a bright one.", 1 },
	{ "Muller", "The miller: Germany's commonest name. Somewhere a stream still turns the wheel.", 1 },
	{ "Fischer", "The fisherman. Your grandfather still goes out at dawn, for the quiet.", 1 },
	{ "Hoffmann", "'The man of the farmyard': a steward who ran the yard and kept the books.", 1 },
	{ "Klein", "'Small'. Said of a youngest son long ago; the family stayed fond of the joke.", 1 },
	{ "Wolf", "One syllable, one animal. A bold child's nickname, kept for six hundred years.", 1 },
	{ "Neumann", "'The new man'. The family has been new in town since the thirteen hundreds.", 1 },
	{ "Popov", "'The priest's son'. A cousin of the Popescus, a long way further north.", 1 },
	{ "Petrov", "'Peter's son': Peter means 'rock', and the family acts like it.", 1 },
	{ "Vasiliev", "'Vasily's son', from an old word for 'kingly'. The kingdom was a bakery.", 1 },
	{ "Novikov", "'The newcomer's son'. The newcomer arrived about five hundred years ago.", 1 },
	{ "Fedorov", "'Fyodor's son': 'a gift', in Greek. Your grandmother says it still applies.", 1 },
	{ "Lebedev", "'Swan'. For somebody graceful, or somebody with a very long neck.", 1 },
	{ "Pavlov", "'Pavel's son'. A bell rings at every Pavlov dinner; it is a family joke.", 1 },
	{ "Kozlov", "'The goat's'. A goatherd somewhere back there, or a man with a fine beard.", 1 },
	{ "Souza", "From a river in the north of Portugal. Brazil has more Souzas than it had pebbles.", 1 },
	{ "Rodrigues", "'Rodrigo's child', the Portuguese way: a cousin to every Rodriguez.", 1 },
	{ "Alves", "'Alvaro's child'. There is an Alvaro in every generation, to be safe.", 1 },
	{ "Lima", "A river in Portugal, a city in Peru, and your uncle's car repair shop.", 1 },
	{ "Gomes", "'A man', plainly. Plain and strong, like the family's coffee.", 1 },
	{ "Ribeiro", "'The stream'. A family that settles by running water, and swims in it.", 1 },
	{ "Almeida", "From the Arabic for 'the table'. There is always room at this one.", 1 },
	{ "Barbosa", "'Bearded'. The beards come and go; the name stays.", 1 },
	{ "Rocha", "'Rock'. The family is famously hard to move.", 1 },
}

--[[ WHOSE NAMES THEY ARE: the common names of each country a life can be born in (a name can be
	common in more than one). The houses say their own country (`country`, Houses_World.luau);
	every house without one is Korea's (the families seated abroad among them came to Korea). ]]
local COUNTRY_COMMON = {
	korea = {
		"Kim", "Lee", "Park", "Choi", "Jung", "Kang", "Cho", "Yoon", "Jang", "Lim", "Han", "Oh", "Seo", "Shin", "Kwon", "Hwang", "Ahn", "Song", "Jeon", "Hong",
		"Yoo", "Go", "Moon", "Yang", "Son", "Bae", "Baek", "Heo", "Nam", "Sim", "Kwak", "Sung", "Cha", "Joo", "Woo", "Koo", "Min", "Ryu", "Jin", "Ji", "Do", "Ma",
		"Hyun", "Cheon", "Won", "Sin", "Yi", "Rhee", "Pak", "Jeong", "Chung", "Jo", "Yun", "Im", "Suh", "Ko", "Paik",
	},
	japan = { "Sato", "Suzuki", "Takahashi", "Tanaka", "Watanabe", "Ito", "Yamamoto", "Nakamura", "Kobayashi", "Yoshida", "Yamada", "Sasaki", "Inoue", "Kimura", "Hayashi", "Mori", "Ishikawa", "Ogawa" },
	china = { "Wang", "Li", "Zhang", "Chen", "Huang", "Zhao", "Wu", "Zhou", "Xu", "Sun", "Zhu", "Guo", "Lin", "Gao", "Luo" },
	usa = {
		"Smith", "Jones", "Taylor", "Brown", "Wilson", "Walker", "Wright", "Clark", "Baker", "Cooper", "Carter", "Miller", "Turner", "Parker", "Mason", "Fletcher",
		"Chandler", "Sawyer", "Fisher", "Shepherd", "Hall", "Green", "Young", "Evans", "Murphy", "Kelly", "Campbell", "Stewart",
		"Garcia", "Rodriguez", "Martinez", "Lopez", "Hernandez", "Torres", "Flores", "Rivera", "Reyes", "Morales", "Castillo", "Herrera", "Mendoza", "Molina",
		"Delgado", "Cruz", "Romero", "Nguyen", "Kowalski", "Cohen",
	},
	india = { "Sharma", "Patel", "Singh", "Kumar", "Gupta", "Khan", "Das", "Mehta", "Verma", "Joshi", "Rao", "Desai", "Nair", "Rahman", "Chowdhury" },
	uk = {
		"Smith", "Jones", "Taylor", "Brown", "Wilson", "Walker", "Wright", "Clark", "Baker", "Cooper", "Carter", "Miller", "Turner", "Parker", "Mason", "Fletcher",
		"Chandler", "Sawyer", "Fisher", "Shepherd", "Hall", "Green", "Young", "Evans", "Murphy", "Kelly", "Campbell", "Stewart", "Patel", "Khan", "Singh",
	},
	france = { "Martin", "Dubois", "Lefebvre", "Fournier", "Mercier", "Fontaine", "Chevalier", "Rousseau", "Bernard", "Petit", "Durand", "Leroy", "Girard", "Bonnet", "Lambert", "Diallo", "Traore" },
	germany = { "Schmidt", "Schneider", "Weber", "Meyer", "Wagner", "Becker", "Schulz", "Koch", "Richter", "Zimmermann", "Vogel", "Keller", "Muller", "Fischer", "Hoffmann", "Klein", "Wolf", "Neumann", "Yilmaz", "Kaya" },
	russia = { "Ivanov", "Smirnov", "Kuznetsov", "Sokolov", "Volkov", "Morozov", "Popov", "Petrov", "Vasiliev", "Novikov", "Fedorov", "Lebedev", "Pavlov", "Kozlov" },
	brazil = { "Silva", "Santos", "Oliveira", "Pereira", "Costa", "Ferreira", "Carvalho", "Souza", "Rodrigues", "Alves", "Lima", "Gomes", "Ribeiro", "Almeida", "Barbosa", "Rocha" },
	canada = {
		"Smith", "Jones", "Taylor", "Brown", "Wilson", "Walker", "Wright", "Clark", "Baker", "Cooper", "Carter", "Miller", "Turner", "Parker", "Mason", "Fletcher",
		"Chandler", "Sawyer", "Fisher", "Shepherd", "Hall", "Green", "Young", "Evans", "Murphy", "Kelly", "Campbell", "Stewart",
		"Martin", "Fournier", "Mercier", "Chevalier", "Rousseau", "Tremblay", "Gagnon", "Roy", "Bouchard", "Cote", "Gauthier", "Lavoie",
	},
}
Houses.countryCommon = COUNTRY_COMMON

-- ── helpers ───────────────────────────────────────────────────────────────
local function slugOf(name: string): string
	return string.lower((string.gsub(name, "[^%w]", "")))
end
Houses.slug = slugOf

local Mana = require(script.Parent:WaitForChild("Mana"))
local STAT_ORDER = { "strength", "agility", "intelligence", "vitality", "willpower", "charisma", "luck" }
local STAT_NAME = { strength = "Strength", agility = "Agility", intelligence = "Intelligence", vitality = "Vitality", willpower = "Mana", charisma = "Charisma", luck = "Luck" }
local function signed(n: number): string
	return (if n >= 0 then "+" else "") .. tostring(n)
end
local function pct(x: number): number
	return math.floor(x * 100 + 0.5)
end

-- a perk's numbers in words (so a house's description can never disagree with what it does)
function Houses.words(e: any): string
	Mana.convert(e)
	local parts = {}
	for _, stat in STAT_ORDER do
		if e.stats and e.stats[stat] then
			table.insert(parts, signed(e.stats[stat]) .. " " .. STAT_NAME[stat])
		end
	end
	Mana.words(e, parts)
	if e.money then
		table.insert(parts, "start with " .. tostring(e.money) .. " million won")
	end
	if e.fight then
		if e.fight.coins then
			table.insert(parts, signed(e.fight.coins) .. " strike in every exchange")
		end
		if e.fight.base then
			table.insert(parts, signed(e.fight.base) .. " Attack")
		end
		if e.fight.coinPower then
			table.insert(parts, signed(e.fight.coinPower) .. " power per strike")
		end
	end
	for _, stat in STAT_ORDER do
		local c = e.clash and e.clash[stat]
		if c and c.base then
			table.insert(parts, signed(c.base) .. " to " .. STAT_NAME[stat] .. " checks")
		end
	end
	if e.heads then
		table.insert(parts, signed(e.heads) .. "% hit chance")
	end
	if e.toughness then
		table.insert(parts, tostring(pct(1 - e.toughness)) .. "% less damage taken")
	end
	if type(e.growth) == "number" then
		table.insert(parts, "every stat grows " .. tostring(pct(e.growth - 1)) .. "% faster")
	elseif type(e.growth) == "table" then
		for _, stat in STAT_ORDER do
			if e.growth[stat] then
				table.insert(parts, STAT_NAME[stat] .. " grows " .. tostring(pct(e.growth[stat] - 1)) .. "% faster")
			end
		end
	end
	if e.yearly then
		for _, stat in STAT_ORDER do
			if e.yearly[stat] then
				table.insert(parts, signed(e.yearly[stat]) .. " " .. STAT_NAME[stat] .. " a year")
			end
		end
		if e.yearly.money then
			table.insert(parts, signed(e.yearly.money) .. " million won a year")
		end
	end
	local text = table.concat(parts, ", ")
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2) .. "."
end

-- what a perk is worth, for the tier budgets: a rough common scale
function Houses.worth(e: any): number
	Mana.convert(e)
	local w = 0
	for key, n in e.stats or {} do
		-- (Vitality is the Health pool: a point of it is worth far less than a point of a stat)
		w += if key == "vitality" then n * 0.35 else n
	end
	w += Mana.worth(e)
	w += (e.money or 0) * 0.3
	if e.fight then
		w += (e.fight.base or 0) * 3 + (e.fight.coins or 0) * 6 + (e.fight.coinPower or 0) * 4
	end
	for _, c in e.clash or {} do
		w += (c.base or 0) * 1.5
	end
	w += (e.heads or 0) * 1.5
	if e.toughness then
		w += (1 - e.toughness) * 100
	end
	if type(e.growth) == "number" then
		w += (e.growth - 1) * 100 * 1.5
	elseif type(e.growth) == "table" then
		for _, g in e.growth do
			w += (g - 1) * 100 * 0.5
		end
	end
	for key, n in e.yearly or {} do
		w += if key == "money" then n * 2.5 else n * 6
	end
	return w
end

-- ── build ─────────────────────────────────────────────────────────────────
local FILES = {
	{ "uncommon", "Houses_Known" },
	{ "rare", "Houses_Old" },
	{ "epic", "Houses_Hunter" },
	{ "legendary", "Houses_Storied", "storied" },
	{ "mythic", "Houses_Storied", "first" },
	-- (the rest of the Hunter world: a house of each tier for every other country)
	{ "uncommon", "Houses_World", "uncommon" },
	{ "rare", "Houses_World", "rare" },
	{ "epic", "Houses_World", "epic" },
	{ "legendary", "Houses_World", "legendary" },
	{ "mythic", "Houses_World", "mythic" },
}

local names: { [string]: { string } } = { common = {} }
local nameWeights: { [string]: number } = {}
local flavor: { [string]: string } = {}
local houses: { [string]: any } = {}
local traits: { [string]: any } = {}
local list: { any } = {}
local cards: { any } = {}
local codex: { any } = {}

for _, c in COMMON do
	if flavor[c[1]] == nil then
		table.insert(names.common, c[1])
		flavor[c[1]] = c[2]
		nameWeights[c[1]] = c[3] or 1
	end
end

local function colorOf(id: string): { number }
	return Houses.palette[id] or Houses.palette.slate
end

for _, f in FILES do
	local tierId = f[1]
	local mod = script.Parent:FindFirstChild(f[2])
	local data = if mod then require(mod :: any) else {}
	if f[3] then
		data = data[f[3]] or {}
	end
	names[tierId] = names[tierId] or {}
	for _, spec in data do
		local name, kind = spec[1], spec[2]
		local slug = slugOf(name)
		local traitId = "house_" .. slug
		local shape, charge, field, ink = string.match(spec.crest or "", "^(%w+):(%w+):(%w+):(%w+)$")
		local perkName, effects = spec.perk[1], spec.perk[2]
		local perkText = Houses.words(effects)
		local house = {
			name = name,
			slug = slug,
			tier = tierId,
			kind = kind,
			kindLine = Houses.kinds[kind] or "A family",
			seat = spec.seat,
			motto = spec.motto,
			elder = spec.elder,
			keepsake = spec.keepsake,
			known = spec.known,
			lore = spec.lore,
			crest = { shape = shape or "shield", charge = charge or "star", field = colorOf(field or "navy"), ink = colorOf(ink or "gold"), key = spec.crest },
			perk = perkName,
			perkText = perkText,
			trait = traitId,
			-- (a family that came to Korea from abroad is a rare draw in a Korean spin, so the
			-- names you spin read as your country's; the house and its story are unchanged)
			weight = (spec.weight or 1) * (if spec.foreign == true then 0.15 else 1),
			foreign = spec.foreign == true,
			rival = spec.rival,
			country = spec.country or "korea",
		}
		houses[name] = house
		table.insert(list, house)
		table.insert(names[tierId], name)
		nameWeights[name] = house.weight
		flavor[name] = spec.motto
		-- the house's own trait: its perk, and the flags its stories look for
		local def: any = {
			name = name .. ": " .. perkName,
			desc = string.format("%s of %s. %s", house.kindLine, spec.seat, perkText),
			family = true,
			flags = { "house", "house_" .. slug, "house_t_" .. tierId, "house_k_" .. kind },
		}
		Mana.convert(effects)
		for k, v in effects do
			def[k] = v
		end
		traits[traitId] = def
		-- its page in the Archive (opened by living a life under the name)
		table.insert(codex, {
			id = "house_" .. slug,
			category = "houses",
			title = "The " .. name .. (if string.sub(name, -1) == "s" then "es" else "s"),
			text = string.format("[GAME] %s of %s. Their words: \"%s\"\n\n%s\n\nWhat the house hands down: %s. Who keeps it: %s.\n\nIts perk, %s: %s", house.kindLine, spec.seat, spec.motto, spec.lore, spec.keepsake or "its name", spec.elder or "its elders", perkName, perkText),
		})
		if spec.card then
			table.insert(cards, { house = house, n = 1, spec = spec.card })
		end
		if spec.later then
			table.insert(cards, { house = house, n = 2, spec = spec.later })
		end
	end
end

Houses.list = list
Houses.byName = houses
Houses.traits = traits
Houses.cards = cards
Houses.codex = codex
Houses.common = names.common
Houses.count = (function()
	local n = 0
	for _, l in names do
		n += #l
	end
	return n
end)()

-- each country's own names, tier by tier: the Family Name spin for a life born there draws from
-- its country's list (the same tiers, odds and pity). countryOf: a name's first country (an old
-- save's name finds its country by it).
local Countries = require(script.Parent:WaitForChild("Countries"))
local byCountry: { [string]: { [string]: { string } } } = {}
local countryOf: { [string]: string } = {}
for _, c in Countries.order do
	local lists: { [string]: { string } } = { common = {} }
	for _, n in COUNTRY_COMMON[c] or {} do
		if flavor[n] ~= nil and table.find(names.common, n) then
			table.insert(lists.common, n)
			countryOf[n] = countryOf[n] or c
		end
	end
	byCountry[c] = lists
end
for _, h in list do
	local lists = byCountry[h.country]
	if lists then
		lists[h.tier] = lists[h.tier] or {}
		table.insert(lists[h.tier], h.name)
		countryOf[h.name] = countryOf[h.name] or h.country
	end
end
Houses.byCountry = byCountry
Houses.countryOf = countryOf

-- pack.surnames (server/Surnames.luau): the tiers that have names
local stocked = {}
for _, t in Houses.tiers do
	if #(names[t.id] or {}) > 0 then
		table.insert(stocked, t)
	end
end
Houses.surnames = {
	pityAt = Houses.pityAt,
	pityTier = Houses.pityTier,
	tiers = stocked,
	names = names,
	nameWeights = nameWeights,
	flavor = flavor,
	houses = houses,
	album = true,
	byCountry = byCountry,
	countryOf = countryOf,
	homeCountry = "korea",
}

return Houses
