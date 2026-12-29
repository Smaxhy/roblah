--[[
	THE SKYLINE'S PLAN (BitLeveling, ORIGINAL): where everything stands, the camera's shots, the
	light of each hour and weather, the moods, and how a life picks its view. Pure data and pure
	functions: no instances (tests read it as it is).

	The map, in the skyline's own studs (BackdropSkyline turns it to face the sunset): +X to the
	right and -Z ahead as the city is seen from the south bank.
		the river           z -190..190, the whole width, an island at x -700
		the north bank      downtown: the Hunter Association's tower and the Guild Quarter's six
		                    towers round it, a second cluster west (x -1500) and one east (x 1700),
		                    mid-rise and low-rise blocks out to the mountains (z -3000 and beyond)
		the south bank      apartment slabs, old blocks, a hill with an observation tower (x -950),
		                    a business cluster (x 300, z 1400), the harbour where the river meets
		                    the sea (x -3300)
		three bridges       cable-stayed (x -1450), an arch (x 600), a girder bridge with the
		                    subway under the road (x 2300)
]]

local Plan = {}

Plan.ORIGIN = Vector3.new(-9000, 0, -9000) -- far from the live city at the origin, lost in its fog
Plan.TURN = math.rad(36) -- the skyline view looks this far right of the sunset (the sun sits at the left edge)

Plan.RIVER = { z0 = -190, z1 = 190, x0 = -6200, x1 = 6200 }
Plan.ISLAND = { x = -700, z = 6, w = 460, d = 150 }
Plan.SEA_X = -3600 -- past this the river opens into the sea

-- where the towers rise (the height field's peaks): x, z, radius, height
Plan.CORES = {
	{ x = 160, z = -800, r = 640, h = 420 },
	{ x = -1500, z = -860, r = 440, h = 300 },
	{ x = 1750, z = -1250, r = 480, h = 260 },
	{ x = 300, z = 1450, r = 460, h = 210 },
	{ x = 2200, z = 900, r = 380, h = 150 },
}

-- the Hunter Association's tower (the tallest in the city) and its plaza on the river side
Plan.ASSOC = { x = 140, z = -640, w = 66, d = 50, h = 520 }
-- the Guild Quarter's six (Games/BitLeveling/GuildList: the same names, colours and crests as the
-- live city's Map.GUILDS; `founded` is the Gate Year each one's tower lights up)
Plan.GUILDS = {
	{ id = "skyforge", name = "SKYFORGE", initial = "S", color = { 255, 150, 60 }, dark = { 44, 30, 22 }, crest = "shield", founded = 2, x = -90, z = -930, h = 450, w = 48 },
	{ id = "silver_lynx", name = "SILVER LYNX", initial = "L", color = { 200, 232, 255 }, dark = { 36, 48, 62 }, crest = "hex", founded = 4, x = -300, z = -720, h = 400, w = 44 },
	{ id = "azure_tide", name = "AZURE TIDE", initial = "A", color = { 70, 170, 255 }, dark = { 16, 32, 66 }, crest = "round", founded = 3, x = 430, z = -880, h = 380, w = 46 },
	{ id = "crimson_kite", name = "CRIMSON KITE", initial = "K", color = { 232, 64, 84 }, dark = { 40, 14, 22 }, crest = "banner", founded = 4, x = -420, z = -1100, h = 340, w = 42 },
	{ id = "ironvale", name = "IRONVALE", initial = "I", color = { 196, 202, 214 }, dark = { 30, 34, 44 }, crest = "diamond", founded = 3, x = 300, z = -1120, h = 360, w = 46 },
	{ id = "morning_star", name = "MORNING STAR", initial = "M", color = { 255, 222, 96 }, dark = { 52, 40, 18 }, crest = "round", founded = 5, x = 650, z = -660, h = 300, w = 40 },
}
Plan.HILL = { x = -950, z = 1080, r = 700, top = 230, tower = 200 }
Plan.MANA_PLANT = { x = 1500, z = -440 }
Plan.BRIDGES = {
	{ x = -1450, kind = "cable" },
	{ x = 600, kind = "arch" },
	{ x = 2300, kind = "girder" },
}
Plan.HARBOUR = { x = -3200, z = 420 }
-- the streamed sets: built where the camera goes, a few at a time
Plan.SETS = {
	street = { x = 600, z = 760 }, -- a shopping street running down to the river; a Gate at its end
	rooftop = { x = -700, z = 560 }, -- the roofs of the old blocks west of downtown
	park = { x = -300, z = 250 }, -- the riverside park
	window = { x = 420, z = 640 }, -- inside a south-bank tower, high up
	playground = { x = -380, z = 860 }, -- among the apartment slabs
	harbour = { x = -3200, z = 420 },
	hill = { x = -800, z = 860 }, -- the lookout on the hill's north side
	arrival = { x = 600, z = 749 }, -- the same street, closed off: where the opening is filmed (client/OpeningCutscene)
	pad = { x = 420, z = 640 }, -- a tower's roof pad, high over the river (the title screen of a great Hunter)
}

-- ── the shots ───────────────────────────────────────────────────────────────
-- eye and look (x, y, z); drift: how far the eye moves over a period (a slow parallax glide
-- back and forth), lookDrift the same for where it looks; fov; time and weather: the look it
-- brings when it isn't a life's; set: the streamed set it needs; focus: what a tall narrow
-- screen (a phone) keeps in the middle.
Plan.SHOTS = {
	title = { eye = { -260, 64, 360 }, look = { 150, 250, -720 }, drift = { 170, 8, -20 }, lookDrift = { 50, 0, 0 }, period = 80, fov = 46, time = "dusk", focus = { 140, 300, -640 } },
	skyline = { eye = { -560, 150, 760 }, look = { 120, 180, -760 }, drift = { 260, 0, 0 }, lookDrift = { 80, 0, 0 }, period = 110, fov = 48, time = "dusk", focus = { 140, 260, -640 } },
	sky = { eye = { -330, 22, 150 }, look = { -440, 400, -1300 }, drift = { 60, 8, 0 }, lookDrift = { 20, 0, 0 }, period = 70, fov = 46, time = "night", focus = { -460, 480, -1300 } },
	street = { eye = { 597, 7, 905 }, look = { 604, 24, 640 }, drift = { 0, 1.5, -22 }, lookDrift = { 0, 0, 0 }, period = 60, fov = 56, time = "night", set = "street", focus = { 604, 22, 650 } },
	rooftop = { eye = { -668, 78, 552 }, look = { 140, 150, -640 }, drift = { 8, 3, -2 }, lookDrift = { 40, 0, 0 }, period = 70, fov = 52, time = "predawn", set = "rooftop", focus = { 140, 260, -640 } },
	association = { eye = { 104, 8, -486 }, look = { 140, 330, -650 }, drift = { 40, 2, 6 }, lookDrift = { 0, 0, 0 }, period = 70, fov = 58, time = "day", focus = { 140, 300, -650 } },
	dawn = { eye = { -820, 268, 820 }, look = { 160, 150, -600 }, drift = { 120, 0, 30 }, lookDrift = { 40, 0, 0 }, period = 90, fov = 50, time = "dawn", set = "hill", focus = { 140, 240, -640 } },
	guilds = { eye = { 860, 210, -330 }, look = { 60, 260, -900 }, drift = { -60, 10, -40 }, lookDrift = { -30, 0, 0 }, period = 80, fov = 50, time = "dusk", focus = { -90, 300, -930 } },
	bridge = { eye = { -1414, 46, 330 }, look = { -1455, 80, -320 }, drift = { 0, 0, -60 }, lookDrift = { 0, 0, -40 }, period = 60, fov = 56, time = "dusk", focus = { -1450, 120, 0 } },
	aerial = { orbit = { 0, -350, 1700, 760, 0.018 }, look = { 0, 60, -350 }, fov = 50, time = "night" },
	-- filmed and stood on (client/OpeningCutscene, client/TitleStage hold the camera themselves)
	arrival = { eye = { 600, 60, 910 }, look = { 600, 22, 650 }, drift = { 0, 0, 0 }, lookDrift = { 0, 0, 0 }, period = 60, fov = 54, time = "night", set = "arrival", focus = { 600, 20, 650 } },
	arrivalDawn = { eye = { 600, 60, 910 }, look = { 600, 22, 650 }, drift = { 0, 0, 0 }, lookDrift = { 0, 0, 0 }, period = 60, fov = 54, time = "predawn", set = "arrival", focus = { 600, 20, 650 } },
	pad = { eye = { 398, 312, 672 }, look = { 140, 270, -640 }, drift = { 10, 1, 0 }, lookDrift = { 20, 0, 0 }, period = 80, fov = 50, time = "night", set = "pad", focus = { 140, 300, -640 } },
	titleRoof = { eye = { -678, 75, 570 }, look = { 140, 150, -640 }, drift = { 0, 0, 0 }, lookDrift = { 0, 0, 0 }, period = 60, fov = 34, time = "predawn", set = "rooftop", focus = { 140, 260, -640 } },
	titleYard = { eye = { -391, 5, 874 }, look = { -250, 60, 680 }, drift = { 0, 0, 0 }, lookDrift = { 0, 0, 0 }, period = 60, fov = 34, time = "dusk", set = "playground", focus = { -250, 60, 700 } },
	titlePad = { eye = { 422, 304, 654 }, look = { 140, 270, -640 }, drift = { 0, 0, 0 }, lookDrift = { 0, 0, 0 }, period = 60, fov = 34, time = "night", set = "pad", focus = { 140, 300, -640 } },
	-- the life's views (Plan.read picks one by the district, the side and the age)
	riverside = { eye = { -320, 15, 296 }, look = { 40, 110, -560 }, drift = { 140, 0, 0 }, lookDrift = { 60, 0, 0 }, period = 90, fov = 52, set = "park", focus = { 140, 240, -640 } },
	highrise = { eye = { 412, 236, 664 }, look = { 140, 190, -700 }, drift = { 22, 0, -6 }, lookDrift = { 40, 0, 0 }, period = 80, fov = 50, set = "window", focus = { 140, 260, -640 } },
	hill = { eye = { -800, 262, 860 }, look = { 120, 140, -620 }, drift = { 110, 0, 20 }, lookDrift = { 50, 0, 0 }, period = 100, fov = 50, set = "hill", focus = { 140, 240, -640 } },
	harbour = { eye = { -3230, 40, 520 }, look = { -600, 170, -620 }, drift = { 80, 0, 0 }, lookDrift = { 40, 0, 0 }, period = 90, fov = 50, set = "harbour", focus = { -400, 200, -700 } },
	playground = { eye = { -400, 10, 930 }, look = { -250, 80, 680 }, drift = { 30, 1, 0 }, lookDrift = { 10, 0, 0 }, period = 70, fov = 56, set = "playground", focus = { -250, 60, 700 } },
	-- the moods' views
	["break"] = { eye = { 594, 9, 862 }, look = { 606, 20, 670 }, drift = { 6, 1, -14 }, lookDrift = { 0, 2, 0 }, period = 40, fov = 58, set = "street", focus = { 604, 22, 650 } },
	boss = { eye = { -180, 120, 640 }, look = { -1250, 430, -1650 }, drift = { 90, 0, 0 }, lookDrift = { 60, 0, 0 }, period = 90, fov = 50, focus = { -1400, 560, -1850 } },
	sgate = { eye = { -860, 34, 270 }, look = { -60, 280, -60 }, drift = { 140, 4, 0 }, lookDrift = { 30, 0, 0 }, period = 80, fov = 56, set = "park", focus = { 0, 330, -60 } },
}
-- the names the older intros and the City pack's shots use, pointed at ours
Plan.ALIASES = { alley = "street", night = "street", nest = "highrise", lcorp = "association", fingers = "street", city = "aerial", wide = "skyline", menu = "skyline" }

-- ── the light ───────────────────────────────────────────────────────────────
-- An hour: clock (Lighting.ClockTime), brightness, ambient and outdoor, exposure; the
-- Atmosphere; the grade (a ColorCorrection of our own); bloom (intensity, size, threshold); the
-- clouds; sun rays; lit = the share of windows lit; lamps = street lights on; stars.
Plan.TIMES = {
	predawn = {
		clock = 5.55, brightness = 1.6, ambient = { 58, 58, 84 }, outdoor = { 96, 96, 138 }, exposure = 0.3,
		atmo = { density = 0.3, offset = 0.22, color = { 150, 140, 190 }, decay = { 70, 76, 130 }, glare = 0.35, haze = 2 },
		grade = { tint = { 236, 236, 255 }, brightness = 0, contrast = 0.1, saturation = 0.02 },
		bloom = { 0.27, 18, 1.4 }, clouds = { cover = 0.5, density = 0.45, color = { 190, 170, 210 } }, rays = 0.04, lit = 0.4, lamps = true, stars = true,
	},
	dawn = {
		clock = 6.3, brightness = 2.2, ambient = { 82, 72, 92 }, outdoor = { 140, 118, 132 }, exposure = 0.12,
		atmo = { density = 0.3, offset = 0.28, color = { 238, 178, 158 }, decay = { 132, 120, 166 }, glare = 0.45, haze = 2 },
		grade = { tint = { 255, 240, 230 }, brightness = 0.02, contrast = 0.08, saturation = 0.1 },
		bloom = { 0.19, 18, 1.4 }, clouds = { cover = 0.52, density = 0.45, color = { 255, 214, 204 } }, rays = 0.12, lit = 0.18, lamps = true,
	},
	day = {
		clock = 13.8, brightness = 2.6, ambient = { 96, 98, 108 }, outdoor = { 136, 138, 148 }, exposure = 0,
		atmo = { density = 0.27, offset = 0.3, color = { 196, 212, 232 }, decay = { 104, 114, 130 }, glare = 0, haze = 1 },
		grade = { tint = { 255, 252, 246 }, brightness = 0, contrast = 0.07, saturation = 0.08 },
		bloom = { 0.11, 18, 1.4 }, clouds = { cover = 0.55, density = 0.5, color = { 255, 255, 255 } }, rays = 0.03, lit = 0, lamps = false,
	},
	dusk = {
		clock = 17.72, brightness = 2.2, ambient = { 86, 66, 76 }, outdoor = { 150, 110, 112 }, exposure = 0.08,
		atmo = { density = 0.3, offset = 0.3, color = { 255, 166, 120 }, decay = { 112, 72, 118 }, glare = 0.55, haze = 1.7 },
		grade = { tint = { 255, 236, 222 }, brightness = 0, contrast = 0.12, saturation = 0.14 },
		bloom = { 0.26, 18, 1.4 }, clouds = { cover = 0.5, density = 0.5, color = { 255, 176, 146 } }, rays = 0.16, lit = 0.5, lamps = true,
	},
	night = {
		clock = 0.6, brightness = 1.4, ambient = { 46, 50, 80 }, outdoor = { 80, 88, 132 }, exposure = 0.38,
		atmo = { density = 0.3, offset = 0.2, color = { 74, 90, 148 }, decay = { 30, 38, 74 }, glare = 0, haze = 1.6 },
		grade = { tint = { 222, 230, 255 }, brightness = 0, contrast = 0.14, saturation = 0.06 },
		bloom = { 0.3, 18, 1.4 }, clouds = { cover = 0.42, density = 0.4, color = { 70, 80, 120 } }, rays = 0, lit = 0.62, lamps = true, stars = true,
	},
}
-- the weather on top of an hour (each field a change: `*` multiplies, `+` adds, the rest replace)
Plan.WEATHER = {
	clear = {},
	rain = { brightness = { "*", 0.72 }, exposure = { "+", -0.05 }, density = { "+", 0.12 }, haze = { "+", 1.4 }, glare = { "*", 0.2 }, clouds = { cover = 0.92, density = 0.75, color = { 120, 128, 142 } }, saturation = { "+", -0.12 }, lit = { "+", 0.12 }, rays = { "*", 0 }, wet = true },
	snow = { brightness = { "*", 0.92 }, density = { "+", 0.1 }, haze = { "+", 1 }, glare = { "*", 0.5 }, clouds = { cover = 0.85, density = 0.6, color = { 214, 220, 232 } }, saturation = { "+", -0.1 }, lit = { "+", 0.08 }, tint = { 236, 244, 255 }, snow = true },
	haze = { density = { "+", 0.1 }, haze = { "+", 2.5 }, saturation = { "+", -0.06 }, tint = { 255, 240, 220 } },
}
-- the moods: an event in this life's year
Plan.MOODS = {
	red = { time = "dusk", atmo = { color = { 220, 60, 56 }, decay = { 90, 16, 24 }, density = 0.4, glare = 0.6, haze = 2.4 }, tint = { 255, 196, 190 }, contrast = 0.2, saturation = -0.05, clouds = { cover = 0.7, density = 0.6, color = { 170, 50, 50 } }, ambient = { 96, 46, 50 }, outdoor = { 150, 70, 70 }, redGates = true },
	["break"] = { time = "dusk", atmo = { color = { 150, 96, 80 }, decay = { 70, 50, 56 }, density = 0.44, glare = 0.3, haze = 3.2 }, tint = { 255, 222, 206 }, contrast = 0.2, saturation = -0.12, clouds = { cover = 0.8, density = 0.65, color = { 110, 90, 90 } }, lit = 0.3, set = "break", shot = "break", sirens = true, lightning = 0.04 },
	boss = { time = "dusk", atmo = { color = { 78, 64, 100 }, decay = { 30, 22, 44 }, density = 0.26, glare = 0.3, haze = 1.8 }, tint = { 236, 220, 255 }, contrast = 0.22, saturation = -0.15, clouds = { cover = 0.9, density = 0.75, color = { 80, 70, 100 } }, brightness = 1.6, lit = 0.35, set = "boss", shot = "boss", lightning = 0.12 },
	sgate = { time = "night", atmo = { color = { 70, 110, 220 }, decay = { 20, 30, 80 }, density = 0.34, glare = 0, haze = 2 }, tint = { 214, 228, 255 }, contrast = 0.16, saturation = 0.05, ambient = { 56, 72, 130 }, outdoor = { 90, 120, 200 }, bloom = { 0.3, 18, 1.4 }, set = "sgate", shot = "sgate", stopTraffic = true },
}
-- behind a busy screen: soft, darker, slower
Plan.CALM = { brightness = -0.07, contrast = -0.04, saturation = -0.16, bloom = 0.6, dof = { far = 0.72, near = 0, focus = 24, radius = 20 }, drift = 0.35 }

-- the world's twists (Games/BitLeveling/VarietyData.TWISTS): how each leans the skyline
Plan.TWISTS = {
	storm = { gates = 3, helis = 1 },
	quiet = { quiet = true },
	red = { redSky = true, gates = 1 },
	festival = { lanterns = true, fireworks = true },
	mana_lamps = { blueLamps = true },
	blackouts = { lit = 0.3 },
	boom_home = { cranes = true },
	new_line = { trains = 2 },
	stoneboom = { mana = 1.6 },
	wave = { mana = 1.3 },
	hunter_tv = { billboard = "HUNTER TV" },
	snow = { weather = "snow" },
	rain = { weather = "rain" },
	heat = { weather = "haze" },
}

-- ── which view a life gets ──────────────────────────────────────────────────
-- by district: the view of a rich life (central) and an ordinary one (outer); children get the
-- park or the playground; a birth is dawn from the hill or the roofs
Plan.DISTRICTS = {
	seoul_gangnam = { central = "highrise", outer = "street", snow = 0.08 },
	seoul_mapo = { central = "riverside", outer = "rooftop", snow = 0.08 },
	seoul_guro = { central = "hill", outer = "rooftop", snow = 0.08 },
	incheon = { central = "harbour", outer = "street", snow = 0.07 },
	busan = { central = "harbour", outer = "hill", snow = 0.02 },
	gwangju = { central = "hill", outer = "street", snow = 0.06 },
	daegu = { central = "hill", outer = "rooftop", snow = 0.05 },
	jeju = { central = "riverside", outer = "hill", snow = 0.02, rain = 0.24 },
	tokyo = { central = "highrise", outer = "street", snow = 0.04 },
	us_west = { central = "harbour", outer = "riverside", snow = 0 },
	new_york = { central = "highrise", outer = "street", snow = 0.1 },
	beijing = { central = "guilds", outer = "rooftop", snow = 0.08 },
	mumbai = { central = "harbour", outer = "street", snow = 0, rain = 0.3 },
}
local SPOT_ORDER = { "highrise", "street", "riverside", "rooftop", "hill", "harbour" }

-- sets on the same ground: one goes up, the others come down at once
Plan.SHARED_GROUND = { { "arrival", "street", "break" }, { "pad", "window" } }

-- a number from a string, the same every time
local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
Plan.hash = hash
local function roll(key: string): number
	return (hash(key) % 100000) / 100000
end

local function pickWeighted(r: number, list: { any }): string
	local total = 0
	for _, e in list do
		total += e[2]
	end
	local at = r * total
	for _, e in list do
		at -= e[2]
		if at <= 0 then
			return e[1]
		end
	end
	return list[#list][1]
end

-- the hours a life sees, by its age
local function hoursFor(age: number): { any }
	if age <= 0 then
		return { { "dawn", 1 } }
	elseif age < 13 then
		return { { "day", 55 }, { "dusk", 30 }, { "dawn", 15 } }
	elseif age < 20 then
		return { { "dusk", 40 }, { "day", 30 }, { "night", 30 } }
	elseif age < 60 then
		return { { "night", 40 }, { "dusk", 35 }, { "day", 20 }, { "dawn", 5 } }
	end
	return { { "dusk", 50 }, { "day", 30 }, { "night", 20 } }
end

-- the pending card's mood (HunterWorld's cards: hw_break_<rank>, hw_red_..., hw_city_S, hw_raid_S)
local function cardMood(id: string?): string?
	if type(id) ~= "string" then
		return nil
	end
	if string.find(id, "^hw_break_") then
		return if string.find(id, "_[SN]$") or string.find(id, "_S_") then "boss" else "break"
	elseif string.find(id, "^hw_red_") then
		return "red"
	elseif string.find(id, "^hw_city_S") or string.find(id, "^hw_raid_S") or string.find(id, "^hw_sgate") then
		return "sgate"
	elseif string.find(id, "world_?boss") or string.find(id, "^hw_boss") then
		return "boss"
	end
	return nil
end
Plan.cardMood = cardMood

-- this year's incidents in the life's own city (HunterWorld.summary: here = { { kind, rank,
-- broke, outcome } })
local function incidentMood(here: { any }?): string?
	local best, score = nil, 0
	for _, inc in here or {} do
		local m, s = nil, 0
		if inc.outcome == "zone_lost" and (inc.rank == "S" or inc.rank == "N") then
			m, s = "boss", 4
		elseif inc.outcome == "break_spread" or inc.outcome == "zone_lost" then
			-- (a break the Association contained the same day leaves no mark on the skyline)
			m, s = "break", 3
		elseif inc.kind == "red" then
			m, s = "red", 2
		elseif inc.rank == "S" then
			m, s = "sgate", 1
		end
		if s > score then
			best, score = m, s
		end
	end
	return best
end
Plan.incidentMood = incidentMood

--[[
	What the skyline shows for a life. area (App.luau's updateScene): { district, index, side
	("charter" a rich life, "gutters" not), screen, busy, life = { id, age, year, gateYear,
	beforeGates, mode, twists = { { id, from?, to? } }, pending (a card id), here (incidents) } }
	-> { spot, time, weather, mood, calm, twists = { [id] = true }, gates (extra in the sky),
	     hero (the sky Gate shows), era ("before" | "early" | "middle" | "late"), gateYear, key }
]]
function Plan.read(area: any): any
	area = area or {}
	local life = area.life or {}
	local age = tonumber(life.age) or 24
	local year = tonumber(life.year) or 0
	local seed = tostring(life.id or "0") .. ":" .. tostring(year)
	local d = Plan.DISTRICTS[area.district or ""]
	local rich = area.side == "charter"
	local spot
	if d then
		spot = if rich then d.central else d.outer
	else
		spot = SPOT_ORDER[((tonumber(area.index) or 1) - 1) % #SPOT_ORDER + 1]
	end
	if age > 0 and age < 13 then
		spot = if rich then "riverside" else "playground"
	end
	-- the hour and the weather, the same all year
	local time = pickWeighted(roll(seed .. ":h"), hoursFor(age))
	local out: any = { twists = {}, gates = 0, hero = true }
	local snowChance = if d then d.snow or 0.06 else 0.06
	local rainChance = if d then d.rain or 0.16 else 0.16
	-- the life's era
	local gy = tonumber(life.gateYear)
	out.gateYear = gy
	if life.beforeGates or (gy and gy < 0) then
		out.era = "before"
		out.hero = false
	elseif gy and gy < 3 then
		out.era = "early"
	elseif gy and gy >= 10 then
		out.era = "late"
		out.gates = if gy >= 11 then 2 else 1
	else
		out.era = "middle"
		out.gates = if gy and gy >= 6 then 1 else 0
	end
	-- the world's twists that hold this year
	local forced = nil
	for _, t in life.twists or {} do
		local id = type(t) == "table" and t.id or t
		local from, to = type(t) == "table" and tonumber(t.from), type(t) == "table" and tonumber(t.to)
		if type(id) == "string" and Plan.TWISTS[id] and (from == nil or to == nil or (year >= from and year <= to)) then
			out.twists[id] = true
			local tw = Plan.TWISTS[id]
			if out.era ~= "before" then
				out.gates += tw.gates or 0
			end
			if tw.weather then
				forced = tw.weather
			end
		end
	end
	if out.twists.quiet then
		out.gates = 0
	end
	local w = roll(seed .. ":w")
	if forced and w < 0.45 then
		out.weather = forced
	elseif w < snowChance then
		out.weather = "snow"
	elseif w < snowChance + rainChance then
		out.weather = "rain"
	elseif w < snowChance + rainChance + 0.04 then
		out.weather = "haze"
	else
		out.weather = "clear"
	end
	-- a mood: the card in front of you, else this year's worst nearby, else none
	local mood = if out.era == "before" then nil else (cardMood(life.pending) or incidentMood(life.here))
	out.mood = mood
	-- the screen: a birth is dawn; the end of a life is night; a busy screen is calm
	if area.screen == "birth" or age <= 0 then
		time = "dawn"
		spot = if rich then "hill" else "rooftop"
		out.weather = "clear"
	elseif area.screen == "death" then
		time = "night"
		out.mood = nil
	end
	if mood and Plan.MOODS[mood] then
		local m = Plan.MOODS[mood]
		time = m.time or time
		spot = m.shot or spot
		if out.weather == "snow" and mood ~= "break" then
			out.weather = "clear"
		end
	end
	out.spot = spot
	out.time = time
	out.calm = area.busy == true
	local tw = {}
	for id in out.twists do
		table.insert(tw, id)
	end
	table.sort(tw)
	out.key = table.concat({ spot, time, out.weather, tostring(out.mood), tostring(out.calm), out.era, tostring(out.gates), table.concat(tw, "+") }, "|")
	return out
end

return Plan
