--[[
	A SCENE LIKE A FILM (BitLeveling, client). What client/FilmBank holds, put where it belongs: brass for who
	arrives, falling rock where rock falls, voices where something is holy, and quiet just before all of it.
	client/SceneSfx asks it for every cutscene; scenes with a clock of their own (Gates, invasions, modes,
	THE SYSTEM, films) ask it themselves. Nothing here decides what is seen.

		MovieSfx.play(name, o?)              a film sound or cue, everywhere at once. o: { at?, volume?, pitch?, delay?, side?, alive? }
		MovieSfx.blow(mood, rank, o?)        the blow of a mood, as big as the rank (1-7) allows (o.kind: the scene's)
		MovieSfx.breath(seconds)             nothing at all, for so long
		MovieSfx.rocks(n, seconds, o?)       n blocks come down round you, left and right, over so many seconds
		MovieSfx.with(name, at?, volume?, alive?, placed?)   a scene played an ordinary sound: what a film would
		                                     lay under it (everywhere, or `placed`: where it happens)
		MovieSfx.seen(what, size, at?)       something was drawn: the same, by what it is
		MovieSfx.moodOf(family, kind, d?)    dark, hot, stone, steel, holy, calm or wild
		MovieSfx.rise(name, seconds, volume?)   a recording that ends exactly then
		MovieSfx.moment(name, at?, seconds?)    a great moment of THE SYSTEM's fight, by the server's name for it
		MovieSfx.mode(part, tier, rise?)        your own mode, from SSS+ on: "ready", "burst", "finish"
		MovieSfx.ready(moods?)               load what the next scene needs
	o.alive: a function; a delayed sound isn't played any more once it says false (the scene was skipped).
]]
local MovieSfx = {}

MovieSfx._now = os.clock
MovieSfx.SIDE = 26 -- (studs left and right of the lens where a block comes down)
MovieSfx.AGAIN = 0.8 -- (seconds before the same companion is heard again)
MovieSfx.BETWEEN = 0.07 -- (and between any two: a blow, then what it does, never one grey noise)

local mods: { [string]: any } = {}
local function mod(name: string): any
	if mods[name] == nil then
		mods[name] = false
		pcall(function()
			mods[name] = require((script.Parent :: any):FindFirstChild(name) :: any)
		end)
	end
	return mods[name] or nil
end
function MovieSfx.use(t: any)
	for k, v in t do
		mods[k] = v
	end
end
local rng = Random.new()

-- ══ what kind of film it is ══
-- hit, small: its blow with and without brass; rise: what leads up to it; bed: what lies under it;
-- tail: what is still coming down after it
local MOOD: { [string]: any } = {
	wild = { hit = "film.big", small = "film.small", rise = "film.stop", bed = "film.bed.dread" },
	dark = { hit = "film.big.dark", small = "film.small.dark", rise = "film.stop.grit", bed = "film.bed.dark", tail = { "film.holy.wail", 0.6, 0.9, 1.1 } },
	hot = { hit = "film.big.hot", small = "film.small.hot", rise = "film.stop", bed = "film.bed.quake", tail = { "film.rock.big", 0.7, 0.9, 1 } },
	stone = { hit = "film.big.stone", small = "film.small.stone", rise = "film.stop", bed = "film.bed.quake", tail = { "film.rock.big", 0.8, 0.95, 0.7 } },
	steel = { hit = "film.big.steel", small = "film.small.steel", rise = "film.stop.metal", bed = "film.bed.machine", tail = { "film.groan", 0.7, 0.9, 1 } },
	-- (sun on the water: no brass, no dread)
	calm = { hit = "film.small.holy", small = "film.small.holy", rise = "film.stop.holy" },
	holy = { hit = "film.big.holy", small = "film.small.holy", rise = "film.stop.holy", bed = "film.bed.choir", tail = { "film.holy.chorus", 0.8, 1, 0.3 } },
}
MovieSfx.MOOD = MOOD
local OF_FAMILY: { [string]: string } = {
	goblinoid = "wild", orc = "wild", beast = "wild", reptile = "wild", flier = "wild", slime = "wild", elemental = "wild",
	elf = "holy", dwarf = "steel", giant = "stone", golem = "stone", dragon = "hot", demon = "hot",
	undead = "dark", insect = "dark", spider = "dark", plant = "dark", aquatic = "dark",
}
local OF_KIND: { [string]: string } = {
	rankUp = "holy", classUp = "holy", crowning = "holy", gateCleared = "holy", gateEnter = "dark", gateFailed = "dark", gateOpen = "stone", doorCloses = "stone",
	worldBoss = "stone", crownRise = "dark", monarchDuel = "dark", duel = "steel", measureCentre = "steel", measureClerk = "steel", measureRoof = "holy", measureStep = "steel",
}
-- (who brings a mood along: the start of a monster's id)
local COMES_WITH: { [string]: string } = { kk = "hot", measure = "steel", sys = "holy" }
MovieSfx.OF_FAMILY, MovieSfx.OF_KIND = OF_FAMILY, OF_KIND
local OF_FILM: { [string]: string } = {
	crossing = "calm", home = "calm", away = "calm", sleeps = "calm", stair = "holy", grey = "dark", tide = "stone", wings = "wild",
	drum = "hot", eruption = "hot", wakes = "hot", rises = "hot", climbs = "hot",
}
-- (a few are about one thing, and that is what their blow is)
local BLOW_OF: { [string]: string } = { doorCloses = "film.door.shut", gateOpen = "film.sky", gateCleared = "film.light", crowning = "film.heaven" }

function MovieSfx.moodOf(family: string?, kind: string?, d: any?): string
	local who = d and type(d.monster) == "string" and string.match(d.monster, "^([a-z]+)_") or nil
	if kind == "islandFilm" and d and OF_FILM[tostring(d.film)] then
		return OF_FILM[tostring(d.film)]
	end
	return (kind and OF_KIND[kind]) or (who and COMES_WITH[who]) or (family and OF_FAMILY[family]) or "wild"
end

-- ══ quiet, then the blow ══ A cinema's recordings ring for ten seconds: all of them at once are one grey wall. Each
-- kind has one voice at a time; when the next of it speaks, what still rings of the last one sinks.
-- { the start of its names, seconds it is left alone, what is left of it then, how fast }
local KIND: { any } = {
	{ "film.braam", 0.5, 0, 0.35 }, { "film.horn", 0.5, 0, 0.35 }, { "film.hits", 0.5, 0, 0.35 },
	{ "film.boom", 0.35, 0.12, 0.4 }, { "film.slam", 0.35, 0.12, 0.4 }, { "film.hit", 0.3, 0.15, 0.4 }, { "film.sonic", 0.4, 0.1, 0.4 }, { "film.tear", 0.4, 0.1, 0.4 },
	{ "film.holy", 0.9, 0.15, 0.7 }, { "film.rock", 0.9, 0.3, 0.6 }, { "film.quake", 0.9, 0.2, 0.6 }, { "film.groan", 0.6, 0.1, 0.5 },
}
local BRASS = { ["film.braam"] = true, ["film.horn"] = true, ["film.hits"] = true }
local WEIGHT = { ["film.boom"] = true, ["film.slam"] = true, ["film.hit"] = true, ["film.sonic"] = true, ["film.tear"] = true }
local function kindOf(name: string): any
	for _, k in KIND do
		if string.sub(name, 1, #k[1]) == k[1] then
			return k
		end
	end
	return nil
end
MovieSfx.kindOf = kindOf
local function room(W: any, name: string)
	local k = W.yield and kindOf(name)
	if not k then
		return
	end
	pcall(W.yield, "film", function(other: string)
		local o = kindOf(other)
		return o ~= nil and (o == k or BRASS[k[1]] and BRASS[o[1]] or WEIGHT[k[1]] and WEIGHT[o[1]]) == true
	end, k[2], k[3], k[4])
	-- (a great one: everything older sinks under it, whatever it is)
	if BRASS[k[1]] then
		pcall(W.yield, "film", function()
			return true
		end, 0.5, 0.25, 0.25)
	end
end
-- a held breath: nothing at all, for so long
function MovieSfx.breath(seconds: number)
	local W = mod("WorldSfx")
	if W then
		pcall(W.breath, seconds)
	end
end

-- ══ one sound ══
local function lens(): CFrame?
	local cf = nil
	pcall(function()
		local cam = workspace.CurrentCamera
		cf = cam and cam.CFrame
	end)
	return cf
end
function MovieSfx.play(name: string, o: any?)
	o = o or {}
	local function go()
		local W = mod("WorldSfx")
		if not W or (o.alive and not o.alive()) then
			return
		end
		local at = o.at
		if o.side then
			-- (left or right of where you look from, a little ahead)
			local cf = lens()
			at = cf and (cf * CFrame.new(o.side * MovieSfx.SIDE, 4, -MovieSfx.SIDE * 0.6)).Position or nil
		end
		local cue = W.CUES and W.CUES[name]
		for _, l in cue or { { name } } do
			room(W, l[1])
		end
		pcall(W.play, name, at, { volume = o.volume or 1, pitch = o.pitch or 1, prio = 3, bus = "film", near = at and 50 or nil, far = at and 900 or nil })
	end
	local d = tonumber(o.delay) or 0
	if d > 0.01 then
		task.delay(d, go)
	else
		go()
	end
end
-- (everything else makes way for a big one)
local function makeWay(amount: number, seconds: number)
	local M, A = mod("Music"), mod("AmbientSfx")
	if M then
		pcall(M.duck, amount, seconds)
	end
	if A then
		pcall(A.duck, 0.4, seconds)
	end
end
MovieSfx.makeWay = makeWay

-- (when each was last laid under something)
local lastOf: { [string]: number }, lastAny = {}, -9
-- ══ the blow ══ rank 1-2: weight; 3-4: brass; 5: what comes down after it; 6-7: a whole orchestra
function MovieSfx.blow(mood: string, rank: number, o: any?)
	local m = MOOD[mood] or MOOD.wild
	o = o or {}
	rank = math.clamp(math.floor(rank), 1, 7)
	local v, p = (o.volume or 1), (o.pitch or 1)
	local own = o.kind and BLOW_OF[o.kind]
	MovieSfx.play(own or (if rank >= 3 then m.hit else m.small), { at = o.at, volume = v * (0.82 + rank * 0.03), pitch = p * (1.03 - rank * 0.012), delay = o.delay, alive = o.alive })
	-- (what is in it isn't laid under anything else just now)
	local W = mod("WorldSfx")
	local cue = W and W.CUES and W.CUES[own or (if rank >= 3 then m.hit else m.small)]
	for _, l in cue or {} do
		lastOf[l[1]] = MovieSfx._now() + (o.delay or 0)
	end
	if rank >= 5 and m.tail then
		MovieSfx.play(m.tail[1], { volume = v * m.tail[2], pitch = p * m.tail[3], delay = (o.delay or 0) + m.tail[4], alive = o.alive })
	end
	if rank >= 6 then
		MovieSfx.play("film.hits.end", { volume = v * 0.8, pitch = 1, delay = (o.delay or 0) + 0.02, alive = o.alive })
	end
	if rank >= 3 then
		task.delay(o.delay or 0, makeWay, if rank >= 5 then 0.6 else 0.4, 1.6)
	end
end

-- ══ rock comes down round you ══
function MovieSfx.rocks(n: number, seconds: number, o: any?)
	o = o or {}
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	for i = 1, n do
		side = -side
		local k = (i - 1 + rng:NextNumber() * 0.6) / math.max(n, 1)
		local big = i % 3 == 1
		MovieSfx.play(if big then "film.rock.crash" else "film.rock.hit", {
			side = side * (0.5 + rng:NextNumber() * 0.5), delay = (o.delay or 0) + k * seconds, alive = o.alive,
			volume = (o.volume or 1) * (if big then 1 else 0.8) * (0.85 + rng:NextNumber() * 0.25), pitch = (o.pitch or 1) * (0.86 + rng:NextNumber() * 0.2),
		})
	end
	MovieSfx.play("film.rock.shower", { volume = (o.volume or 1) * 0.7, delay = (o.delay or 0) + 0.15, alive = o.alive })
	if seconds > 4 then
		MovieSfx.play("film.rock.slide", { volume = (o.volume or 1) * 0.7, delay = (o.delay or 0) + seconds * 0.35, alive = o.alive })
	end
end

-- ══ what a film lays under an ordinary sound ══ { film sound, level, pitch, from this loud on }
local WITH: { [string]: any } = {
	["cine.boom"] = { "film.boom", 0.9, 1, 0.4 }, ["ab.boom"] = { "film.boom.deep", 0.8, 1, 0.5 }, ["cine.whomp"] = { "film.hit", 0.6, 0.95, 0.5 }, ["gate.whomp"] = { "film.boom.far", 0.7, 1, 0.5 },
	["ab.bassdrop"] = { "film.boom.deep", 0.9, 0.95, 0.4 }, ["ab.ult.stinger"] = { "film.braam", 0.8, 1, 0.3 }, ["cine.gong"] = { "film.holy.bell", 0.75, 1, 0.4 },
	["earth.quake"] = { "film.quake", 0.8, 1, 0.5 }, ["earth.rumble"] = { "film.rock.shower", 0.6, 1, 0.5 }, ["earth.crack"] = { "film.rock.crack", 0.8, 1, 0.45 },
	["earth.burst"] = { "film.rock.break", 0.8, 1, 0.45 }, ["earth.scrape"] = { "film.rock.drag", 0.8, 1, 0.5 }, ["earth.slam"] = { "film.landing", 0.7, 1, 0.5 }, ["ab.debris"] = { "film.rock.hit", 0.6, 1, 0.5 },
	["holy.swell"] = { "film.holy.chorus", 0.8, 1, 0.35 }, ["cine.shimmer"] = { "film.holy.glow", 0.5, 1, 0.55 }, ["bell.chime"] = { "film.holy.toll", 0.5, 1, 0.6 },
	["metal.clang"] = { "film.hit.ring", 0.6, 1, 0.6 }, ["boss.metal"] = { "film.hit.metal", 0.7, 1, 0.5 }, ["ab.launch"] = { "film.break", 0.6, 1, 0.6 }, ["volt.crack"] = { "film.sonic", 0.5, 1, 0.7 },
	["boss.crash"] = { "film.rock.crash", 0.9, 0.95, 0.4 }, ["boss.avalanche"] = { "film.rock.slide", 0.9, 1, 0.4 }, ["boss.debris"] = { "film.rock.big", 0.7, 1, 0.5 }, ["boss.boom"] = { "film.boom", 0.8, 0.95, 0.5 }, ["boss.quake"] = { "film.boom.deep", 0.9, 0.92, 0.5 },
	["ab.boom.big"] = { "film.slam", 0.8, 1, 0.45 }, ["ab.slam"] = { "film.small.stone", 0.7, 0.97, 0.5 }, ["ab.nova"] = { "film.break", 0.6, 1, 0.5 }, ["ab.crack"] = { "film.rock.crack", 0.6, 1, 0.5 }, ["cine.impact"] = { "film.slam", 0.8, 0.97, 0.3 },
	["fire.explode"] = { "film.small.hot", 0.8, 1, 0.5 }, ["void.boom"] = { "film.small.dark", 0.8, 0.95, 0.45 }, ["void.suck"] = { "film.suck", 0.7, 0.85, 0.45 }, ["wind.suck"] = { "film.suck", 0.6, 1, 0.5 }, ["ab.charge.big"] = { "film.suck", 0.6, 0.9, 0.5 },
	["holy.choir"] = { "film.holy.choir", 0.8, 1, 0.4 }, ["holy.rise"] = { "film.holy.chorus", 0.7, 1, 0.4 }, ["bell.hit"] = { "film.holy.bell", 0.8, 1, 0.45 }, ["bell.ring"] = { "film.holy.toll", 0.7, 1, 0.5 },
	["frost.cracks"] = { "film.rock.crack", 0.5, 1.15, 0.5 }, ["gate.down"] = { "film.boom.far", 0.8, 0.95, 0.3 }, ["wind.big"] = { "film.boom.far", 0.5, 1, 0.7 }, ["cine.whiteout"] = { "film.holy.burst", 0.5, 1, 0.7 },
	["gate.open"] = { "film.sky", 0.8, 1, 0.5 }, ["gate.break"] = { "film.big.stone", 0.8, 1, 0.4 }, ["gate.red"] = { "film.big.dark", 0.8, 1, 0.3 },
}
MovieSfx.WITH = WITH
local function companion(row: any, at: any, k: number, pitch: number, alive: any)
	local t = MovieSfx._now()
	if t - (lastOf[row[1]] or -9) < MovieSfx.AGAIN or t - lastAny < MovieSfx.BETWEEN then
		return
	end
	lastOf[row[1]], lastAny = t, t
	MovieSfx.play(row[1], { at = at, volume = row[2] * k, pitch = row[3] * pitch, alive = alive })
end
function MovieSfx.with(name: string, at: any?, volume: number?, alive: any?, placed: boolean?)
	local row = WITH[name]
	local v = volume or 1
	if row and v >= row[4] then
		-- (a cutscene's are everywhere; out in the open it stays where it happens: `placed`)
		companion(row, if placed then at else nil, math.clamp(0.55 + v * 0.45, 0.5, 1.05), 1, alive)
	end
end

-- ══ what is seen ══ { film sound, level, pitch, from this big on (studs) }
local SEEN: { [string]: any } = {
	shockwall = { "film.boom.deep", 0.9, 0.95, 8 }, groundRing = { "film.boom.deep", 0.6, 1, 16 }, ring = { "film.boom.far", 0.5, 1, 24 }, blow = { "film.hit", 0.8, 0.95, 8 }, impactFrame = { "film.boom", 0.8, 1, 0 },
	flash = { "film.break", 0.5, 1, 20 }, ground = { "film.rock.break", 0.8, 0.95, 8 }, cracks = { "film.crackrun", 0.7, 1, 12 }, split = { "film.crackrun", 1, 0.95, 0 }, spikes = { "film.rock.break", 0.8, 0.9, 6 },
	pins = { "film.rock.hit", 0.7, 1, 6 }, plates = { "film.rock.slab", 0.8, 0.95, 6 }, debris = { "film.rock.hit", 0.7, 0.95, 6 }, seal = { "film.holy.toll", 0.7, 0.9, 6 }, shafts = { "film.holy.chorus", 0.7, 1, 0 },
	skyRain = { "film.break", 0.6, 0.95, 0 }, beam = { "film.hit", 0.6, 0.9, 10 }, roomClear = { "film.boom.far", 0.7, 1, 0 },
}
MovieSfx.SEEN = SEEN
function MovieSfx.seen(what: string, size: number, at: any?, alive: any?)
	local row = SEEN[what]
	if row and size >= row[4] then
		companion(row, at, math.clamp(0.75 + size / 90, 0.75, 1.1), math.clamp(1.06 - size / 160, 0.86, 1.04), alive)
	end
end

-- a recording that builds up to its own last moment: entered so that this moment is `seconds` from now
function MovieSfx.rise(name: string, seconds: number, volume: number?)
	local W = mod("WorldSfx")
	if not W then
		return
	end
	local ok, h = pcall(W.loop, name, nil, { volume = volume or 1, prio = 3 })
	if not ok or not h then
		return
	end
	local s, from = h.sound, MovieSfx._now()
	local function enter(): boolean
		local long = 0
		pcall(function()
			long = s.TimeLength
		end)
		if long <= 0 then
			return false
		end
		pcall(function()
			s.TimePosition = math.max(0, long - (seconds - (MovieSfx._now() - from)) * s.PlaybackSpeed - 0.06)
		end)
		return true
	end
	pcall(function()
		s.Looped = false
		if not enter() then
			s.Loaded:Once(enter)
		end
	end)
	task.delay(seconds, function()
		pcall(h.stop, h, 0.07)
	end)
end

-- ══ the great moments of a fight ══ (THE SYSTEM's: server/HunterLive/Beneath says them by these names)
-- { film sound, level, pitch, seconds later (-n: n seconds before it is over) }
local MOMENT: { [string]: any } = {
	sysLoad = { { "film.quake", 0.8, 1, 0 }, { "film.stop", 0.8, 1, "rise" } },
	sysBreak = { { "film.rock.crash", 1, 0.95, 0 } },
	sysOpen = { { "film.hit.ring", 0.9, 0.95, 0 }, { "film.holy.glow", 0.8, 1, 0 } },
	sysFell = { { "film.big.stone", 0.9, 1, 0.1 }, { "film.rockfall", 1, 0.95, 0.35 }, { "film.holy.toll", 0.7, 0.85, 0.9 } },
	sysPlates = { { "film.hit.metal", 1, 0.95, 0 }, { "film.rock.big", 0.8, 1, 0.15 } },
	sysThere = { { "film.sonic", 0.6, 0.97, 0 } },
	sysCatch = { { "film.hit.ring", 1, 0.9, 0 }, { "film.slam", 0.8, 1, 0.02 } },
	sysPower = { { "film.small.dark", 1, 1, 0 } },
	sysLearned = { { "film.braam.dark", 0.8, 0.97, 0 } },
	sysLift = { { "film.rock.drag", 1, 0.95, 0 }, { "film.groan", 0.8, 0.85, 0.2 } },
	sysDown = { { "film.landing", 1, 0.95, 0 } },
	sysPlate = { { "film.stop.metal", 1, 1, "rise" } },
	sysPlateEnd = { { "film.big.stone", 1, 1, 0 }, { "film.rock.slide", 0.8, 1, 0.2 } },
	sysHush = { { "film.suck", 0.8, 0.8, 0 } },
	sysFracture = { { "film.crackrun", 1, 0.95, 0 }, { "film.rock.split", 0.8, 1, 0.3 } },
	sysCorrect = { { "film.holy.power", 0.9, 0.95, 0 } },
	sysCorrectEnd = { { "film.hit.ring", 1, 0.9, 0 }, { "film.braam", 0.8, 1, 0.02 } },
	sysFailure = { { "film.big.dark", 1, 1, 0 }, { "film.collapse", 1, 0.97, 0.1 }, { "film.holy.wail", 0.9, 0.95, 0.9 } },
	sysScatter = { { "film.break", 0.9, 1, 0 }, { "film.rock.big", 0.9, 1, 0.1 } },
	sysGather = { { "film.suck", 1, 0.85, 0 } },
	sysSphere = { { "film.horn", 1, 0.95, 0 }, { "film.holy.choir", 1, 0.97, 0.2 }, { "film.stop.holy", 1, 1, "rise" } },
	sysSphereEnd = { { "film.end", 1, 1, 0 }, { "film.slam", 1, 0.95, 0.02 }, { "film.rockfall", 1, 0.95, 0.4 } },
	sysLast = { { "film.big.holy", 1, 1, 0 }, { "film.hits.end", 1, 1, 0.02 }, { "film.crackrun", 1, 1, 0.1 } },
}
MovieSfx.MOMENT = MOMENT
MovieSfx.LEAD = 1.9 -- (how long before its end a rise is heard)
function MovieSfx.moment(name: string, at: any, seconds: number?)
	local list = MOMENT[name]
	if not list then
		return
	end
	local t = MovieSfx._now()
	if t - (lastOf[name] or -9) < 0.25 then
		return -- (two of them at once are one)
	end
	lastOf[name] = t
	local where = if typeof(at) == "Vector3" then at else nil
	for _, r in list do
		if r[4] == "rise" then
			if seconds and seconds > 0.6 then
				task.delay(math.max(0, seconds - MovieSfx.LEAD), MovieSfx.rise, r[1], math.min(seconds, MovieSfx.LEAD), r[2])
			end
		else
			lastOf[r[1]] = t + r[4]
			MovieSfx.play(r[1], { at = where, volume = r[2], pitch = r[3], delay = r[4] })
		end
	end
end

-- ══ a mode comes ══ (client/FormSfx; yours from SSS+ on, and the Arch Monarch)
local MODE: { [string]: string } = {
	light = "holy", ice = "holy", wind = "wild", stone = "stone",
}
function MovieSfx.mode(part: string, tier: number, rise: string?)
	local m = MOOD[if tier >= 4 then "holy" else MODE[rise or ""] or "wild"]
	if part == "ready" then
		MovieSfx.ready({ if tier >= 4 then "holy" else MODE[rise or ""] or "wild" })
	elseif part == "burst" then
		MovieSfx.play(if tier >= 4 then "film.heaven" else m.hit, { volume = if tier >= 4 then 1 else 0.85 })
		if tier >= 4 then
			MovieSfx.play("film.braam", { volume = 1 })
			MovieSfx.play("film.hits.end", { volume = 0.8, delay = 0.02 })
		end
	elseif part == "finish" then
		MovieSfx.play(if tier >= 4 then "film.end" else m.small, { volume = 0.95 })
		MovieSfx.play("film.rockfall", { volume = 0.8, delay = 0.25 })
	end
	if part ~= "ready" then
		makeWay(0.45, 1.4)
	end
end

-- ══ loaded before it is needed ══
function MovieSfx.ready(moods: any?)
	local W = mod("WorldSfx")
	if not W then
		return
	end
	local names, have = {}, {}
	local function add(n: string)
		if not have[n] then
			have[n] = true
			local cue = W.CUES and W.CUES[n]
			if cue then
				for _, l in cue do
					add(l[1])
				end
			else
				table.insert(names, n)
			end
		end
	end
	for _, mood in moods or { "wild" } do
		local m = MOOD[mood]
		if m then
			add(m.hit)
			add(m.small)
			add(m.rise)
			if m.tail then
				add(m.tail[1])
			end
		else
			add(mood) -- (a sound or a cue of its own)
		end
	end
	pcall(W.preload, names)
end

return MovieSfx
