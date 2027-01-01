--[[
	WHAT A CUTSCENE SOUNDS LIKE (BitLeveling, client). client/Cinematics tells this module what is on the
	screen; it never decides anything about the picture. Everything goes through client/WorldSfx.

		SceneSfx.open(plan, data)      a scene starts          SceneSfx.close(skipped)   it is over
		SceneSfx.step(t, dt, cf, sh)   a frame of it: its second, the lens, the shot
		SceneSfx.heard(name?, at?, v?) the scene played a sound of its own just now (and a film's goes under it)
		SceneSfx.drawn(what, at, o)    an effect was drawn: it gets its sound, unless something was heard
		                               within NEAR of it. o: { size?, delay?, element? }
		SceneSfx.fx(what, ...)         the same, with what the drawing itself was given
		SceneSfx.named(spec)           the name comes up
		SceneSfx.rise(seconds, o)      a rise that ENDS in so many seconds. o: { sound?, at?, volume?, pitch? }
		SceneSfx.play(name, at, volume, pitch, delay?)    gone with the scene if it is skipped

	A scene is made of
	  the floor    one or two long quiet sounds of whoever or wherever it is about (FLOOR), from its first
	               frame to its last. It swells up to the name and lies low after it
	  the rise     a recording that builds up to its own last moment, entered so that this moment is the
	               name's (plan.hit); the world holds its breath just before it from A-rank on
	  the name     weight, then what it is of; every rank adds a layer, none is only louder
	  the lens     air, when it really flies
	  what is seen every ring, blow, bolt and broken floor has one (DRAWN), lower the bigger the thing
	The scene's own sounds go first: whatever a scene plays itself is never doubled.
	  the film     client/MovieSfx: brass, weight, falling rock and voices under all of it, by the scene's
	               mood (whose it is, what it is about); from C-rank on with brass
]]
local SceneSfx = {}

SceneSfx.NEAR = 0.12 -- (something heard this close to it: what is drawn has its sound)
SceneSfx.LEAD = 2 -- (seconds a rise takes at most)
SceneSfx.FAST = 46 -- (studs a second from which a lens is heard)
SceneSfx.AIR = 0.8 -- (seconds between two of those)
SceneSfx._now = os.clock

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
function SceneSfx.use(t: any)
	for k, v in t do
		mods[k] = v
	end
end

-- ══ what lies under it ══ { bed, level, pitch }: two at most
-- by whose scene it is (WorldSfx.monsterFamily)
local FLOOR: { [string]: any } = {
	goblinoid = { { "amb.cave", 1, 1 }, { "amb.drips", 0.8, 1 } },
	orc = { { "amb.cave", 1, 0.85 }, { "amb.fire", 0.6, 0.8 } },
	elf = { { "amb.choir", 1, 0.9 }, { "amb.wind", 0.8, 1 } },
	dwarf = { { "amb.machine", 0.7, 0.8 }, { "amb.fire", 0.8, 0.85 } },
	giant = { { "amb.cave", 1.2, 0.7 }, { "amb.wind.cold", 0.7, 0.85 } },
	beast = { { "amb.wind.cold", 1, 0.95 }, { "amb.cave", 0.8, 0.9 } },
	insect = { { "amb.swamp", 0.9, 0.9 }, { "amb.eerie", 0.8, 1.1 } },
	spider = { { "amb.eerie", 1, 1.05 }, { "amb.drips", 0.8, 0.85 } },
	reptile = { { "amb.swamp", 0.8, 0.85 }, { "amb.cave", 1, 0.85 } },
	undead = { { "amb.eerie", 1.1, 0.85 }, { "amb.choir", 0.8, 0.75 } },
	demon = { { "amb.evil", 1.1, 0.85 }, { "amb.fire", 0.7, 0.75 } },
	golem = { { "amb.cave", 1.2, 0.75 }, { "amb.hum", 0.7, 0.7 } },
	elemental = { { "amb.thunder", 0.8, 0.9 }, { "amb.wind.cold", 0.8, 1.05 } },
	slime = { { "amb.swamp", 1, 1.05 }, { "amb.drips", 0.9, 1 } },
	flier = { { "amb.wind", 1.2, 0.85 }, { "amb.wind.cold", 0.8, 1.05 } },
	dragon = { { "amb.lava", 0.9, 0.8 }, { "amb.evil", 0.8, 0.75 } },
	plant = { { "amb.forest", 0.8, 0.75 }, { "amb.eerie", 0.8, 0.9 } },
	aquatic = { { "amb.underwater", 1, 0.9 }, { "amb.water.lap", 0.7, 0.8 } },
	default = { { "amb.cave", 1, 0.85 }, { "amb.eerie", 0.8, 0.9 } },
}
-- or by where it is
local PLACE: { [string]: any } = {
	-- (black water, no walls, a dead ring)
	you = { { "amb.space", 1.1, 0.85 }, { "amb.water.lap", 0.7, 0.75 } },
	gate = { { "amb.space", 1, 0.9 }, { "amb.wind.cold", 0.6, 0.9 } },
	red = { { "amb.evil", 1.1, 0.85 }, { "amb.wind.cold", 0.8, 0.85 } },
	lost = { { "amb.eerie", 1, 0.8 }, { "amb.wind.cold", 0.8, 0.85 } },
	won = { { "amb.wind", 0.9, 0.9 }, { "amb.choir", 0.6, 1.05 } },
	city = { { "amb.thunder", 0.8, 0.85 }, { "amb.wind.cold", 0.9, 0.9 } },
	seal = { { "amb.eerie", 1.1, 0.8 }, { "amb.hum", 0.9, 0.65 } },
	crown = { { "amb.evil", 0.9, 0.75 }, { "amb.choir", 1.1, 0.85 } },
	duel = { { "amb.arena", 0.8, 0.95 } },
	-- (out on the water, in the sun and in the dark)
	sea = { { "amb.harbor.day", 0.9, 0.95 }, { "amb.wind", 0.8, 0.9 } },
	storm = { { "amb.thunder", 1, 0.85 }, { "amb.wind.cold", 1, 0.8 } },
	hill = { { "amb.wind", 1, 0.95 }, { "amb.forest", 0.7, 0.9 } },
	grey = { { "amb.eerie", 1, 0.9 }, { "amb.wind.cold", 0.9, 0.9 } },
	lava = { { "amb.lava", 1.1, 0.85 }, { "amb.fire", 0.8, 0.75 } },
	measure = { { "amb.hum", 1.1, 0.6 }, { "amb.gears", 0.5, 0.75 } },
}
-- the island films, each by its own place
local FILM: { [string]: string } = {
	crossing = "sea", home = "sea", away = "sea", tide = "storm", wings = "storm", grey = "grey", stair = "hill",
	drum = "lava", eruption = "lava", wakes = "lava", rises = "lava", climbs = "lava", sleeps = "lava",
}
-- and whoever brings a place along: the start of a monster's id
local COMES_WITH: { [string]: string } = { kk = "lava", measure = "measure" }
local KIND: { [string]: string } = {
	rankUp = "you", classUp = "you", crowning = "you", gateEnter = "gate", gateOpen = "city", gateFailed = "lost", gateCleared = "won",
	doorCloses = "seal", crownRise = "crown", worldBoss = "city", duel = "duel", monarchDuel = "crown", measureCentre = "measure", measureClerk = "measure",
	measureRoof = "crown", measureStep = "measure",
}
SceneSfx.FLOOR, SceneSfx.PLACE, SceneSfx.KIND = FLOOR, PLACE, KIND

-- ══ what is seen ══ { sound, level, pitch }; small: only when nothing at all has been heard for a while
local DRAWN: { [string]: any } = {
	ring = { "cine.whomp", 0.55, 0.9 }, groundRing = { "cine.whomp", 0.5, 0.9 }, shockwall = { "ab.boom", 0.65, 0.85 }, roomClear = { "gate.whomp", 0.6, 0.9 },
	blow = { "ab.hit.heavy", 0.75, 0.85, after = { "fire.sizzle", 0.4, 0.8, 0.16 } }, impactFrame = { "ab.bassdrop", 0.55, 1 }, flash = { "cine.whomp", 0.4, 1.15 },
	ground = { "earth.crack", 0.6, 0.85 }, cracks = { "earth.crack", 0.55, 0.9 }, spikes = { "earth.burst", 0.6, 0.9 }, pins = { "earth.burst", 0.5, 1.05 },
	plates = { "earth.scrape", 0.5, 0.9 }, split = { "earth.crack", 0.75, 0.75 }, debris = { "ab.debris", 0.45, 0.9 },
	cut = { "blade.swish", 0.6, 0.85 }, smear = { "heavy.whoosh", 0.5, 0.95 }, stroke = { "blade.swish", 0.5, 1 }, tail = { "heavy.whoosh", 0.4, 1.1 },
	airBlade = { "ab.whoosh", 0.6, 0.9 }, line = { "ab.whoosh", 0.4, 1.1 }, clones = { "void.whisper", 0.6, 1 },
	beam = { "ab.release.heavy", 0.65, 0.95 }, bolt = { "volt.crack", 0.6, 1 }, core = { "ab.charge", 0.5, 0.9 }, gather = { "ab.charge", 0.5, 1 },
	seal = { "ab.shield", 0.5, 0.85 }, shafts = { "holy.swell", 0.4, 0.9 }, skyRain = { "ab.launch", 0.55, 0.9 },
	cool = { "fire.sizzle", 0.45, 0.9 }, embers = { "fire.sizzle", 0.35, 1, small = true }, fog = { "wind.suck", 0.35, 0.8, small = true },
	smoke = { "ab.whoosh", 0.3, 0.75, small = true }, dust = { "ab.debris", 0.28, 1.05, small = true }, petals = { "plant.rustle", 0.45, 1, small = true },
	sparks = { "ab.release", 0.4, 1.1, small = true }, motes = { "cine.shimmer", 0.25, 1.1, small = true },
}
SceneSfx.DRAWN = DRAWN
SceneSfx.SMALL = 0.16 -- (what counts as a while)

local live: any = nil -- the scene that is on

local function clear(h: any, fade: number)
	pcall(function()
		h:stop(fade)
	end)
end

local function alive(me: any): () -> boolean
	return function()
		return live == me
	end
end
function SceneSfx.heard(name: string?, at: any?, volume: number?)
	local me = live
	if me then
		me.last = SceneSfx._now()
		local F = name and mod("MovieSfx")
		if F then
			pcall(F.with, name, at, (volume or 1) * me.film, alive(me))
		end
	end
end
function SceneSfx.play(name: string, at: any, volume: number?, pitch: number?, delay: number?)
	local me = live
	local function now()
		local W = mod("WorldSfx")
		if W and live == me then
			SceneSfx.heard()
			pcall(W.play, name, at, { volume = volume, pitch = pitch, prio = 3 })
		end
	end
	if delay and delay > 0.01 then
		task.delay(delay, now)
	else
		now()
	end
end

-- ══ the rise ══
function SceneSfx.rise(seconds: number, o: any?)
	local W, me = mod("WorldSfx"), live
	if not W or not me or seconds <= 0.15 then
		return
	end
	o = o or {}
	local ok, h = pcall(W.loop, (o :: any).sound or "cine.whiteout", (o :: any).at, { volume = (o :: any).volume or 0.6, pitch = (o :: any).pitch or 1, prio = 3 })
	if not ok or not h then
		return
	end
	table.insert(me.held, h)
	SceneSfx.heard()
	local s, from = h.sound, SceneSfx._now()
	local function enter(): boolean
		local long = 0
		pcall(function()
			long = s.TimeLength
		end)
		if long <= 0 then
			return false
		end
		pcall(function()
			local left = seconds - (SceneSfx._now() - from)
			s.TimePosition = math.max(0, long - left * s.PlaybackSpeed - 0.06)
		end)
		return true
	end
	pcall(function()
		s.Looped = false
		if not enter() then
			s.Loaded:Once(enter)
		end
	end)
	task.delay(seconds, clear, h, 0.07)
end

-- ══ a scene ══
local function familyOf(d: any): string?
	local W = mod("WorldSfx")
	if not W or type(d.monster) ~= "string" then
		return nil
	end
	local ok, f = pcall(W.monsterFamily, d.monster)
	return if ok then f else nil
end
function SceneSfx.floorOf(kind: string, d: any): any
	if d.red and (kind == "gateEnter" or kind == "gateOpen") then
		return PLACE.red
	end
	local who = type(d.monster) == "string" and string.match(d.monster, "^([a-z]+)_") or nil
	local place = KIND[kind] or (kind == "islandFilm" and FILM[tostring(d.film)]) or (who and COMES_WITH[who])
	if place then
		return PLACE[place]
	end
	return FLOOR[familyOf(d) or "default"] or FLOOR.default
end
-- what lies under it from now on (what lay there before goes)
function SceneSfx.floor(list: any, seconds: number)
	local W, me = mod("WorldSfx"), live
	if not W or not me then
		return
	end
	local was = me.beds
	me.beds = {}
	for _, f in list do
		-- (one that stays only changes)
		local had = nil
		for i, b in was do
			if b[3] == f[1] then
				had = table.remove(was, i)
				break
			end
		end
		if had then
			had[2] = f[2]
			pcall(function()
				had[1]:setVolume(f[2] * me.level, seconds)
			end)
			table.insert(me.beds, had)
		else
			local ok, h = pcall(W.bed, f[1], { volume = f[2] * me.level, pitch = f[3], fadeIn = seconds })
			if ok and h then
				table.insert(me.beds, { h, f[2], f[1] })
			end
		end
	end
	for _, b in was do
		clear(b[1], seconds)
	end
end
function SceneSfx.open(plan: any, d: any)
	if live then
		SceneSfx.close(true)
	end
	local W = mod("WorldSfx")
	if not W then
		return
	end
	local kind = plan.kind
	local me = { plan = plan, data = d, kind = kind, beds = {}, held = {}, last = -9, from = SceneSfx._now(), aired = -9, level = 0.7, element = d.element } :: any
	live = me
	pcall(W.film, (tonumber(plan.length) or 12) + 0.5) -- (no chime, sparkle or beep until it is over)
	-- (what kind of film it is, and how big)
	local F = mod("MovieSfx")
	local rank = tonumber(d.rank) or 1
	me.rank, me.film, me.drum = rank, if rank <= 2 then 0.8 else 1, -9
	local list = d.floor or SceneSfx.floorOf(kind, d)
	if F then
		me.mood = F.moodOf(familyOf(d), kind, d)
		pcall(F.ready, { me.mood })
		local bed = (F.MOOD[me.mood] or {}).bed
		if bed and rank >= 3 then
			list = table.clone(list)
			table.insert(list, { bed, 0.9, 1 })
		end
		if rank >= 3 and me.mood ~= "calm" then
			F.play("film.boom.far", { volume = 0.6, pitch = 0.95, delay = 0.02, alive = alive(me) })
		end
	end
	SceneSfx.floor(list, 0.35)
	-- (the place's own sounds step back for it)
	local A = mod("AmbientSfx")
	if A then
		pcall(A.duck, 0.45, plan.length)
	end
end
local function lay(me: any, level: number, seconds: number)
	if me.level ~= level then
		me.level = level
		for _, b in me.beds do
			pcall(function()
				b[1]:setVolume(b[2] * level, seconds)
			end)
		end
	end
end
function SceneSfx.step(t: number, dt: number, cf: any, sh: any?)
	local me = live
	if not me then
		return
	end
	local plan = me.plan
	-- the rise into the name
	local hit = plan.hit and plan.hit * (plan.scaled or 1)
	if hit and not me.rose then
		local left = hit - t
		if left <= SceneSfx.LEAD then
			me.rose = true
			if left > 0.3 then
				local r = plan.rise or {}
				local F, rank = mod("MovieSfx"), me.rank
				local up = F and me.mood and F.MOOD[me.mood].rise
				SceneSfx.rise(left, if up and not r.sound then { at = r.at, volume = 0.42, pitch = r.pitch } else r)
				if up then
					SceneSfx.rise(left, { sound = up, volume = if rank <= 2 then 0.6 else 0.9 })
				end
				lay(me, 1.15, left)
				local W = mod("WorldSfx")
				-- (the music lets go a moment before it, and is back on it)
				task.delay(math.max(0, left - 0.3), function()
					local M = mod("Music")
					if live == me and M then
						pcall(M.duck, if rank >= 5 then 0.65 else 0.45, 0.8)
					end
				end)
				local hush = if rank >= 5 then 0.16 elseif rank >= 3 then 0.1 else 0
				if hush > 0 and W then
					task.delay(left - hush, function()
						if live == me then
							pcall(W.breath, hush)
						end
					end)
				end
			end
		end
	elseif hit and not me.after and t > hit + 0.05 then
		me.after = true
		lay(me, 0.6, 0.5)
		-- (a scene without a name over it has its blow all the same)
		local F = mod("MovieSfx")
		if F and me.mood and not me.blown then
			me.blown = true
			pcall(F.blow, me.mood, me.rank, { volume = 0.8, alive = alive(me), kind = me.kind })
		end
	end
	-- the lens
	local was = me.lens
	me.lens = cf
	if was and dt > 0 and SceneSfx._now() - me.aired > SceneSfx.AIR then
		local far = (cf.Position - was.Position).Magnitude
		local turned = math.deg(math.acos(math.clamp(cf.LookVector:Dot(was.LookVector), -1, 1)))
		-- (a cut is no flight: it is somewhere else at once)
		if me.shot == sh and far < 14 then
			local fast = math.max(far / dt / SceneSfx.FAST, turned / dt / 170)
			if fast > 1 then
				me.aired = SceneSfx._now()
				SceneSfx.play("heavy.whoosh", nil, math.clamp(0.22 + 0.1 * fast, 0.25, 0.5), 0.7)
			end
		elseif sh and sh.blur and me.shot ~= sh then
			me.aired = SceneSfx._now()
			SceneSfx.play("ab.whoosh.big", nil, 0.45, 0.9)
		end
	end
	-- (a cut: a drum far down, as trailers have it; not in a scene that sings)
	if sh and me.shot and me.shot ~= sh and me.rank >= 4 and me.mood ~= "holy" and me.mood ~= "calm" and not me.after and SceneSfx._now() - me.drum > 0.9 then
		local F = mod("MovieSfx")
		if F then
			me.drum = SceneSfx._now()
			F.play("film.drum", { volume = 0.6, pitch = 0.95, alive = alive(me) })
		end
	end
	me.shot = sh
	-- (going: the floor goes with the picture)
	if plan.length - t < 0.45 and not me.going then
		me.going = true
		lay(me, 0.25, 0.4)
	end
end
-- (tail: so many seconds what lies under it takes to go, for a scene after which it is quiet)
function SceneSfx.close(skipped: boolean?, tail: number?)
	local me = live
	live = nil
	if not me then
		return
	end
	local W = mod("WorldSfx")
	if W then
		pcall(W.film)
	end
	for _, b in me.beds do
		clear(b[1], if skipped then 0.15 else tail or 0.6)
	end
	if skipped then
		for _, h in me.held do
			clear(h, 0.1)
		end
	end
end
function SceneSfx.on(): any
	return live
end

-- ══ what is seen ══
function SceneSfx.drawn(what: string, at: any, o: any?)
	local row, me = DRAWN[what], live
	if not row or not me then
		return
	end
	o = o or {}
	local wait = math.max(0, tonumber((o :: any).delay) or 0)
	-- (what it leaves glowing on the floor)
	if row.after then
		task.delay(wait + row.after[4], function()
			if live == me and SceneSfx._now() - me.last >= SceneSfx.NEAR then
				SceneSfx.play(row.after[1], at, row.after[2], row.after[3])
			end
		end)
	end
	-- (a frame later: a scene that plays its own right after it goes first)
	task.delay(wait + 0.03, function()
		if live ~= me then
			return
		end
		local F = mod("MovieSfx")
		if F then
			pcall(F.seen, what, tonumber((o :: any).size) or 8, at, alive(me))
		end
		local quiet = SceneSfx._now() - me.last
		if quiet < (if row.small then SceneSfx.SMALL else SceneSfx.NEAR) then
			return
		end
		local size = tonumber((o :: any).size) or 8
		SceneSfx.play(row[1], at, row[2] * math.clamp(0.8 + size / 40, 0.85, 1.25), row[3] * math.clamp(1.1 - size / 90, 0.78, 1.08))
	end)
end

-- (as it was drawn: its place is the first Vector3 or CFrame it was given, its delay and reach are in its options)
function SceneSfx.fx(what: string, ...: any)
	if not live or not DRAWN[what] then
		return
	end
	local at, size, wait = nil, nil, nil
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		local kind = typeof(v)
		if not at and kind == "Vector3" then
			at = v
		elseif not at and kind == "CFrame" then
			at = v.Position
		elseif not size and kind == "number" then
			size = v
		elseif kind == "table" then
			size, wait = tonumber(v.R) or size, tonumber(v.t0) or wait
		end
	end
	SceneSfx.drawn(what, at, { size = size, delay = wait })
end

-- ══ the name ══
function SceneSfx.named(spec: any)
	local me = live
	if not me then
		return
	end
	if spec.style ~= "slam" and spec.style ~= "badge" then
		-- (a banner's or a quiet name: low and soft, and only where the scene says nothing itself)
		local soft = spec.style ~= "banner"
		task.delay(0.05, function()
			if live == me and SceneSfx._now() - me.last > SceneSfx.SMALL then
				SceneSfx.play("film.holy.toll", nil, if soft then 0.4 else 0.55, 1)
				SceneSfx.play("film.boom.far", nil, if soft then 0.5 else 0.8, 0.95)
			end
		end)
		return
	end
	local rank = math.clamp(math.floor(tonumber(spec.rank) or tonumber(me.data.rank) or 1), 1, 7)
	SceneSfx.play("cine.boom", nil, 0.5 + rank * 0.04, 1.12 - rank * 0.05)
	local F = mod("MovieSfx")
	if F and me.mood and not me.blown then
		me.blown = true
		pcall(F.blow, me.mood, rank, { alive = alive(me), kind = me.kind })
	end
	if spec.style == "badge" then
		SceneSfx.play("ab.whoosh", nil, 0.5, 0.85, 0.16) -- (it comes in from far too big; the stamp is its own)
	end
	if rank >= 3 then
		SceneSfx.play("ab.bassdrop", nil, 0.5, 1.05 - rank * 0.03, 0.03)
	end
	if rank >= 5 then
		SceneSfx.play("cine.gong", nil, 0.7, if rank >= 6 then 0.8 else 0.95, 0.06)
	end
	if rank >= 6 then
		SceneSfx.play("ab.ult.stinger", nil, 0.4, 0.8, 0.1)
	end
end

return SceneSfx
