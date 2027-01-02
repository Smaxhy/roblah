--[[
	WHAT THE MOD MENU OFFERS (server). The whole menu is this data: only an admin is ever sent it,
	and the screen (client/UI/AdminMenu) draws whatever is here, so a new action is one line here
	and one op on the server.

	An action:
		{ id, g = group, sec = the small heading over it, n = name, s = one plain line,
		  w = more words the search knows it by,
		  p = { op = ..., ... }        what is sent (the op is checked again on the server)
		  me = true                    it acts on the picked player
		  k = { "rank", ... }          the page's settings that go along (KNOBS)
		  inp = { key, ph, text? }     a number (or text) typed in the row; the search takes it too:
		                               "money 5000"
		  chips = { { label, patch, name?, words? } }   small buttons in one row, each its own find
		  list = "events", key = "id"  one for every line of a list; the row opens it. `each` is what
		                               one of them is called in a search ("Card: %s")
		  toggle = "traits"            on when they have it already, and a press takes it away
		  now = "rank"                 the field of their life that says which one is on
		  form = { { key, ph } }       a small page of boxes to fill in
		  ask = "..."                  pressed twice (the server asks too for what matters)
		  shut = true                  the menu steps aside to show it
		  c = "fps"                    done on the screen itself (client/UI/AdminLocal)
]]

local Actions = {}

Actions.GROUPS = {
	{ id = "start", name = "Start" },
	{ id = "new", name = "New" },
	{ id = "me", name = "Me" },
	{ id = "build", name = "Build" },
	{ id = "fight", name = "Fight" },
	{ id = "gates", name = "Gates" },
	{ id = "city", name = "City" },
	{ id = "life", name = "Life" },
	{ id = "items", name = "Items" },
	{ id = "world", name = "World" },
	{ id = "players", name = "Players" },
	{ id = "checks", name = "Checks" },
}

-- the walk through the game: where each stop is (open: a screen of client/App; run: a row of this
-- menu, by its id) and what to look at there
Actions.WALK = {
	{ id = "street", n = "Walking the city", s = "Run, jump, dash. Do people and cars move?", run = "go:home" },
	{ id = "taxi", n = "Hunter HQ", s = "The license desk and the Gate board.", run = "go:hq" },
	{ id = "dummy", n = "Hitting a dummy", s = "Your blows, their sound and the numbers.", run = "dummy" },
	{ id = "moves", n = "Your moves", s = "Press each move key. Does each look right?", run = "dummy" },
	{ id = "gate", n = "A Gate in the street", s = "Walk in and look around.", run = "gateOpen" },
	{ id = "boss", n = "A boss", s = "Its entrance, its attacks, its end.", run = "gateIn" },
	{ id = "event", n = "A city event", s = "A Dungeon Break in the street.", run = "live:break" },
	{ id = "harbour", n = "The ferry harbor", s = "Boats, and the island's clock.", run = "go:ferry" },
	{ id = "forge", n = "The forge", s = "Make or improve a weapon.", open = "openForge" },
	{ id = "gear", n = "Gear", s = "Put a weapon and armor on. Do they show?", open = "openGear" },
	{ id = "wardrobe", n = "Wardrobe", s = "Faces, hair, clothes.", open = "openWardrobe" },
	{ id = "auction", n = "Auction House", s = "Look, bid, sell.", open = "openAuctionHouse" },
	{ id = "assoc", n = "The Association", s = "Your rank and the next exam.", open = "openAssociation" },
	{ id = "home", n = "Homes", s = "Buy, move in, furnish.", open = "openPlaces" },
	{ id = "party", n = "Party", s = "Friends and allies.", open = "openParty" },
	{ id = "card", n = "A story card", s = "Do the words fit? Do the answers work?", run = "saga:sg_guild_01" },
	{ id = "play", n = "A story you play", s = "Talk, look around, hold on, choose in time.", run = "newPlay:tl_lights_1" },
	{ id = "someone", n = "Somebody with a story", s = "In the city: a blue \"!\" near you. Walk up and talk.", run = "newStreet" },
	{ id = "chaos", n = "A district in chaos", s = "Smoke, wrecks, patrols, hardly anybody out.", run = "newStreets/1" },
	{ id = "isle", n = "Saltwind from the boat", s = "Talk on deck, vote, land. An island with a story.", run = "newIsle/1" },
	{ id = "beast", n = "Your own beast", s = "Press V: does it run, leap and carry you right? A Mage flies.", run = "newBeast/2" },
	{ id = "keep", n = "A power to keep", s = "In the city: three to pick from.", run = "newPower" },
	{ id = "people", n = "Your people", s = "Family, friends, rivals.", open = "openLife" },
	{ id = "todo", n = "Things to do", s = "The activities of a year.", open = "openActivities" },
	{ id = "ranks", n = "Rankings", s = "The boards.", open = "openRankings" },
	{ id = "goals", n = "Goals", s = "Today's goals and the skill tree.", open = "openGoals" },
	{ id = "store", n = "Store", s = "Only look: don't buy.", open = "openStore" },
}

local RANKS = { "E", "D", "C", "B", "A", "S" }

local function rankChips(field: string, from: number, names: ((string) -> string), zero: string?): { any }
	local out = {}
	if zero then
		table.insert(out, { zero, { [field] = 0 }, zero })
	end
	for r = from, 6 do
		table.insert(out, { RANKS[r], { [field] = r }, names(RANKS[r]) })
	end
	return out
end

-- cat: the catalog of names (server/Admin buildCatalog); env: { hunter, city, studio, premium, glow }
function Actions.build(cat: any, env: any): any
	local list = {}
	local function add(a: any)
		table.insert(list, a)
	end
	local has = function(key: string): boolean
		return type(cat[key]) == "table" and #cat[key] > 0
	end
	local hunter = env.hunter
	local rankKnob = { id = "rank", name = "Rank", items = { { 0, "Any" } } }
	for r, L in RANKS do
		table.insert(rankKnob.items, { r, L })
	end
	local knobs = {
		rank = rankKnob,
		kind = { id = "kind", name = "Kind", items = { { "gate", "Gate" }, { "red", "Red" }, { "double", "Double" }, { "break", "Break" } } },
		stars = { id = "stars", name = "Stars", items = { { 1, "1" }, { 2, "2" }, { 3, "3" }, { 4, "4" }, { 5, "5" } }, at = 3 },
		shiny = { id = "shiny", name = "Shiny", items = { { false, "No" }, { true, "Yes" } }, at = false },
		awakened = { id = "awakened", name = "Awakened", items = { { false, "No" }, { true, "Yes" } }, at = false },
		class = { id = "class", name = "Class", list = "classes", none = "Their own" },
		dungeon = { id = "dungeon", name = "Place inside", list = "dungeons", none = "Any" },
		layout = { id = "layout", name = "Layout", list = "layouts", none = "Any" },
		goal = if has("goals") then { id = "goal", name = "Goal", list = "goals", none = "Any" } else nil,
		turn = if has("turns") then { id = "turn", name = "In the halls", list = "turns", none = "Any" } else nil,
		where = { id = "where", name = "Where", list = "districts", none = "Near them" },
		count = { id = "count", name = "How many", items = { { 1, "1" }, { 3, "3" }, { 5, "5" }, { 10, "10" }, { 20, "20" } } },
		foeRank = { id = "foeRank", name = "As strong as", items = { { 0, "Its own" }, { 1, "E" }, { 2, "D" }, { 3, "C" }, { 4, "B" }, { 5, "A" }, { 6, "S" } } },
		strong = { id = "strong", name = "Health", items = { { 0.3, "x0.3" }, { 1, "x1" }, { 3, "x3" }, { 10, "x10" } }, at = 1 },
		element = { id = "element", name = "Element", list = "elements", none = "Its own" },
	}

	-- ── New: what came lately and shows itself only now and then ──
	if hunter then
		add({ id = "newNth", g = "new", n = "The first five Gates", s = "A new Hunter's first, second, third, fourth or fifth Gate, each with the one thing it is remembered by.", w = "first second third fourth fifth early gate ride train got away new", me = true, p = { op = "moveGate" }, shut = true, city = true, chips = {
			{ "1: it stumbles", { nth = 1 }, "Their first Gate" }, { "2: a sleeping heap", { nth = 2 }, "Their second Gate" }, { "3: it breaks in", { nth = 3 }, "Their third Gate" }, { "4: throw it back", { nth = 4 }, "Their fourth Gate" }, { "5: a ride", { nth = 5 }, "Their fifth Gate" } } })
		add({ id = "newHall", g = "new", n = "A hall of your own class", s = "The third Gate has a hall that only your class gets, and it answers to what only your class does. A class below changes theirs first.", w = "fighter shield assassin behind ranger far mage stones tanker people healer heal gravecaller raise class third gate new", me = true, p = { op = "classHall" }, shut = true, city = true, chips = {
			{ "Their class", {}, "The hall of the class they have" }, { "Fighter", { class = "fighter" }, "Shields up" }, { "Assassin", { class = "assassin" }, "Backs turned" }, { "Ranger", { class = "ranger" }, "A long way off" }, { "Mage", { class = "mage" }, "Three dark stones" }, { "Tanker", { class = "tanker" }, "Behind your back" }, { "Healer", { class = "healer" }, "Not gone yet" } } })
		add({ id = "newWeek", g = "new", n = "Weekly Gate", s = "Race the clock under this week's rules. Practice only.", w = "weekly gate time board new", me = true, p = { op = "weeklyGate" }, shut = true, city = true })
		add({ id = "newTower", g = "new", n = "Endless Tower", s = "Practice a floor. Scores stay off the board.", w = "endless tower floor boss climb new", me = true, p = { op = "towerFloor", floor = 1 }, shut = true, city = true, chips = {
			{ "1", { floor = 1 }, "First floor" }, { "5", { floor = 5 }, "Double packs" }, { "10", { floor = 10 }, "Fast boss" }, { "15", { floor = 15 }, "No potions" }, { "20", { floor = 20 }, "Boss and double packs" }, { "30", { floor = 30 }, "Boss without potions" }, { "31", { floor = 31 }, "Beyond rank S" },
		} })
		add({ id = "newRamp", g = "new", n = "Stones on the ramp", s = "A tower's last way up, to its boss: they roll down at you, one red lane at a time.", w = "tower climb ramp stone roll coins lane new", me = true, p = { op = "gateIn", layout = "climb", ramp = true }, shut = true, city = true, chips = {
			{ "Rank E", { rank = 1 }, "A tower's ramp, rank E" }, { "Rank C", { rank = 3 }, "A tower's ramp, rank C" }, { "Rank S", { rank = 6 }, "A tower's ramp, rank S" } } })
		add({ id = "newMove", g = "new", n = "A Gate opens a move", s = "Puts them back to a new Hunter's level first: then the first hall gives it.", w = "slot move power guard ultimate first gate early lesson stone new", me = true, p = { op = "moveGate" }, shut = true, city = true, chips = {
			{ "Move (E)", { slot = "E" }, "A life's first Gate: the Move, the pup, and a boss that stumbles" }, { "Power (R)", { slot = "R" }, "The Gate that opens the Power" }, { "Guard (T)", { slot = "T" }, "The Gate that opens the Guard" }, { "Ultimate (G)", { slot = "G" }, "The Gate that opens the Ultimate" },
		} })
		add({ id = "newWays", g = "new", n = "The ways on", s = "What the two doors of a cleared Gate lead to. Straight into one of each kind.", w = "next gate doors choose vein band elites rival race trapped map clock break quiet sleeper hunt captives hoard pup champion stones feud new", me = true, p = { op = "wayGate" }, shut = true, city = true, chips = {
			{ "The two doors", { doors = true }, "A cleared Gate, and its two doors" },
			{ "Vein", { way = "vein" }, "A rich vein" }, { "Band", { way = "arms" }, "An armed band" }, { "Trapped", { way = "known" }, "Somebody you know is in there" }, { "Race", { way = "rival" }, "Race your rival" },
			{ "No map", { way = "unmapped" }, "A hall on no map" }, { "Breaking", { way = "breaking" }, "About to break" }, { "Quiet", { way = "quiet" }, "A quiet one" }, { "Hunt", { way = "hunt" }, "One strong thing" },
			{ "Captives", { way = "captives" }, "People inside" }, { "Hoard", { way = "hoard" }, "Take what you dare" }, { "Pup", { way = "pup" }, "A lost pup" }, { "Owed", { way = "owed" }, "Somebody owes you" },
			{ "Champion", { way = "champion" }, "Their champion" }, { "Stones", { way = "stones" }, "The singing stones" }, { "Feud", { way = "feud" }, "Two packs at war" },
		} })
		add({ id = "newExam", g = "new", n = "The rank exams", s = "A walked exam with an opponent of its own. Puts you one rank under it first.", w = "rank up exam letter rival proctor new", me = true, p = { op = "exam" }, shut = true, city = true, chips = { { "D", { letter = "D" }, "The D-rank exam" }, { "C", { letter = "C" }, "The C-rank exam" }, { "B", { letter = "B" }, "The B-rank exam" } } })
		add({ id = "newPlay", g = "new", n = "Stories you play", s = "You talk, look around, hold on, choose in time.", w = "interactive story tale card new", list = "tales", each = "Played story: %s", me = true, p = { op = "event", force = true }, shut = true })
		add({ id = "newStreet", g = "new", n = "Somebody in the street has a story", s = "Walk the city. A blue \"!\" is over them.", w = "interactive story tale street new", me = true, p = { op = "street" }, shut = true, city = true })
		add({ id = "newRoad", g = "new", n = "Somebody tells you about a land", s = "One of your people walks up to you in the city. One press, and you are there.", w = "travel sky island jeju steppe kettlehorn mid game street friend new", me = true, p = { op = "road" }, shut = true, city = true, chips = {
			{ "The sky", { to = "sky" }, "Told about the Shattered Sky" }, { "Jeju", { to = "jeju" }, "Told about Jeju" }, { "The steppe", { to = "steppe" }, "Told about the Hollow Steppe" }, { "Kettlehorn", { to = "kettle" }, "Told about Kettlehorn" },
		} })
		add({ id = "newGlow", g = "new", n = "Cards that glow", s = "The moments that matter: family, loss, a turning point.", w = "special story card glow family new", list = "glowing", each = "Glowing card: %s", me = true, p = { op = "event", force = true }, shut = true })
		add({ id = "newStreets", g = "new", n = "The streets around you", s = "What missed Gates do to them.", w = "chaos skipped gate smoke patrol consequences new", me = true, p = { op = "streets" }, shut = true, city = true, chips = {
			{ "Chaos", { how = "chaos" }, "The streets here: chaos" }, { "Uneasy", { how = "uneasy" }, "The streets here: uneasy" }, { "Calm", { how = "calm" }, "The streets here: calm" },
		} })
		add({ id = "newLeave", g = "new", n = "A Gate to leave to others", s = "LEAVE IT on its card, and nobody else goes.", w = "skip gate choice consequences break new", me = true, p = { op = "leave" }, shut = true, city = true })
		add({ id = "newBeneath", g = "new", n = "THE SYSTEM, the dungeon beneath", s = "A dungeon on no map, and what runs the world at the bottom of it. Pick a part: your Hunter is made strong enough first.", w = "system administrator dungeon beneath under secret boss cathedral guardian sentinel judicator hollow architect leveler inherit endgame arc film doors raid new", me = true, p = { op = "beneath" }, shut = true, city = true, chips = {
			{ "Ready", { to = "ready" }, "THE SYSTEM: make me strong enough" }, { "Quest", { to = "quest" }, "THE SYSTEM: its hidden quest, in this Gate or the next" }, { "Find it", { to = "found" }, "THE SYSTEM: a Gate you just won" }, { "Go down", { to = "down" }, "THE SYSTEM: the dungeon" },
			{ "The doors", { to = "doors", film = true }, "THE SYSTEM: the doors, and the whole film" }, { "The fight", { to = "boss" }, "THE SYSTEM: the fight" },
			{ "Its powers", { to = "powers" }, "THE SYSTEM: the second part of the fight" }, { "It breaks", { to = "breaks" }, "THE SYSTEM: the third part of the fight" }, { "The last sphere", { to = "last" }, "THE SYSTEM: nearly beaten, and then how it ends" }, { "Watch the ending", { to = "ending" }, "THE SYSTEM: the ending film" }, { "Watch it all", { to = "all" }, "THE SYSTEM: the doors, the first fight and the ending, in a row" }, { "Its weapon", { to = "arm" }, "THE SYSTEM: its weapon for my class, in my hand" },
		} })
		add({ id = "newHeir", g = "new", n = "THE SYSTEM's heir", s = "One in ten thousand who beat it. This stays on the account, for every later life, until you take it away again.", w = "authority heir inherit leveler system secret ability reading lift hush four seconds order trial door mission roll chance path step new", me = true, p = { op = "heir" }, shut = true, city = true, chips = {
			{ "Make me the heir", { to = "make" }, "THE SYSTEM's heir: make me the heir" }, { "Take it away again", { to = "away" }, "THE SYSTEM's heir: take it away again" }, { "Open a trial", { to = "trial" }, "THE SYSTEM's heir: into the next trial" }, { "Open a mission", { to = "mission" }, "THE SYSTEM's heir: the next mission, one short of done" },
			{ "1 Reading", { to = "step", n = 1 }, "THE SYSTEM's heir: step 1, the Reading" }, { "2 Lift", { to = "step", n = 2 }, "THE SYSTEM's heir: step 2, the Lift" }, { "3 Hush", { to = "step", n = 3 }, "THE SYSTEM's heir: step 3, the Hush" }, { "4 Four Seconds", { to = "step", n = 4 }, "THE SYSTEM's heir: step 4, Four Seconds" }, { "5 Order", { to = "step", n = 5 }, "THE SYSTEM's heir: step 5, the Order" },
			{ "Watch the film", { to = "film" }, "THE SYSTEM's heir: the film only an heir sees" }, { "Roll, 1 in 2", { to = "roll", chance = 0.5 }, "THE SYSTEM's heir: one roll at 1 in 2" }, { "Roll, the real one", { to = "roll" }, "THE SYSTEM's heir: one roll at the real chance" },
		} })
		add({ id = "newLeveler", g = "new", n = "The Leveler's own rules", s = "Their own tasks, their own XP, and walls where the level stops until one hard thing is done.", w = "leveler task daily week wall stats level experience xp page new", me = true, p = { op = "levelerWay" }, shut = true, chips = {
			{ "Be the Leveler", { to = "on" }, "The Leveler: be one, with today's tasks" }, { "Today's tasks", { to = "tasks" }, "The Leveler: three new tasks for today" }, { "Finish a task", { to = "day" }, "The Leveler: one of today's tasks, done" }, { "Finish the week's", { to = "week" }, "The Leveler: this week's task, done" },
			{ "Go to a wall", { to = "wallTo" }, "The Leveler: up to the next wall" }, { "Break a wall", { to = "wall" }, "The Leveler: the next wall comes down" }, { "Not the Leveler", { to = "off" }, "The Leveler: a Hunter like any other" },
		} })
		add({ id = "newMeasure", g = "new", n = "The Number Over Your Head", s = "The Monarchs against the Measure, act one: an empty exam center, and the Weigher.", w = "endgame arc act measure weigher boss scales exam number story raid new", me = true, p = { op = "measure" }, shut = true, city = true, chips = {
			{ "The card", { to = "card" }, "The Measure, act one: the morning" }, { "The halls", { to = "halls" }, "The Measure, act one: the exam center" }, { "The Weigher", { to = "boss" }, "The Measure, act one: the Weigher" }, { "The raid", { to = "raid" }, "The Measure, act one: the raid" },
		} })
		add({ id = "newDebt", g = "new", n = "The Debt", s = "The Monarchs against the Measure, act two: the Ledger Halls, and the Auditor.", w = "endgame arc act measure debt auditor clerk ledger book boss pen story raid new", me = true, p = { op = "measure", act = 2 }, shut = true, city = true, chips = {
			{ "The card", { to = "card" }, "The Measure, act two: the morning" }, { "The halls", { to = "halls" }, "The Measure, act two: the Ledger Halls" }, { "The Auditor", { to = "boss" }, "The Measure, act two: the Auditor" }, { "The raid", { to = "raid" }, "The Measure, act two: the raid" },
		} })
		add({ id = "newKings", g = "new", n = "Kings Without Worlds", s = "The Monarchs against the Measure, act three: one of the four on your roof, its finished world, the Plumb Line.", w = "endgame arc act three measure plumb line monarch corrow isaura marrowen saverne king roof ally raid new", me = true, p = { op = "measure", act = 3 }, shut = true, city = true, chips = {
			{ "The card", { to = "card" }, "The Measure, act three: the roof" }, { "Trusted", { to = "halls", pact = "trust" }, "The Measure, act three: beside you" }, { "It pays", { to = "halls", pact = "pay" }, "The Measure, act three: for itself" }, { "Sent away", { to = "halls", pact = "away" }, "The Measure, act three: against you" }, { "The boss", { to = "boss" }, "The Measure, act three: the Plumb Line" }, { "The raid", { to = "raid" }, "The Measure, act three: the raid" },
		} })
		add({ id = "newClimb", g = "new", n = "The Climb", s = "The Monarchs against the Measure, act four: the stair in the sky, five floors, each with somebody on it.", w = "endgame arc act four measure climb stair weigher auditor risen long short empty crown gatewright boss lamp gate floor raid new", me = true, p = { op = "measure", act = 4 }, shut = true, city = true, chips = {
			{ "The card", { to = "card" }, "The Measure, act four: the stair" }, { "1 Weigher", { to = "boss", floor = 1 }, "The Climb: the Weigher, Risen" }, { "2 Auditor", { to = "boss", floor = 2 }, "The Climb: the Auditor, Risen" }, { "3 Long and Short", { to = "boss", floor = 3 }, "The Climb: Long and Short" }, { "4 Empty Crown", { to = "boss", floor = 4 }, "The Climb: the Empty Crown" }, { "5 Gatewright", { to = "boss", floor = 5 }, "The Climb: the Gatewright" }, { "Again", { to = "raid", floor = 5 }, "The Climb: the top floor again" },
		} })
		add({ id = "newLast", g = "new", n = "Nobody's Number", s = "The Monarchs against the Measure, act five: the Measure itself, the empty chair, and what comes after it.", w = "endgame arc act five measure last boss end ending chair break sit free wall next life raid new", me = true, p = { op = "measure", act = 5 }, shut = true, city = true, chips = {
			{ "The card", { to = "card" }, "The Measure, act five: the last morning" }, { "The stair", { to = "halls" }, "The Measure, act five: the last step, and in" }, { "The boss", { to = "boss" }, "The Measure, act five: the Measure" }, { "The chair", { to = "end" }, "The Measure, act five: the empty chair" }, { "Broken", { to = "break" }, "A year after: broken" }, { "Seated", { to = "sit" }, "A year after: seated" }, { "Let go", { to = "free" }, "A year after: let go" }, { "Call again", { to = "call" }, "A Monarch can be called today: hold FORM at a boss" }, { "Next life", { to = "wall_break" }, "The next life, at the wall" }, { "The raid", { to = "raid" }, "The Measure, act five: the raid" },
		} })
		add({ id = "newForm", g = "new", n = "The Z mode's quest", s = "At S-rank three small things in a fight wake it.", w = "form z mode awaken ultimate quest unlock s-rank new", me = true, p = { op = "wake" }, shut = true, city = true, chips = {
			{ "From the start", { to = "start" }, "The Z mode: its quest, from the start" }, { "The boss", { to = "boss" }, "The Z mode: only the boss is left" }, { "Awake", { to = "done" }, "The Z mode: awake" },
		} })
		add({ id = "newArch", g = "new", n = "The Arch Monarch", s = "The last form there is: six wings, two elements on every key. For the Leveler with a crown.", w = "arch monarch six wings ultimate form z leveler secret subclass film element", me = true, p = { op = "arch" }, shut = true, city = true, chips = {
			{ "Awake", { to = "done" }, "The Arch Monarch: awake" }, { "With a SYSTEM weapon", { to = "done", arm = true }, "The Arch Monarch: awake, with THE SYSTEM's weapon for my class" }, { "With its film", { to = "done", film = true }, "The Arch Monarch: awake, and the film at the first Z" }, { "All six lit", { op = "archLit" }, "The Arch Monarch: all six elements lit" },
			{ "Its quest", { to = "quest" }, "The Arch Monarch: its quest, from the start" }, { "Five of six", { to = "five" }, "The Arch Monarch: one wing left" },
		} })
		add({ id = "newGotAway", g = "new", n = "The One That Got Away", s = "One monster of your own, from your first Gates to its den.", w = "rival nemesis monster comes back latchkey nib sunday mark trophy den early middle new", me = true, p = { op = "gotAway" }, shut = true, city = true, chips = {
			{ "E: it breaks in", { to = "e" }, "The one that got away: after this Gate's boss" }, { "D: its marks", { to = "sign" }, "The one that got away: what it leaves behind" }, { "D: it strikes", { to = "d" }, "The one that got away: in the middle of a hall" },
			{ "C: your life", { to = "c" }, "The one that got away: somebody you know" }, { "B: its den", { to = "den" }, "The one that got away: its den" }, { "E, another one", { to = "e", id = "next" }, "The one that got away: the next of the twelve" }, { "Den, another one", { to = "den", id = "next" }, "The one that got away: the next one's den" },
		} })
		add({ id = "newCarnival", g = "new", n = "The Night Carnival", s = "A story as long as a life, its own halls with their own monsters, and the Last Guest.", w = "carnival fair circus maze ring guest tollbelly votive puppet stubbit wickskate story card dungeon new", me = true, p = { op = "carnival" }, shut = true, city = true, chips = {
			{ "Its story", { to = "card" }, "The Night Carnival: the card its story stands at" }, { "The maze", { to = "maze" }, "The Night Carnival: the maze of doors" }, { "The ring", { to = "ring" }, "The Night Carnival: the ring" },
			{ "Halls, E", { op = "gateIn", dungeon = "carnival", rank = 1 }, "Inside the Night Carnival, E rank" }, { "Halls, B", { op = "gateIn", dungeon = "carnival", rank = 4 }, "Inside the Night Carnival, B rank" }, { "Halls, S", { op = "gateIn", dungeon = "carnival", rank = 6 }, "Inside the Night Carnival, S rank" },
			{ "Last show", { op = "gateIn", dungeon = "lastshow", rank = 6 }, "Inside the Last Show" }, { "Last Guest", { op = "gateIn", dungeon = "lastshow", rank = 6, boss = true }, "The Last Guest" },
		} })
		add({ id = "newChildhood", g = "new", n = "A childhood you play", s = "Your own small self: a game at five, the siren at eight, a race at eleven. Any life can look back at them.", w = "child kid childhood siren shelter find you bo pip ryu nam warden friend rival race tag ball lava lantern walk street young new", me = true, p = { op = "childhood" }, shut = true, chips = {
			{ "5 Tag", { moment = "street", v = 1 }, "Age 5: tag" }, { "5 The ball", { moment = "street", v = 2 }, "Age 5: the ball" }, { "5 Lava", { moment = "street", v = 3 }, "Age 5: the floor is lava" }, { "5 The monster", { moment = "street", v = 4 }, "Age 5: the monster" },
			{ "8 Market", { moment = "siren", v = 1 }, "Age 8: the siren in the market street" }, { "8 School bus", { moment = "siren", v = 2 }, "Age 8: the siren by the school bus" }, { "8 Moving day", { moment = "siren", v = 3 }, "Age 8: the siren on moving day" }, { "8 The pool", { moment = "siren", v = 4 }, "Age 8: the siren at the pool" },
			{ "11 The bell", { moment = "race", v = 1 }, "Age 11: the race to the bell" }, { "11 The climb", { moment = "race", v = 2 }, "Age 11: the climb" }, { "11 Lanterns", { moment = "race", v = 3 }, "Age 11: Lantern Night" }, { "11 Last day", { moment = "race", v = 4 }, "Age 11: the last day of school" },
			{ "Lived before", { moment = "siren", v = 1, ask = true }, "Age 8, for somebody who has lived before: PLAY IT or READ IT INSTEAD" },
			{ "They find you: your friend", { op = "kidBack", who = "pal" }, "In the city: the friend from your street, for the day you were five" }, { "They find you: Bo", { op = "kidBack", who = "bo" }, "In the city: Bo, for the day of the siren" }, { "They find you: Pip", { op = "kidBack", who = "pip" }, "In the city: Pip, for the day of the siren" },
			{ "They find you: family", { op = "kidBack", who = "kin" }, "In the city: whoever of your family you pulled along on the day of the siren" }, { "They find you: Mrs. Ryu", { op = "kidBack", who = "ryu" }, "In the city: Mrs. Ryu, for the day of the siren" }, { "They find you: the Hunter", { op = "kidBack", who = "hunter" }, "In the city: the Hunter who came on the day of the siren" },
			{ "They find you: Mr. Nam", { op = "kidBack", who = "warden" }, "In the city: the warden whose door you held" }, { "They find you: your rival", { op = "kidBack", who = "rival" }, "In the city: the rival, for the race at eleven" },
		} })
		add({ id = "newSchool", g = "new", n = "School tomorrow, a Gate tonight", s = "Somebody at school wants something out of your next Gate. A story from its first card, or straight into a Gate with it.", w = "school note wim trumpet triangle mushroom pepper soup photo paper dare scratch friend rival teen young gate errand new", me = true, p = { op = "school" }, shut = true, chips = {
			{ "Wim's band", { s = "band" }, "School: Wim's band" }, { "The paper", { s = "paper" }, "School: the paper" }, { "The dare", { s = "dare" }, "School: the dare" }, { "The soup", { s = "soup" }, "School: Mrs. Dot's soup" },
			{ "Gate: trumpet", { s = "band", gate = true, n = 1 }, "A Gate with Wim's trumpet in it" }, { "Gate: mushrooms", { s = "soup", gate = true, n = 1 }, "A Gate with blue mushrooms in it" }, { "Gate: pepper", { s = "soup", gate = true, n = 2 }, "A Gate with a pepper by its boss" },
			{ "Gate: a photo", { s = "paper", gate = true, n = 1 }, "A Gate: a picture of its boss" }, { "Gate: no scratch", { s = "dare", gate = true, n = 1 }, "A Gate: one hall without a hit" }, { "Gate: in time", { s = "dare", step = 2, gate = true, n = 2 }, "A Gate against the clock" },
		} })
		add({ id = "newIsle", g = "new", n = "Saltwind, a story in four acts", s = "From the act you pick. About half a minute until you're there.", w = "island arc act crossing tide wings queen boat story new", me = true, p = { op = "isle" }, shut = true, city = true, chips = {
			{ "1 The boat", { act = 1 }, "Saltwind, act one: the crossing" }, { "2 The tide", { act = 2 }, "Saltwind, act two: the landing" }, { "3 The wings", { act = 3 }, "Saltwind, act three: the way down" }, { "4 The queen", { act = 4 }, "Saltwind, act four: the queen" }, { "4, all saved", { act = 4, all = true }, "Saltwind, act four: everybody comes to help" },
		} })
		add({ id = "newIsleFilm", g = "new", n = "Saltwind's films", s = "On the island itself, when its moment comes.", w = "island cutscene cinematic scene film new", me = true, p = { op = "isle" }, shut = true, city = true, chips = {
			{ "Crossing", { film = "crossing" }, "Saltwind film: out of the haze" }, { "Tide", { film = "tide" }, "Saltwind film: under the bay" }, { "Wings", { film = "wings" }, "Saltwind film: over the crater" }, { "Won", { film = "home" }, "Saltwind film: the pier at dawn" }, { "Lost", { film = "away" }, "Saltwind film: the last boat" },
		} })
		add({ id = "newJeju", g = "new", n = "Jeju, the mountain wakes", s = "A story in four acts. From the act you pick, about half a minute until you're there.", w = "island arc act jeju ferry ash gray pony sixth grandfather stair fire boat drake story new", me = true, p = { op = "isle", arc = "jeju" }, shut = true, city = true, chips = {
			{ "1 The ferry", { act = 1 }, "Jeju, act one: ash on the water" }, { "2 The gray", { film = "grey" }, "Jeju, act two: nobody sees a thing" }, { "3 The sixth", { act = 3 }, "Jeju, act three: a stone man without a heart" }, { "4 The drake", { act = 4 }, "Jeju, act four: the drake" }, { "4, all saved", { act = 4, all = true }, "Jeju, act four: everybody comes to help" },
		} })
		add({ id = "newJejuFilm", g = "new", n = "Jeju's films", s = "On the island itself, when its moment comes.", w = "island cutscene cinematic scene film jeju snow new", me = true, p = { op = "isle", arc = "jeju" }, shut = true, city = true, chips = {
			{ "Crossing", { film = "crossing" }, "Jeju film: the mountain opens" }, { "Grey", { film = "grey" }, "Jeju film: the mountain breathes out" }, { "Stair", { film = "stair" }, "Jeju film: fire on the stair" }, { "Won", { film = "home", all = true }, "Jeju film: snow on the quay" }, { "Lost", { film = "away" }, "Jeju film: the last ferry" },
		} })
		add({ id = "newKettle", g = "new", n = "Kettlehorn", s = "The new island. Walk it on a quiet day, wake its boss, or play its story from any act.", w = "volcano lava island arc act drum old bellows boss wave film quiet day kettle story new", me = true, p = { op = "kettle" }, shut = true, city = true, chips = {
			{ "The film, then the island", { to = "film" }, "Kettlehorn: the great film, then ashore" }, { "Walk around", { to = "walk" }, "Kettlehorn on a quiet day" }, { "Straight to Old Bellows", { to = "bellows" }, "Kettlehorn: Old Bellows, now" },
			{ "1 The boat", { op = "isle", arc = "kettlehorn", act = 1 }, "Kettlehorn, act one: the crossing" }, { "2 The drums", { op = "isle", arc = "kettlehorn", act = 2 }, "Kettlehorn, act two: the island breathes" }, { "3 The eruption", { op = "isle", arc = "kettlehorn", act = 3 }, "Kettlehorn, act three: the new way up" }, { "4 The boss", { op = "isle", arc = "kettlehorn", act = 4 }, "Kettlehorn, act four: Old Bellows" }, { "4, all saved", { op = "isle", arc = "kettlehorn", act = 4, all = true }, "Kettlehorn, act four: everybody comes to help" },
		} })
		add({ id = "newKettleFilm", g = "new", n = "Kettlehorn's films", s = "On the island itself, when its moment comes.", w = "island cutscene cinematic scene film volcano lava new", me = true, p = { op = "isle", arc = "kettlehorn" }, shut = true, city = true, chips = {
			{ "Crossing", { film = "crossing" }, "Kettlehorn film: the mountain rises" }, { "Eruption", { film = "eruption" }, "Kettlehorn film: the eruption" }, { "He wakes", { film = "wakes" }, "Kettlehorn film: Old Bellows" }, { "Won", { film = "home", all = true }, "Kettlehorn film: good morning" }, { "Lost", { film = "away" }, "Kettlehorn film: still awake" },
		} })
		add({ id = "newDown", g = "new", n = "Down, and helped up", s = "The clock runs until somebody comes. Kneel beside others and hold the button.", w = "ragdoll limp revive knocked fall help up new", me = true, p = { op = "down" }, shut = true, city = true, chips = {
			{ "Me", { who = "me" }, "You go down" }, { "Somebody near", { who = "near" }, "Somebody near you goes down" },
		} })
		add({ id = "newFriend", g = "new", n = "Somebody small walks with you", s = "What a win on an island gives: a ring, and who comes with it. An S-rank's.", w = "ring jeju saltwind pet follow companion stone grandfather tern bird small friend new", me = true, p = { op = "friend" }, shut = true, chips = {
			{ "Stone grandfather", { who = "stone" }, "The Pebble Ring from Jeju" }, { "Tern", { who = "tern" }, "The Tern's Ring from Saltwind" },
		} })
		add({ id = "newPower", g = "new", n = "A power to keep", s = "Lifts you to the next Hunter Level that gives one.", w = "keep power level pick new", me = true, p = { op = "power" }, shut = true, city = true })
		add({ id = "newBeast", g = "new", n = "Your class's own beast", s = "V calls it and lets it go. Lifts you to the level it comes at. A Mage flies instead.", w = "mount ride beast wolf bear tiger panther stag hart fly flight mage v new", me = true, p = { op = "beast" }, shut = true, city = true, chips = {
			{ "First", { great = false }, "Level 20. A Mage has none" }, { "Great one", { great = true }, "Level 250. A Mage flies" },
		} })
		add({ id = "newDaily", g = "new", n = "Day seven of the daily reward", s = "Leave and come back to see it.", w = "daily reward streak outfit new", me = true, p = { op = "dailySeven" } })
		add({ id = "newSteppe", g = "new", n = "The Hollow Steppe", s = "The first land too big to walk. You come out where you pick; call your beast with V.", w = "steppe grass land big open world mount beast ride gallop race wagons caravan salt mirror rider hunt storm bones rib road canyon lantern herd horse stone edge drover boss new", me = true, p = { op = "steppe", to = "camp" }, shut = true, city = true, chips = {
			{ "The camp", { to = "camp" }, "The Hollow Steppe: the Gate Camp" }, { "Hunted", { to = "hunt" }, "The Hollow Steppe: a pack in the deep grass" }, { "The race", { to = "race" }, "The Hollow Steppe: the Wind Run starts" },
			{ "The wagons", { to = "wagons" }, "The Hollow Steppe: the sail wagons" }, { "The lake", { to = "mirror" }, "The Hollow Steppe: the shore of the Salt Mirror" }, { "The rider", { to = "rider" }, "The Hollow Steppe: the Hollow Rider comes" },
			{ "The bones", { to = "bones" }, "The Hollow Steppe: the Rib Road" }, { "The canyon", { to = "canyon" }, "The Hollow Steppe: Lantern Canyon" }, { "The storm", { to = "storm" }, "The Hollow Steppe: the storm wall in five seconds" },
			{ "The herd", { to = "herd" }, "The Hollow Steppe: the Standing Herd" }, { "The Edge", { to = "edge" }, "The Hollow Steppe: where the land ends" }, { "Last boss", { to = "drover" }, "The Hollow Steppe: the Last Drover comes" },
		} })
		add({ id = "newShattered", g = "new", n = "The Shattered Sky", s = "Sixty islands, a region for each rank. Call your beast with V, hold jump and it leaps from stone to stone.", w = "shattered sky islands whale tidehome longwake hare mount leap stones downnest clinker rise kessa varo tovan rivet market quest chest glasswater reef vesper groves sella miri mirror breakwater turtle guardian boss new", me = true, p = { op = "shattered", to = "low" }, shut = true, city = true, chips = {
			{ "Downnest", { to = "low" }, "The Shattered Sky: Soft Quay" }, { "Clinker Rise", { to = "cinder" }, "The Shattered Sky: Rivet Market" }, { "The whale", { to = "whale" }, "The Shattered Sky: the whale comes to the first wharf" },
			{ "Monsters", { to = "nest" }, "The Shattered Sky: an island they live on" }, { "First look", { to = "film" }, "The Shattered Sky: the film of your first visit" },
			{ "Quest 1", { to = "q1" }, "The Shattered Sky: A borrowed harness" }, { "Kessa's round", { to = "round" }, "The Shattered Sky: six small jobs on the first ten islands" }, { "Quest 2", { to = "q2" }, "The Shattered Sky: Read the wake" }, { "Quest 3", { to = "q3" }, "The Shattered Sky: The heat ladder" },
			{ "Glasswater Reach", { to = "reef" }, "The Shattered Sky: Salt Berth" }, { "Vesper Groves", { to = "fruit" }, "The Shattered Sky: Tassel Wharf" }, { "Breakwater", { to = "breakwater" }, "The Shattered Sky: the first guardian gets up" },
			{ "Reef monsters", { to = "nest3" }, "The Shattered Sky: Glasswater Reach, where they live" }, { "Grove monsters", { to = "nest4" }, "The Shattered Sky: Vesper Groves, where they live" },
			{ "Quest 4", { to = "q4" }, "The Shattered Sky: An upside-down map" }, { "Quest 5", { to = "q5" }, "The Shattered Sky: The pearl courier" }, { "Quest 6", { to = "q6" }, "The Shattered Sky: The empty sea" }, { "Quest 7", { to = "q7" }, "The Shattered Sky: Under the hanging rows" },
			{ "Its story", { op = "skyStory", to = "card" }, "The Shattered Sky in your life: the card its story stands at" }, { "Story, last question", { op = "skyStory", to = "end" }, "The Shattered Sky in your life: what to do with the wind" },
		} })
		add({ id = "newShatteredHigh", g = "new", n = "The Shattered Sky, high up", s = "The two highest regions: snow and wind (rank A), and the old pump at the very top (rank S).", w = "shattered sky islands high rimewake snow ice noon works snowquill guardian boss nel rusk wind fir slips stamp air pads sleetback chimeveil oathcoil sunvice loadbearer pump last order quest new", me = true, p = { op = "shattered", to = "frost" }, shut = true, city = true, chips = {
			{ "Rimewake", { to = "frost" }, "The Shattered Sky: Frost Landing" }, { "The Noon Works", { to = "sun" }, "The Shattered Sky: Index Wharf" }, { "Snowquill", { to = "snowquill" }, "The Shattered Sky: the second guardian gets up" },
			{ "The Loadbearer", { to = "loadbearer" }, "The Shattered Sky: the last one lifts its head" }, { "Its second part", { to = "loadbearer2" }, "The Shattered Sky: all its sails go up" }, { "Its third part", { to = "loadbearer3" }, "The Shattered Sky: its chest opens" },
			{ "Snow monsters", { to = "nest5" }, "The Shattered Sky: Rimewake, where they live" }, { "Noon monsters", { to = "nest6" }, "The Shattered Sky: the Noon Works, where they live" },
			{ "Quest 8", { to = "q8" }, "The Shattered Sky: Letters in the snow" }, { "Quest 9", { to = "q9" }, "The Shattered Sky: Still air" }, { "Quest 10", { to = "q10" }, "The Shattered Sky: The missing order" }, { "Quest 11", { to = "q11" }, "The Shattered Sky: Give the air a road" }, { "Quest 12", { to = "q12" }, "The Shattered Sky: You can stop now" },
		} })
	end

	-- ── Me ──
	add({ id = "heal", g = "me", n = "Heal", s = "Full Health, and back on your feet if you're down.", w = "revive health hp cure", me = true, p = { op = "heal" } })
	add({ id = "money", g = "me", n = "Add money", s = "In millions of won.", w = "won cash rich", me = true, p = { op = "money" }, inp = { "amount", "1000" }, chips = hunter and { { "+1B", { amount = 1000 }, "+1 billion won" }, { "+100B", { amount = 100000 }, "+100 billion won" } } or nil })
	add({ id = "unlockAll", g = "me", n = "Unlock every look", s = "Hair, outfits, accessories, sets.", w = "wardrobe cosmetics", me = true, p = { op = "unlockAll" } })
	add({ id = "gift", g = "me", n = "Give", s = "To their account.", w = "rolls wallet", me = true, p = { op = "rolls" }, chips = {
		{ "5 rolls", { op = "rolls", amount = 5 }, "Give 5 rolls" },
		{ "10 " .. env.glow, { op = "glow", amount = 10 }, "Give 10 " .. env.glow },
		{ "200 " .. env.premium, { op = "lunacy", amount = 200 }, "Give 200 " .. env.premium },
	} })
	add({ id = "restore", g = "me", n = "Put my life back", s = "As it was before this menu first changed it in this visit. Only this button undoes anything.", w = "undo reset restore snapshot", me = true, p = { op = "restore" }, ask = "Everything since then is lost." })
	add({ id = "kill", g = "me", n = "End this life", s = "To see the end of a life.", w = "die death kill", me = true, p = { op = "kill" }, ask = "This ends the life for good.", danger = true, shut = true })

	-- ── Build ──
	if hunter then
		if has("presets") then
			add({ id = "presets", g = "build", sec = "Whole Hunters", n = "Ready-made Hunters", s = "Rank, stats, gear, moves, all at once. It stays yours.", w = "preset build typical perfect beginner rich end game", list = "presets", each = "Test Hunter: %s", me = true, p = { op = "preset" }, k = { "class" } })
			add({ id = "presetsClass", g = "build", sec = "Whole Hunters", n = "Every class, every upgrade", s = "Up to each Monarch.", w = "preset monarch upgrade s+ ss+ sss+", list = "presetsClass", each = "Test Hunter: %s", me = true, p = { op = "preset" } })
			add({ id = "presetSave", g = "build", sec = "Whole Hunters", n = "Save this Hunter", s = "To put it on again later. Six fit.", w = "preset store keep", p = { op = "presetSave" }, inp = { "name", "Its name", true } })
			add({ id = "presetLoad", g = "build", sec = "Whole Hunters", n = "My saved ones", w = "preset load", list = "mine", each = "My saved: %s", me = true, p = { op = "presetLoad" }, fresh = true })
			add({ id = "presetDrop", g = "build", sec = "Whole Hunters", n = "Delete a saved one", w = "preset", list = "mine", each = "Delete saved: %s", p = { op = "presetDrop" }, ask = "This deletes the saved preset.", fresh = true })
		end
		add({ id = "rank", g = "build", n = "Rank", me = true, p = { op = "rank" }, now = "rank", chips = rankChips("rank", 1, function(L)
			return L .. "-rank"
		end, "None") })
		local cls = {}
		for _, c in cat.classes or {} do
			table.insert(cls, { c.name, { id = c.id }, "Class: " .. c.name })
		end
		add({ id = "class", g = "build", n = "Class", me = true, p = { op = "class" }, now = "class", chips = cls })
		local lv = {}
		for _, v in { 1, 100, 250, 500, 1000 } do
			table.insert(lv, { tostring(v), { level = v }, "Hunter Level " .. v })
		end
		if has("subclasses") then
			add({ id = "upgrade", g = "build", n = "Class upgrade", s = "Past rank S.", w = "s+ ss+ sss+ monarch tier ascend", me = true, p = { op = "upgrade" }, now = "tier", shut = false, chips = { { "None", { tier = 0 }, "Class upgrade: none" }, { "S+", { tier = 1 }, "Class upgrade: S+" }, { "SS+", { tier = 2 }, "Class upgrade: SS+" }, { "SSS+", { tier = 3 }, "Class upgrade: SSS+ (Monarch)" } } })
			add({ id = "subclass", g = "build", n = "Subclass", s = "Its class comes with it.", w = "class path specialization", list = "subclasses", each = "Subclass: %s", me = true, p = { op = "subclass" }, now = "sub" })
			add({ id = "monarch", g = "build", n = "Become a Monarch", s = "With every star, move and piece of gear.", w = "sss+ ruler crown preset", list = "monarchs", each = "Become the %s", me = true, p = { op = "monarch" }, now = "monarch" })
		end
		if has("worlds") then
			local w = {}
			for i, x in cat.worlds do
				w[i] = { x.name, { id = x.id }, "World: " .. x.name }
			end
			add({ id = "difficulty", g = "build", n = "How hard", s = "From the next Gate on.", w = "difficulty hard danger nightmare normal", me = true, p = { op = "difficulty" }, now = "difficulty", chips = w })
		end
		add({ id = "level", g = "build", n = "Hunter Level", w = "xp", me = true, p = { op = "level" }, now = "level", chips = lv, inp = { "level", "Level" } })
		add({ id = "points", g = "build", n = "Skill points", s = "To spend in the skill tree.", w = "give skill points sp star tree free", me = true, p = { op = "points" }, now = "points", inp = { "amount", "How many" }, chips = {
			{ "+5", { amount = 5 }, "Give 5 skill points" }, { "+25", { amount = 25 }, "Give 25 skill points" }, { "+100", { amount = 100 }, "Give 100 skill points" },
			{ "All stars", { every = true }, "Give skill points for every star" }, { "Take back", { amount = -100000 }, "Take given skill points back" },
		} })
		add({ id = "mastery", g = "build", n = "Mastery of every move", s = "V awakens it.", w = "moves skills", me = true, p = { op = "mastery" }, chips = {
			{ "I", { rank = 1 }, "Mastery I" }, { "III", { rank = 3 }, "Mastery III" }, { "V", { rank = 5 }, "Mastery V, awakened" }, { "X", { rank = 10 }, "Mastery X, the last" },
		} })
		add({ id = "stars", g = "build", n = "Skill tree stars", s = "Every star at this rank.", w = "ascendant sky", me = true, p = { op = "stars" }, chips = {
			{ "0", { ranks = 0 }, "Stars: none" }, { "1", { ranks = 1 }, "Stars at 1" }, { "5", { ranks = 5 }, "Stars at 5" }, { "10", { ranks = 10 }, "Stars at 10" },
		} })
	end
	add({ id = "maxStats", g = "build", n = "Every stat", w = "max all", me = true, p = { op = "maxStats" }, inp = { "value", "Value" }, chips = {
		{ "To the limit", {}, "Every stat to its limit" }, { "300", { value = 300 }, "Every stat 300" }, { "999", { value = 999 }, "Every stat 999" },
	} })
	add({ id = "limits", g = "build", n = "Raise every limit", me = true, p = { op = "limitBreak" }, inp = { "amount", "By" }, chips = hunter and { { "To 999", { op = "limit999" }, "Limits to 999" } } or nil })
	for _, st in cat.stats or {} do
		add({ id = "stat_" .. st.id, g = "build", sec = "One stat", n = st.name, w = "stat set", me = true, p = { op = "stat", stat = st.id }, stat = st.id, inp = { "value", "Value" } })
	end
	add({ id = "talent", g = "build", sec = "More", n = "Talent", s = "Every talent, the rarest first.", list = "talents", each = "Talent: %s", me = true, p = { op = "talent" }, now = "talent" })
	add({ id = "traits", g = "build", sec = "More", n = "Traits", s = "Press one to give it, or to take it away.", list = "traits", each = "Trait: %s", me = true, p = { op = "trait" }, toggle = "traits" })
	add({ id = "extraTalents", g = "build", sec = "More", n = "Extra talents", s = "On top of the one they were born with.", list = "talents", each = "Extra talent: %s", me = true, p = { op = "trait" }, toggle = "traits" })
	if hunter then
		add({ id = "leveler", g = "build", sec = "More", n = "The Leveler", s = "No ceiling on the Hunter Level.", me = true, p = { op = "leveler" }, chips = { { "On", { on = true }, "The Leveler: on" }, { "Off", { on = false }, "The Leveler: off" } } })
	end
	if has("forms") and not hunter then
		add({ id = "form", g = "build", sec = "More", n = "What they are", list = "forms", me = true, p = { op = "form" }, now = "form" })
	end
	if has("styles") then
		add({ id = "style", g = "build", sec = "More", n = "Fighting style", list = "styles", me = true, p = { op = "style" } })
	end

	-- ── Fight ──
	if hunter and has("foes") then
		add({ id = "switches", g = "fight", n = "Switches", s = "Never die, free MP, no waiting, freeze foes, show hits.", w = "god mode mana cooldown freeze hitbox invincible", list = "switches", each = "Switch: %s", p = { op = "switch" }, toggle = "@on", city = true })
		add({ id = "switchOff", g = "fight", n = "Every switch off", p = { op = "switchOff" }, city = true })
		add({ id = "slow", g = "fight", n = "Slow motion", s = "Effects on your own screen only.", w = "speed time slowmo", c = "slow", chips = { { "Off", { to = 1 }, "Slow motion off" }, { "Half", { to = 0.5 }, "Slow motion: half speed" }, { "Quarter", { to = 0.25 }, "Slow motion: quarter speed" }, { "Tenth", { to = 0.1 }, "Slow motion: a tenth" } } })
		add({ id = "myHealth", g = "fight", n = "My Health", w = "one hp low", p = { op = "myHealth" }, city = true, chips = { { "1", { share = 0 }, "My Health to 1" }, { "Half", { share = 0.5 }, "My Health to half" }, { "Full", { share = 1 }, "My Health to full" } } })
		add({ id = "pictures", g = "fight", n = "Effect pictures", s = "What effects are drawn with, on your own screen.", w = "vfx effect texture particle beam", c = "pictures", chips = { { "Roblox", { ours = false }, "Effect pictures: Roblox" }, { "Ours", { ours = true }, "Effect pictures: ours" } } })
		add({ id = "bossFight", g = "fight", sec = "Bosses", n = "Fight a boss", s = "In its own room, at once.", w = "boss spawn", list = "fights", each = "Boss: %s", me = true, p = { op = "bossFight" }, shut = true, city = true })
		add({ id = "bossPhase", g = "fight", sec = "Bosses", n = "Go to its phase", w = "boss", me = true, p = { op = "bossPhase" }, city = true, chips = { { "2", { phase = 2 }, "Boss phase 2" }, { "3", { phase = 3 }, "Boss phase 3" }, { "4", { phase = 4 }, "Boss phase 4" }, { "Nearly dead", { last = true }, "Boss nearly dead" } } })
		add({ id = "bossAgain", g = "fight", sec = "Bosses", n = "Start the fight again", w = "restart retry boss", me = true, p = { op = "bossAgain" }, shut = true, city = true })
		add({ id = "dummy", g = "fight", sec = "Foes", n = "A training dummy", s = "Shows each hit, the biggest, and damage a second.", w = "dps damage test target", p = { op = "dummy" }, shut = true, city = true })
		add({ id = "foe", g = "fight", sec = "Foes", n = "Put a monster here", s = "In front of you.", w = "spawn monster enemy", list = "foes", each = "Monster: %s", p = { op = "foe" }, k = { "count", "foeRank", "strong" }, shut = true, city = true })
		add({ id = "foeHealth", g = "fight", sec = "Foes", n = "Foes near me", w = "kill one health", p = { op = "foeHealth" }, city = true, chips = { { "1 Health", { share = 0 }, "Foes near me: 1 Health" }, { "Full", { share = 1 }, "Foes near me: full Health" }, { "Beaten", { dead = true }, "Foes near me: beaten" } } })
		add({ id = "foesClear", g = "fight", sec = "Foes", n = "Take test foes away", w = "clear remove despawn dummy", p = { op = "foesClear" }, city = true })
	end
	if hunter then
		add({ id = "tryMove", g = "fight", sec = "Look at a move", n = "Try a move", s = "Any move, really cast at a dummy.", w = "skill ability cast spell damage", list = "moves", each = "Try: %s", p = { op = "tryMove" }, k = { "awakened" }, shut = true, city = true })
		add({ id = "moveFx", g = "fight", sec = "Look at a move", n = "Play a move", s = "Only the effect: nothing is hurt.", w = "effect vfx skill ability", list = "moves", each = "Move: %s", me = true, p = { op = "abilityFx" }, k = { "awakened", "element" }, shut = true, city = true })
	end
	if has("bosses") and not hunter then
		add({ id = "battle", g = "fight", n = "Boss battle in turns", list = "bosses", me = true, p = { op = "battle" }, shut = true })
	end

	-- ── Gates ──
	if hunter then
		local gk = { "rank", "kind", "dungeon", "where" }
		local ik = { "rank", "kind", "dungeon", "layout" }
		if knobs.goal then
			table.insert(ik, "goal")
		end
		if knobs.turn then
			table.insert(ik, "turn")
		end
		add({ id = "gateOpen", g = "gates", n = "Open this Gate in the city", s = "Beside them, or in the district you pick.", w = "gate red double break", me = true, p = { op = "gateSpawn" }, k = gk, shut = true, city = true })
		add({ id = "gateIn", g = "gates", n = "Go straight inside", s = "The Gate you picked, no walk, no card.", w = "enter dungeon raid", me = true, p = { op = "gateIn" }, k = ik, shut = true, city = true, chips = { { "First room", {}, "Inside the Gate, first room" }, { "Boss", { boss = true }, "Inside the Gate, at its boss" }, { "Enchanted", { enchanted = true }, "Inside the Gate, enchanted boss" } }, also = {
			{ { kind = "red" }, "Go inside a Red Gate" }, { { kind = "double" }, "Go inside a Double Dungeon" }, { { kind = "break" }, "Go to a Dungeon Break" },
		} })
		add({ id = "gateCard", g = "gates", n = "Go in from the life screen", s = "A card comes up: GO IN.", w = "gate raid card dungeon", me = true, p = { op = "gateCard" }, k = { "rank", "dungeon" }, shut = true, chips = {
			{ "Raid", { situation = "raid" }, "Gate card: a raid" }, { "Red", { situation = "red" }, "Gate card: a Red Gate" }, { "Double", { situation = "double" }, "Gate card: a Double Dungeon" },
			{ "Break", { situation = "break" }, "Gate card: a Dungeon Break" }, { "Street", { situation = "city" }, "Gate card: in the street" },
		} })
		add({ id = "gateSteps", g = "gates", sec = "Inside a Gate", n = "Move on", w = "skip room", me = true, p = { op = "gateNext" }, city = true, chips = {
			{ "Clear room", { op = "gateClear" }, "Clear this room" }, { "Next room", { op = "gateNext" }, "Next room" }, { "Boss room", { op = "gateBoss" }, "Go to the boss's room" },
		} })
		add({ id = "gateEnd", g = "gates", sec = "Inside a Gate", n = "End it", w = "finish leave win", me = true, p = { op = "gateEnd" }, city = true, chips = {
			{ "Win it", { how = "won" }, "Win this Gate" }, { "Leave", { how = "out" }, "Leave this Gate, nothing lost" },
		} })
		add({ id = "gateRed", g = "gates", sec = "Inside a Gate", n = "Red Gate forest", s = "Once its wall is down.", w = "snow elf bear survive last stand", me = true, p = { op = "gateRed" }, city = true, chips = {
			{ "Last stand", { what = "last" }, "Red Gate: the last stand" }, { "Elf boss", { what = "elf" }, "Red Gate: the elf boss" }, { "Bear boss", { what = "bear" }, "Red Gate: the bear boss" }, { "Blizzard", { what = "blizzard" }, "Red Gate: a blizzard" }, { "Survived", { what = "out" }, "Red Gate: lived through it" },
		} })
		add({ id = "gateEnchant", g = "gates", sec = "Inside a Gate", n = "Its boss", s = "Before you reach its room.", w = "enchanted", me = true, p = { op = "gateEnchant" }, city = true, chips = { { "Enchanted", { on = true }, "This Gate's boss: enchanted" }, { "Ordinary", { on = false }, "This Gate's boss: ordinary" } } })
		add({ id = "trial", g = "gates", sec = "More", n = "Class trial", s = "Of the class above, or your own.", w = "upgrade monarch", me = true, p = { op = "trial" }, k = { "class" }, shut = true, city = true, chips = { { "S+", { tier = 1 }, "Class trial: S+" }, { "SS+", { tier = 2 }, "Class trial: SS+" }, { "SSS+", { tier = 3 }, "Class trial: SSS+" } } })
		add({ id = "exam", g = "gates", sec = "More", n = "Rank exam", s = "Puts you one rank under it first.", w = "rank up letter rival proctor", me = true, p = { op = "exam" }, shut = true, city = true, chips = { { "D", { letter = "D" }, "Rank exam: D" }, { "C", { letter = "C" }, "Rank exam: C" }, { "B", { letter = "B" }, "Rank exam: B" } } })
		add({ id = "bounty", g = "gates", sec = "More", n = "Take a bounty", s = "The first one on today's board.", w = "work mission hunt", me = true, p = { op = "bounty" }, city = true })
		add({ id = "gateTry", g = "gates", sec = "Inside a Gate", n = "Put a chest here", w = "room hollow cache", p = { op = "dispatch" }, studio = true, city = true, chips = {
			{ "Room", { id = "chest" }, "Room chest here" }, { "Boss", { id = "bossChest" }, "Boss chest here" }, { "Hollow", { id = "hollow" }, "Hollow cache here" },
		} })
	end

	-- ── City ──
	if hunter then
		add({ id = "go", g = "city", n = "Go to", s = "At once, no taxi.", w = "teleport taxi travel place", list = "stops", each = "Go to %s", key = "to", me = true, p = { op = "teleport" }, shut = true, city = true })
		add({ id = "spot", g = "city", n = "More places", s = "Beside it, on the street.", w = "teleport", list = "spots", each = "Go to %s", me = true, p = { op = "spot" }, shut = true, city = true })
		add({ id = "harbour", g = "city", n = "The ferry harbor's work", s = "When an island needs help. Else the ferry pier.", w = "island boat harbor teleport", me = true, p = { op = "harbour" }, shut = true, city = true })
		add({ id = "clock", g = "city", n = "Time of day", s = "For everyone.", w = "hour night day morning", p = { op = "clock" }, inp = { "hour", "Hour" }, city = true, chips = { { "Morning", { hour = 8 }, "Time: morning" }, { "Noon", { hour = 12 }, "Time: noon" }, { "Dusk", { hour = 18.5 }, "Time: dusk" }, { "Night", { hour = 23 }, "Time: night" } } })
		add({ id = "weather", g = "city", n = "Weather", w = "rain fog clear sky", p = { op = "weather" }, city = true, chips = { { "Clear", { kind = "clear" }, "Weather: clear" }, { "Rain", { kind = "rain" }, "Weather: rain" }, { "Fog", { kind = "fog" }, "Weather: fog" } } })
		add({ id = "stopAll", g = "city", n = "End what is on", w = "stop event gate island", p = { op = "eventsEnd" }, city = true, chips = { { "City events", {}, "End every city event" }, { "Open Gates", { op = "gatesClose" }, "Close every Gate in the city" }, { "Island", { op = "liveEvent", kind = "islandEnd" }, "End the island arc" } } })
		-- (every Saltwind in this menu is the island with a story, Latest `isle`: the older one, a card story with a
		-- dungeon of its own, had a button here too, and that was the one people ended up on)
		add({ id = "island", g = "city", n = "Open an island now", s = "For everybody, and it takes you along. About half a minute.", w = "saltwind jeju kettlehorn volcano arc ferry raid", me = true, p = { op = "isle", act = 1 }, shut = true, city = true, chips = { { "Saltwind", { arc = "saltwind" }, "Open Saltwind Island now" }, { "Jeju", { arc = "jeju" }, "Open Jeju now" }, { "Kettlehorn", { arc = "kettlehorn" }, "Open Kettlehorn now" }, { "Next part", { op = "liveEvent", kind = "islandNext" }, "Island: next part" }, { "End it", { op = "liveEvent", kind = "islandEnd" }, "Island: end it" } } })
		add({ id = "monarchInvasion", g = "city", n = "Monarch invasion", s = "The hourly one, now. All who walk the city are in it.", w = "event boss hourly sky gates world cutscene", p = { op = "liveEvent" }, k = { "rank" }, shut = true, city = true, chips = { { "Start", { kind = "monarch" }, "Start the Monarch invasion" }, { "Next part", { kind = "monarchNext" }, "Monarch invasion: next part" }, { "End it", { kind = "monarchEnd" }, "End the Monarch invasion" } } })
		add({ id = "monarchWho", g = "city", n = "Which Monarch comes", s = "Starts it with this one.", w = "invasion corrow isaura marrowen saverne", p = { op = "liveEvent" }, k = { "rank" }, shut = true, city = true, chips = { { "Corrow", { kind = "corrow" }, "Monarch invasion: Corrow" }, { "Isaura", { kind = "isaura" }, "Monarch invasion: Isaura" }, { "Marrowen", { kind = "marrowen" }, "Monarch invasion: Marrowen" }, { "Saverne", { kind = "saverne" }, "Monarch invasion: Saverne" } } })
		add({ id = "live", g = "city", n = "Start a city event", s = "For everyone walking the city.", w = "event island arc break boss", list = "live", each = "Event: %s", key = "kind", p = { op = "liveEvent" }, k = { "rank" }, shut = true, city = true })
		add({ id = "bossOut", g = "city", n = "World boss", p = { op = "dispatch" }, k = { "rank" }, shut = true, city = true, chips = {
			{ "Vigil", { id = "vigil" }, "World boss: Vigil" }, { "Arcflash", { id = "arcflash" }, "World boss: Arcflash" }, { "Vesper", { id = "vesper" }, "World boss: Vesper" },
		} })
		add({ id = "evac", g = "city", n = "Evacuation", w = "event", p = { op = "dispatch", id = "evacuation" }, k = { "rank" }, shut = true, city = true })
		add({ id = "inspect", g = "city", n = "Count what is out", s = "Gates, drops and players in the city now.", p = { op = "dispatch", id = "inspect" }, studio = true, city = true })
	end

	-- ── Life ──
	if hunter then
		add({ id = "opening", g = "life", sec = "Cutscenes", n = "The opening", w = "intro cinematic film scene title", c = "opening", shut = true, s = "Seven seconds, with their own Hunter.", chips = { { "Play", { story = false }, "The opening" }, { "Story film", { story = true }, "The older film, half a minute" } } })
		add({ id = "upScene", g = "life", sec = "Cutscenes", n = "A class upgrade", s = "They get it for real: take it off in Build.", w = "crowning monarch s+ scene cutscene", me = true, p = { op = "upgrade" }, shut = true, city = true, chips = { { "S+", { tier = 1 }, "Scene: class upgrade S+" }, { "SS+", { tier = 2 }, "Scene: class upgrade SS+" }, { "SSS+", { tier = 3 }, "Scene: class upgrade to Monarch" } } })
		add({ id = "bossMoments", g = "life", sec = "Cutscenes", n = "In a boss fight now", w = "phase change last blow scene cutscene boss", me = true, p = { op = "bossPhase" }, shut = true, city = true, chips = { { "Phase 2", { phase = 2 }, "Scene: the boss changes, phase 2" }, { "Phase 3", { phase = 3 }, "Scene: the boss changes, phase 3" }, { "Last blow", { op = "foeHealth", dead = true }, "Scene: the last blow on the boss" } } })
		add({ id = "scene", g = "life", sec = "Cutscenes", n = "Play a cutscene", s = "On your own screen, where you stand.", w = "cinematic film scene replay", list = "scenes", each = "Cutscene: %s", c = "scene", shut = true, city = true })
		add({ id = "bossScene", g = "life", sec = "Cutscenes", n = "Watch a boss come in", s = "Its real entrance, in its room. The fight starts after it.", w = "intro entrance cinematic", list = "fights", each = "Entrance: %s", me = true, p = { op = "bossFight" }, shut = true, city = true })
		add({ id = "years", g = "life", sec = "The life", n = "Let years go by", s = "Nothing asks you anything on the way.", w = "age up time skip", me = true, p = { op = "years" }, inp = { "n", "Years" }, chips = { { "+1", { n = 1 }, "Let 1 year go by" }, { "+5", { n = 5 }, "Let 5 years go by" }, { "+10", { n = 10 }, "Let 10 years go by" } } })
		add({ id = "bonds", g = "life", sec = "The life", n = "How everyone feels about them", w = "relationship bond love friend", me = true, p = { op = "bonds" }, chips = { { "0", { value = 0 }, "Everyone's bond to 0" }, { "50", { value = 50 }, "Everyone's bond to 50" }, { "100", { value = 100 }, "Everyone's bond to 100" } } })
		add({ id = "person", g = "life", sec = "The life", n = "Somebody new in their life", w = "relationship family child friend rival mentor", list = "kin", each = "New person: %s", key = "kind", me = true, p = { op = "person" } })
		add({ id = "job", g = "life", sec = "The life", n = "Job", w = "work career", list = "jobs", each = "Job: %s", me = true, p = { op = "job" } })
		add({ id = "saga", g = "life", sec = "Stories", n = "Start a saga", s = "Its first card, now.", w = "story arc", list = "sagas", each = "Saga: %s", me = true, p = { op = "event", force = true }, shut = true })
	end
	add({ id = "event", g = "life", sec = "Stories", n = "Story cards", s = "Any card, now, over whatever is open.", w = "event", list = "events", each = "Card: %s", me = true, p = { op = "event", force = true }, shut = true })
	if hunter then
		add({ id = "arc", g = "life", sec = "Stories", n = "Start a story arc", s = "An island takes you there. The Old Crowns come a year at a time.", w = "saga", me = true, p = { op = "arc" }, shut = true, chips = { { "Saltwind", { op = "isle", id = "saltwind", act = 1 }, "Story arc: Saltwind Island" }, { "Jeju", { op = "isle", arc = "jeju", act = 1 }, "Story arc: Jeju" }, { "Kettlehorn", { op = "isle", arc = "kettlehorn", act = 1 }, "Story arc: Kettlehorn" }, { "Old Crowns", { id = "crown" }, "Story arc: The Old Crowns" } } })
		local rd = rankChips("rank", 1, function(L)
			return "Rank Day: " .. L
		end)
		table.insert(rd, { "Leveler", { leveler = true }, "Rank Day: the Leveler" })
		add({ id = "rankDay", g = "life", sec = "Stories", n = "Rank Day again", s = "What the orb will read.", me = true, p = { op = "rankDay" }, chips = rd, shut = true })
		add({ id = "licence", g = "life", sec = "Stories", n = "License Day", s = "The Association's letter, now.", me = true, p = { op = "licenceDay" }, shut = true })
	end
	add({ id = "age", g = "life", sec = "The life", n = "Age", s = "Only the number: no years are lived.", w = "years old", me = true, p = { op = "stat", stat = "age" }, stat = "age", inp = { "value", "Age" } })
	if has("homes") then
		add({ id = "home", g = "life", sec = "The life", n = "Home", s = "They move in at once.", w = "house", list = "homes", each = "Home: %s", me = true, p = { op = "home" }, now = "home" })
	end
	if has("guilds") then
		add({ id = "guild", g = "life", sec = "The life", n = "Join a guild", s = "The strongest first.", list = "guilds", each = "Guild: %s", me = true, p = { op = "guild" } })
		add({ id = "guildOwn", g = "life", sec = "The life", n = "Their guild", me = true, p = { op = "guild" }, chips = { { "Found one", { found = true }, "Found a guild" }, { "Leave it", { leave = true }, "Leave the guild" } } })
	end
	add({ id = "cond", g = "life", sec = "More", n = "Conditions", s = "An illness or a wound.", w = "sick injury", list = "conditions", each = "Condition: %s", me = true, p = { op = "condition" } })
	add({ id = "cure", g = "life", sec = "More", n = "Cure everything", me = true, p = { op = "condition", id = "any", on = false } })
	add({ id = "lookRandom", g = "life", sec = "More", n = "A random look", me = true, p = { op = "look", random = true } })
	for _, catId in cat.lookOrder or {} do
		local def = cat.looks[catId]
		cat["look_" .. catId] = def.options
		add({ id = "look_" .. catId, g = "life", sec = "Look", n = def.name, w = "look style", list = "look_" .. catId, each = def.name .. ": %s", me = true, p = { op = "look", category = catId } })
	end
	if has("careers") then
		add({ id = "career", g = "life", sec = "More", n = "Career", list = "careers", me = true, p = { op = "career" } })
	end
	if has("factions") then
		add({ id = "rep", g = "life", sec = "More", n = "Standing 100 with", list = "factions", me = true, p = { op = "rep", value = 100 } })
	end
	if not hunter then
		add({ id = "office", g = "life", sec = "More", n = "Found an office", me = true, p = { op = "office" } })
		add({ id = "lifespan", g = "life", sec = "More", n = "Lifespan", me = true, p = { op = "lifespan" }, inp = { "amount", "Years" } })
	end
	add({ id = "flag", g = "life", sec = "More", n = "Flags", s = "A story switch, by its id.", me = true, p = { op = "flag" }, inp = { "id", "licensed", true }, chips = { { "Set", { on = true } }, { "Clear", { on = false } } } })

	-- ── Items ──
	if hunter then
		add({ id = "weaponGrade", g = "items", n = "A weapon of this grade", s = "Of the class, stars and shine above.", w = "sword random", me = true, p = { op = "weapon" }, k = { "class", "stars", "shiny" }, chips = rankChips("grade", 1, function(L)
			return "Weapon: any " .. L .. "-rank"
		end) })
		add({ id = "weapon", g = "items", n = "A weapon by name", s = "Every weapon in the game.", w = "sword bow staff", list = "weapons", each = "Weapon: %s", key = "base", me = true, p = { op = "weaponNamed" }, k = { "stars", "shiny" } })
		add({ id = "chest", g = "items", n = "Open a good chest", s = "Money, a weapon and Forge spoils.", me = true, p = { op = "chest" }, chips = rankChips("grade", 1, function(L)
			return "Open an " .. L .. "-rank chest"
		end) })
		add({ id = "chestDrop", g = "items", n = "A chest at their feet", me = true, p = { op = "chestDrop" }, city = true, shut = true, chips = rankChips("grade", 1, function(L)
			return "Drop an " .. L .. "-rank chest"
		end) })
		add({ id = "drop", g = "items", n = "Drop in front of me", w = "crystal case", p = { op = "dispatch" }, k = { "rank" }, studio = true, city = true, shut = true, chips = {
			{ "Weapon case", { id = "case" }, "Drop a weapon case" }, { "Crystal", { id = "prism" }, "Drop a mana crystal" }, { "Enchanted", { id = "gold" }, "Drop an enchanted crystal" },
		} })
		add({ id = "supplies", g = "items", n = "Stock the forge", s = "Frames, lenses and 100 crystals.", w = "workshop materials", p = { op = "dispatch", id = "supplies" }, studio = true, city = true })
		add({ id = "title", g = "items", n = "Titles", s = "Press one to wear it.", list = "titles", each = "Title: %s", me = true, p = { op = "title" } })
		add({ id = "titleAll", g = "items", n = "Every title", me = true, p = { op = "title", id = "all" } })
		add({ id = "ride", g = "items", n = "Rides", w = "bike car helicopter mount", list = "rides", each = "Ride: %s", me = true, p = { op = "ride" } })
	end
	add({ id = "gear", g = "items", n = "Any other item", s = "Clothes, charms, tools.", w = "gear armor armor", list = "gear", each = "Item: %s", me = true, p = { op = "gear" } })

	-- ── Players ──
	if hunter then
		add({ id = "playerTools", g = "players", n = "The player above", w = "teleport moderation", me = true, p = { op = "goTo" }, city = true, chips = { { "Go to", { op = "goTo" }, "Go to the picked player" }, { "Bring here", { op = "bring" }, "Bring the picked player here" }, { "Heal", { op = "heal" }, "Heal the picked player" } } })
	end

	-- ── Checks ──
	if hunter then
		add({ id = "graphics", g = "checks", n = "Graphics", s = "On your screen.", w = "quality fps low medium high laptop", c = "graphics", now = "graphics", chips = { { "Auto", { graphics = "auto" }, "Graphics: Auto" }, { "Low", { graphics = "low" }, "Graphics: Low" }, { "Medium", { graphics = "medium" }, "Graphics: Medium" }, { "High", { graphics = "high" }, "Graphics: High" } } })
		add({ id = "numbers", g = "checks", n = "Numbers while I play", s = "FPS, ping and more in the corner.", w = "fps ping memory triangles parts overlay", c = "numbers" })
		add({ id = "guided", g = "checks", n = "Walk me through", s = "Takes you to each part of the game. Mark it OK or Broken there.", w = "test everything checklist tour", c = "guided", shut = true })
		add({ id = "quick", g = "checks", n = "Quick checks", s = "Looks at every weapon, monster, boss, move and card by itself.", w = "automatic test", p = { op = "quick" } })
		add({ id = "myMoves", g = "checks", n = "Cast all my moves", s = "At a dummy, one after another. Then it says which drew nothing.", w = "vfx effects skills abilities show visible test", c = "myMoves", shut = true, city = true })
		add({ id = "report", g = "checks", n = "Copy report", s = "Your marks, this device and the last errors, as text to paste.", w = "log error bug", p = { op = "report" } })
		add({ id = "marksClear", g = "checks", n = "Clear my marks", p = { op = "marksClear" } })
		for _, x in Actions.WALK do
			add({ id = "walk_" .. x.id, g = "checks", sec = "The game, one part at a time", n = x.n, s = x.s, w = "walk check test " .. (x.w or ""), c = "walk", inp = { "note", "A note", true }, chips = { { "Go", { go = true }, "Test: " .. x.n }, { "OK", { mark = "ok" } }, { "Broken", { mark = "broken" } } } })
		end
	end

	-- ── World ──
	add({ id = "announce", g = "world", n = "Announce", s = "To everyone. Filtered like chat.", w = "message say", p = { op = "announce" }, inp = { "text", "Your message", true }, ask = "Everyone in the server will read it." })
	add({ id = "world", g = "world", n = "World event", s = "Every player sees it.", list = "worldEvents", each = "World event: %s", p = { op = "world" }, now = "world" })
	add({ id = "worldEnd", g = "world", n = "End the world event", p = { op = "world", id = "", on = false } })
	if has("daily") then
		add({ id = "daily", g = "world", n = "Today's event", list = "daily", each = "Today: %s", p = { op = "daily" }, now = "daily" })
	end
	add({ id = "codeAdd", g = "world", sec = "Codes", n = "Make a code", s = "Players type it in the store.", p = { op = "codeAdd" }, form = {
		{ "code", "The code, like SUMMER" }, { "grants", "What it gives, like rolls:3, " .. string.lower(env.premium) .. ":100" }, { "note", "A message with it (you can leave this empty)" }, { "days", "Days it lasts (empty: for ever)", true },
	} })
	add({ id = "codeRemove", g = "world", sec = "Codes", n = "Codes that work now", s = "Press one to stop it.", list = "codes", each = "Stop code: %s", key = "code", p = { op = "codeRemove" }, ask = "The code stops working for everyone.", fresh = true })

	-- (what shares a small heading stands together, in the order the headings first came)
	local at, n = {}, 0
	for i, a in list do
		local key = a.g .. "|" .. (a.sec or "")
		if not at[key] then
			n += 1
			at[key] = if a.sec then n else 0
		end
		a.at = at[key] * 1000 + i
	end
	table.sort(list, function(a, b)
		return a.at < b.at
	end)
	for _, a in list do
		a.at = nil
	end
	return { walk = if hunter then Actions.WALK else nil, groups = Actions.GROUPS, actions = list, knobs = knobs }
end

return Actions
