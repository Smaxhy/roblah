--[[
	THE ISLAND ARCS (BitLeveling, ORIGINAL GAME CONTENT): the two big open-world operations and the
	clock they run on. Pure data and pure functions: the server runs them (server/HunterLive/
	IslandArcs, IslandOps), the client counts down to them (client/ArcCalendar), tests read them.

	ONE CLOCK FOR EVERYBODY. An arc's time is worked out from the UTC time alone, one every
	CLOCK.period: every server in the world opens the same island at the same minute, nothing is
	rolled. Friends can plan for it. Between arcs an island can't be reached at all.

		I.at(now, clock?) -> {
			phase = "quiet" | "build" | "raise" | "open" | "after",
			arc, t0,           (the arc now building, open or just over)
			left,              (seconds to the end of this phase)
			next = { arc, t0 } (the next one to open, not counting one already open)
		}
		I.nextOf(arc, now, clock?) -> t0        when that island next opens
		I.whenWords(t0, now) -> "Saturday 19:00 UTC, in 3 hours 20 minutes"
		I.leftWords(seconds) -> "3 hours 20 minutes"

	THE HOUR OF AN ARC, from t0 (I.CLOCK, seconds):
		-signs   the travel desks and the harbour count it down, stores pile up on the deck
		-build   the harbour fills, patrol boats leave, the news says why, the countdown runs
		-build   and from then on the island is built out at sea, a millisecond at a time
		-raise   the patrol boats leave
		0        the boats take crews; the operation starts. They sail until `open` is over
		open     the operation: its stages, then the finale. Not won by then: the force pulls back
		after    the quiet: chests, the wounded, the last boats. Then the island is gone again

	Tunable in Config.hunterLive.arcs.clock (any of these, and slots, a weekly list).
]]

local Drops = require(script.Parent.Parent.Parent.Hunter.Drops) :: any

local I = {}

I.CLOCK = {
	build = 30 * 60,
	raise = 6 * 60,
	open = 50 * 60,
	after = 6 * 60,
	-- a boss still standing when the time is up: the boats wait this much longer
	grace = 6 * 60,
	-- nothing else that is big starts from this long before an arc until it is over
	hush = 12 * 60,
	-- a server that starts in the middle of an arc joins it unless less than this is left of it
	least = 12 * 60,
	-- ONE ARC EVERY SIX HOURS OR SO, the three islands in turn (each about every nineteen). The quarter
	-- hour over makes four arcs take a day and an hour, so the times move on an hour a day: in 25
	-- days each has come at every hour, and no time zone always gets the bad ones
	period = 6 * 3600 + 15 * 60,
	-- the signs in the city count down from this long before
	signs = 60 * 60,
	-- slots = { { "Tue", 19, 0, "saltwind" } }: a weekly list instead (Config.hunterLive.arcs.clock)
}
local DAYS = { Mon = 0, Tue = 1, Wed = 2, Thu = 3, Fri = 4, Sat = 5, Sun = 6 }
local DAY_NAMES = { [0] = "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday" }
local DAY, WEEK = 86400, 7 * 86400

-- (1 January 1970 was a Thursday: this is the Monday before it)
local function weekStart(t: number): number
	return math.floor((t + 3 * DAY) / WEEK) * WEEK - 3 * DAY
end
local function mergedClock(over: any?): any
	local c = table.clone(I.CLOCK)
	for k, v in (type(over) == "table" and over) or {} do
		c[k] = v
	end
	-- (never two at once, whatever Config says)
	c.period = math.max(c.period, c.build + c.open + c.grace + c.after + c.hush)
	return c
end
I.mergedClock = mergedClock

-- every opening from `from` for `span` seconds, in order: { { arc, t0 } }
function I.list(from: number, span: number, clock: any?): { any }
	local c = mergedClock(clock)
	local out = {}
	if not c.slots then
		-- (counted from 1970: every server counts the same ones)
		local n = math.ceil(from / c.period)
		while n * c.period < from + span do
			table.insert(out, { arc = I.ORDER[n % #I.ORDER + 1], t0 = n * c.period })
			n += 1
		end
		return out
	end
	local w = weekStart(from) - WEEK
	while w < from + span do
		for _, s in c.slots do
			local t0 = w + (DAYS[s[1]] or 0) * DAY + s[2] * 3600 + (s[3] or 0) * 60
			if t0 >= from and t0 < from + span then
				table.insert(out, { arc = s[4], t0 = t0 })
			end
		end
		w += WEEK
	end
	table.sort(out, function(a, b)
		return a.t0 < b.t0
	end)
	return out
end

function I.at(now: number, clock: any?): any
	local c = mergedClock(clock)
	local first, next = nil, nil
	for _, s in I.list(now - c.open - c.after, c.open + c.after + (if c.slots then 8 * DAY else c.period * 2), clock) do
		if not first and now < s.t0 + c.open + c.after then
			first = s
		end
		if s.t0 > now and not next then
			next = s
		end
		if first and next then
			break
		end
	end
	if not first then
		return { phase = "quiet", left = math.huge }
	end
	local t = now - first.t0
	local phase, left
	if t < -c.build then
		phase, left = "quiet", -c.build - t
	elseif t < -c.raise then
		phase, left = "build", -c.raise - t
	elseif t < 0 then
		phase, left = "raise", -t
	elseif t < c.open then
		phase, left = "open", c.open - t
	else
		phase, left = "after", c.open + c.after - t
	end
	return { phase = phase, arc = if phase == "quiet" then nil else first.arc, t0 = if phase == "quiet" then nil else first.t0, left = left, next = next }
end

function I.nextOf(arc: string, now: number, clock: any?): number?
	local c = mergedClock(clock)
	for _, s in I.list(now, if c.slots then 8 * DAY else c.period * (#I.ORDER + 1), clock) do
		if s.arc == arc and s.t0 > now then
			return s.t0
		end
	end
	return nil
end

function I.leftWords(seconds: number): string
	local s = math.max(0, math.floor(seconds + 0.5))
	local d, h, m = math.floor(s / DAY), math.floor(s % DAY / 3600), math.floor(s % 3600 / 60)
	local function n(v: number, word: string): string
		return v .. " " .. word .. (if v == 1 then "" else "s")
	end
	if d > 0 then
		return n(d, "day") .. (if h > 0 then " " .. n(h, "hour") else "")
	elseif h > 0 then
		return n(h, "hour") .. (if m > 0 then " " .. n(m, "minute") else "")
	elseif m > 0 then
		return n(m, "minute")
	end
	return n(s, "second")
end
function I.dayWords(t0: number): string
	local d = math.floor((t0 + 3 * DAY) % WEEK / DAY)
	return string.format("%s %02d:%02d UTC", DAY_NAMES[d], math.floor(t0 % DAY / 3600), math.floor(t0 % 3600 / 60))
end
function I.whenWords(t0: number, now: number): string
	return I.dayWords(t0) .. ", in " .. I.leftWords(t0 - now)
end

-- ── the arcs ──────────────────────────────────────────────────────────────
-- goals: the operation's tasks, done in any order. `effect` is what each changes at the end.
I.ORDER = { "saltwind", "jeju", "kettlehorn" } -- (the public clock's turn)
-- every island there is, on the clock or not: what can be built, sailed to and started by hand
I.ALL = { "saltwind", "jeju", "kettlehorn" }
I.ARC = {
	saltwind = {
		id = "saltwind", event = "saltwind", module = "SaltwindIsland", route = "Saltwind",
		name = "Saltwind Island", title = "SALTWIND: THE GLASS SWARM", color = { 129, 233, 225 },
		tagline = "A hollow mountain, a hive of glass, an empty town",
		-- what the operation itself calls things there (server/HunterLive/IslandOps)
		elites = "Glass Knight",
		seal = { color = { 150, 236, 214 }, mat = "Glass", clear = 0.18, shard = { { 150, 236, 214 }, { 40, 104, 110 } } },
		words = { call = "They come from the ravine and the jungle.", finale = "The nest couldn't wait: the Glass Gate is breaking from the inside.", phases = { "She calls the swarm to her." }, over = "The mountain went quiet by itself. The boats are coming back." },
		-- why nobody sails there on an ordinary day
		closed = "Saltwind is inside the exclusion zone. No boat crosses until the relief force goes in.",
		how = "Hold the landing, then take the island back in any order you like: broods, eggs, the radio, the Marigold, the people still out there. What you finish changes the queen's fight.",
		stages = {
			{ id = "landing", name = "HOLD THE LANDING", objective = "Hold the town square. Break {n} waves.", waves = 4, per = 11, max = 7 * 60 },
			{ id = "island", name = "TAKE BACK THE ISLAND", objective = "Finish {need} tasks to break open the Glass Gate ({done} of {need})." },
			{ id = "nest", name = "DOWN INTO THE NEST", objective = "Clear the nest on the way down: {left} left.", total = 42, per = 13, max = 6 * 60 },
			{ id = "queen", name = "THE GLASSWING QUEEN", objective = "Bring her down before the boats have to leave." },
		},
		need = 5,
		calls = { first = 90, every = 210, left = 180 }, -- (two tasks at once, and time for one: seconds)
		finaleBy = 30 * 60, -- the way in opens by itself this long after t0
		swarm = { "wasp_drone", "wasp_lancer", "winged_ant", "wasp_spitter" },
		deep = { "ant_worker", "wasp_lancer", "wasp_spitter", "wasp_hornet_guard" },
		elite = "wasp_hornet_guard",
		cap = 50,
		boss = { kind = "wasp_matriarch", name = "The Glasswing Queen", score = "vesra", hp = 60, perHunter = 0.72, dmg = 1.5, scale = 2.6, phases = 4, adds = 6, guards = 4, line = "Gather when she marks one of you. Split when the hives rise.",
			split = { name = "GLASS HIVES", object = "hive", color = { 129, 233, 225 }, say = "Three hives rise. Hold ALL THREE at once, or she goes wild." }, close = "The glass is closing in. Stay near the middle." },
		goals = {
			{ id = "brood1", kind = "nest", spot = { "broods", 1 }, name = "The glasswood brood", task = "Kill its guards, then burn the heart.", effect = "Her glass is thinner: 7% less Health.", hp = 0.07 },
			{ id = "brood2", kind = "nest", spot = { "broods", 2 }, name = "The gorge brood", task = "Kill its guards, then burn the heart.", effect = "Her glass is thinner: 7% less Health.", hp = 0.07 },
			{ id = "brood3", kind = "nest", spot = { "broods", 3 }, name = "The hive on the cliffs", task = "Kill its guards, then burn the heart.", effect = "Her glass is thinner: 7% less Health.", hp = 0.07 },
			{ id = "eggs", kind = "many", spot = { "eggs" }, name = "Eggs on the salt flats", task = "Burn all six clusters.", verb = "Burn", object = "Egg cluster", hold = 1.6, wake = 3, effect = "She has nobody to call: half as many drones in her fight.", adds = 0.5 },
			{ id = "relay", kind = "hold", spot = { "relay" }, name = "The mast on Gull Hill", task = "Mend the radio, then hold the hill for a minute.", verb = "Mend", object = "Relay hut", hold = 3, seconds = 60, radius = 34, effect = "The cape light is on again. A Hunter team follows it in, and comes down into the hall with you.", gone = "The cape light goes out.", squad = true },
			{ id = "wreck", kind = "hold", spot = { "wreck" }, name = "The Marigold", task = "Cover the crew while they float her: 75 seconds.", verb = "Start the pumps", object = "The Marigold", hold = 2, seconds = 75, radius = 40, effect = "Birk's crew is off the reef. Their charges open the sea cave, and scatter the queen's own guard.", gone = "The radio calls the Marigold. Nobody answers.", guards = 0 , opens = "SeaSeal" },
			{ id = "people", kind = "people", spot = { "people" }, name = "The people left behind", task = "Clear each place, then send them down to the boats.", verb = "Send them to the boats", hold = 1.2, effect = "Min's class is safe. The doctor stays: each of you comes back from one more fall.", gone = "The school roof is empty. The swarm took them down into the mountain.", doctor = true },
			{ id = "knights", kind = "elites", spot = { "packs" }, name = "The Glass Knights", task = "Break three of the four packs that hunt the roads.", need = 3, effect = "The school's bell still hangs. Nobody left to teach her: she hits 10% softer.", gone = "They went through the school. The bell is down.", dmg = 0.1 },
		},
		material = "sea_glass", weapons = { "queens_lattice_bow", "glasswing_lancets", "last_ferry_bell" }, wear = "wr_glasswing_mantle", title1 = "queensbane",
		news = {
			week = "The coastguard has drawn a line round Saltwind. Pilots talk about lights under the glass on the mountain.",
			build = "The Association is filling the ferry harbor. The relief force sails for Saltwind in half an hour.",
			raise = "Patrol boats have left for Saltwind. The first crews board in six minutes.",
			call = "The relief boats are leaving for Saltwind Island. The Glasswing swarm holds it.",
			island = "The landing at Saltwind held. Hunters are moving inland.",
			nest = "The Glass Gate is open. Hunters are going down into the nest on Saltwind.",
			queen = "The Glasswing Queen is awake under Saltwind's mountain.",
			won = "The Glasswing Queen has fallen. Saltwind is quiet, and its people can see their roofs again.",
			lost = "The relief force pulled back from Saltwind. The swarm still holds the island.",
			none = "No Hunters came to the boats for Saltwind. The coastguard keeps the line.",
		},
		mark = "SALTWIND ISLAND\nthe swarm's queen fell here",
	},
	jeju = {
		id = "jeju", event = "jeju", module = "Jeju", route = "Jeju",
		name = "Jeju", title = "JEJU: THE MOUNTAIN WAKES", color = { 255, 170, 96 },
		tagline = "Black sand, tangerine terraces and a mountain that breathes",
		elites = "Walking Kiln",
		seal = { color = { 255, 120, 60 }, mat = "CrackedLava", clear = 0, shard = { { 58, 52, 58 }, { 96, 74, 66 }, "Basalt" } },
		words = { call = "The village is burning.", finale = "The mountain couldn't wait: the seal on the crater stair has burned through.", phases = { "The lake boils. The mountain answers." }, over = "The mountain went quiet by itself. The boats are coming back." },
		closed = "Jeju is under an ash warning. The ferries don't cross while the mountain sleeps badly.",
		how = "The mountain breathes ash over the whole island. Carry heartstones to the stone grandfathers to wake them: each one shelters you, and cools the mountain. Then climb the stair.",
		stages = {
			{ id = "landing", name = "FIRES IN THE VILLAGE", objective = "Put out the fires ({done} of {n}) and clear the village.", fires = 3, per = 9, max = 7 * 60 },
			{ id = "island", name = "WAKE THE GRANDFATHERS", objective = "Finish {need} tasks to open the crater stair ({done} of {need})." },
			{ id = "nest", name = "THE CRATER STAIR", objective = "Break the magma hearts on the stair: {left} left.", hearts = 3, per = 8, max = 7 * 60 },
			{ id = "queen", name = "HAERYUN, THE CINDER DRAKE", objective = "Bring the drake down. A waking grandfather's circle keeps the ash off." },
		},
		need = 4,
		calls = { first = 110, every = 230, left = 200 },
		finaleBy = 30 * 60,
		swarm = { "magma_slime", "ashen_lycan", "harpy_shrieker", "inferno_elemental" },
		deep = { "magma_golem", "inferno_elemental", "dragonkin_knight", "magma_slime" },
		elite = "magma_golem",
		cap = 42,
		boss = { kind = "dragonkin_flamecaller", name = "Haeryun, the Cinder Drake", score = "haeryun", hp = 64, perHunter = 0.74, dmg = 1.6, scale = 2.7, phases = 4, adds = 4, guards = 2, line = "Gather when he marks one of you. Split when the vents open.",
			split = { name = "FIRE VENTS", object = "vent", color = { 255, 140, 64 }, say = "Three vents open. Stand on ALL THREE at once, or he goes wild." }, close = "The rim is falling in. Stay near the middle." },
		-- every so often the mountain breathes: a warning, then ash over all the open ground.
		-- a roof, a cave, the village or a waking grandfather's circle keeps it off
		ash = { first = 150, every = 170, warn = 12, seconds = 16, share = 0.035, shelter = 40 },
		goals = {
			{ id = "statue1", kind = "socket", spot = { "statues", 1 }, name = "The Harbor Grandfather", task = "Bring him a heartstone.", effect = "Awake: a circle the ash can't enter. The drake is 5% weaker.", hp = 0.05 },
			{ id = "statue2", kind = "socket", spot = { "statues", 2 }, name = "The Orchard Grandfather", task = "Bring him a heartstone.", effect = "Awake: a circle the ash can't enter. The drake is 5% weaker.", hp = 0.05 },
			{ id = "statue3", kind = "socket", spot = { "statues", 3 }, name = "The Dawn Grandfather", task = "Bring him a heartstone.", effect = "Awake: a circle the ash can't enter. The drake is 5% weaker.", hp = 0.05 },
			{ id = "statue4", kind = "socket", spot = { "statues", 4 }, name = "The Falls Grandfather", task = "Bring him a heartstone.", effect = "Awake: a circle the ash can't enter. The drake is 5% weaker.", hp = 0.05 },
			{ id = "statue5", kind = "socket", spot = { "statues", 5 }, name = "The West Grandfather", task = "Bring him a heartstone.", effect = "Awake: a circle the ash can't enter. The drake is 5% weaker.", hp = 0.05 },
			{ id = "light", kind = "hold", spot = { "light" }, name = "The cape light", task = "Light the lamp and keep it lit for a minute.", verb = "Light the lamp", object = "Cape light", hold = 3, seconds = 60, radius = 36, effect = "The keeper sees the ash coming: twice the warning.", warn = 2, squad = true },
			{ id = "people", kind = "people", spot = { "people" }, name = "The divers and the pickers", task = "Clear each place, then send them down to the boats.", verb = "Send them to the boats", hold = 1.2, effect = "The doctor stays: each of you comes back from one more fall.", doctor = true },
			{ id = "golems", kind = "elites", spot = { "packs" }, name = "The walking kilns", task = "Break three of the four kiln packs.", need = 3, effect = "The drake's fire burns 10% cooler.", dmg = 0.1 },
		},
		material = "heartstone", weapons = { "cinder_drake_fang", "grandfathers_hand", "crater_heart_orb" }, wear = "wr_mandarin_cloak", title1 = "firstlight",
		news = {
			week = "Farmers on Jeju say the stone grandfathers are warm to the touch. The ferries have stopped.",
			build = "The Association is filling the ferry harbor. A relief force sails for Jeju in half an hour.",
			raise = "Patrol boats have left for Jeju. The first crews board in six minutes.",
			call = "The relief boats are leaving for Jeju. The mountain is breathing ash.",
			island = "The village on Jeju is safe. Hunters are carrying stones up to the grandfathers.",
			nest = "The crater stair on Jeju is open. Hunters are climbing.",
			queen = "Something with wings has come out of Jeju's crater lake.",
			won = "The Cinder Drake is down. Snow is settling on Jeju's mountain again.",
			lost = "The relief force pulled back from Jeju. The mountain is still awake.",
			none = "No Hunters came to the boats for Jeju. The ash warning stays up.",
		},
		mark = "JEJU\nthe Cinder Drake fell here",
	},
}

-- (the third, in a file of its own: Games/BitLeveling/KettlehornArc)
local Kettlehorn = require(script.Parent:WaitForChild("KettlehornArc")) :: any
I.ARC.kettlehorn = Kettlehorn.ARC

-- ── what it pays (on top of the event's own XP, money and shards) ─────────────────
I.POINTS = { wave = 2, goal = 5, part = 1.5, stage = 4, person = 1.5, stone = 2, chest = 1, hold = 0.05 }
-- (how much, how often, and how rare: Hunter/Drops ISLAND, with every other odd)
I.LOOT = Drops.ISLAND
I.REWARD = {
	saltwind = { xp = { 900, 1250, 1800, 2500, 3500, 5000 }, money = 7, shards = 26 },
	jeju = { xp = { 950, 1300, 1900, 2650, 3700, 5300 }, money = 7, shards = 26 },
	kettlehorn = Kettlehorn.REWARD,
}

-- ── HARBOUR DUTY ── for every rank, while the operation runs: the wounded come off the boats and the
-- supplies go on. Every `per` loads done sends the crew one more RETURN (a fall that isn't the end of
-- it), up to `most`. What a hand earns: by loads, once for each arc; in
-- full once a day for each island, like the crew's (Hunter/Drops ISLAND.again).
I.DUTY = {
	per = 6, most = 4, least = 4, -- (loads before it pays)
	strays = 150, -- seconds between the strays that follow the boats in
	money = 0.4, xp = 0.4, -- (of the operation's own at their rank, for `full` loads; less for fewer)
	full = 16, material = 1,
}
I.NEEDS = "The relief force takes S-rank Hunters. At your rank you're needed here: bring in the wounded and load the boats."

-- QUIET DAYS (server/HunterLive/IslandDay). Between two arcs the day boats go to an island that has an entry
-- here, for every Hunter of any rank: nothing out there wants to eat you, and there is something for a mount and
-- for wings. Half an hour before the next arc the sea is closed again.
--   races   road: along the ring road (a mount's; anybody may run it), sky: through the air (a Mage's). at: where its
--           board stands. way: the middle line, { x, z } on the ground or { x, y, z } in the air. par: the studs a
--           second that make gold, silver, bronze (the time follows from the length)
--   stamps  the island's named places (its module's `places`), each with a word about it. All of them: the book is full
--   folk    who lives there: { name, where, what they say }
--   first   what somebody asks of you on the first visit of a life (server/HunterLive/IslandFirst)
I.DAY = {
	least = 240, -- seconds the sea must still be open for a boat to leave
	alone = 300, -- seconds with nobody ashore before the island is taken down again
	jeju = {
		word = "A quiet day on Jeju. The day boat takes any Hunter.",
		races = {
			road = {
				name = "Ring Road Race", sign = "RING ROAD RACE\nonce round the mountain\nmounts, or your own feet", verb = "Race", at = { -34, 652 }, r = 13, gap = 172, par = { 50, 37, 25 },
				way = {
					{ 0, 600 }, { 0, 490 }, { 170, 476 }, { 320, 440 }, { 452, 420 }, { 600, 404 }, { 790, 180 }, { 850, -30 }, { 740, -250 }, { 640, -400 }, { 590, -520 }, { 470, -560 }, { 330, -590 },
					{ 90, -600 }, { -60, -606 }, { -180, -612 }, { -380, -540 }, { -520, -400 }, { -640, -260 }, { -600, -110 }, { -720, 60 }, { -830, 170 }, { -720, 200 }, { -640, 260 }, { -640, 380 },
					{ -520, 500 }, { -340, 470 }, { -170, 460 }, { 0, 490 }, { 0, 590 },
				},
			},
			sky = {
				name = "Sky Race", sign = "SKY RACE\nover the cliffs and the crater\nfor Mages", verb = "Race", at = { 34, 652 }, r = 18, gap = 270, fly = true, par = { 86, 64, 44 },
				way = {
					{ 0, 64, 660 }, { 160, 84, 800 }, { 480, 70, 700 }, { 840, 92, 470 }, { 1130, 130, 130 }, { 1080, 170, -130 }, { 1000, 90, -420 }, { 690, 66, -730 }, { 280, 120, -760 }, { -180, 96, -830 },
					{ -560, 100, -690 }, { -850, 116, -360 }, { -1000, 96, -40 }, { -1190, 150, 170 }, { -1080, 120, 420 }, { -760, 110, 520 }, { -480, 170, 330 }, { -260, 300, 90 }, { 0, 330, -150 },
					{ 30, 318, 20 }, { 20, 190, 240 }, { 0, 90, 470 }, { 0, 52, 600 },
				},
			},
		},
		first = {
			call = "New to you. Any rank may go: a green island, a short errand, and a weapon to take home.",
			from = "Harbormaster Ko", hello = "First time out here? Auntie Song has a basket for me in the orchard. Fetch it, and I'll open the weapon locker for you.",
			steps = {
				{ name = "Auntie Song", say = "Find Auntie Song in the orchard. A mount makes it short.", line = "To Auntie Song", folk = "Auntie Song", talk = "That one is Ko's. Eat two on the way, he counts badly. And go round by the Dawn Crown, it's a crime not to." },
				{ name = "Dawn Crown", say = "Look at the Dawn Crown on your way.", line = "See the Dawn Crown", stamp = "Dawn Crown" },
				{
					name = "Harbormaster Ko", say = "Bring Ko his basket while it's fresh.", line = "Basket to Ko", folk = "Harbormaster Ko", within = 75,
					talk = "Cold as the morning, and only two missing. The locker is open. Take the good one.", lateTalk = "A bit warm by now. I've had worse. The locker is open, take one.",
				},
			},
			why = "At the end of it: a weapon from Ko's locker.",
			pay = { money = 2, xp = 0.3, stars = 3 }, title = "FIRST DAY ON JEJU",
			log = "You carried a basket of tangerines round Jeju for Harbormaster Ko, with two missing. He opened the weapon locker for you.",
		},
		-- (what a medal is worth, in missions of your own rank: once a day each, the better one pays the difference)
		pay = { gold = 2.6, silver = 1.7, bronze = 1, done = 0.4 }, xp = 0.3,
		stamps = {
			Village = "Black stone walls, no gates and no thieves. Three poles across the lane mean nobody is home.",
			Orchard = "Every wall here was stacked against the wind. The tangerines don't mind either way.",
			["Dawn Crown"] = "A bowl of green with its feet in the sea. The first light of the country lands here.",
			["Crescent beach"] = "White sand on a black island: shells, ground down for ten thousand years.",
			["Pony pasture"] = "The ponies are small, and they know it, and they will race you anyway.",
			Falls = "The river steps off the island here and never looks down.",
			["Lava tube"] = "The mountain drank its own fire and left the straw behind.",
			["Cape light"] = "It turns every eleven seconds. Fishermen set their breathing by it.",
			["Divers' cave"] = "The divers sing before they go down. The cave remembers the tune.",
			Crater = "White deer drink here when nobody is looking. You looked.",
		},
		stampXp = 0.05, full = { money = 5, xp = 0.6, stars = 2 },
		folk = {
			{ "Harbormaster Ko", { 14, 676 }, "Two boards by the lane: one race for hooves, one for wings. My record's on neither." },
			{ "Auntie Song", { 440, 400 }, "Take a tangerine. Take two. The stamp post is by the big stone fellow." },
			{ "Old Bu", { 322, -452 }, "You ride well, for the city. Lean into the bends by the falls." },
			{ "Diver Mirae", { -492, 616 }, "Twenty meters down on one breath. And you call that a stair a climb?" },
			{ "Lampkeeper Yang", { -1096, 236 }, "From up here you can see all of it. Ten good places. I count them every night." },
			{ "Ranger Oh", { -160, -604 }, "The road goes all the way round. If the mountain is on your right, you're going the wrong way." },
		},
	},
}

I.DAY.kettlehorn = Kettlehorn.DAY

-- the light of each part (Hunter/WorldMoods, through its own stage(): the server picks one for
-- everyone there, server/HunterLive/IslandArcs R.light). Called on the server and on the client.
function I.light(Moods: any)
	if type(Moods) ~= "table" or not Moods.stage then
		return
	end
	local rgb = Color3.fromRGB
	-- Jeju: the ash (a brown noon you can still read), then the drake over a red crater
	Moods.stage("jeju", "ash", { like = "siege", hour = 15.5, air = { density = 0.25, haze = 1.3, glare = 0, color = rgb(158, 128, 114) }, grade = { tint = rgb(255, 238, 226), saturation = -0.02 }, exposure = 0.08 })
	Moods.stage("jeju", "finale", { like = "siege", hour = 18.2, air = { density = 0.21, haze = 1, color = rgb(226, 112, 70) }, exposure = 0.1 })
	-- Jeju by its acts (IslandStory): before the sun, brown and still, the mountain brighter than the sky; then the
	-- first light on the burning village, thin and yellow through what hangs in the air
	Moods.stage("jeju", "crossing", { hour = 5.9, weather = "clear", brightness = 1.9, ambient = rgb(112, 100, 108), outdoor = rgb(140, 124, 128), air = { density = 0.23, haze = 1.1, glare = 0.05, color = rgb(172, 134, 118), decay = rgb(92, 74, 90) }, grade = { tint = rgb(255, 242, 232), saturation = 0, contrast = 0.06 }, exposure = 0.12, cover = 0.86, cloud = rgb(112, 96, 98) })
	Moods.stage("jeju", "landing", { hour = 7.1, weather = "clear", brightness = 2.3, ambient = rgb(120, 108, 106), outdoor = rgb(158, 140, 130), air = { density = 0.2, haze = 0.9, glare = 0.15, color = rgb(222, 178, 138), decay = rgb(140, 112, 104) }, grade = { tint = rgb(255, 244, 230), saturation = 0.05, contrast = 0.05 }, exposure = 0.08, cover = 0.7, cloud = rgb(178, 150, 132) })
	-- the grey: noon under the ash. The far side of the island is gone, the way in front of you isn't (it was so thick that
	-- nobody saw where they walked). Jeju's air is kept thin in every act
	Moods.stage("jeju", "grey", { like = "siege", hour = 14, brightness = 0.9, ambient = rgb(112, 106, 104), outdoor = rgb(124, 116, 112), air = { density = 0.4, haze = 3, glare = 0, color = rgb(128, 118, 114), decay = rgb(92, 84, 84) }, grade = { tint = rgb(246, 240, 236), saturation = -0.3, contrast = 0.04 }, exposure = 0.02, cover = 1, cloud = rgb(96, 90, 90) })
	-- the stair: the sun goes down red behind the smoke, and the mountain is brighter than it
	Moods.stage("jeju", "stair", { hour = 17.9, weather = "clear", brightness = 2.1, ambient = rgb(116, 92, 98), outdoor = rgb(146, 110, 108), air = { density = 0.21, haze = 1, glare = 0.25, color = rgb(232, 132, 92), decay = rgb(98, 66, 88) }, grade = { tint = rgb(255, 240, 228), saturation = 0.06, contrast = 0.06 }, exposure = 0.12, cover = 0.7, cloud = rgb(120, 78, 74) })
	-- the ends: a pale morning with a sun in it, and snow; or night, and the crater the only thing that burns
	Moods.stage("jeju", "home", { hour = 7.2, weather = "clear", brightness = 2.6, ambient = rgb(140, 142, 156), outdoor = rgb(182, 180, 190), air = { density = 0.2, haze = 0.8, glare = 0.12, color = rgb(230, 222, 224), decay = rgb(160, 164, 186) }, grade = { tint = rgb(255, 250, 246), saturation = 0.04, contrast = 0.04 }, exposure = 0.08, cover = 0.55, cloud = rgb(226, 220, 224) })
	Moods.stage("jeju", "away", { hour = 20.6, weather = "clear", brightness = 1.5, ambient = rgb(82, 78, 104), outdoor = rgb(98, 90, 114), air = { density = 0.24, haze = 1.2, glare = 0, color = rgb(128, 74, 66), decay = rgb(48, 40, 66) }, grade = { tint = rgb(248, 240, 250), saturation = 0.04, contrast = 0.06 }, exposure = 0.22, cover = 0.7, cloud = rgb(74, 50, 58) })
	-- Saltwind by its acts (IslandStory): a warm afternoon for the crossing, still gold when the landing holds
	Moods.stage("saltwind", "crossing", { hour = 16.6, weather = "clear", air = { density = 0.3, haze = 1.5, glare = 0.22, color = rgb(255, 226, 184) }, grade = { tint = rgb(255, 246, 228), saturation = 0.08 } })
	Moods.stage("saltwind", "landing", { hour = 17.2, weather = "clear", air = { density = 0.22, haze = 1, color = rgb(250, 218, 178) } })
	-- the tide: the storm stands over the bay, slate and silver, and a low yellow line under it in the west
	Moods.stage("saltwind", "tide", { like = "storm", hour = 17.9, air = { density = 0.31, haze = 1.5, glare = 0.1, color = rgb(134, 148, 158) }, grade = { tint = rgb(240, 246, 250), saturation = 0.02, contrast = 0.06 }, exposure = 0.06, cover = 0.96, cloud = rgb(104, 114, 128) })
	-- the wings: the storm is through, and the sun goes down under it; wet, violet, the crater lit from inside
	Moods.stage("saltwind", "wings", { hour = 17.95, weather = "clear", brightness = 2.3, ambient = rgb(96, 96, 130), outdoor = rgb(126, 122, 158), air = { density = 0.22, haze = 1, glare = 0.3, color = rgb(236, 172, 158), decay = rgb(98, 88, 146) }, grade = { tint = rgb(255, 246, 246), saturation = 0.1, contrast = 0.06 }, exposure = 0.12, cover = 0.56, cloud = rgb(168, 140, 176) })
	-- how it ends: the first sun over the sea on wet wood, or a night with a little moon in it
	Moods.stage("saltwind", "dawn", { hour = 6.5, weather = "clear", brightness = 2.5, ambient = rgb(124, 112, 120), outdoor = rgb(160, 144, 146), air = { density = 0.23, haze = 1.2, glare = 0.3, color = rgb(255, 208, 164), decay = rgb(150, 124, 146) }, grade = { tint = rgb(255, 246, 234), saturation = 0.12, contrast = 0.06 }, exposure = 0.1, cover = 0.46, cloud = rgb(255, 214, 192) })
	Moods.stage("saltwind", "away", { hour = 20.7, weather = "clear", brightness = 1.9, ambient = rgb(78, 86, 124), outdoor = rgb(92, 104, 152), air = { density = 0.25, haze = 1, glare = 0, color = rgb(76, 94, 136), decay = rgb(42, 52, 88) }, grade = { tint = rgb(234, 241, 255), saturation = 0, contrast = 0.08 }, exposure = 0.22, cover = 0.5, cloud = rgb(84, 94, 128) })
	-- Saltwind: the queen awake: a green storm light over the mountain, amber in the hall
	Moods.stage("saltwind", "finale", { like = "dread", hour = 19.1, air = { density = 0.27, haze = 1.2, color = rgb(96, 150, 142) }, grade = { tint = rgb(240, 255, 246) }, exposure = 0.12 })
	Kettlehorn.light(Moods)
end

return I
