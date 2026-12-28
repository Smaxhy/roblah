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
	-- ONE ARC EVERY SIX HOURS OR SO, the two islands in turn (each about every twelve). The quarter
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

-- ── the two arcs ──────────────────────────────────────────────────────────────
-- goals: the operation's tasks, done in any order. `effect` is what each changes at the end.
I.ORDER = { "saltwind", "jeju" }
I.ARC = {
	saltwind = {
		id = "saltwind", event = "saltwind", module = "SaltwindIsland", route = "Saltwind",
		name = "Saltwind Island", title = "SALTWIND: THE GLASS SWARM", color = { 129, 233, 225 },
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
			build = "The Association is filling the ferry harbour. The relief force sails for Saltwind in half an hour.",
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
			{ id = "statue1", kind = "socket", spot = { "statues", 1 }, name = "The Harbour Grandfather", task = "Bring him a heartstone.", effect = "Awake: a circle the ash can't enter. The drake is 5% weaker.", hp = 0.05 },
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
			build = "The Association is filling the ferry harbour. A relief force sails for Jeju in half an hour.",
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

-- ── what it pays (on top of the event's own XP, money and shards) ─────────────────
I.POINTS = { wave = 2, goal = 5, part = 1.5, stage = 4, person = 1.5, stone = 2, chest = 1, hold = 0.05 }
-- (how much, how often, and how rare: Hunter/Drops ISLAND, with every other odd)
I.LOOT = Drops.ISLAND
I.REWARD = {
	saltwind = { xp = { 900, 1250, 1800, 2500, 3500, 5000 }, money = 7, shards = 26 },
	jeju = { xp = { 950, 1300, 1900, 2650, 3700, 5300 }, money = 7, shards = 26 },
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

-- the light of each part (Hunter/WorldMoods, through its own stage(): the server picks one for
-- everyone there, server/HunterLive/IslandArcs R.light). Called on the server and on the client.
function I.light(Moods: any)
	if type(Moods) ~= "table" or not Moods.stage then
		return
	end
	local rgb = Color3.fromRGB
	-- Jeju: the ash (a brown noon you can still read), then the drake over a red crater
	Moods.stage("jeju", "ash", { like = "siege", hour = 15.5, air = { density = 0.35, haze = 2.4, glare = 0, color = rgb(158, 128, 114) }, grade = { tint = rgb(255, 238, 226), saturation = -0.02 }, exposure = 0.08 })
	Moods.stage("jeju", "finale", { like = "siege", hour = 18.2, air = { density = 0.27, haze = 1.6, color = rgb(226, 112, 70) }, exposure = 0.1 })
	-- Jeju by its acts (IslandStory): before the sun, brown and still, the mountain brighter than the sky; then the
	-- first light on the burning village, thin and yellow through what hangs in the air
	Moods.stage("jeju", "crossing", { hour = 5.9, weather = "clear", brightness = 1.9, ambient = rgb(112, 100, 108), outdoor = rgb(140, 124, 128), air = { density = 0.3, haze = 1.9, glare = 0.05, color = rgb(172, 134, 118), decay = rgb(92, 74, 90) }, grade = { tint = rgb(255, 242, 232), saturation = 0, contrast = 0.06 }, exposure = 0.12, cover = 0.86, cloud = rgb(112, 96, 98) })
	Moods.stage("jeju", "landing", { hour = 7.1, weather = "clear", brightness = 2.3, ambient = rgb(120, 108, 106), outdoor = rgb(158, 140, 130), air = { density = 0.27, haze = 1.5, glare = 0.15, color = rgb(222, 178, 138), decay = rgb(140, 112, 104) }, grade = { tint = rgb(255, 244, 230), saturation = 0.05, contrast = 0.05 }, exposure = 0.08, cover = 0.7, cloud = rgb(178, 150, 132) })
	-- the grey: noon, and you can see your own hands. What is lit is lit from close by
	Moods.stage("jeju", "grey", { like = "siege", hour = 14, brightness = 0.9, ambient = rgb(112, 106, 104), outdoor = rgb(124, 116, 112), air = { density = 0.86, haze = 10, glare = 0, color = rgb(128, 118, 114), decay = rgb(92, 84, 84) }, grade = { tint = rgb(246, 240, 236), saturation = -0.3, contrast = 0.04 }, exposure = 0.02, cover = 1, cloud = rgb(96, 90, 90) })
	-- the stair: the sun goes down red behind the smoke, and the mountain is brighter than it
	Moods.stage("jeju", "stair", { hour = 17.9, weather = "clear", brightness = 2.1, ambient = rgb(116, 92, 98), outdoor = rgb(146, 110, 108), air = { density = 0.27, haze = 1.6, glare = 0.25, color = rgb(232, 132, 92), decay = rgb(98, 66, 88) }, grade = { tint = rgb(255, 240, 228), saturation = 0.06, contrast = 0.06 }, exposure = 0.12, cover = 0.7, cloud = rgb(120, 78, 74) })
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
end

return I
