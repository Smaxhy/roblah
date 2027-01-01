--[[
	AMBIENCE AND FOOTSTEPS (BitLeveling): what the place you stand in sounds like, and your feet.

		AmbientSfx.start(isWalking?)      -- (client/HunterLive) the beds and the steps, every frame
		AmbientSfx.cityBeds(district, clock, night, weather, afterRain?) -> { { bed, volume } }
		AmbientSfx.dungeonBeds(theme) -> { { bed, volume } }, { one-shot }
		AmbientSfx.setOf(theme)           -- the bed set a dungeon theme uses (THEME below)
		AmbientSfx.cardBeds(art, words?) -> { { bed, volume } }
		AmbientSfx.card(art, words?) -> close()   -- a story card is up in that place (UI/EventCard)
		AmbientSfx.duck(level, seconds)   -- turn the beds down for a while (a cutscene, a boss's roar)
		AmbientSfx.strideOf(speed)        -- studs between two steps at a speed

	THE BEDS. Long loops heard everywhere (WorldSfx.bed: the Ambience bus, outside the voice pool),
	at most MAX_BEDS at once, crossfaded over FADE seconds as you walk from one place to the next:
	  the city     by district (Downtown's traffic and busy crowds, the market's stalls, the harbour's
	               water and gulls, the park's birds...), by the time of day (morning birds at dawn,
	               the night's own city, crickets on the quiet streets) and by the weather (rain on
	               everything, crowds thinner under it, a wet hush after it, a cold wind in fog)
	  a dungeon    by its theme (DungeonTypes): a cave's hollow rumble and drips, a crypt's eerie
	               presence and far choir, a jungle, a swamp, the deep, a forge's fire and molten
	               bubbling, ice cracking in a cold wind, thunder on a peak, a machine's hum, an
	               arena's crowd, the void between stars. Now and then a one-shot drifts in from
	               somewhere around you (a rock cracking, a far wing, a gear, a whisper), every
	               SWEETEN seconds or so, never the same twice in a row
	  a story card the place its picture shows, quietly, while the card is up (AmbientSfx.card: a
	               clinic hums, a train rolls, the night has its crickets, rain when its words say so)
	  elsewhere    (the title, the menus, a life's screens) the beds fade away
	THE STEPS. Your character's steps and those of the STEP_PEERS nearest other characters within
	STEP_RANGE studs, by what is underfoot (Humanoid.FloorMaterial -> WorldSfx.step: hard, metal,
	dirt, grass, sand, snow, ice, water, wood, soft, lava), paced by speed (a run is quicker and
	louder), none in the air or swimming. Roblox's one plastic footstep loop is turned down on them.
	Every sound is a WorldSfx bank sound (docs/SFX.md).
]]

local AmbientSfx = {}

AmbientSfx.MAX_BEDS = 4
AmbientSfx.FADE = 3 -- seconds to crossfade one place into the next
AmbientSfx.SWEETEN = { 7, 15 } -- seconds between a dungeon's drifting one-shots
AmbientSfx.STEP_PEERS = 4
AmbientSfx.STEP_RANGE = 60
AmbientSfx.AFTER_RAIN = 90 -- seconds of the wet hush once the rain stops
AmbientSfx.enabled = true
AmbientSfx.stats = { beds = 0, steps = 0, sweet = 0 }

-- ── the city ────────────────────────────────────────────────────────────────
-- each district's day and night: { bed, volume } (server/HunterLive/Map.DISTRICTS)
local DISTRICT: { [string]: any } = {
	downtown = {
		day = { { "amb.city.day", 1 }, { "amb.traffic.near", 0.8 }, { "amb.crowd.busy", 0.7 } },
		night = { { "amb.city.night", 1 }, { "amb.traffic.far", 0.7 }, { "amb.crowd", 0.3 } },
	},
	guild = {
		day = { { "amb.city.day", 0.9 }, { "amb.crowd", 0.8 }, { "amb.wind", 0.35 } },
		night = { { "amb.city.night", 0.9 }, { "amb.wind", 0.5 } },
	},
	hillside = {
		day = { { "amb.traffic.far", 0.7 }, { "amb.birds", 0.6 }, { "amb.wind", 0.4 } },
		night = { { "amb.city.night", 0.7 }, { "amb.crickets", 0.6 } },
	},
	market = {
		day = { { "amb.crowd.busy", 1 }, { "amb.crowd", 0.7 }, { "amb.traffic.far", 0.5 } },
		night = { { "amb.city.night", 0.8 }, { "amb.crowd", 0.4 } },
	},
	harbor = {
		day = { { "amb.harbor.day", 1 }, { "amb.water.lap", 0.7 }, { "amb.wind", 0.4 } },
		night = { { "amb.harbor.night", 1 }, { "amb.water.lap", 0.7 }, { "amb.wind", 0.3 } },
	},
	river = {
		day = { { "amb.water.lap", 0.8 }, { "amb.traffic.far", 0.6 }, { "amb.birds", 0.5 } },
		night = { { "amb.water.lap", 0.8 }, { "amb.city.night", 0.6 }, { "amb.crickets", 0.4 } },
	},
	southbank = {
		day = { { "amb.birds", 0.7 }, { "amb.traffic.far", 0.6 }, { "amb.crowd", 0.35 } },
		night = { { "amb.crickets", 0.8 }, { "amb.traffic.far", 0.4 } },
	},
	park = {
		day = { { "amb.birds", 1 }, { "amb.forest", 0.6 }, { "amb.crowd", 0.3 } },
		night = { { "amb.crickets", 1 }, { "amb.forest", 0.4 } },
	},
	newtown = {
		day = { { "amb.traffic.far", 0.7 }, { "amb.wind", 0.6 }, { "amb.city.day", 0.4 } },
		night = { { "amb.wind.cold", 0.5 }, { "amb.traffic.far", 0.5 } },
	},
	-- (between districts, on a road no district claims)
	streets = {
		day = { { "amb.city.day", 0.8 }, { "amb.traffic.far", 0.6 } },
		night = { { "amb.city.night", 0.8 }, { "amb.traffic.far", 0.4 } },
	},
}
AmbientSfx.DISTRICT = DISTRICT
local CROWD = { ["amb.crowd"] = true, ["amb.crowd.busy"] = true }

local function capped(list: { any }): { any }
	table.sort(list, function(a, b)
		return a[2] > b[2]
	end)
	while #list > AmbientSfx.MAX_BEDS do
		table.remove(list)
	end
	return list
end

-- the city's beds where you stand: district id (nil: the streets), clock (0-24), night,
-- weather ("clear", "rain", "fog"), afterRain (the rain stopped a moment ago)
function AmbientSfx.cityBeds(district: string?, clock: number?, night: boolean?, weather: string?, afterRain: boolean?): { any }
	local zones: {[string]: string} = {Busan="harbor",Tokyo="market",["New York"]="downtown",Reykjavik="river",
		Dubai="market",Singapore="newtown",Taipei="park",Jeju="harbor",Saltwind="harbor",Kettlehorn="harbor"}
	local d = DISTRICT[zones[district or ""] or district or ""] or DISTRICT.streets
	local c = tonumber(clock) or 12
	local out = {}
	local seen = {}
	local function add(name: string, vol: number)
		if seen[name] then
			seen[name][2] = math.max(seen[name][2], vol)
			return
		end
		local e = { name, vol }
		seen[name] = e
		table.insert(out, e)
	end
	for _, b in (if night then d.night else d.day) do
		-- (people go in out of the rain)
		add(b[1], if weather == "rain" and CROWD[b[1]] then b[2] * 0.4 else b[2])
	end
	if not night and c >= 5 and c < 8.5 then
		add("amb.birds.morning", 0.7)
	end
	if weather == "rain" then
		add("amb.rain", 1)
	elseif weather == "fog" then
		add("amb.wind.cold", 0.55)
	elseif afterRain then
		add("amb.rain.after", 0.8)
	end
	return capped(out)
end

-- ── the dungeons ────────────────────────────────────────────────────────────
-- a set: beds, and the one-shots that drift in (bank sounds, heard quietly somewhere near)
local SETS: { [string]: any } = {
	cave = { beds = { { "amb.cave", 1 }, { "amb.drips", 0.7 } }, sweet = { "earth.crack", "golem.crack", "flier.flap" } },
	mine = { beds = { { "amb.cave", 1 }, { "amb.machine", 0.35 } }, sweet = { "amb.gears", "earth.crack", "chain.rattle" } },
	nest = { beds = { { "amb.cave", 0.9 }, { "amb.swamp", 0.5 } }, sweet = { "insect.click", "spider.hiss", "insect.buzz" } },
	hive = { beds = { { "amb.cave", 0.7 }, { "amb.swamp", 0.8 } }, sweet = { "insect.buzz", "insect.click", "insect.munch" } },
	burrow = { beds = { { "amb.cave", 1 }, { "amb.drips", 0.5 } }, sweet = { "earth.scrape", "insect.click", "earth.crack" } },
	keep = { beds = { { "amb.wind", 0.8 }, { "amb.eerie", 0.5 } }, sweet = { "armor.rattle", "chain.rattle", "metal.clang" } },
	camp = { beds = { { "amb.wind", 0.8 }, { "amb.fire", 0.5 } }, sweet = { "orc.growl", "armor.rattle", "metal.clang" } },
	crypt = { beds = { { "amb.eerie", 1 }, { "amb.choir", 0.6 } }, sweet = { "undead.whisper", "chain.rattle", "bell.chime" } },
	hall = { beds = { { "amb.hum", 0.8 }, { "amb.eerie", 0.6 } }, sweet = { "arcane.shimmer", "plant.creak", "bell.chime" } },
	wild = { beds = { { "amb.jungle", 1 }, { "amb.forest", 0.5 } }, sweet = { "plant.rustle", "plant.creak", "flier.flap" } },
	swamp = { beds = { { "amb.swamp", 1 }, { "amb.drips", 0.4 } }, sweet = { "slime.goo", "water.bubble", "venom.bubble" } },
	frost = { beds = { { "amb.wind.cold", 1 }, { "amb.ice", 0.7 } }, sweet = { "frost.cracks", "frost.crackle", "wind.burst" } },
	fire = { beds = { { "amb.fire", 0.8 }, { "amb.lava", 0.8 }, { "amb.cave", 0.4 } }, sweet = { "fire.sizzle", "earth.crack", "fire.whoosh" } },
	forge = { beds = { { "amb.fire", 0.9 }, { "amb.machine", 0.4 }, { "amb.cave", 0.4 } }, sweet = { "metal.clang", "fire.sizzle", "amb.gears" } },
	peak = { beds = { { "amb.wind", 1 }, { "amb.thunder", 0.6 } }, sweet = { "thunder", "flier.flap", "wind.burst" } },
	deep = { beds = { { "amb.underwater", 1 }, { "amb.water.lap", 0.4 } }, sweet = { "water.bubble", "aquatic.water", "aquatic.whale" } },
	desert = { beds = { { "amb.desert", 1 }, { "amb.wind", 0.6 } }, sweet = { "earth.scrape", "wind.burst", "reptile.hiss" } },
	ruins = { beds = { { "amb.wind", 0.6 }, { "amb.eerie", 0.6 }, { "amb.traffic.far", 0.2 } }, sweet = { "chain.rattle", "earth.crack", "city.radio" } },
	tunnel = { beds = { { "amb.machine", 0.8 }, { "amb.drips", 0.5 }, { "amb.cave", 0.5 } }, sweet = { "amb.gears", "volt.static", "earth.crack" } },
	works = { beds = { { "amb.machine", 1 }, { "amb.hum", 0.3 } }, sweet = { "amb.gears", "equip.gear", "chain.rattle" } },
	dream = { beds = { { "amb.hum", 0.7 }, { "amb.eerie", 0.5 } }, sweet = { "bell.chime", "arcane.shimmer", "holy.ding" } },
	arena = { beds = { { "amb.arena", 0.9 }, { "amb.wind", 0.5 } }, sweet = { "armor.rattle", "beast.growl", "metal.clang" } },
	lair = { beds = { { "amb.evil", 0.8 }, { "amb.cave", 0.8 } }, sweet = { "beast.growl", "void.whisper", "earth.crack" } },
	stars = { beds = { { "amb.space", 1 }, { "amb.evil", 0.5 } }, sweet = { "arcane.shimmer", "void.whisper", "volt.static" } },
	holy = { beds = { { "amb.choir", 0.8 }, { "amb.hum", 0.6 } }, sweet = { "holy.chime", "bell.chime", "arcane.shimmer" } },
}
AmbientSfx.SETS = SETS
-- every DungeonTypes id onto a set (an id it doesn't know: a cave)
local THEME: { [string]: string } = {
	cavern = "cave", mine = "mine", nest = "nest", fort = "keep", crypt = "crypt", ruin = "hall", examhall = "hall", ledgerhall = "hall", stairhall = "hall", measureroom = "hall", kw_corrow = "hall", kw_isaura = "frost", kw_marrowen = "wild", kw_saverne = "deep", grove = "wild",
	ice = "frost", forge = "forge", hive = "hive", throne = "lair", snowfield = "frost", ridge = "peak", lair = "lair",
	street = "ruins", toybox = "dream", slime = "swamp", market = "ruins", mushroom = "wild", den = "lair",
	subway = "tunnel", graveyard = "crypt", bog = "swamp", coral = "deep", bamboo = "wild", thornmaze = "wild",
	burrows = "burrow", tomb = "desert", quarry = "desert", jungle = "wild", manor = "hall", clockwork = "works",
	roots = "wild", warcamp = "camp", colosseum = "arena", drowned = "deep", crevasse = "frost", sanctum = "holy",
	saltflat = "desert", library = "hall", citadel = "keep", lavatube = "fire", cathedral = "crypt",
	obsidian = "fire", mirror = "dream", roost = "peak", skyisle = "peak", giant = "peak", caldera = "fire",
	stormpeak = "peak", lichtower = "crypt", bastion = "keep", starfall = "stars", rift = "stars", celestial = "stars",
}
-- (the newer places: the sound of their own, or the older place's they take after)
THEME.pantry, THEME.luggage, THEME.papergarden, THEME.leviathan, THEME.upturned = "hall", "tunnel", "dream", "deep", "dream"
THEME.eclipse, THEME.glasswood, THEME.glasssea, THEME.choir, THEME.kingsroad = "desert", "dream", "deep", "holy", "crypt"
THEME.beneath = "stars" -- (the dungeon beneath: an emptiness that rings)
require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("PlaceKin")).fill(THEME)
AmbientSfx.THEME = THEME

-- the room each of them rings like (SoundService.AmbientReverb): blows, steps and roars come back off
-- its walls. Outside there are none
AmbientSfx.ECHO = {
	cave = "Cave", mine = "Cave", nest = "Cave", hive = "SewerPipe", burrow = "Cave", keep = "StoneRoom", camp = "Plain",
	crypt = "StoneCorridor", hall = "Hallway", wild = "Forest", swamp = "Forest", frost = "Cave", fire = "Cave", forge = "Hangar",
	peak = "Mountains", deep = "Auditorium", desert = "Plain", ruins = "Alley", tunnel = "SewerPipe", works = "Hangar",
	dream = "Auditorium", arena = "Arena", lair = "Auditorium", stars = "ConcertHall", holy = "ConcertHall",
}
local echoNow: string? = nil
function AmbientSfx.echo(name: string?)
	local want = name or "NoReverb"
	if want == echoNow then
		return
	end
	echoNow = want
	pcall(function()
		game:GetService("SoundService").AmbientReverb = (Enum.ReverbType :: any)[want]
	end)
end
-- (which one it is now; nil: a screen has set its own since: UI/World3D)
function AmbientSfx.echoing(): string?
	return echoNow
end

function AmbientSfx.setOf(theme: string?): string
	return THEME[theme or ""] or (if SETS[theme or ""] then theme :: string else "cave")
end

function AmbientSfx.dungeonBeds(theme: string?): ({ any }, { string })
	local set = SETS[AmbientSfx.setOf(theme)]
	local out = {}
	for _, b in set.beds do
		table.insert(out, { b[1], b[2] })
	end
	return capped(out), set.sweet
end

-- ── a story card's place ───────────────────────────────────────
-- by the picture on the card (client/SceneArt's names): what you'd hear there, turned low. A card is read,
-- so it's never more than three beds, and a picture that isn't here is quiet
AmbientSfx.CARD = {
	home = { { "amb.city.day", 0.12 } },
	apartment = { { "amb.city.day", 0.14 }, { "amb.traffic.far", 0.1 } },
	school = { { "amb.crowd", 0.24 }, { "amb.birds", 0.16 } },
	office = { { "amb.hum", 0.12 }, { "amb.crowd", 0.1 } },
	hunter_office = "office", guild_office = "office", studio = "office",
	hall = { { "amb.crowd", 0.26 } },
	library = { { "amb.hum", 0.08 } },
	clinic = { { "amb.hum", 0.16 } },
	workshop = { { "amb.machine", 0.16 }, { "amb.fire", 0.12 } },
	clock_shop = { { "amb.machine", 0.12 }, { "amb.hum", 0.1 } },
	clock_tower = { { "amb.machine", 0.22 }, { "amb.wind", 0.2 } },
	training_hall = { { "amb.crowd", 0.12 }, { "amb.hum", 0.08 } },
	hunter_training = "training_hall",
	cafe = { { "amb.crowd", 0.26 } },
	diner = "cafe",
	theater = { { "amb.crowd", 0.2 } },
	street = { { "amb.city.day", 0.26 }, { "amb.traffic.far", 0.2 }, { "amb.crowd", 0.12 } },
	hunter_street = "street", hunter_plaza = "street", assoc_plaza = "street",
	market = { { "amb.crowd.busy", 0.28 }, { "amb.city.day", 0.16 } },
	hunter_market = "market",
	park = { { "amb.birds", 0.32 }, { "amb.wind", 0.14 } },
	river = { { "amb.water.lap", 0.32 }, { "amb.wind", 0.16 } },
	hunter_riverside = "river",
	rooftop = { { "amb.wind", 0.3 }, { "amb.traffic.far", 0.2 } },
	sky_rail = "rooftop",
	alley = { { "amb.traffic.far", 0.2 }, { "amb.drips", 0.16 } },
	empty_lot = { { "amb.wind", 0.24 }, { "amb.traffic.far", 0.16 } },
	underpass = { { "amb.traffic.near", 0.2 }, { "amb.drips", 0.2 } },
	subway = { { "amb.hum", 0.18 }, { "amb.crowd", 0.2 } },
	train = { { "amb.machine", 0.2 }, { "amb.crowd", 0.1 } },
	bus = { { "amb.traffic.near", 0.24 }, { "amb.hum", 0.1 } },
	night_bus = { { "amb.traffic.near", 0.18 }, { "amb.city.night", 0.18 } },
	night = { { "amb.city.night", 0.28 }, { "amb.crickets", 0.16 } },
	gate = { { "amb.eerie", 0.24 }, { "amb.wind", 0.2 } },
	gate_street = { { "amb.eerie", 0.22 }, { "amb.traffic.far", 0.16 } },
	gate_site = "gate", hunter_site = "gate_street",
	gate_cave = { { "amb.cave", 0.34 }, { "amb.drips", 0.26 } },
	red_gate = { { "amb.wind.cold", 0.34 }, { "amb.evil", 0.2 } },
	carnival = { { "amb.crowd", 0.2 }, { "amb.eerie", 0.2 }, { "amb.city.night", 0.14 } },
	carnival_tent = "carnival", carnival_lot = "carnival", carnival_gate = "carnival", carnival_bus = "night_bus",
	carnival_maze = { { "amb.eerie", 0.28 }, { "amb.wind", 0.14 } },
	mask_shop = { { "amb.eerie", 0.16 }, { "amb.hum", 0.08 } },
	-- (the Shattered Sky: client/UI/SkyScenes)
	skyc_quay = { { "amb.wind", 0.3 }, { "amb.birds", 0.16 } },
	skyc_whale = { { "amb.wind", 0.36 } },
	skyc_stones = "skyc_whale", skyc_herd = "skyc_whale", skyc_field = "skyc_quay",
	skyc_forge = { { "amb.fire", 0.24 }, { "amb.wind", 0.16 } },
	skyc_grove = { { "amb.birds", 0.24 }, { "amb.wind", 0.2 } },
	skyc_reef = { { "amb.water.lap", 0.28 }, { "amb.wind", 0.2 } },
	skyc_snow = { { "amb.wind.cold", 0.32 } },
	skyc_office = "office",
	skyc_court = { { "amb.machine", 0.24 }, { "amb.wind", 0.2 } },
} :: { [string]: any }
local AFTER_DARK = { ["amb.city.day"] = "amb.city.night", ["amb.birds"] = "amb.crickets" }
local INDOORS = { home = true, apartment = true, office = true, hall = true, library = true, clinic = true, workshop = true, cafe = true, school = true, theater = true, training_hall = true, clock_shop = true }

function AmbientSfx.cardBeds(art: string?, words: string?): { any }
	local id = art or ""
	local set = AmbientSfx.CARD[id]
	if type(set) == "string" then
		id = set
		set = AmbientSfx.CARD[id]
	end
	if not set then
		return {}
	end
	local said = " " .. string.lower(words or "") .. " "
	local dark = string.find(said, "%f[%a]night%f[%A]") ~= nil or string.find(said, "midnight", 1, true) ~= nil
	local wet = string.find(said, "%f[%a]rain") ~= nil and not string.find(said, "rainbow", 1, true)
	local out, had = {}, {}
	for _, b in set do
		local name = dark and AFTER_DARK[b[1]] or b[1]
		if not had[name] then
			had[name] = true
			table.insert(out, { name, b[2] })
		end
	end
	if wet and id ~= "gate_cave" then
		table.insert(out, { "amb.rain", if INDOORS[id] then 0.14 else 0.3 })
	end
	return capped(out)
end

local cardUp: any = nil
function AmbientSfx.card(art: string?, words: string?): () -> ()
	local mine = { beds = AmbientSfx.cardBeds(art, words) }
	cardUp = mine
	return function()
		if cardUp == mine then
			cardUp = nil
		end
	end
end

-- ── footsteps ───────────────────────────────────────────────────────────────
-- steps a second at a speed (studs/s): an amble about 1.4, a walk (16) about 2.7, a sprint 4
function AmbientSfx.strideOf(speed: number): number
	local rate = math.clamp(speed / 6, 1.3, 4.2)
	return math.max(speed, 0.1) / rate
end

-- ── the loop ────────────────────────────────────────────────────────────────
local playing: { [string]: any } = {} -- bed name -> WorldSfx.bed handle
local duckLevel, duckUntil = 1, 0
function AmbientSfx.duck(level: number, seconds: number)
	duckLevel = math.clamp(level, 0, 1)
	duckUntil = os.clock() + math.max(0, seconds)
end

-- move the beds playing towards a list (start the missing, fade the gone, set the rest)
local function crossfade(W: any, list: { any }, mult: number)
	local want = {}
	for _, b in list do
		want[b[1]] = b[2] * mult
	end
	for name, h in playing do
		if want[name] == nil then
			pcall(h.stop, h, AmbientSfx.FADE)
			playing[name] = nil
		end
	end
	for name, vol in want do
		local h = playing[name]
		if h and h.isActive and h:isActive() then
			if math.abs((h.level or -1) - vol) > 0.02 then
				h.level = vol
				pcall(h.setVolume, h, vol, AmbientSfx.FADE * 0.6)
			end
		else
			local okB, nh = pcall(W.bed, name, { volume = vol, fadeIn = AmbientSfx.FADE })
			if okB and nh then
				nh.level = vol
				playing[name] = nh
				AmbientSfx.stats.beds += 1
			end
		end
	end
end
AmbientSfx._crossfade = crossfade -- (tests)
function AmbientSfx.playing(): { string }
	local out = {}
	for name in playing do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end

local started = false
function AmbientSfx.start(isWalking: (() -> boolean)?)
	if started then
		return
	end
	started = true
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Workspace = game:GetService("Workspace")
	local W = require(script.Parent:WaitForChild("WorldSfx") :: any)
	local CityHud: any = nil
	pcall(function()
		CityHud = require(script.Parent:WaitForChild("CityHud", 5) :: any)
	end)
	local walkingNow = isWalking or function()
		return true
	end
	local player = Players.LocalPlayer
	local districts: { any }? = nil
	local boxes = setmetatable({}, { __mode = "k" }) :: any
	local lastWeather, rainStopped = nil, -math.huge
	local nextSweet = os.clock() + 8
	local lastSweet: string? = nil
	local acc = 0

	-- which dungeon model you're in (DungeonBuilder: "Dungeon_<theme>", Theme attribute)
	local function themeAt(pos: Vector3): string?
		local folder = Workspace:FindFirstChild("Dungeons")
		if not folder then
			return nil
		end
		local best, bestD = nil, math.huge
		for _, m in folder:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("Theme") then
				local box = boxes[m]
				if not box then
					local okBox, cf, size = pcall(m.GetBoundingBox, m)
					box = if okBox then { cf = cf, size = size } else { cf = m:GetPivot(), size = Vector3.one * 400 }
					boxes[m] = box
				end
				local rel = box.cf:PointToObjectSpace(pos)
				local h = box.size / 2 + Vector3.new(20, 40, 20)
				if math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y and math.abs(rel.Z) <= h.Z then
					local d = rel.Magnitude
					if d < bestD then
						best, bestD = m, d
					end
				end
			end
		end
		return best and tostring(best:GetAttribute("Theme")) or nil
	end

	local function update(dt: number)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local pos = root and root:IsA("BasePart") and root.Position or nil
		local list = {}
		local sweet: { string }? = nil
		local echo: string? = nil
		local inDungeon = ch ~= nil and ch:GetAttribute("Dungeon") ~= nil
		if not AmbientSfx.enabled then
			list = {}
		elseif cardUp and not inDungeon and not walkingNow() then
			list = cardUp.beds
		elseif pos == nil then
			list = {}
		elseif inDungeon then
			local theme = themeAt(pos)
			list, sweet = AmbientSfx.dungeonBeds(theme)
			echo = AmbientSfx.ECHO[AmbientSfx.setOf(theme)] or "Cave"
		elseif walkingNow() == true then
			echo = "NoReverb"
			local folder = ReplicatedStorage:FindFirstChild("BitLevelingCity")
			if folder then
				local extent = tonumber(folder:GetAttribute("Extent")) or 2600
				if pos.Y > -300 then
					if districts == nil and CityHud then
						local okD, ds = pcall(CityHud.read, folder)
						districts = if okD then ds else {}
					end
					local d = districts and CityHud and CityHud.districtAt(districts, pos)
					local weather = tostring(folder:GetAttribute("Weather") or "clear")
					if lastWeather == "rain" and weather ~= "rain" then
						rainStopped = os.clock()
					end
					lastWeather = weather
					local zone=d and d.id
					if zone=="Jeju" then
						local p=pos-d.center
						-- (the lava tube; the divers' cave; the high mountain)
						if p.X>-620 and p.X< -300 and p.Z> -100 and p.Z<230 and p.Y<62 or p.X>-690 and p.X< -560 and p.Z>510 and p.Z<610 and p.Y<20 then
							list={{"amb.cave",.94},{"amb.drips",.78},{"amb.wind",.2}}
							echo="Cave"
						elseif p.Y > 122 then
							list={{"amb.wind.cold",.68},{"amb.water.lap",.39},{"amb.wind",.29}}
						elseif p.Z<430 and math.abs(p.X)<900 then zone="park" end
					elseif zone=="Kettlehorn" then
						local p=pos-d.center
						-- (the crater; under the frozen wave; the bare mountain; the drowned town in the north; the burned middle)
						local crater=math.abs(p.X)<170 and math.abs(p.Z+170)<130
						if crater and p.Y>236 then
							list={{"amb.lava",.9},{"amb.fire",.42},{"amb.eerie",.34}}
							echo="Cave"
						elseif math.abs(p.X+420)<60 and p.Z>650 and p.Z<800 and p.Y<40 then
							list={{"amb.cave",.8},{"amb.drips",.7},{"amb.water.lap",.4}}
							echo="Cave"
						elseif p.Z<-660 and p.Z>-900 and math.abs(p.X)<160 then
							list={{"amb.underwater",.3},{"amb.drips",.7},{"amb.eerie",.4}}
						elseif p.Y>110 then
							list={{"amb.wind.cold",.56},{"amb.lava",.4},{"amb.wind",.26}}
						elseif p.Z<560 then
							list={{"amb.lava",.5},{"amb.wind",.44},{"amb.fire",.2}}
						end
					elseif zone=="Saltwind" then
						local p=pos-d.center
						-- (inside the hollow mountain; its bare flanks; the green between)
						local under=Vector3.new(p.X-90,0,p.Z+330).Magnitude<310 and p.Y<62 and p.Z<20
						if under then
							list={{"amb.cave",.94},{"amb.drips",.6},{"amb.wind",.16}}
							echo="Cave"
						elseif p.Y > 110 then
							list={{"amb.wind.cold",.6},{"amb.wind",.34}}
						elseif p.Z<330 then zone="park" end
					end
					if #list==0 and (d or (math.abs(pos.X)<extent/2+80 and math.abs(pos.Z)<extent/2+80)) then
						list = AmbientSfx.cityBeds(zone, tonumber(folder:GetAttribute("Clock")), folder:GetAttribute("Night") == true, weather, os.clock() - rainStopped < AmbientSfx.AFTER_RAIN)
					end
				end
			end
		end
		if echo then
			AmbientSfx.echo(echo)
		elseif echoNow then
			-- (a screen's own set is up: it says how it rings, UI/World3D; we say it again when you walk.
			-- Where nothing has said so since, the hall you left stops ringing)
			pcall(function()
				local sounds = game:GetService("SoundService")
				if (sounds.AmbientReverb :: any).Name == echoNow then
					sounds.AmbientReverb = Enum.ReverbType.NoReverb
				end
			end)
			echoNow = nil
		end
		local mult = if os.clock() < duckUntil then duckLevel else 1
		crossfade(W, list, mult)
		-- a dungeon's drifting one-shots, somewhere around you, never the same twice running
		if sweet and #sweet > 0 and pos and os.clock() >= nextSweet then
			local lo, hi = AmbientSfx.SWEETEN[1], AmbientSfx.SWEETEN[2]
			nextSweet = os.clock() + lo + math.random() * (hi - lo)
			local pickName = sweet[math.random(1, #sweet)]
			if pickName == lastSweet and #sweet > 1 then
				pickName = sweet[(table.find(sweet, pickName) :: number) % #sweet + 1]
			end
			lastSweet = pickName
			local a = math.random() * math.pi * 2
			local r = 18 + math.random() * 24
			local at = pos + Vector3.new(math.cos(a) * r, 2 + math.random() * 8, math.sin(a) * r)
			pcall(W.play, pickName, at, { volume = 0.35 + math.random() * 0.25, pitch = 0.88 + math.random() * 0.2, prio = 1, bus = "amb", far = 120 })
			AmbientSfx.stats.sweet += 1
		end
	end

	-- ── the steps ──
	local walkers = setmetatable({}, { __mode = "k" }) :: any
	local peers: { Model } = {}
	local peerAcc = 99
	local function quietDefault(root: BasePart)
		local run = root:FindFirstChild("Running")
		if run and run:IsA("Sound") and run.Volume > 0 then
			run.Volume = 0
		end
	end
	local AIR = Enum.Material.Air
	local function stepFor(ch: Model, dt: number, mine: boolean)
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local root = ch:FindFirstChild("HumanoidRootPart")
		if not hum or not root or not root:IsA("BasePart") or hum.Health <= 0 then
			return
		end
		local w = walkers[ch]
		if not w then
			w = { dist = 0, quiet = 0 }
			walkers[ch] = w
		end
		w.quiet -= dt
		if w.quiet <= 0 then
			w.quiet = 1
			pcall(quietDefault, root)
		end
		local floor = hum.FloorMaterial
		if floor == AIR then
			w.dist = 0
			return
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector2.new(v.X, v.Z).Magnitude
		local stride = AmbientSfx.strideOf(speed)
		-- (whoever rides isn't walking: a beast's feet are heard as each comes down, client/RideModels)
		if ch:GetAttribute("Riding") then
			w.dist = 0
			return
		end
		if speed < 1.5 then
			w.dist = stride * 0.6 -- (the first step of a start comes quickly)
			return
		end
		w.dist += speed * dt
		if w.dist >= stride then
			w.dist -= stride
			local scale = 1
			pcall(function()
				scale = ch:GetScale()
			end)
			local feet = root.Position - Vector3.new(0, root.Size.Y / 2 + hum.HipHeight, 0)
			pcall(W.step, floor, feet, { run = speed > 18, volume = if mine then 1 else 0.7, weight = scale, far = if mine then 70 else 50 })
			AmbientSfx.stats.steps += 1
		end
	end

	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.5 then
			pcall(update, acc)
			acc = 0
		end
		if not AmbientSfx.enabled then
			return
		end
		local me = player.Character
		if me then
			pcall(stepFor, me, dt, true)
		end
		peerAcc += dt
		if peerAcc >= 0.5 then
			peerAcc = 0
			table.clear(peers)
			local myRoot = me and me:FindFirstChild("HumanoidRootPart")
			if myRoot and myRoot:IsA("BasePart") then
				local near = {}
				for _, p in Players:GetPlayers() do
					local c = p ~= player and p.Character
					local r = c and c:FindFirstChild("HumanoidRootPart")
					if r and r:IsA("BasePart") then
						local d = (r.Position - myRoot.Position).Magnitude
						if d < AmbientSfx.STEP_RANGE then
							table.insert(near, { c, d })
						end
					end
				end
				table.sort(near, function(a, b)
					return a[2] < b[2]
				end)
				for i = 1, math.min(#near, AmbientSfx.STEP_PEERS) do
					table.insert(peers, near[i][1])
				end
			end
		end
		for _, c in peers do
			if c.Parent then
				pcall(stepFor, c, dt, false)
			end
		end
	end)
end

return AmbientSfx
