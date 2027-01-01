--[[
	THE MUSIC, WALKED THROUGH (client/Music, client/MusicWatch, shared/Hunter/Score).
		lune run tests/music_check
	Fake sounds on a fake clock: a sound takes a while to load, plays on, ends, and is as loud as its
	fades make it. Nothing can be heard here: this checks which track is asked for when.
	  1. the table: every cue's tracks exist, every track is used, seconds and gains make sense
	  2. title, creator, a life at its ages, grief, death
	  3. the city: day, water, night, a window, quiet stretches, no track twice in a row
	  4. a Gate: its walk, the first awake enemy, two waves without a restart, the quiet after
	  5. the boss: the cut at its entrance, the last phase on the track's biggest part, the win, home
	  6. a loss, a boss you die to, leaving in the middle of a fight
	  7. special Gates, a trial, a duel, a Break, a world boss, a siege, an island, a street fight
	  8. dead ids, a slow phone, everything dead, the owner's own uploads
	  9. the slider, the off switch, dips and talk
	 10. a Gate is never silent: whole runs of it, a long walk, the hoard, down and back in, blows that
     fall ten a second, tracks that won't load
 11. at every moment of all that: one track (two only while one fades into the next), never too loud
]]

local process = require("@lune/process")
local Loader = require("./loader")

local failures = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail then "  (" .. tostring(detail) .. ")" else ""))
	if not ok then
		failures += 1
	end
end

-- ── the clock ──
local now = 100
local waiting = {}
local tweens = {}
local sounds = {}
local worst, worstAt, loudest, longest, both = 0, "", 0, 0, 0
local DT = 0.05
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		print("  FAIL  error: " .. tostring(err))
		failures += 1
	end
end
local task_ = {
	wait = function(t)
		table.insert(waiting, { at = now + (t or 0.03), co = coroutine.running() })
		coroutine.yield()
		return t
	end,
	delay = function(t, fn, ...)
		local args = table.pack(...)
		table.insert(waiting, { at = now + (t or 0), co = coroutine.create(function()
			fn(table.unpack(args, 1, args.n))
		end) })
	end,
	spawn = function(fn, ...)
		local co = coroutine.create(fn)
		resume(co, ...)
		return co
	end,
}
task_.defer = function(fn, ...)
	task_.delay(0, fn, ...)
end

-- ── sounds ──
local loadTime, dead = 0.6, {}
local refusedIds = {}
local lengths = {}
local store = {} -- id -> when it is all there
local soundMeta = {}
soundMeta.__index = function(self, k)
	local d = rawget(self, "_d")
	if k == "IsLoaded" then
		local at = store[d.SoundId]
		return at ~= nil and now >= at
	elseif k == "IsPlaying" then
		return d.on and self.TimePosition < self.TimeLength
	elseif k == "TimeLength" then
		return if self.IsLoaded then lengths[d.SoundId] or 100 else 0
	elseif k == "TimePosition" then
		return if d.on then math.min(d.pos + (now - d.since), lengths[d.SoundId] or 100) else d.pos
	elseif k == "Play" then
		return function()
			d.on, d.since, d.plays = true, now, (d.plays or 0) + 1
			d.startedAt = now
		end
	elseif k == "Stop" then
		return function()
			d.on = false
		end
	elseif k == "Destroy" then
		return function()
			d.on, d.gone = false, true
			local i = table.find(sounds, self)
			if i then
				table.remove(sounds, i)
			end
		end
	elseif k == "GetAttribute" then
		return function(_, name)
			return d.attrs and d.attrs[name]
		end
	end
	return d[k]
end
soundMeta.__newindex = function(self, k, v)
	local d = rawget(self, "_d")
	if k == "TimePosition" then
		d.pos, d.since = v, now
	else
		d[k] = v
		if k == "SoundId" and store[v] == nil and not dead[v] then
			store[v] = now + loadTime
		end
	end
end
local group = nil
local extra = {}
local function newInstance(class)
	if class == "Sound" then
		local s = setmetatable({ _d = { Volume = 0.5, pos = 0, on = false, since = now, ClassName = class } }, soundMeta)
		table.insert(sounds, s)
		return s
	end
	local g = { ClassName = class, Volume = 1 }
	if class == "SoundGroup" then
		group = g
	end
	return g
end
local TweenService = { Create = function(_, obj, info, goal)
	local tw = { obj = obj, t = info.t, goal = goal }
	function tw.Play()
		for i = #tweens, 1, -1 do
			if tweens[i].obj == obj then
				table.remove(tweens, i)
			end
		end
		tw.from, tw.at = obj.Volume, now
		table.insert(tweens, tw)
	end
	function tw.Cancel()
		local i = table.find(tweens, tw)
		if i then
			table.remove(tweens, i)
		end
	end
	return tw
end }

local where = "start"
local overlap = 0
local hole, deepest, holeAt = 0, 0, "" -- how long nothing could be heard, at the longest
local function run(seconds)
	local target = now + seconds
	while now < target - 1e-6 do
		now += DT
		for i = #tweens, 1, -1 do
			local tw = tweens[i]
			local k = math.clamp((now - tw.at) / tw.t, 0, 1)
			tw.obj.Volume = tw.from + (tw.goal.Volume - tw.from) * k
			if k >= 1 then
				table.remove(tweens, i)
			end
		end
		local due = {}
		for i = #waiting, 1, -1 do
			if waiting[i].at <= now then
				table.insert(due, table.remove(waiting, i))
			end
		end
		table.sort(due, function(a, b)
			return a.at < b.at
		end)
		for _, w in due do
			resume(w.co)
		end
		-- what can be heard at this very moment
		local n, sum = 0, 0
		for _, s in sounds do
			if s.IsPlaying and s.Volume > 0.012 then
				n += 1
				sum += s.Volume
			end
		end
		if n > worst then
			worst, worstAt = n, where
		end
		loudest = math.max(loudest, sum)
		hole = if sum * (if group then group.Volume else 1) < 0.03 then hole + DT else 0
		if hole > deepest then
			deepest, holeAt = hole, where
		end
		overlap = if n > 1 then overlap + DT else 0
		if overlap > longest then
			longest, both = overlap, where
		end
	end
end

-- ── the services ──
local root = { Position = Vector3 }
local V3 = require("@lune/roblox").Vector3
root = { Position = V3.new(0, 5, 0) }
local character: any = { PrimaryPart = root }
local lighting = { ClockTime = 12 }
local soundService = { FindFirstChild = function(_, name)
	return extra[name]
end }
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local ReplicatedStorage = { WaitForChild = function(_, name)
	return if name == "LifeSim" then shared else nil
end, FindFirstChild = function()
	return nil
end }
local me: any = { UserId = 7, Character = character }
local services: any = { SoundService = soundService, TweenService = TweenService, Lighting = lighting, Players = { LocalPlayer = me }, ReplicatedStorage = ReplicatedStorage, ContentProvider = { PreloadAsync = function(_, list, fn)
	for _, s in list do
		if refusedIds[s.SoundId] then
			task_.wait(0.4)
			fn(s.SoundId, "Failure")
		end
	end
end } }
Loader.globals.game = { GetService = function(_, n)
	return services[n]
end }
Loader.globals.Instance = { new = newInstance }
Loader.globals.TweenInfo = { new = function(t)
	return { t = t }
end }
Loader.globals.Enum = setmetatable({}, { __index = function()
	return setmetatable({}, { __index = function(_, k)
		return k
	end })
end })
Loader.globals.task = task_
Loader.globals.Vector3 = V3
Loader.globals.typeof = function(v)
	return if type(v) == "userdata" then "Vector3" else type(v)
end
Loader.globals.os = setmetatable({ clock = function()
	return now
end }, { __index = os })
local warned = {}
Loader.globals.warn = function(...)
	table.insert(warned, table.concat({ ... }, " "))
end
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Score = Loader.require(shared:FindFirstChild("Hunter"):FindFirstChild("Score"))
local Config = Loader.require(shared:FindFirstChild("Config"))
local musicNode = client:FindFirstChild("Music")
local Music = Loader.require(musicNode)
local Watch = Loader.require(client:FindFirstChild("MusicWatch"))
for _, t in Score.TRACKS do
	lengths["rbxassetid://" .. t.id] = t.len
end

-- ── helpers ──
local function key()
	return Music.state().key
end
local function inCue(name)
	local k = key()
	return k ~= nil and table.find(Score.CUES[name].tracks, k) ~= nil
end
local function pos()
	return Music.state().pos or -1
end
local place, window = "city", nil
Watch.placeOf = function()
	return place
end
Watch.windowUp = function()
	return window
end
local walking, dungeon = false, false
local monsters = {}
local function look()
	return { walking = walking, dungeon = dungeon, monsters = monsters }
end
local function monster(at, attrs)
	local m: any = { attrs = attrs or {}, hum = { Health = 10 }, Parent = {} }
	m.PrimaryPart = { Position = V3.new(at, 5, 0) }
	function m.GetAttribute(self, n)
		return self.attrs[n]
	end
	function m.FindFirstChildOfClass(self)
		return self.hum
	end
	monsters[m] = true
	return m
end
local function kill()
	for m in monsters do
		m.hum.Health = 0
	end
	monsters = {}
end
local serial = 0
local function gate(o)
	serial += 1
	local g = { id = serial, state = "enter", rank = 2, kind = "raid", theme = "ruin", room = { index = 1, count = 5, kind = "fight" }, boss = nil }
	for k, v in o or {} do
		g[k] = v
	end
	return g
end
local function done()
	return Music.state()
end

print("\n1. the table")
do
	local wrong, used, n = {}, {}, 0
	for name, c in Score.CUES do
		for _, k in c.tracks do
			used[k] = true
			if not Score.TRACKS[k] then
				table.insert(wrong, name .. "->" .. k)
			end
		end
		if c.back and not Score.CUES[c.back] or not ({ bed = 1, fight = 1, sting = 1 })[c.kind] or #c.tracks == 0 or type(c.say) ~= "string" or (c.kind == "bed" and not c.rest) then
			table.insert(wrong, name)
		end
	end
	local ids = {}
	for k, t in Score.TRACKS do
		n += 1
		if not used[k] then
			table.insert(wrong, k .. " is never played")
		end
		if ids[t.id] or t.from >= t.len - 20 and t.len > 60 or (t.rise and (t.rise <= t.from or t.rise >= t.len - 15)) or t.gain < 0.5 or t.gain > 1.3 or #t.why < 12 then
			table.insert(wrong, k)
		end
		ids[t.id] = true
	end
	check(#wrong == 0, string.format("%d tracks, every one used, every cue whole", n), table.concat(wrong, ", "))
	local odd = {}
	for p, m in Config.music.places do
		if not Score.cue(m) then
			table.insert(odd, p .. "->" .. tostring(m))
		end
	end
	for a, m in Score.ALIAS do
		if not Score.CUES[m] then
			table.insert(odd, a)
		end
	end
	check(#odd == 0, "every place of Config.music, and every older mood, is a cue", table.concat(odd, ", "))
	check(Config.music.moods.opening[1] == Score.TRACKS.avenger.id and Config.music.openingRise == Score.TRACKS.avenger.rise, "the loading screen's track is the score's opening")
	local themes, lost = 0, {}
	local Moods = shared:FindFirstChild("Hunter"):FindFirstChild("WorldMoods")
	local text = require("@lune/fs").readFile("src/shared/Hunter/WorldMoods.luau")
	local a = string.find(text, "local THEMES", 1, true)
	local b = string.find(text, "WorldMoods.THEMES = THEMES", 1, true)
	for theme in string.gmatch(string.sub(text, a, b), "\n\t([%l]+) = D%(") do
		themes += 1
		if not Score.FAMILY[theme] then
			table.insert(lost, theme)
		end
	end
	check(Moods and themes > 50 and #lost == 0, string.format("all %d themes of a Gate have a family", themes), table.concat(lost, ", "))
end

print("\n2. the life")
Music.start(Config.music)
extra.OpeningMusic = { Volume = 0.2, GetAttribute = function() end }
Music.setMood("title")
run(2)
check(key() == nil, "while the opening's own track plays, nothing else does")
extra.OpeningMusic = nil
run(3)
check(key() == "destiny", "the title: its first track", key())
Music.setMood("creator")
run(4)
check(inCue("creator"), "making a character changes it at once", key())
Music.setMood("childhood")
run(4)
check(inCue("childhood"), "a child", key())
local small = key()
Music.setMood("school")
run(30)
check(key() == small, "a birthday doesn't cut a track that has just begun")
run(90)
check(inCue("school") or done().resting, "after a while: school years", key())
Music.cut("life")
run(4)
check(inCue("life"), "everyday life", key())
Music.moment("fight", 60)
run(3)
check(inCue("fight") and pos() > 1, "a clash: a fight's track", key())
Music.endMoment()
run(2)
check(done().cue == "life", "and back to the life after it")
check(Music.grieving({ conditions = { { id = "grief" } } }) and not Music.grieving({}), "somebody died: the sad cue is asked for")
Music.cut("death")
run(5)
check(key() == "fallenEmpire", "a death: the piano first", key())
run(152 + 12)
check(key() == "walkingHome", "then the voice, looking back", key())

print("\n3. the city")
where = "city"
Music.setMood("life")
task_.spawn(function()
	Watch.run(look, function()
		return true
	end)
end)
walking = true
run(5)
check(inCue("cityDay"), "walking out by day", key())
do
	local quiet, last, twice, heard = 0, key(), 0, {}
	local was = key()
	for _ = 1, 60 * 40 do
		run(0.5)
		local k = key()
		if not k then
			quiet += 0.5
		elseif was == nil then
			if k == last then
				twice += 1
			end
			last = k
			heard[k] = true
		end
		was = k
	end
	local n = 0
	for _ in heard do
		n += 1
	end
	check(twice == 0 and n >= 3, string.format("twenty minutes: %d other tracks, none twice in a row", n), twice)
	check(quiet > 200 and quiet < 700, string.format("and %d seconds of only the city's own sound", quiet))
end
lighting.ClockTime = 21
run(100)
run(60)
check(done().cue == "cityNight", "night falls", done().cue)
window = "Forge"
run(5)
check(inCue("forge"), "the forge is opened", key())
window = nil
run(4)
check(done().cue == "cityNight", "and closed")
lighting.ClockTime = 12

local function theGate(o)
	where = "gate"
	dungeon = gate(o)
	run(4)
	return dungeon
end
print("\n4. a Gate")
local g = theGate({ theme = "ice" })
run(4)
check(key() == "eternalIce" or done().cue == "walkIce", "a Gate of ice", key())
run(3)
monster(40, { Asleep = true })
g.state = "fight"
run(3)
check(done().cue == "walkIce", "a sleeping enemy doesn't start a fight")
local snail = monster(12)
g.room.left = 0
run(3)
check(done().cue == "walkIce", "nor does a friendly creature in a room with no enemy left")
snail.hum.Health = 0
g.room.left = 5
monster(40)
g.room.waves, g.room.wave = 2, 1
run(1.2)
check(inCue("fight"), "the first one awake does, within a second", key())
local track = key()
check(pos() >= Score.TRACKS[track].from, "from the second its track is strong at", pos())
run(12)
local before = pos()
kill()
run(14)
g.room.wave = 2
check(key() == track, "between two waves it goes on")
monster(30)
run(5)
check(key() == track and pos() > before + 17, "the second wave finds the same track, never started again", pos())
kill()
g.room = { index = 1, count = 5 }
run(5)
check(key() == track, "the last one falls: it lingers")
run(9)
check(done().cue == "walkIce" and key() == "eternalIce", "then it eases out, and the walk comes in under it", key())
monster(30, { Elite = "swift" })
run(3)
check(inCue("elite"), "an elite has its own", key())
kill()
g.room = { index = 4, count = 5 }
run(25)
check(done().cue == "uneasy", "close to the boss it gets uneasy", done().cue)

print("\n5. the boss")
local ask = now
Watch.on({ fx = "cine", kind = "bossIntro" })
run(0.3)
check(key() == "monoliths", "loaded ahead: it cuts in within a third of a second", key())
g.room = { index = 5, count = 5, kind = "boss" }
g.state = "boss"
g.boss = { name = "X", hp = 100, maxHp = 100, phase = 1, phases = 3 }
run(1.2)
check(key() == "monoliths", "its entrance cuts to a boss's track (rank D)", key())
run(20)
local pBefore = pos()
g.boss.phase = 2
run(2)
check(key() == "monoliths" and pos() > pBefore, "a middle phase changes nothing")
g.boss.phase, g.boss.hp = 3, 20
run(1.6)
check(key() == "monoliths" and pos() >= 149, "its last phase jumps to the track's biggest part", pos())
run(10)
check(pos() < 149 + 14, "once")
-- a mode with a track of its own opens in the middle of it, and closes again
do
	local was, at = key(), pos()
	Music.prepare("archMode")
	run(2)
	Music.power("archMode")
	run(1.5)
	check(done().cue == "archMode" and (key() == "unlimited" or key() == "skybreaker"), "six wings: a track of their own, over the boss's", key())
	run(20)
	Music.power(nil)
	run(3)
	check(key() == was and math.abs(pos() - at) < 14, "and then the boss's own again, from where it was", string.format("%s at %.0f, was %s at %.0f", tostring(key()), pos(), was, at))
	Music.power("archMode", 5)
	run(12)
	check(done().cue == "bossLow", "never called off: it ends by itself")
	Music.surge()
	run(2)
	check(key() == was, "a crown's mode after the biggest part: the track simply goes on")
end
-- you die, and come back
me.Character = nil
run(8)
check(done().cue == "bossLow", "you die in the middle: the boss's music goes on")
me.Character = character
g.boss.hp = 0
g.state, g.boss = "cleared", nil
run(1.6)
check(inCue("win"), "it falls: a proper ending", key())
run(4)
check(inCue("win"), "that is heard out")
run(20)
check(done().cue == "walkIce" and key() ~= nil, "then the walk again, while you pick up what it left", key())
dungeon = false
run(20)
check(done().cue == "cityDay" and done().sting == nil, "home", done().cue)
run(1)
-- a film: its music climbs, and the biggest part lies on its biggest moment
do
	Music.prepare("worldBoss")
	run(2)
	Music.build("worldBoss", 5.5, 9)
	run(5.5)
	local rise = Score.TRACKS[key()] and Score.TRACKS[key()].rise
	check(done().cue == "worldBoss" and rise and math.abs(pos() - rise) < 0.6, "a film's biggest moment and the track's fall together", string.format("%s at %.1f, its biggest part at %s", tostring(key()), pos(), tostring(rise)))
	run(8)
	check(done().cue == "cityDay", "and then the city again", done().cue)
end

print("\n6. a loss")
g = theGate({ rank = 6, theme = "forge" })
g.state, g.boss = "boss", { hp = 100, maxHp = 100, phase = 1, phases = 2 }
run(3)
check(key() == "evilLightning" and pos() >= 37, "a rank S boss", key())
run(60)
g.boss.phase = 2
run(3)
check(inCue("bossLast"), "its big part has passed already: a stronger track", key())
g.state, g.boss = "lost", nil
run(2)
check(inCue("lose"), "you lose: a short, sad end", key())
dungeon = false
run(30)
check(done().cue == "cityDay", "out again")
g = theGate({ rank = 4 })
g.state = "fight"
monster(20)
run(5)
check(inCue("fightHigh"), "a rank B fight", key())
kill()
dungeon = false
run(6)
check(key() == nil or inCue("cityDay"), "leaving in the middle of it: the fight's track goes", key())

print("\n7. the special ones")
local function one(label, cue, o, boss)
	kill()
	dungeon = false
	run(30)
	local gg = theGate(o)
	gg.state = "fight"
	if boss then
		gg.boss = { hp = 9, maxHp = 9, phase = 1, phases = 2, mid = boss == "mid" or nil }
	else
		monster(20)
	end
	run(3)
	check(done().cue == cue, label, done().cue)
	kill()
end
one("a Red Gate", "redFight", { kind = "red" })
g = theGate({ kind = "red", theme = "redforest", forest = { last = true } })
g.state, g.room = "fight", nil
monster(20)
run(3)
check(done().cue == "bossLast", "the Red Forest's last stand", done().cue)
g.forest = {}
g.boss = { name = "One", hp = 9, maxHp = 9, phase = 2, phases = 2 }
run(3)
g.boss = { name = "Two", hp = 9, maxHp = 9, phase = 1, phases = 2 }
run(3)
check(done().cue == "bossLow", "and its second boss is another boss", done().cue)
one("a Double Dungeon", "doubleFight", { kind = "double" })
one("a class trial", "trial", { twists = "Sealed Gate" })
one("a guardian half way", "elite", {}, "mid")
one("a boss of rank C", "bossMid", { rank = 3 }, true)
one("a boss of rank A", "bossHigh", { rank = 5 }, true)
one("a boss above S", "bossTop", { rank = 6, mark = "S+" }, true)
one("THE SYSTEM's guardians (it only watches)", "systemGuards", { rank = 6, mark = "SSS+", theme = "beneath" }, true)
g = theGate({ rank = 6, mark = "SSS+", theme = "beneath" })
g.state = "fight"
g.boss = { name = "THE SYSTEM", hp = 78, maxHp = 100, phase = 2, phases = 3 }
run(3)
check(done().cue == "systemBoss", "THE SYSTEM comes down: its own piece", done().cue)
g.boss = { name = "THE SYSTEM", hp = 19, maxHp = 100, phase = 3, phases = 3 }
run(3)
check(done().cue == "bossLast" or done().cue == "systemBoss", "and its failure takes that piece to its biggest part, or the next one", done().cue)
g.boss, g.state, g.room = nil, "enter", { index = 2, count = 4 }
g.id = "beneath_again"
run(8)
check(done().cue == "beneathWalk", "the way there has its own", done().cue)
kill()
g = theGate({ rank = 6, exitLocked = true })
g.state = "won"
run(9)
check(done().cue == "quiet" or done().cue == nil, "won, and no way out: nothing plays", done().cue)
kill()
one("a duel", "duel", { kind = "duel" })
dungeon.state = "won"
run(2)
check(done().sting == "winSmall", "a duel won", done().sting)
dungeon = false
run(30)
where = "streets"
Watch.on({ liveEvents = { { id = 1, kind = "break", at = { 100, 0, 0 } } } })
run(2)
check(done().cue == "streetBreak", "a Break close by", done().cue)
Watch.on({ liveEvents = { { id = 1, kind = "break", at = { 3000, 0, 0 } } } })
run(2)
check(done().cue ~= "streetBreak", "one far away isn't your music")
Watch.on({ liveEvents = { { id = 2, kind = "worldBoss", at = { 500, 0, 0 } } } })
run(2)
check(done().cue == "worldBoss", "a world boss", done().cue)
Watch.on({ liveEvents = {} })
Watch.on({ siege = { rows = { { at = { 50, 0, 0 } } } } })
run(2)
check(done().cue == "war", "a siege", done().cue)
run(14)
Watch.guildWar({ state = "live" })
run(2)
check(done().cue == "war", "a guild war", done().cue)
Watch.guildWar({ state = "over" })
place = "jeju"
run(4)
check(done().cue == "island", "an island", done().cue)
monster(20)
Watch.on({ fx = "dmg", by = 7 })
run(3)
check(done().cue == "islandFight", "a fight on it, once blows land", done().cue)
kill()
place = "city"
run(20)
Watch.on({ fx = "dmg", kind = "player", player = 7, by = 99 })
run(2)
check(done().cue == "fight", "a rogue Hunter hits you in the street", done().cue)
run(30)
Watch.on({ fx = "cine", kind = "crowning" })
run(2)
check(key() == "newEra", "a Monarch is crowned", key())
run(150)
Music.sting("awakening")
Music.sting("awakening")
run(2)
check(key() == "gift", "your power wakes (told twice, played once)", key())
monster(20)
Watch.on({ fx = "dmg", by = 7 })
run(3)
check(inCue("fight"), "a fight ends it early", key())
kill()
run(40)

print("\n8. what won't load")
where = "dead"
for _, k in Score.CUES.streetBreak.tracks do
	dead["rbxassetid://" .. Score.TRACKS[k].id] = true
	store["rbxassetid://" .. Score.TRACKS[k].id] = nil
end
local city = key()
Watch.on({ liveEvents = { { id = 3, kind = "break", at = { 10, 0, 0 } } } })
run(4)
check(key() == city, "its track won't load: what sounded goes on, no hole")
run(4)
check(inCue("fight"), "a few seconds later, another of its kind", key())
Watch.on({ liveEvents = {} })
run(30)
for _, k in Score.CUES.war.tracks do
	dead["rbxassetid://" .. Score.TRACKS[k].id] = true
	refusedIds["rbxassetid://" .. Score.TRACKS[k].id] = true
	store["rbxassetid://" .. Score.TRACKS[k].id] = nil
end
Watch.guildWar({ state = "live" })
run(2.5)
check(inCue("fightHigh"), "one the store refuses: the next of its kind, without the wait", key())
Watch.guildWar({ state = "over" })
run(30)
loadTime = 9
store = {}
g = theGate({ kind = "red" })
run(12)
check(key() ~= nil, "a slow phone: the first one there plays", key())
loadTime = 0.6
for _, t in Score.TRACKS do
	dead["rbxassetid://" .. t.id] = true
end
store = {}
dungeon = false
run(90)
check(#warned == 0, "nothing loads at all: quiet, no error", warned[1])
local count = #sounds
run(60)
check(#sounds <= 12, "and no pile of sounds", #sounds .. " / " .. count)
dead = {}
store = {}
musicNode:SetAttribute("Breach", 123456)
run(200)
g = theGate({})
g.state = "fight"
monster(20)
run(4)
check(key() == "own:Breach", "the owner's own upload wins a fight", key())
check(Music.now() and Music.now().by == "Your own track", "and is named so in Settings")
kill()
musicNode:SetAttribute("Breach", nil)
dungeon = false
run(30)

print("\n9. the slider, the switch, the dips")
where = "switch"
run(120)
local function loud()
	local v = 0
	for _, s in sounds do
		if s.IsPlaying then
			v += s.Volume
		end
	end
	return v
end
g = theGate({})
g.state = "fight"
monster(20)
run(4)
local full = loud()
Music.setVolume(0.3)
run(1)
check(math.abs(loud() - full / 2) < 0.01, "half the slider is half as loud", loud() .. " of " .. full)
Music.setVolume(0.6)
Music.setEnabled(false)
run(2)
check(loud() == 0 and #sounds == 0, "off is silent, and nothing stays loaded", #sounds)
dungeon = false
run(30)
check(#sounds == 0 and not Music.isEnabled(), "and stays so")
Music.setEnabled(true)
run(5)
check(loud() > 0.05, "on again: it comes back", loud())
Music.duck(0.4, 0.6)
check(math.abs(group.Volume - 0.6) < 0.01, "a heavy blow dips it", group.Volume)
run(1.5)
check(math.abs(group.Volume - 1) < 0.02, "and lets go", group.Volume)
Watch.on({ fx = "story", line = string.rep("word ", 8) })
run(1)
check(math.abs(group.Volume - 0.5) < 0.02, "half as loud while somebody speaks", group.Volume)
run(6)
check(math.abs(group.Volume - 1) < 0.02, "and back", group.Volume)

print("\n10. a Gate is never silent")
-- the longest hole while `fn` runs
local function holes(name, fn)
	where, hole, deepest = name, 0, 0
	fn()
	return deepest
end
local function freshGate(o)
	kill()
	dungeon = false
	run(140)
	return theGate(o)
end
for _, o in { { rank = 1, theme = "ruin" }, { rank = 3, theme = "ice" }, { rank = 5, theme = "clockwork" }, { rank = 4, kind = "red" }, { rank = 4, kind = "double", theme = "crypt" }, { rank = 6, theme = "coral", mark = "S+" } } do
	local gg = freshGate(o)
	local most = holes("a whole run", function()
		gg.state = "fight"
		for hall = 1, 6 do
			gg.room = { index = hall, count = 7, waves = 2, wave = 1, left = 5 }
			run(25)
			monster(30, if hall == 4 then { Elite = "swift" } else nil)
			run(20)
			kill()
			gg.room.wave = 2
			run(4)
			monster(30)
			run(25)
			kill()
			gg.room.left = 0
		end
		run(20)
		Watch.on({ fx = "cine", kind = "bossIntro" })
		gg.state, gg.room = "boss", { index = 7, count = 7, kind = "boss" }
		gg.boss = { name = "X", hp = 100, maxHp = 100, phase = 1, phases = 2 }
		run(150)
		gg.boss.phase, gg.boss.hp = 2, 40
		run(120)
		gg.boss, gg.state = nil, "cleared"
		run(1)
		gg.state = "won"
		-- (the hoard, and a look around before you go)
		run(200)
	end)
	check(most <= 1.5, string.format("rank %d%s: ten minutes from the door to the hoard, %.1f s of silence at most", o.rank, if o.kind then ", " .. o.kind else "", most), most)
end
do
	local gg = freshGate({ theme = "forge" })
	local names = {}
	local most = holes("a long walk", function()
		for _ = 1, 160 do
			run(5)
			names[key() or "?"] = true
		end
	end)
	local n = 0
	for _ in names do
		n += 1
	end
	check(most <= 1.5 and n >= 2, string.format("thirteen minutes of nothing but walking: %d tracks, %.1f s of silence at most", n, most), most)
	most = holes("down and back in", function()
		gg.state = "fight"
		monster(20)
		run(10)
		kill()
		gg.state = "lost"
		run(15)
		gg.state = "fight"
		run(15)
		monster(20)
		run(6)
	end)
	check(inCue("fight") and most <= 2.5, string.format("you go down and come back into the same Gate: its fights have their music again (%.1f s)", most), tostring(key()) .. " " .. most)
	-- ten blows a second, each of them heavy
	local low, spells, longestLow, n2 = 0, 0, 0, 0
	for i = 1, 600 do
		if i % 2 == 0 then
			Music.duck(if i % 10 == 0 then 0.75 else 0.45, if i % 10 == 0 then 1.8 else 0.8)
		end
		run(0.1)
		n2 += 1
		low += group.Volume
		spells = if group.Volume < 0.7 then spells + 0.1 else 0
		longestLow = math.max(longestLow, spells)
	end
	check(low / n2 > 0.72 and longestLow < 2.5, string.format("a storm of heavy blows for a minute: the music stands at %d%% on the whole, never low for more than %.1f s", low / n2 * 100, longestLow), low / n2)
	run(5)
	check(group.Volume > 0.98, "and is whole again after it", group.Volume)
	kill()
end
do
	-- every walk's own tracks are gone from the store; then everything but what this device has played
	local function gone(k, refuse)
		local id = "rbxassetid://" .. Score.TRACKS[k].id
		dead[id], store[id] = true, nil
		refusedIds[id] = refuse or nil
	end
	local gg = freshGate({ theme = "ice" })
	for name, c in Score.CUES do
		if c.through then
			for _, k in c.tracks do
				gone(k, true)
			end
		end
	end
	kill()
	dungeon = false
	run(60)
	local most = holes("no walk loads", function()
		gg = theGate({ theme = "ice" })
		run(60)
		gg.state = "fight"
		monster(20)
		run(20)
		kill()
		run(60)
	end)
	check(most <= 8, string.format("no Gate's own track loads: something else plays (%.1f s of silence at most)", most), most)
	for k in Score.TRACKS do
		if k ~= key() then
			gone(k, false)
		end
	end
	most = holes("nothing new loads", function()
		run(400)
	end)
	check(most <= 12, string.format("the line is gone and only one track is there: it plays again and again (%.1f s of silence at most)", most), most)
	dead, refusedIds, store = {}, {}, {}
	kill()
	dungeon = false
	run(200)
end

print("\n11. all of it")
check(worst <= 2, "never more than two at once", worst .. " in " .. worstAt)
check(longest <= 4, string.format("two only while one goes over into the next (%.1f s at most)", longest), both)
check(loudest < 0.42, string.format("never too loud (%.2f at most)", loudest))
check(#warned == 0, "no warning", warned[1])

print(string.format("\n%s", if failures == 0 then "music: all good" else failures .. " problem(s)"))
process.exit(if failures == 0 then 0 else 1)
