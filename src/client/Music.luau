--[[
	MUSIC (client). One track at a time, chosen by the moment you are in.

	What there is to play, where and why: shared/Hunter/Score (docs/MUSIC.md). This plays it: loads
	the next track before the last one goes, crossfades, keeps every track at one level, remembers
	what you heard, leaves quiet between tracks, and takes another when one won't load.

		Music.start(Config.music)
		Music.setMood("life")         the life screens: what fits where you are (held a while)
		Music.cut("death")            the same, at once
		Music.moment("fight", 60)     over a mood, until endMoment() or the time runs out
		Music.scene("cityDay" | nil)  walking the world: over the moods (client/MusicWatch)
		Music.sting("win")            once, over everything, then back; a new fight ends it early
		Music.lift()                  the boss's last phase: the track's biggest part, now
		Music.prepare("bossS")        load what comes next
		Music.duck(amount, seconds)   dips under a heavy blow      Music.talk(seconds)   under words
		Music.setEnabled(on)  Music.setVolume(0..1)  Music.isEnabled()
		Music.now() -> { name, by, place }?    for the one line in Settings
		Music.QUIET                   a cue of nothing at all

	The owner's own uploads win when their number is set on this script (Score.CUES[..].own):
	attributes Threshold (title), AfterRain (life, walking a Gate), Breach (fights), LastLight (bosses).

	Nothing runs per frame: a look four times a second, and tweens for the fades.
]]

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Music: any = {}
Music.QUIET = "quiet"
Music.TICK = 0.25
Music.LOAD_WAIT = 5 -- seconds a track may take before another of the same mood is asked for too
Music.STING_WAIT = 2.5 -- (a win's fanfare that comes later than this is left out)
Music.REMEMBER = 6 -- the last few tracks, not picked again while there is another
Music.RESUME = 240 -- a place you left this long ago or less goes on where its track was
Music.SILENT = 5 -- in a Gate or a fight it is never quiet for longer than this, whatever went wrong

local Score: any = nil
local cfg: any = {}
local group: any = nil
local started = false
local enabled = true
local playerVolume = 0.6

local mood: string? = nil -- the life screens' cue, as asked for
local nextMood: string? = nil -- one waiting for the hold to be over
local scene: string? = nil -- the world's
local moment: any = nil -- { cue, over }
local power: any = nil -- { cue, over }: a mode of your own
local sting: any = nil -- { cue, over, seen, begun }

local cue: string? = nil -- what is being played for
local voice: any = nil -- what sounds: { key, track, sound, cue, at }
local pending: any = nil -- { cue, tries = { voice }, at, out, into, sting }
local restUntil = 0 -- quiet until then
local moodAt = 0
local ready: { any } = {} -- loaded ahead: { key, sound }
local chosen: { [string]: string } = {} -- cue -> the track prepared for it
local recent: { string } = {}
local bad: { [string]: number } = {} -- didn't load, until when it isn't asked for again
local left: { [string]: any } = {} -- cue -> { key, pos, at }
local lastSting: { [string]: number } = {}
local refused: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- sounds the store wouldn't give
local openingSince: number? = nil
local talkUntil = 0
local groupTween: any = nil
local dipLevel, dipTill = 1, 0 -- how low a heavy blow has put it, and until when the next one may not
local silentAt: number? = nil -- nothing sounds where something should, since then
local good: { [string]: string } = {} -- tracks that have played on this device -> what for

-- ── the table ───────────────────────────────────────────────────────────────
local function score(): any
	if Score == nil then
		local ok, s = pcall(function()
			return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Score") :: any)
		end)
		Score = if ok then s else false
	end
	return Score or { TRACKS = {}, CUES = {}, SAFE = {}, ALIAS = {}, cue = function()
		return nil, nil
	end }
end
local function defOf(name: string?): any
	local def = score().cue(name)
	return def
end
local function keyOf(name: string?): string?
	if name == nil or name == Music.QUIET then
		return name
	end
	local _, key = score().cue(name)
	return key
end
local function isFight(name: string?): boolean
	local def = defOf(name)
	return def ~= nil and def.kind == "fight"
end
-- (a place or a moment that is never without music)
local function through(def: any): boolean
	return def ~= nil and (def.through == true or def.kind == "fight")
end
-- (the owner's upload for this cue, if its number is set)
local function trackOf(key: string): any
	local own = string.match(key, "^own:(.+)$")
	if own then
		local id = tonumber(script:GetAttribute(own))
		return id and id > 0 and { id = id, name = own, by = "Your own track", from = 0, gain = 1 } or nil
	end
	return score().TRACKS[key]
end

local function usable(key: string): boolean
	return (bad[key] or 0) <= os.clock() and trackOf(key) ~= nil
end
-- what to play for a cue: the owner's own first; else one of its tracks that you didn't just hear
local function pick(name: string, skip: { [string]: boolean }?): string?
	local not_ = skip or {}
	local seen: { [string]: boolean } = {}
	local at: string? = name
	local last: string? = nil
	while at and not seen[at] do
		seen[at] = true
		local def = score().CUES[at]
		if not def then
			break
		end
		if def.own and usable("own:" .. def.own) and not not_["own:" .. def.own] then
			return "own:" .. def.own
		end
		local best: string? = nil
		local fresh, oldest = {}, math.huge
		for _, key in def.tracks do
			if usable(key) and not not_[key] then
				local heard = table.find(recent, key)
				if not heard then
					table.insert(fresh, key)
				elseif heard < oldest then
					best, oldest = key, heard
				end
			end
		end
		if #fresh > 0 then
			return if def.order then fresh[1] else fresh[math.random(1, #fresh)]
		elseif best and (best ~= recent[#recent] or #def.tracks > 1 or def.boss or not def.back) then
			return best
		end
		last = last or best
		at = def.back
	end
	local def = score().CUES[name]
	local safe = def and score().SAFE[def.kind]
	return last or (if safe and not seen[safe] then pick(safe, skip) else nil)
end
local function heard(key: string)
	local at = table.find(recent, key)
	if at then
		table.remove(recent, at)
	end
	table.insert(recent, key)
	while #recent > Music.REMEMBER do
		table.remove(recent, 1)
	end
end

-- ── sounds ──────────────────────────────────────────────────────────────────
local function base(): number
	-- (the setting: 0.6 is where it starts)
	return if enabled then math.min(0.34, (cfg.volume or 0.35) * playerVolume * 1.04) else 0
end
local function loudness(v: any): number
	local def = defOf(v.cue)
	return math.clamp(base() * (v.track.gain or 1) * (def and def.level or 1), 0, 0.5)
end
local function fade(sound: any, to: number, seconds: number)
	local ok = pcall(function()
		TweenService:Create(sound, TweenInfo.new(math.max(0.02, seconds), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Volume = to }):Play()
	end)
	if not ok then
		sound.Volume = to
	end
end
local function make(key: string): any
	local track = trackOf(key)
	if not track then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = "Track_" .. string.gsub(key, "%W", "_")
	s.SoundId = "rbxassetid://" .. tostring(track.id)
	s.Volume = 0
	s.Looped = false
	s.SoundGroup = group
	s.Parent = group
	-- (asked for by name: a sound nobody plays may not be fetched on its own. A refusal is known at once)
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({ s }, function(_: any, status: any)
				if status == Enum.AssetFetchStatus.Failure or status == Enum.AssetFetchStatus.TimedOut then
					refused[s] = true
				end
			end)
		end)
	end)
	return s
end
local function loaded(sound: any): boolean
	local ok, is = pcall(function()
		return sound.IsLoaded
	end)
	return ok and is == true
end
local function drop(sound: any, after: number)
	task.delay(after, function()
		pcall(function()
			sound:Stop()
		end)
		pcall(function()
			sound:Destroy()
		end)
	end)
end
local function lengthOf(v: any): number
	local ok, n = pcall(function()
		return v.sound.TimeLength
	end)
	return if ok and type(n) == "number" and n > 5 then n else v.track.len or 120
end
local function position(v: any): number
	local ok, n = pcall(function()
		return v.sound.TimePosition
	end)
	return if ok and type(n) == "number" then n else 0
end
local function playing(v: any): boolean
	local ok, on = pcall(function()
		return v.sound.IsPlaying
	end)
	return not ok or on == true
end

-- a track loaded ahead, or one that starts loading now
local function take(key: string): any
	for i, r in ready do
		if r.key == key then
			table.remove(ready, i)
			return r.sound
		end
	end
	return make(key)
end
function Music.prepare(name: string?)
	local k = keyOf(name)
	if not started or not enabled or playerVolume <= 0.01 or not k or k == Music.QUIET then
		return
	end
	local key = chosen[k]
	if not key or not usable(key) then
		key = pick(k)
		if not key then
			return
		end
		chosen[k] = key
	end
	for _, r in ready do
		if r.key == key then
			return
		end
	end
	local s = make(key :: string)
	if s then
		table.insert(ready, { key = key, sound = s })
		-- (three at most: a phone's memory)
		while #ready > 3 do
			drop(table.remove(ready, 1).sound, 0)
		end
	end
end

-- ── from one to the next ────────────────────────────────────────────────────
local leaving: any = nil -- the one fading out
local function hush(seconds: number)
	if voice then
		local v = voice
		voice = nil
		-- (asked twice in a moment: the one from before is gone at once, never three together)
		if leaving then
			fade(leaving, 0, 0.1)
		end
		leaving = v.sound
		fade(v.sound, 0, seconds)
		drop(v.sound, seconds + 0.05)
		-- (gone by then: the next one to leave doesn't reach for it)
		task.delay(seconds, function()
			if leaving == v.sound then
				leaving = nil
			end
		end)
	end
end
local function forget()
	if pending then
		for _, t in pending.tries do
			drop(t.sound, 0)
		end
		pending = nil
	end
end
-- remember where a place's track was, so that it can go on
local function keepPlace()
	if voice and cue and voice.cue == cue then
		local def = defOf(cue)
		if def and def.kind ~= "sting" and position(voice) < lengthOf(voice) - 20 then
			left[cue] = { key = voice.key, pos = position(voice), at = os.clock() }
		end
	end
end
local function try(p: any, key: string, from: number?)
	local track = trackOf(key)
	local s = track and take(key)
	if s then
		table.insert(p.tries, { key = key, track = track, sound = s, cue = p.cue, from = from or track.from or 0 })
		p.asked[key] = true
		p.last = os.clock()
	end
end
local function begin(p: any, t: any)
	for _, other in p.tries do
		if other ~= t then
			drop(other.sound, 0)
		end
	end
	pending = nil
	hush(p.out)
	voice = t
	t.at = os.clock()
	bad[t.key] = nil
	chosen[p.cue] = nil
	heard(t.key)
	local what = defOf(p.cue)
	if what then
		good[t.key] = what.kind
	end
	-- (entered so that its biggest part comes when it's meant to, however long it took to load)
	if p.lands and t.track.rise then
		t.from = math.max(0, t.track.rise - math.max(0, p.lands - os.clock()))
	end
	-- (both: Play starts from the last second a script has set)
	pcall(function()
		t.sound.TimePosition = t.from
	end)
	pcall(function()
		t.sound:Play()
	end)
	if t.from > 0 then
		pcall(function()
			t.sound.TimePosition = t.from
		end)
	end
	fade(t.sound, loudness(t), p.into)
	if sting and p.sting then
		sting.begun = os.clock()
		local def = defOf(p.cue)
		local whole = lengthOf(t) - t.from
		sting.over = os.clock() + math.min(def.hold or whole, whole)
	end
end
-- ask for a track of a cue; it takes over when it is loaded (what sounds now goes on until then)
local function ask(name: string, o: any)
	forget()
	local p: any = { cue = name, tries = {}, asked = {}, at = os.clock(), last = os.clock(), out = o.out, into = o.into, sting = o.sting, lands = o.lands }
	pending = p
	local key = o.key or chosen[name] or pick(name)
	if key and not usable(key) then
		key = pick(name)
	end
	if key then
		try(p, key, o.from)
	end
	if p.tries[1] and loaded(p.tries[1].sound) then
		begin(p, p.tries[1])
	end
end

local function between(r: any): number
	return if type(r) == "table" then r[1] + math.random() * (r[2] - r[1]) else 0
end

-- what the moment asks for
local function openingOn(): boolean
	-- (the loading screen's and the opening film's own track: UI/LoadingScreen, OpeningCutscene)
	local s = SoundService:FindFirstChild("OpeningMusic") :: any
	if s == nil then
		openingSince = nil
		return false
	end
	openingSince = openingSince or os.clock()
	-- (if one is ever left behind, the game doesn't stay silent for it)
	return os.clock() - (openingSince :: number) < 180 and (s.Volume > 0.03 or s:GetAttribute("Early") == true)
end
local function wanted(): string?
	if openingOn() then
		return Music.QUIET
	end
	if scene and isFight(scene) then
		-- (a mode with a track of its own: Music.power)
		return if power and os.clock() < power.over then power.cue else scene
	end
	return if moment then moment.cue else scene or mood
end

local function change(to: string?)
	local was = cue
	local wasFight = isFight(was)
	local wasOver = (defOf(was) or {}).over == true
	keepPlace()
	cue = to
	restUntil = 0
	if to == nil or to == Music.QUIET then
		forget()
		hush(if wasFight then 3.5 else 2)
		return
	end
	local def = defOf(to)
	-- the same track fits here too: it simply goes on
	if voice and def and table.find(def.tracks, voice.key) and (def.over or wasOver or not (def.boss or wasFight)) then
		voice.cue = to
		fade(voice.sound, loudness(voice), 1.5)
		forget()
		return
	end
	local back = left[to :: string]
	local from, key = nil, nil
	if back and os.clock() - back.at < (if def.kind == "fight" then 40 else Music.RESUME) and usable(back.key) and (wasOver or not def.boss) then
		key, from = back.key, back.pos
	end
	if def.over then
		-- (on the burst)
		ask(to :: string, { out = 0.15, into = 0.08 })
		return
	elseif wasOver and isFight(to) then
		-- (the fight's own track, from where it was)
		ask(to :: string, { key = key, from = from, out = 1.6, into = 0.9 })
		return
	end
	if def.kind == "bed" then
		if through(def) then
			-- (a Gate: the walk comes in under the fight's last seconds)
			ask(to :: string, { key = key, from = from, out = if wasFight then 3.5 else cfg.fade or 2.5, into = if wasFight then 3 else cfg.fade or 2.5 })
			return
		elseif wasFight then
			-- room to breathe after a fight
			forget()
			hush(3.5)
			restUntil = os.clock() + between({ 5, 9 })
			Music.prepare(to)
			return
		end
		ask(to :: string, { key = key, from = from, out = cfg.fade or 2.5, into = cfg.fade or 2.5 })
	elseif def.boss then
		-- the beat of its entrance: a cut
		ask(to :: string, { out = 0.15, into = 0.1 })
	else
		ask(to :: string, { key = key, from = from, out = 0.6, into = 0.35 })
	end
end

local function ended()
	-- this one is over: a bed leaves quiet, a fight goes on
	local def = defOf(cue)
	if not def then
		hush(1)
		return
	end
	if def.kind == "bed" and through(def) then
		left[cue :: string] = nil
		ask(cue :: string, { out = 2, into = 2 })
	elseif def.kind == "bed" then
		left[cue :: string] = nil
		hush(0.4)
		restUntil = os.clock() + between(def.rest)
	elseif def.kind == "fight" then
		ask(cue :: string, { out = 1.6, into = 0.5 })
	end
end

local function endSting()
	sting = nil
	forget()
	local to = wanted()
	local def = defOf(to)
	if def and def.kind == "bed" then
		-- (in a Gate the walk follows on the last note of a win: there is still a hoard to pick up)
		local after = if through(def) then 0 else restUntil
		cue = to
		hush(2)
		restUntil = math.max(after, os.clock())
	else
		cue = nil
		if to == nil or to == Music.QUIET then
			cue = to
			hush(2)
		end
	end
end

-- ── the look, four times a second ───────────────────────────────────────────
local function bus(to: number, seconds: number)
	if groupTween then
		pcall(function()
			groupTween:Cancel()
		end)
		groupTween = nil
	end
	if seconds <= 0 then
		group.Volume = to
		return
	end
	pcall(function()
		groupTween = TweenService:Create(group, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = to })
		groupTween:Play()
	end)
end
local function dips()
	local now = os.clock()
	if talkUntil > 0 and now >= talkUntil then
		talkUntil = 0
		bus(1, 0.8)
	elseif talkUntil == 0 and now > dipTill + 0.5 and group.Volume < 0.99 then
		-- (nobody speaks and no blow holds it down: it is never left low)
		bus(1, 0.4)
		dipTill = now
	end
end

-- a Gate or a fight with nothing to hear: whatever the reason was, something plays again. First what
-- fits; if that won't come, a track that has played on this device before
local function neverSilent(now: number)
	local def = defOf(cue)
	if not through(def) or sting or (voice and playing(voice)) then
		silentAt = nil
		return
	end
	silentAt = silentAt or now
	if now - (silentAt :: number) < Music.SILENT then
		return
	end
	silentAt = now
	restUntil = 0
	local key: string? = nil
	local function free(k: string): boolean
		return good[k] ~= nil and trackOf(k) ~= nil and not (pending and pending.asked[k])
	end
	-- (the one heard last is the surest to be there still; then the others, its own kind first)
	for i = #recent, 1, -1 do
		if free(recent[i]) then
			key = recent[i]
			break
		end
	end
	if not key then
		for k, kind in good do
			if free(k) and (key == nil or kind == def.kind) then
				key = k
			end
		end
	end
	if pending then
		if key then
			try(pending, key)
		else
			-- (nothing has ever loaded: everything may be asked for again)
			table.clear(bad)
			forget()
		end
	elseif key then
		bad[key] = nil
		ask(cue :: string, { key = key, out = 0.3, into = 0.5 })
	else
		table.clear(bad)
	end
end

function Music.step()
	if not started then
		return
	end
	local now = os.clock()
	dips()
	if not enabled or playerVolume <= 0.01 then
		-- (off: nothing plays and nothing loads)
		if voice or pending or cue then
			forget()
			hush(0.4)
			cue = nil
			sting = nil
			for _, r in ready do
				drop(r.sound, 0)
			end
			table.clear(ready)
		end
		return
	end
	if moment and now >= moment.over then
		moment = nil
	end
	neverSilent(now)
	-- (a life's mood holds a while before it may change)
	if nextMood and (now - moodAt >= (cfg.hold or 90) or not voice) then
		mood, nextMood, moodAt = nextMood, nil, now
	end

	-- a track on its way
	if pending then
		local p = pending
		local got: any = nil
		local no = 0
		for _, t in p.tries do
			if loaded(t.sound) then
				got = t
				break
			elseif refused[t.sound] then
				no += 1
				bad[t.key] = now + 180
			end
		end
		if got then
			for _, t in p.tries do
				if t ~= got and (refused[t.sound] or now - p.at > Music.LOAD_WAIT) then
					bad[t.key] = now + 180
				end
			end
			begin(p, got)
		elseif p.sting and now - p.at > Music.STING_WAIT then
			endSting()
		elseif #p.tries < 6 and (no == #p.tries or now - p.last >= (if #p.tries < 3 then Music.LOAD_WAIT else 20)) then
			-- (the first ones may still come: whichever is there first plays)
			local key = pick(p.cue, p.asked)
			if key then
				try(p, key)
			end
			p.last = now
		end
	end

	-- a sting plays over everything, until it is over or a new fight starts
	if sting then
		local want = wanted()
		if want ~= sting.seen and isFight(want) then
			sting = nil
			cue = nil
		elseif sting.begun and (now >= sting.over or (voice and now - voice.at > 1 and not playing(voice))) then
			local def = defOf(sting.cue)
			restUntil = now + (def and def.after or 8)
			-- (its last note is over: what follows doesn't wait)
			endSting()
		else
			return
		end
	end

	local want = wanted()
	if want ~= cue then
		change(want)
		return
	end
	if want == nil or want == Music.QUIET or pending then
		return
	end
	if not voice then
		if now >= restUntil then
			local back = left[want :: string]
			local resume = back and now - back.at < Music.RESUME and usable(back.key)
			local soon = through(defOf(want)) and not isFight(want)
			ask(want :: string, { key = if resume then back.key else nil, from = if resume then back.pos else nil, out = 0.5, into = if isFight(want) then 0.35 elseif soon then 1.5 else 3 })
			left[want :: string] = nil
		end
		return
	end
	-- the end of a track (a fight's next one comes in over its last seconds)
	local at, whole = position(voice), lengthOf(voice)
	local runsOn = through(defOf(want))
	local tail = if runsOn then 2.5 else 0.3
	if at >= whole - tail or (now - voice.at > 1.5 and not playing(voice)) then
		ended()
	elseif runsOn and at >= whole - 20 and not chosen[want :: string] then
		Music.prepare(want)
	end
end

-- ── what the game calls ─────────────────────────────────────────────────────
function Music.start(config: any)
	if started or not config or config.enabled == false then
		return
	end
	started = true
	cfg = config
	group = Instance.new("SoundGroup")
	group.Name = "LifeSimMusic"
	group.Parent = SoundService
	score()
	task.spawn(function()
		while started do
			task.wait(Music.TICK)
			local ok, err = pcall(Music.step)
			if not ok then
				warn("[Music] " .. tostring(err))
				task.wait(5)
			end
		end
	end)
end

function Music.setMood(name: string?)
	local key = keyOf(name)
	if not started or not key then
		return
	end
	if key == mood then
		nextMood = nil
		return
	end
	local a, b = defOf(mood), defOf(key)
	if mood and a and b and a.group and a.group == b.group and scene == nil then
		nextMood = key
	else
		mood, nextMood, moodAt = key, nil, os.clock()
	end
end
function Music.cut(name: string?)
	local key = keyOf(name)
	if started and key then
		mood, nextMood, moodAt = key, nil, os.clock()
	end
end

function Music.scene(name: string?)
	if not started then
		return
	end
	local key = keyOf(name)
	if key == scene then
		return
	end
	-- (day into night, a district into the next: a track that has just begun is heard out. The
	-- caller asks again)
	local a, b = defOf(scene), defOf(key)
	if a and b and a.group and a.group == b.group and voice and voice.cue == scene and os.clock() - voice.at < (cfg.hold or 90) then
		return
	end
	scene = key
end

function Music.moment(name: string, seconds: number?)
	local key = keyOf(name)
	if started and key then
		moment = { cue = key, over = os.clock() + (seconds or 60) }
	end
end
function Music.endMoment()
	moment = nil
end
-- a film: the same, and the track is entered so that its biggest part begins `ahead` seconds from now
function Music.build(name: string, ahead: number, seconds: number)
	local key = keyOf(name)
	if not key or not started or not enabled or playerVolume <= 0.01 then
		return
	end
	Music.moment(name, seconds)
	if sting or wanted() ~= key then
		return -- (a fight's own goes on)
	end
	for _, k in (defOf(key) or { tracks = {} }).tracks do
		local track = usable(k) and trackOf(k)
		if track and track.rise then
			keepPlace()
			cue, restUntil = key, 0
			ask(key, { key = k, lands = os.clock() + ahead, out = 0.8, into = 1 })
			return
		end
	end
end

function Music.sting(name: string)
	local key = keyOf(name)
	if not started or not enabled or playerVolume <= 0.01 or not key then
		return
	end
	-- (the same moment told by two messages is one)
	if lastSting[key] and os.clock() - lastSting[key] < 20 then
		return
	end
	lastSting[key] = os.clock()
	if not sting then
		keepPlace()
	end
	sting = { cue = key, seen = wanted(), over = math.huge }
	cue = key
	restUntil = 0
	ask(key, { out = 1.1, into = 0.12, sting = true })
end

-- the last phase: on to the track's biggest part if it hasn't been there yet, else a stronger track.
-- Returns the cue to go on with.
function Music.lift(stronger: string): string
	if voice and cue and voice.cue == cue and isFight(cue) then
		local rise = voice.track.rise
		if rise and position(voice) < rise - 4 then
			ask(cue, { key = voice.key, from = rise, out = 0.25, into = 0.1 })
			return cue
		end
	end
	return keyOf(stronger) or stronger
end

-- a mode of your own: in a fight, its track is what plays until it is called off (nil), at the latest
-- after `seconds`
function Music.power(name: string?, seconds: number?)
	local key = keyOf(name)
	power = if started and key then { cue = key, over = os.clock() + (seconds or 60) } else nil
end
-- the same without a track of its own: the fight's goes on to its biggest part, if that is still ahead
function Music.surge()
	if cue then
		Music.lift(cue)
	end
end

function Music.setEnabled(on: boolean)
	enabled = on
	if started and voice then
		fade(voice.sound, loudness(voice), 0.4)
	end
end
-- the player's music volume (0-1), from the settings slider
function Music.setVolume(v: number)
	playerVolume = math.clamp(v, 0, 1)
	if started and voice then
		fade(voice.sound, loudness(voice), 0.3)
	end
end
function Music.isEnabled(): boolean
	return enabled
end

-- (App) somebody of this life has just died
function Music.grieving(life: any): boolean
	for _, c in type(life) == "table" and life.conditions or {} do
		if c.id == "grief" then
			return true
		end
	end
	return false
end

-- (Settings) what is playing, as the library names it
function Music.now(): any
	if not voice or not enabled then
		return nil
	end
	local def = defOf(voice.cue)
	return { name = voice.track.name, by = voice.track.by, place = def and def.say or nil }
end
-- (tests and the mod menu) where it stands
function Music.state(): any
	return { cue = cue, key = voice and voice.key, pos = voice and position(voice), pending = pending ~= nil, resting = voice == nil and restUntil > os.clock(), sting = sting and sting.cue, scene = scene, mood = mood }
end

-- a heavy blow, a boss's new phase: the music dips under it and comes back over `seconds`. Blows that
-- fall one on another are one dip, and after it the music is itself again for as long as the dip was:
-- somebody who strikes ten times a second still hears it
local duckToken = 0
function Music.duck(amount: number, seconds: number)
	local g = group
	if not g then
		return
	end
	local now = os.clock()
	local full = if talkUntil > now then 0.5 else 1
	local to = math.clamp(full * (1 - amount), 0.35, 1)
	if now < dipTill and to > dipLevel - 0.15 then
		return
	end
	duckToken += 1
	local mine = duckToken
	-- (a deeper one may cut in, but the time to come back is still counted from the first)
	dipLevel, dipTill = to, math.max(dipTill, now + seconds + math.clamp(seconds, 0.4, 2))
	bus(to, 0)
	task.delay(math.max(0.08, seconds * 0.35), function()
		if mine ~= duckToken or not g.Parent then
			return
		end
		bus(if talkUntil > os.clock() then 0.5 else 1, seconds * 0.65)
	end)
end
-- somebody speaks: half as loud until they are done
function Music.talk(seconds: number)
	if not group then
		return
	end
	if talkUntil <= os.clock() then
		bus(0.5, 0.3)
	end
	talkUntil = math.max(talkUntil, os.clock() + math.clamp(seconds, 0.5, 12))
end

return Music
