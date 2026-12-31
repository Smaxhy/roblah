--[[
	THE LIGHT OF EVERY PLACE (BitLeveling). One table that says what the Lighting service, the
	Atmosphere, the sky and the colour grade are for the city by hour and weather, both islands,
	the rail cities, the rooms indoors and each dungeon's theme. client/WorldLight puts a mood on
	the screen (it alone writes Lighting while you walk); tests/world_light_check measures them;
	tools/blender/world_shots renders them.

		WorldMoods.place(id, lean)                         give a place (an island, a far city) its own light
		WorldMoods.stage(id, stage, change)                and a stage of an event there: "storm", "siege"...
		WorldMoods.outdoor(where, hour, weather, stage?) -> mood   where: "city", "jeju", "saltwind", or a rail city's id
		WorldMoods.smoke(mood, k) -> mood                  a street in chaos, k 0..1 (server/HunterLive/CityOrder)
		WorldMoods.wings(mood, k) -> mood                  under the Arch Monarch's wings, k 0..1 (client/WorldLight.wings)
		WorldMoods.interior(kind?) -> mood                 homes, halls, the sparring hall
		WorldMoods.dungeon(theme, accent?) -> mood         accent: the place's own lamp colour
		WorldMoods.easy(mood) -> mood           the same for a Gate of E or D rank: its walls are never black
		WorldMoods.floorLight(mood, albedo, lamps) -> number   how bright a floor comes out (0..1, on the screen)

	A mood = { clock, brightness, ambient, outdoor, exposure, diffuse, specular,
	           air = { density, haze, glare, offset, color, decay }, grade = { tint, brightness, contrast, saturation },
	           bloom = { intensity, size, threshold }, lamp, lampRange, inside }

	THE READABILITY FLOOR. Nothing you can walk on may come out darker than WorldMoods.FLOOR on the
	screen, a monster has to stand out of it, and a lamp that failed to stream or was cut on Low
	graphics can't break that: the ambient light alone carries it. Mood comes from hue and from
	contrast between the pools of light and the rest, not from blackness.
]]

local WorldMoods = {}

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

-- (display brightness, 0..1: about the grey of a photo's shadow that still shows what is in it)
WorldMoods.FLOOR = 0.13 -- the darkest any floor you walk on may come out, with no lamp near
WorldMoods.LIT = 0.2 -- what a floor under its lamps comes out as, at least

local function mix(a: any, b: any, k: number): any
	if type(a) == "number" then
		return a + (b - a) * k
	elseif typeof(a) == "Color3" then
		return a:Lerp(b, k)
	elseif type(a) == "table" then
		local t = {}
		for key, v in a do
			t[key] = if b[key] ~= nil then mix(v, b[key], k) else v
		end
		return t
	end
	return if k < 0.5 then a else b
end
WorldMoods.mix = mix

-- ── the city by the hour ──────────────────────────────────────────────────────
-- night is moonlit blue with warm lamps in it, never black; the evening is long and golden
local function key(hour, brightness, ambient, outdoor, exposure, density, haze, glare, air, decay, tint, lift, contrast, saturation)
	return {
		hour = hour,
		mood = {
			brightness = brightness, ambient = ambient, outdoor = outdoor, exposure = exposure, diffuse = 1, specular = 0.8,
			air = { density = density, haze = haze, glare = glare, offset = 0.12, color = air, decay = decay },
			grade = { tint = tint, brightness = lift, contrast = contrast, saturation = saturation },
			bloom = { intensity = 0.1, size = 18, threshold = 1.9 },
		},
	}
end
local DAY = {
	key(0, 1.5, rgb(86, 94, 132), rgb(110, 126, 170), 0.15, 0.24, 0.6, 0, rgb(98, 120, 178), rgb(44, 52, 92), rgb(230, 236, 255), 0.012, 0.05, 0.1),
	key(4.8, 1.5, rgb(90, 94, 132), rgb(118, 128, 170), 0.13, 0.26, 0.9, 0, rgb(116, 126, 176), rgb(70, 62, 104), rgb(234, 234, 255), 0.012, 0.05, 0.1),
	key(6.4, 1.9, rgb(116, 102, 120), rgb(166, 148, 160), 0.1, 0.28, 1.4, 0.22, rgb(250, 194, 166), rgb(196, 128, 140), rgb(255, 238, 226), 0.008, 0.05, 0.1),
	key(8.5, 2.3, rgb(112, 114, 126), rgb(168, 176, 190), 0.05, 0.25, 0.8, 0.1, rgb(204, 220, 240), rgb(190, 176, 168), rgb(255, 250, 240), 0, 0.06, 0.1),
	key(13, 2.5, rgb(114, 120, 134), rgb(168, 180, 198), 0.02, 0.235, 0.5, 0.04, rgb(190, 214, 242), rgb(150, 176, 210), rgb(255, 253, 247), 0, 0.07, 0.11),
	key(16, 2.4, rgb(120, 114, 120), rgb(178, 170, 170), 0.04, 0.24, 0.7, 0.16, rgb(226, 214, 208), rgb(216, 176, 142), rgb(255, 247, 230), 0, 0.07, 0.12),
	key(17.7, 2.6, rgb(120, 104, 116), rgb(182, 152, 156), 0.08, 0.225, 0.9, 0.3, rgb(252, 204, 158), rgb(220, 138, 112), rgb(255, 243, 224), 0.004, 0.09, 0.14),
	key(18.7, 1.8, rgb(114, 98, 124), rgb(160, 132, 158), 0.14, 0.245, 1, 0.16, rgb(204, 152, 172), rgb(142, 82, 122), rgb(255, 230, 226), 0.01, 0.06, 0.13),
	key(20, 1.5, rgb(90, 94, 132), rgb(116, 126, 168), 0.15, 0.25, 0.8, 0, rgb(108, 118, 174), rgb(62, 58, 104), rgb(232, 234, 255), 0.012, 0.05, 0.11),
	key(24, 1.5, rgb(86, 94, 132), rgb(110, 126, 170), 0.15, 0.24, 0.6, 0, rgb(98, 120, 178), rgb(44, 52, 92), rgb(230, 236, 255), 0.012, 0.05, 0.1),
}

-- each island and rail city leans the city's hour its own way
local PLACES: { [string]: any } = {
	city = {},
	-- the green island: clear, bright and blue
	jeju = { air = rgb(176, 226, 236), airK = 0.34, tint = rgb(246, 255, 252), density = -0.055, saturation = 0.05, outdoor = rgb(180, 206, 206), outdoorK = 0.2 },
	-- the salt coast: pale, dry, a low gold in the haze
	saltwind = { air = rgb(255, 228, 188), airK = 0.32, tint = rgb(255, 249, 234), density = -0.045, saturation = 0.02, outdoor = rgb(202, 190, 168), outdoorK = 0.24 },
	-- the black island: slate over a glow
	kettlehorn = { air = rgb(214, 168, 150), airK = 0.3, tint = rgb(255, 247, 240), density = -0.03, saturation = 0.04, outdoor = rgb(168, 154, 164), outdoorK = 0.24 },
	busan = { air = rgb(178, 224, 230), airK = 0.25, tint = rgb(247, 255, 253) },
	tokyo = { air = rgb(246, 196, 210), airK = 0.22, tint = rgb(255, 246, 246) },
	taipei = { air = rgb(206, 210, 240), airK = 0.22, tint = rgb(250, 248, 255) },
	["new york"] = { air = rgb(244, 208, 172), airK = 0.24, tint = rgb(255, 248, 236) },
	singapore = { air = rgb(182, 234, 226), airK = 0.24, tint = rgb(246, 255, 250) },
	reykjavik = { air = rgb(196, 222, 246), airK = 0.36, tint = rgb(240, 248, 255), saturation = -0.02, outdoor = rgb(166, 188, 214), outdoorK = 0.2 },
	dubai = { air = rgb(255, 220, 164), airK = 0.36, tint = rgb(255, 246, 226), outdoor = rgb(208, 188, 156), outdoorK = 0.2 },
}
WorldMoods.PLACES = PLACES

-- YOUR OWN PLACE, YOUR OWN STAGE. A place is known by its lower-case id (the one it has in Map.routes).
--   WorldMoods.place("saltwind", { air = rgb(255, 228, 188), airK = 0.32, tint = ..., outdoor = ..., outdoorK = 0.24,
--                                  density = 0, saturation = 0.02 })
-- leans the city's hour that way (airK, outdoorK: how far, 0..1). A stage changes the mood on top, or holds it:
--   WorldMoods.stage("saltwind", "storm", { hour = 19, like = "storm" })
--   WorldMoods.stage("jeju", "queen", { air = { color = rgb(214, 92, 60) }, exposure = 0.12 })
-- `like` starts from one of STAGES; `hour` and `weather` hold the clock and the sky; anything else in a mood
-- is laid over it. On the server, choose it for everyone there (client/WorldLight reads it and eases over):
--   ReplicatedStorage.BitLevelingCity:SetAttribute("LightStage_saltwind", "storm")   (nil: back to the everyday)
-- Whatever a stage asks for, the ground stays readable: ambient is never let under AMBIENT_MIN.
WorldMoods.STAGES = {
	storm = { hour = 18.4, weather = "rain", air = { density = 0.34, haze = 1.6, color = rgb(122, 134, 162) }, grade = { tint = rgb(236, 242, 255), saturation = 0.04 } },
	siege = { hour = 18.6, air = { density = 0.29, haze = 1.8, color = rgb(214, 104, 72), glare = 0.24 }, grade = { tint = rgb(255, 234, 222), contrast = 0.09 } },
	dread = { hour = 0.5, exposure = 0.4, air = { density = 0.32, haze = 1.4, color = rgb(92, 78, 132) }, grade = { tint = rgb(238, 232, 255), contrast = 0.1 } },
	dawn = { hour = 6.6, weather = "clear", air = { haze = 1, color = rgb(252, 206, 176) } },
	victory = { hour = 16.6, weather = "clear", air = { density = 0.22, haze = 0.6 }, grade = { saturation = 0.15 } },
}
WorldMoods.AMBIENT_MIN = 0.49 -- (brightness as written)
local stages: { [string]: { [string]: any } } = {}
function WorldMoods.place(id: string, lean: any)
	PLACES[string.lower(id)] = lean
end
function WorldMoods.stage(id: string, stage: string, change: any)
	local key = string.lower(id)
	stages[key] = stages[key] or {}
	stages[key][stage] = change
end
local function over(m: any, change: any)
	for k, v in change do
		if type(v) == "table" and type(m[k]) == "table" then
			over(m[k], v)
		elseif k ~= "hour" and k ~= "weather" and k ~= "like" then
			m[k] = v
		end
	end
end

-- the weather over the hour: rain is silver and close (never dark), fog is bright and soft
WorldMoods.WEATHER = {
	clear = { density = 0, haze = 0 },
	rain = { density = 0.12, haze = 1.2, sun = 0.62, grey = 0.42, saturation = -0.06, air = rgb(168, 184, 206), airK = 0.45, exposure = 0.05 },
	fog = { density = 0.22, haze = 2, sun = 0.72, grey = 0.3, saturation = -0.05, air = rgb(206, 214, 224), airK = 0.55, exposure = 0.03 },
}

function WorldMoods.outdoor(where: string?, hour: number, weather: string?, stage: string?): any
	local change = stage and ((stages[string.lower(where or "city")] or {})[stage] or WorldMoods.STAGES[stage]) or nil
	if change then
		local like = change.like and WorldMoods.STAGES[change.like] or {}
		local m = WorldMoods.outdoor(where, change.hour or like.hour or hour, change.weather or like.weather or weather)
		over(m, like)
		over(m, change)
		for _, k in { "ambient", "outdoor" } do
			local c = m[k]
			local y = c.R * 0.2126 + c.G * 0.7152 + c.B * 0.0722
			if y < WorldMoods.AMBIENT_MIN then
				m[k] = c:Lerp(WHITE, (WorldMoods.AMBIENT_MIN - y) / (1 - y))
			end
		end
		return m
	end
	local h = hour % 24
	local a, b = DAY[1], DAY[#DAY]
	for i = 2, #DAY do
		if h <= DAY[i].hour then
			a, b = DAY[i - 1], DAY[i]
			break
		end
	end
	local m = mix(a.mood, b.mood, (h - a.hour) / math.max(0.01, b.hour - a.hour))
	m.clock = h
	local day = math.clamp(math.sin((h - 6) / 12 * math.pi) * 2, 0, 1)
	local P = PLACES[string.lower(where or "city")] or PLACES.city
	if P.air then
		-- (at night the place's colour is kept, at the night's brightness)
		m.air.color = m.air.color:Lerp(P.air, P.airK * (0.25 + 0.75 * day))
	end
	if P.tint then
		m.grade.tint = m.grade.tint:Lerp(P.tint, 0.5)
	end
	if P.outdoor then
		m.outdoor = m.outdoor:Lerp(P.outdoor, P.outdoorK * (0.2 + 0.8 * day))
	end
	m.air.density += P.density or 0
	m.grade.saturation += P.saturation or 0
	local w = WorldMoods.WEATHER[weather or "clear"] or WorldMoods.WEATHER.clear
	if w.sun then
		m.brightness *= w.sun
		m.air.density += w.density
		m.air.haze += w.haze
		m.air.glare *= 0.2
		m.air.color = m.air.color:Lerp(w.air:Lerp(rgb(74, 86, 120), 1 - day), w.airK)
		local o = m.outdoor
		local grey = (o.R + o.G + o.B) / 3
		m.outdoor = o:Lerp(Color3.new(grey, grey, grey * 1.05), w.grey)
		m.grade.saturation += w.saturation
		m.exposure += w.exposure
	end
	m.fogStart, m.fogEnd = 400, 3200
	return m
end

-- smoke over the roofs, at any hour: the air closer and greyer, the colours a little tired. The ground
-- keeps its light.
function WorldMoods.smoke(m: any, k: number): any
	if k <= 0 then
		return m
	end
	local c = m.air.color
	local y = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	m.air.color = c:Lerp(Color3.new(y * 0.9, y * 0.86, y * 0.82), 0.8 * k)
	-- (a thick morning fog is as close as the air may get)
	m.air.density = math.max(m.air.density, math.min(0.54, m.air.density + 0.06 * k))
	m.air.haze += 1.4 * k
	m.air.glare *= 1 - 0.7 * k
	m.grade.saturation -= 0.09 * k
	m.brightness *= 1 - 0.12 * k
	return m
end

-- ── indoors: a lived-in warmth, the lamps doing the rest ─────────────────────────
local ROOMS = {
	home = { ambient = rgb(156, 142, 130), tint = rgb(255, 246, 232) },
	hall = { ambient = rgb(148, 148, 156), tint = rgb(252, 250, 246) },
}
-- under the six wings (client/ArchFx, your own sky alone): the day draws back to a deep blue with gold low in the sky,
-- so that the six are the brightest thing there is. The hour stays: the sun doesn't move
WorldMoods.WINGS = {
	brightness = 1.15, outdoor = rgb(118, 132, 186), ambient = rgb(92, 102, 146),
	air = { color = rgb(84, 104, 172), decay = rgb(255, 176, 104), glare = 0.3, haze = 1.5 }, grade = { tint = rgb(238, 241, 255), contrast = 0.14, saturation = 0.1 },
}
function WorldMoods.wings(m: any, k: number): any
	if k <= 0.01 then
		return m
	end
	local out = mix(m, WorldMoods.WINGS, math.clamp(k, 0, 1))
	out.clock = m.clock
	return out
end

function WorldMoods.interior(kind: string?): any
	local R = ROOMS[kind or "home"] or ROOMS.home
	return {
		clock = 14, brightness = 1.2, ambient = R.ambient, outdoor = R.ambient, exposure = 0.08, diffuse = 0.4, specular = 0.4, inside = true,
		air = { density = 0.05, haze = 0, glare = 0, offset = 0, color = rgb(230, 220, 210), decay = rgb(160, 140, 130) },
		grade = { tint = R.tint, brightness = 0, contrast = 0.06, saturation = 0.08 },
		bloom = { intensity = 0.08, size = 16, threshold = 2 },
		fogStart = 400, fogEnd = 3200,
	}
end

-- ── the dungeons ──────────────────────────────────────────────────────────────
-- shadow: the colour of everything no lamp reaches (it lights the floor by itself, so it's
-- never black: WorldMoods.FLOOR). air: what distance fades into. The lamps bring the other colour:
-- a cold place with warm fires, a hot one with blue rock.
local function D(shadow, air, density, tint, contrast, saturation, o)
	return { shadow = shadow, air = air, density = density, tint = tint, contrast = contrast, saturation = saturation, o = o or {} }
end
local THEMES: { [string]: any } = {
	-- rock and crystal: deep blue rock, the crystal's cyan or violet
	cavern = D(rgb(104, 102, 120), rgb(38, 58, 84), 0.2, rgb(240, 250, 255), 0.1, 0.14),
	mine = D(rgb(116, 104, 112), rgb(74, 58, 52), 0.18, rgb(255, 246, 230), 0.1, 0.14),
	quarry = D(rgb(122, 118, 122), rgb(142, 128, 112), 0.18, rgb(255, 248, 234), 0.08, 0.1),
	crevasse = D(rgb(96, 128, 160), rgb(92, 142, 178), 0.22, rgb(238, 249, 255), 0.08, 0.12, { exposure = 0.12, lamp = 0.42 }),
	ice = D(rgb(100, 128, 160), rgb(96, 146, 184), 0.2, rgb(238, 249, 255), 0.08, 0.12, { exposure = 0.12, lamp = 0.42 }),
	snowfield = D(rgb(106, 122, 158), rgb(116, 142, 184), 0.22, rgb(240, 247, 255), 0.08, 0.08, { exposure = 0.12, lamp = 0.42 }),
	burrows = D(rgb(118, 104, 94), rgb(78, 60, 46), 0.18, rgb(255, 247, 232), 0.09, 0.12),
	den = D(rgb(120, 102, 94), rgb(74, 52, 42), 0.18, rgb(255, 244, 228), 0.1, 0.13),
	nest = D(rgb(94, 112, 92), rgb(48, 66, 42), 0.22, rgb(248, 255, 236), 0.1, 0.13),
	hive = D(rgb(126, 104, 78), rgb(88, 62, 28), 0.2, rgb(255, 248, 226), 0.09, 0.14),
	slime = D(rgb(88, 118, 104), rgb(44, 78, 58), 0.22, rgb(242, 255, 244), 0.09, 0.14),
	mushroom = D(rgb(102, 92, 136), rgb(66, 50, 98), 0.21, rgb(250, 246, 255), 0.1, 0.16),
	roots = D(rgb(112, 106, 92), rgb(66, 60, 38), 0.2, rgb(255, 250, 232), 0.09, 0.13),
	-- fire: hot light, blue-grey rock so the two part
	lair = D(rgb(116, 96, 108), rgb(98, 44, 34), 0.2, rgb(255, 242, 230), 0.1, 0.14),
	forge = D(rgb(112, 100, 112), rgb(84, 48, 38), 0.18, rgb(255, 243, 230), 0.1, 0.14),
	lavatube = D(rgb(120, 106, 121), rgb(96, 46, 36), 0.2, rgb(255, 242, 230), 0.1, 0.14, { exposure = 0.12, lamp = 0.5 }),
	obsidian = D(rgb(104, 92, 122), rgb(74, 34, 56), 0.2, rgb(255, 243, 244), 0.11, 0.15),
	caldera = D(rgb(132, 110, 118), rgb(124, 62, 46), 0.22, rgb(255, 242, 230), 0.09, 0.12),
	bastion = D(rgb(112, 102, 116), rgb(84, 48, 42), 0.18, rgb(255, 244, 234), 0.1, 0.13),
	warcamp = D(rgb(122, 112, 126), rgb(104, 66, 52), 0.21, rgb(255, 245, 230), 0.09, 0.12),
	-- the dead: moonlight, candle and witch-light
	crypt = D(rgb(92, 104, 138), rgb(40, 50, 82), 0.2, rgb(240, 246, 255), 0.11, 0.08),
	tomb = D(rgb(98, 106, 130), rgb(50, 58, 84), 0.18, rgb(246, 248, 255), 0.1, 0.1),
	graveyard = D(rgb(108, 118, 158), rgb(70, 84, 128), 0.24, rgb(238, 244, 255), 0.09, 0.08),
	lichtower = D(rgb(88, 110, 118), rgb(40, 70, 66), 0.2, rgb(240, 255, 247), 0.11, 0.12),
	manor = D(rgb(106, 104, 118), rgb(54, 60, 66), 0.18, rgb(248, 255, 250), 0.1, 0.1),
	-- halls of stone: silk, gold and marble
	throne = D(rgb(106, 94, 130), rgb(62, 42, 86), 0.17, rgb(252, 246, 255), 0.11, 0.15),
	fort = D(rgb(114, 106, 110), rgb(74, 58, 48), 0.17, rgb(255, 247, 234), 0.1, 0.12),
	citadel = D(rgb(100, 112, 136), rgb(56, 74, 104), 0.17, rgb(244, 250, 255), 0.1, 0.12),
	cathedral = D(rgb(112, 106, 132), rgb(74, 64, 102), 0.18, rgb(252, 248, 255), 0.1, 0.13),
	sanctum = D(rgb(110, 118, 132), rgb(84, 100, 124), 0.17, rgb(248, 252, 255), 0.09, 0.1),
	library = D(rgb(116, 104, 98), rgb(70, 52, 40), 0.15, rgb(255, 247, 232), 0.09, 0.12),
	clockwork = D(rgb(118, 108, 98), rgb(80, 66, 44), 0.17, rgb(255, 248, 230), 0.1, 0.12),
	colosseum = D(rgb(128, 118, 112), rgb(178, 152, 122), 0.17, rgb(255, 249, 234), 0.08, 0.11),
	mirror = D(rgb(114, 114, 136), rgb(108, 106, 142), 0.16, rgb(250, 250, 255), 0.09, 0.08),
	-- water: green-blue, the light coming from above
	ruin = D(rgb(84, 118, 124), rgb(38, 82, 88), 0.21, rgb(240, 255, 252), 0.09, 0.13),
	coral = D(rgb(84, 118, 142), rgb(30, 84, 118), 0.24, rgb(238, 252, 255), 0.09, 0.17, { exposure = 0.12, lamp = 0.42 }),
	drowned = D(rgb(92, 122, 134), rgb(58, 108, 122), 0.23, rgb(240, 254, 255), 0.08, 0.13),
	bog = D(rgb(104, 118, 98), rgb(84, 102, 70), 0.25, rgb(250, 255, 238), 0.08, 0.08),
	-- the woods: dappled green and late sun
	grove = D(rgb(94, 118, 106), rgb(56, 88, 72), 0.21, rgb(248, 255, 246), 0.09, 0.14),
	jungle = D(rgb(102, 118, 96), rgb(76, 104, 66), 0.22, rgb(253, 255, 240), 0.09, 0.15),
	bamboo = D(rgb(108, 124, 102), rgb(112, 146, 100), 0.21, rgb(252, 255, 242), 0.08, 0.14),
	thornmaze = D(rgb(120, 114, 128), rgb(86, 62, 78), 0.2, rgb(255, 246, 248), 0.1, 0.14),
	-- open sky
	ridge = D(rgb(116, 108, 124), rgb(158, 116, 116), 0.2, rgb(255, 246, 240), 0.08, 0.11),
	roost = D(rgb(122, 114, 116), rgb(180, 148, 122), 0.19, rgb(255, 248, 236), 0.08, 0.11),
	stormpeak = D(rgb(109, 117, 148), rgb(82, 94, 136), 0.22, rgb(244, 246, 255), 0.1, 0.09, { exposure = 0.3 }),
	skyisle = D(rgb(126, 132, 146), rgb(176, 206, 232), 0.17, rgb(255, 254, 246), 0.07, 0.12, { exposure = 0.12, lamp = 0.42 }),
	saltflat = D(rgb(128, 118, 116), rgb(214, 186, 158), 0.18, rgb(255, 250, 238), 0.07, 0.08, { exposure = 0.12, lamp = 0.42 }),
	giant = D(rgb(120, 110, 106), rgb(140, 108, 82), 0.18, rgb(255, 248, 234), 0.08, 0.11),
	-- the strange
	rift = D(rgb(130, 114, 168), rgb(74, 42, 118), 0.2, rgb(250, 244, 255), 0.11, 0.17),
	starfall = D(rgb(112, 110, 156), rgb(54, 52, 110), 0.18, rgb(248, 247, 255), 0.1, 0.15),
	celestial = D(rgb(124, 118, 134), rgb(136, 126, 160), 0.17, rgb(255, 252, 246), 0.08, 0.11),
	toybox = D(rgb(126, 118, 124), rgb(156, 130, 146), 0.14, rgb(255, 251, 242), 0.08, 0.16),
	-- under the city
	street = D(rgb(100, 108, 138), rgb(74, 82, 118), 0.21, rgb(246, 248, 255), 0.09, 0.1),
	market = D(rgb(112, 104, 122), rgb(84, 62, 78), 0.2, rgb(255, 248, 238), 0.09, 0.14),
	subway = D(rgb(110, 118, 128), rgb(68, 80, 92), 0.18, rgb(246, 252, 255), 0.09, 0.07),
	luggage = D(rgb(112, 122, 134), rgb(86, 110, 126), 0.16, rgb(255, 250, 238), 0.08, 0.12),
	-- E's own: warm, open, nothing hidden
	orchard = D(rgb(128, 118, 104), rgb(214, 170, 124), 0.17, rgb(255, 248, 230), 0.08, 0.15),
	pantry = D(rgb(130, 114, 100), rgb(162, 128, 92), 0.14, rgb(255, 249, 234), 0.08, 0.15),
	lilypond = D(rgb(112, 120, 128), rgb(168, 144, 158), 0.2, rgb(255, 248, 244), 0.08, 0.16),
	papergarden = D(rgb(104, 96, 98), rgb(188, 160, 140), 0.15, rgb(255, 250, 240), 0.08, 0.14),
	-- what closed and never went home
	funfair = D(rgb(114, 100, 132), rgb(92, 58, 112), 0.15, rgb(255, 248, 238), 0.11, 0.14, { exposure = 0.24, lamp = 0.8, lampRange = 48 }),
	-- (the Night Carnival: a plum night, warm bulbs; the last show darker still, and redder)
	carnival = D(rgb(116, 100, 138), rgb(78, 52, 112), 0.15, rgb(255, 246, 236), 0.11, 0.14, { exposure = 0.25, lamp = 0.82, lampRange = 48 }),
	lastshow = D(rgb(116, 94, 124), rgb(86, 40, 74), 0.15, rgb(255, 244, 234), 0.11, 0.14, { exposure = 0.25, lamp = 0.82, lampRange = 50 }),
	nightschool = D(rgb(103, 114, 118), rgb(66, 84, 84), 0.15, rgb(252, 251, 244), 0.11, 0.1, { exposure = 0.24, lamp = 0.8, lampRange = 48 }),
	wreck = D(rgb(104, 110, 116), rgb(40, 84, 84), 0.18, rgb(255, 249, 240), 0.11, 0.12, { exposure = 0.24, lamp = 0.8, lampRange = 46 }),
	opera = D(rgb(119, 100, 112), rgb(92, 40, 48), 0.15, rgb(255, 248, 240), 0.11, 0.13, { exposure = 0.24, lamp = 0.8, lampRange = 48 }),
	observatory = D(rgb(104, 107, 132), rgb(38, 50, 112), 0.16, rgb(252, 250, 252), 0.11, 0.13, { exposure = 0.24, lamp = 0.8, lampRange = 48 }),
	hourglass = D(rgb(115, 105, 120), rgb(126, 78, 62), 0.18, rgb(255, 249, 240), 0.11, 0.12, { exposure = 0.24, lamp = 0.8, lampRange = 46 }),
	-- S's own
	leviathan = D(rgb(120, 96, 108), rgb(84, 48, 66), 0.21, rgb(255, 244, 246), 0.1, 0.16),
	upturned = D(rgb(106, 112, 142), rgb(76, 82, 132), 0.17, rgb(250, 248, 255), 0.09, 0.14),
	eclipse = D(rgb(124, 104, 112), rgb(170, 92, 72), 0.19, rgb(255, 246, 234), 0.1, 0.14),
	glasswood = D(rgb(112, 124, 146), rgb(126, 140, 184), 0.2, rgb(246, 252, 255), 0.09, 0.14),
	-- above S
	worldspine = D(rgb(126, 108, 108), rgb(184, 92, 72), 0.2, rgb(255, 246, 238), 0.1, 0.13),
	glasssea = D(rgb(112, 122, 164), rgb(52, 66, 122), 0.17, rgb(246, 249, 255), 0.11, 0.15),
	choir = D(rgb(126, 120, 116), rgb(156, 138, 112), 0.15, rgb(255, 251, 240), 0.08, 0.1),
	dyingstar = D(rgb(130, 108, 108), rgb(206, 116, 66), 0.2, rgb(255, 246, 236), 0.1, 0.14),
	kingsroad = D(rgb(114, 102, 138), rgb(64, 46, 92), 0.19, rgb(252, 247, 255), 0.11, 0.15),
	firstgate = D(rgb(118, 126, 154), rgb(104, 148, 206), 0.18, rgb(248, 252, 255), 0.09, 0.14),
	-- a story's own: the exam centre, folded (server/HunterLive/Measure/ExamHall)
	examhall = D(rgb(104, 104, 116), rgb(92, 92, 108), 0.17, rgb(252, 250, 246), 0.12, 0.06),
	-- (and where it keeps everybody it has read: server/HunterLive/Measure/LedgerHall)
	ledgerhall = D(rgb(112, 98, 92), rgb(116, 78, 58), 0.18, rgb(255, 247, 234), 0.12, 0.08),
	-- (and four worlds it has finished: server/HunterLive/Measure/KingsWorld)
	kw_corrow = D(rgb(98, 92, 86), rgb(176, 158, 128), 0.2, rgb(255, 250, 240), 0.13, 0.02, { exposure = 0.08, lamp = 0.4 }),
	kw_isaura = D(rgb(88, 94, 104), rgb(140, 164, 190), 0.2, rgb(246, 251, 255), 0.13, 0.04, { exposure = 0.08, lamp = 0.4 }),
	kw_marrowen = D(rgb(100, 90, 84), rgb(190, 158, 136), 0.2, rgb(255, 249, 240), 0.13, 0.04, { exposure = 0.08, lamp = 0.4 }),
	kw_saverne = D(rgb(86, 96, 96), rgb(134, 170, 168), 0.2, rgb(246, 254, 252), 0.13, 0.04, { exposure = 0.08, lamp = 0.4 }),
	-- (and the stair up out of the sky: server/HunterLive/Measure/StairHall)
	stairhall = D(rgb(96, 104, 140), rgb(70, 84, 132), 0.16, rgb(246, 248, 255), 0.1, 0.12),
	measureroom = D(rgb(104, 104, 128), rgb(66, 70, 100), 0.16, rgb(255, 250, 240), 0.1, 0.12),
}
WorldMoods.THEMES = THEMES
-- (a Red Gate, a Double Dungeon's stone halls)
local RED = D(rgb(122, 92, 104), rgb(94, 28, 38), 0.21, rgb(255, 238, 236), 0.1, 0.12)
local HOLLOW = D(rgb(94, 106, 134), rgb(46, 58, 88), 0.19, rgb(242, 248, 255), 0.11, 0.08)

local function luma(c: Color3): number
	return c.R * 0.2126 + c.G * 0.7152 + c.B * 0.0722
end

function WorldMoods.dungeon(theme: string?, accent: Color3?, kind: string?): any
	local T = if kind == "red" then RED elseif kind == "double" then HOLLOW else THEMES[theme or ""]
	if not T then
		-- (a place with no entry of its own: its lamps' hue, at a readable strength)
		local h, s = (accent or rgb(150, 170, 210)):ToHSV()
		T = D(Color3.fromHSV(h, math.min(0.28, s * 0.4), 0.48), Color3.fromHSV(h, math.min(0.5, s * 0.6), 0.34), 0.2, WHITE:Lerp(Color3.fromHSV(h, 0.3, 1), 0.2), 0.1, 0.12)
	end
	local m = {
		clock = 14, brightness = 0.7, ambient = T.shadow, outdoor = T.shadow, exposure = 0.26, diffuse = 0.16, specular = 0.35, inside = true,
		air = { density = T.density, haze = 1.4, glare = 0, offset = 0, color = T.air, decay = T.air:Lerp(rgb(20, 20, 30), 0.4) },
		grade = { tint = T.tint, brightness = 0.008, contrast = T.contrast, saturation = T.saturation },
		bloom = { intensity = 0.11, size = 18, threshold = 1.85 },
		-- the share of each lamp's brightness kept, and its widest pool
		lamp = 0.66, lampMost = 3.2, lampRange = 54,
		fogStart = 300, fogEnd = 2400,
	}
	-- (a place's own exposure or lamps: pale ice and glowing lava give their light back)
	for k, v in T.o do
		m[k] = v
	end
	return m
end

-- the Gates of a Hunter's first weeks (E and D) are never black: a wall as dark as the builder lays them comes out at
-- WALL or more with no lamp near, so that whoever is new sees where the room ends and where its door is. The place
-- keeps its hue; only its shade is lifted. A boss's room stays darker: its fires draw it. (`WorldMoods.FLOOR` holds
-- everywhere, and is for floors)
WorldMoods.WALL, WorldMoods.BOSS_WALL = 0.17, 0.1
WorldMoods.DARK_WALL = Color3.new(0.3, 0.3, 0.3)
function WorldMoods.easy(m: any): any
	local least = if m.bossRoom then WorldMoods.BOSS_WALL else WorldMoods.WALL
	if WorldMoods.floorLight(m, WorldMoods.DARK_WALL) >= least then
		return m
	end
	local out = table.clone(m)
	for step = 1, 30 do
		local k = 1 + step * 0.05
		for _, name in { "ambient", "outdoor" } do
			local c = m[name]
			out[name] = Color3.new(math.min(1, c.R * k), math.min(1, c.G * k), math.min(1, c.B * k))
		end
		if WorldMoods.floorLight(out, WorldMoods.DARK_WALL) >= least then
			break
		end
	end
	return out
end

-- the forest a Red Gate opens onto (server/HunterLive/RedForest): a dungeon under a night sky. The snow
-- stays pale and readable; the red is in the sky, the moon and the far edge, never over everything.
-- stage: "turn" (the Gate shows its colour, for a moment), "wood", "blizzard", "last" (the last
-- stand), "dawn" (it is over)
WorldMoods.STAGES_RED = {
	turn = { hour = 0.4, exposure = 0.34, air = { density = 0.28, haze = 1.6, glare = 0, color = rgb(204, 72, 72) }, grade = { tint = rgb(255, 214, 208), contrast = 0.1, saturation = 0.06 } },
	wood = { hour = 0.4, exposure = 0.34, air = { density = 0.22, haze = 1.4, glare = 0, color = rgb(196, 92, 104), decay = rgb(110, 34, 52) }, grade = { tint = rgb(244, 246, 255), contrast = 0.08, saturation = 0.1 } },
	blizzard = { hour = 0.4, exposure = 0.36, air = { density = 0.42, haze = 2.4, glare = 0, color = rgb(178, 192, 218) }, grade = { tint = rgb(240, 245, 255), contrast = 0.04, saturation = 0 } },
	last = { hour = 0.4, exposure = 0.36, air = { density = 0.25, haze = 1.8, glare = 0, color = rgb(226, 78, 78), decay = rgb(130, 24, 34) }, grade = { tint = rgb(255, 236, 232), contrast = 0.1, saturation = 0.1 } },
	dawn = { hour = 6.6, exposure = 0.1, air = { density = 0.24, haze = 1.2, glare = 0.1, color = rgb(250, 204, 182) }, grade = { tint = rgb(255, 246, 238), contrast = 0.06, saturation = 0.12 } },
}
for name, change in WorldMoods.STAGES_RED do
	WorldMoods.stage("redforest", name, change)
end
function WorldMoods.redForest(stage: string?): any
	return WorldMoods.outdoor("redforest", 0.4, "clear", if stage and WorldMoods.STAGES_RED[stage] then stage else "wood")
end

-- a boss's room: the same place with the shade turned down, so the one strong light from behind the boss
-- (DungeonLandmarks.key) and its fires draw the room. Still never under WorldMoods.FLOOR.
WorldMoods.BOSS_SHADE = 0.8 -- (as far down as it goes, where the place can bear it)
WorldMoods.DARKEST = 0.43 -- (the darkest floor the builder lays, as written: DungeonBuilder.FLOOR_MIN and a little under)
function WorldMoods.bossRoom(m: any): any
	local out = table.clone(m)
	out.grade = table.clone(m.grade)
	out.grade.contrast += 0.04
	local floor = Color3.new(WorldMoods.DARKEST, WorldMoods.DARKEST, WorldMoods.DARKEST)
	local k = WorldMoods.BOSS_SHADE
	while k < 1 do
		for _, name in { "ambient", "outdoor" } do
			local c = m[name]
			out[name] = Color3.new(c.R * k, c.G * k, c.B * k)
		end
		if WorldMoods.floorLight(out, floor) >= WorldMoods.FLOOR + 0.004 then
			break
		end
		k += 0.04
	end
	if k >= 1 then
		out.ambient, out.outdoor, out.grade = m.ambient, m.outdoor, m.grade
	end
	out.bossRoom = true
	return out
end

-- a filmed set in the dark (client/RiseScene): next to no light of its own, so its few lamps draw it.
-- Nobody walks here: WorldMoods.FLOOR is for floors you fight on
function WorldMoods.set(color: Color3): any
	local m = WorldMoods.dungeon("throne", color)
	local shade = rgb(58, 58, 80):Lerp(color, 0.12)
	m.ambient, m.outdoor = shade, shade
	m.brightness, m.diffuse, m.exposure = 0, 0.05, 0.2
	m.air = { density = 0.02, haze = 0, glare = 0, offset = 0, color = rgb(10, 10, 16), decay = rgb(6, 6, 10) }
	m.grade = { tint = WHITE:Lerp(color, 0.06), brightness = 0, contrast = 0.14, saturation = 0.08 }
	m.bloom = { intensity = 0.16, size = 22, threshold = 1.5 }
	return m
end

-- the raid on Saltwind's outer terraces: a dungeon under the open sky
function WorldMoods.coast(): any
	local m = WorldMoods.outdoor("saltwind", 17.2, "clear")
	m.clock = 17.2
	return m
end

-- ── how bright it comes out ───────────────────────────────────────────────────
local function lin(v: number): number
	return if v <= 0.04045 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
end
local function srgb(v: number): number
	v = math.clamp(v, 0, 1)
	return if v <= 0.0031308 then v * 12.92 else 1.055 * v ^ (1 / 2.4) - 0.055
end
-- a floor of colour `albedo` lit by the mood's ambient (in the open: the sky's) and by lamps
-- ({ { color, brightness, range, distance } }): its brightness on the screen, graded.
-- This is a reading of Roblox's light, not Roblox: Studio decides (tests/world_light_check says which values).
function WorldMoods.floorLight(mood: any, albedo: Color3, lamps: { any }?, open: boolean?): number
	local base = if open then mood.outdoor else mood.ambient
	local r, g, b = lin(base.R), lin(base.G), lin(base.B)
	for _, l in lamps or {} do
		local range = math.min(l.range, mood.lampRange or 60)
		if l.distance < range then
			local k = math.min(l.brightness * (mood.lamp or 1), mood.lampMost or 100) * (1 - l.distance / range) ^ 2 * 0.45
			r += lin(l.color.R) * k
			g += lin(l.color.G) * k
			b += lin(l.color.B) * k
		end
	end
	local e = 2 ^ (mood.exposure or 0)
	local c = Color3.new(srgb(r * lin(albedo.R) * e), srgb(g * lin(albedo.G) * e), srgb(b * lin(albedo.B) * e))
	local G = mood.grade
	local y = luma(c) + G.brightness
	return math.clamp((y - 0.5) * (1 + G.contrast) + 0.5, 0, 1) * luma(G.tint)
end

return WorldMoods
