--[[
	THE TAKES tools/backdrop/scene.luau can shoot: each is the list of calls App.luau makes on the
	backdrop (build, setArea, shot, cinematic, shake) plus the skyline's own (look, mood, calm),
	then how long to let it run. A call a module doesn't have is skipped, so the City pack's
	BackdropCity can shoot the same takes (its "before" pictures).

	A step: { "build", info?, seconds? } | { "wait", seconds } | { "<method>", args... }
	The life in `area` is what App.luau sends (district, index, side, screen, busy, life).
]]

local Takes = {}

-- BitLeveling's districts, in the order hello.info.city.districts lists them
local DISTRICTS = {}
for i, id in { "seoul_gangnam", "seoul_mapo", "seoul_guro", "incheon", "busan", "gwangju", "daegu", "jeju", "tokyo", "us_west", "new_york", "beijing", "mumbai" } do
	DISTRICTS[i] = { id = id }
end
Takes.DISTRICTS = DISTRICTS
local function indexOf(id: string): number
	for i, d in DISTRICTS do
		if d.id == id then
			return i
		end
	end
	return 1
end

-- an area as App.luau's updateScene sends it
local function area(district: string, side: string, extra: any?): any
	local a = {
		district = district,
		index = indexOf(district),
		side = if side == "central" then "charter" else "gutters",
		screen = "hud",
		busy = false,
		life = { age = 24, year = 30, gateYear = 30, mode = "normal", damage = 0, twists = {}, id = "7" },
	}
	for k, v in extra or {} do
		if k == "life" then
			for lk, lv in v do
				a.life[lk] = lv
			end
		else
			a[k] = v
		end
	end
	return a
end
Takes.area = area

local function build(): any
	return { "build", { districts = DISTRICTS }, 3 }
end

local list = {
	-- ── the intro and the menus ──
	{ "title", "The title: the skyline across the river, the Association tower, a Gate over it.", { build(), { "cinematic", true }, { "shot", "title", true }, { "wait", 9 } } },
	{ "skyline", "The menus' shot: the whole skyline, wide and slow.", { build(), { "shot", "skyline", true }, { "wait", 9 } } },
	{ "walked", "Back from walking the live city: taken down while you walked (setPaused), built again, the menus' shot.", { build(), { "shot", "skyline", true }, { "wait", 2 }, { "setPaused", true }, { "wait", 2 }, { "setPaused", false }, { "wait", 4 }, { "shot", "skyline", true }, { "wait", 6 } } },
	{ "intro_sky", "Intro line 1: the sky opened (a Gate over the river at night).", { build(), { "cinematic", true }, { "shot", "sky", true }, { "wait", 8 } } },
	{ "intro_street", "Intro line 2: a Gate in a street, cordoned off, mana crystals round it.", { build(), { "cinematic", true }, { "shot", "street", true }, { "wait", 8 } } },
	{ "intro_rooftop", "Intro line 3: rooftops before dawn, someone wakes up with power.", { build(), { "cinematic", true }, { "shot", "rooftop", true }, { "wait", 8 } } },
	{ "intro_association", "Intro line 4: the Hunter Association's tower from its plaza.", { build(), { "cinematic", true }, { "shot", "association", true }, { "wait", 8 } } },
	{ "intro_dawn", "Intro line 5: you're about to be born (the city at dawn from the hill).", { build(), { "cinematic", true }, { "shot", "dawn", true }, { "wait", 8 } } },
	{ "guilds", "The guild towers, crowned in their colours, their crests lit.", { build(), { "shot", "guilds", true }, { "wait", 8 } } },
	{ "bridge", "Along the cable-stayed bridge: the traffic's lights streaming to downtown.", { build(), { "shot", "bridge", true }, { "wait", 8 } } },
	{ "aerial", "High over the city, turning slowly.", { build(), { "shot", "aerial", true }, { "wait", 8 } } },
	-- ── a life ──
	{ "life_gangnam", "A life in Gangnam (central), an adult at night.", { build(), { "setArea", area("seoul_gangnam", "central", { life = { age = 30 } }) }, { "look", "night" }, { "wait", 9 } } },
	{ "life_mapo", "A life in Mapo (outer): by the river at dusk.", { build(), { "setArea", area("seoul_mapo", "outer", {}) }, { "look", "dusk" }, { "wait", 9 } } },
	{ "life_guro", "A life in Guro (outer): the rooftops of the old blocks, by day.", { build(), { "setArea", area("seoul_guro", "outer", { life = { age = 9 } }) }, { "look", "day" }, { "wait", 9 } } },
	{ "birth", "A birth: the city at dawn.", { build(), { "setArea", area("incheon", "outer", { screen = "birth", life = { age = 0 } }) }, { "wait", 9 } } },
	{ "day", "Day (a child's year).", { build(), { "setArea", area("seoul_gangnam", "central", { life = { age = 8 } }) }, { "look", "day" }, { "wait", 9 } } },
	{ "dusk", "Dusk.", { build(), { "setArea", area("seoul_gangnam", "central", {}) }, { "look", "dusk" }, { "wait", 9 } } },
	{ "night", "Night.", { build(), { "setArea", area("seoul_gangnam", "central", {}) }, { "look", "night" }, { "wait", 9 } } },
	{ "dawn", "Dawn.", { build(), { "setArea", area("seoul_mapo", "outer", {}) }, { "look", "dawn" }, { "wait", 9 } } },
	{ "rain", "Rain at night.", { build(), { "setArea", area("seoul_mapo", "outer", {}) }, { "look", "night", "rain" }, { "wait", 9 } } },
	{ "snow", "Snow at dusk.", { build(), { "setArea", area("seoul_guro", "outer", {}) }, { "look", "dusk", "snow" }, { "wait", 9 } } },
	{ "calm", "Behind a busy screen: blurred, darker, still.", { build(), { "setArea", area("seoul_gangnam", "central", { busy = true, screen = "menu" }) }, { "look", "night" }, { "wait", 9 } } },
	-- ── the moods ──
	{ "break", "A Dungeon Break: smoke, emergency lights, a broken street.", { build(), { "setArea", area("seoul_guro", "outer", {}) }, { "mood", "break" }, { "wait", 10 } } },
	{ "red", "A Red Gate: the sky turns red.", { build(), { "setArea", area("seoul_gangnam", "central", {}) }, { "mood", "red" }, { "wait", 10 } } },
	{ "boss", "A world boss: a huge shape on the horizon.", { build(), { "setArea", area("seoul_mapo", "outer", {}) }, { "mood", "boss" }, { "wait", 10 } } },
	{ "sgate", "An S-rank Gate: a giant Gate over the river.", { build(), { "setArea", area("seoul_mapo", "outer", {}) }, { "mood", "sgate" }, { "wait", 10 } } },
	{ "before", "A life before the Gates: an ordinary city.", { build(), { "setArea", area("seoul_mapo", "outer", { life = { beforeGates = true, gateYear = -12 } }) }, { "look", "dusk" }, { "wait", 9 } } },
	{ "storm", "Gate Storm Years: Gates all over the sky.", { build(), { "setArea", area("seoul_gangnam", "central", { life = { twists = { { id = "storm" } } } }) }, { "look", "night" }, { "wait", 9 } } },
	{ "festival", "A Hunter festival: lanterns by the river.", { build(), { "setArea", area("seoul_mapo", "outer", { life = { twists = { { id = "festival" }, { id = "mana_lamps" } } } }) }, { "look", "night" }, { "wait", 9 } } },
}
Takes.order = {}
for _, t in list do
	Takes[t[1]] = { note = t[2], steps = t[3] }
	table.insert(Takes.order, t[1])
end

-- the calls a GUI dump recorded (tools/ui/screens: dump.backdropCalls = { { method, args... } })
-- replayed as a take: build first, then what still holds when the picture was taken (the last
-- setArea; the last cinematic if it is still on, and the shots after it), then let it settle
function Takes.fromCalls(calls: { any }, state: string?): { any }
	local steps = { build() }
	local lastArea, lastCine = nil, nil
	for i, c in calls do
		if c[1] == "setArea" then
			lastArea = i
		elseif c[1] == "cinematic" then
			lastCine = i
		end
	end
	if lastArea then
		table.insert(steps, calls[lastArea])
	end
	if lastCine and calls[lastCine][2] == true then
		for i = lastCine, #calls do
			local c = calls[i]
			if c[1] == "cinematic" or c[1] == "shot" then
				table.insert(steps, c)
				table.insert(steps, { "wait", 0.2 })
			end
		end
	end
	table.insert(steps, { "wait", 9 })
	local _ = state
	return steps
end

return Takes
