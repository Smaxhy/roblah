--[[
	WHAT A SCENE SOUNDS LIKE, WRITTEN DOWN: an ear for the client played offline (tests/stage_env).

		local ear = require("./ear").new(env)       before the client's modules are loaded
		ear.begin(name)      a scene starts          ear.frame()    after every env.step
		ear.mark(what)       something the picture does that no eye here sees (a line, a step)
		ear.stop() -> r      it is over: what was heard, what was seen, what is wrong
		ear.print(r, long?)  as a table             ear.judge(r, { voices, quiet, meant, late }) -> { problems }

	HEARD: every Sound that is played, by its name: when, how loud (its own Volume with its groups'), whether it
	goes on. SEEN: cuts of the camera, bursts of particles, flashes of light, words that come up; two of the
	same within GAP are one. A thing seen with nothing heard within LATE seconds of it is a hole; a stretch
	with nothing new and no bed under it is a silence.
]]
local roblox = require("@lune/roblox")
local Ear = {}
Ear.LATE = 0.12
Ear.GAP = 0.25
Ear.RING = 1.4 -- (seconds a sound played once is taken to be heard; nothing says how long it really is)
Ear.LONG = 3.2 -- (a big one)
Ear.BIG = { "boom", "gong", "thunder", "choir", "swell", "quake", "rumble", "drop", "roar", "voice", "crumble", "bell", "collapse", "whiteout", "tunnel" }

local hear: any = nil -- (the one that listens: Lune's instances are everybody's)
local props: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function of(s: any): any
	props[s] = props[s] or {}
	return props[s]
end
local function signal(s: any, name: string): any
	local p = of(s)
	p.on = p.on or {}
	p.on[name] = p.on[name] or {}
	local list = p.on[name]
	local function add(_, fn)
		table.insert(list, fn)
		return { Connected = true, Disconnect = function()
			local i = table.find(list, fn)
			if i then
				table.remove(list, i)
			end
		end }
	end
	return { Connect = add, Once = add, Wait = function() end }
end
roblox.implementMethod("Sound", "Play", function(s)
	of(s).on_ = true
	if hear then
		hear.sound(s)
	end
end)
roblox.implementMethod("Sound", "Stop", function(s)
	of(s).on_ = false
end)
roblox.implementMethod("Sound", "Pause", function(s)
	of(s).on_ = false
end)
roblox.implementMethod("Sound", "Resume", function(s)
	of(s).on_ = true
end)
for name, value in { IsPlaying = false, IsLoaded = true, TimeLength = 60 } do
	pcall(function()
		roblox.implementProperty("Sound", name, function(s)
			return if name == "IsPlaying" then of(s).on_ == true else value
		end, function() end)
	end)
end
for _, name in { "Ended", "Loaded", "Stopped" } do
	pcall(function()
		roblox.implementProperty("Sound", name, function(s)
			return signal(s, name)
		end)
	end)
end
(require("./stage_env") :: any).ears.burst = function(e, n)
	if hear then
		hear.burst(e, n or 16)
	end
end

local function level(s: any): number
	local v, g = s.Volume, s.SoundGroup
	for _ = 1, 5 do
		if not g then
			break
		end
		v *= g.Volume
		g = if g.Parent and g.Parent.ClassName == "SoundGroup" then g.Parent else nil
	end
	return v
end
local function there(s: any): boolean
	local ok, p = pcall(function()
		return s.Parent
	end)
	return ok and p ~= nil
end

function Ear.new(env: any): any
	local ear: any = {}
	local r: any = nil
	local lights: { [any]: number } = {}
	local words: { [any]: string } = {}
	local eye: any, emitted = nil, 0
	local most, by = 0, {} :: { string }
	local function at(): number
		return env.now - r.from
	end
	local lately: { [string]: number } = {} -- (a source of bursts -> when it last threw one)
	local function seen(what: string, how: any?)
		for i = #r.seen, 1, -1 do
			local b = r.seen[i]
			-- (letters that come one after another are one word)
			-- (nor is a row of lamps that go on one after another more than one thing)
			local since = at() - (b.t2 or b.t)
			if b.what == what and since <= (if what == "words" then 1.6 elseif what == "flash" then 0.45 else Ear.GAP) then
				if what ~= "cut" then
					b.t2 = at()
				end
				return
			elseif at() - b.t > 6 then
				break
			end
		end
		table.insert(r.seen, { t = at(), what = what, how = how })
	end
	local me: any = {}
	function me.sound(s: any)
		if not r then
			return
		end
		local name = s.Name
		local song = s.SoundGroup ~= nil and s.SoundGroup.Name == "LifeSimMusic" or string.find(name, "Music") ~= nil or string.find(name, "^Track_") ~= nil
		local long = false
		for _, w in Ear.BIG do
			long = long or string.find(string.lower(name), w, 1, true) ~= nil
		end
		local e = { t = at(), name = name, vol = level(s), pitch = s.PlaybackSpeed, loop = s.Looped, song = song, s = s, top = level(s), ring = if long then Ear.LONG else Ear.RING }
		table.insert(r.heard, e)
		table.insert(r.now, e)
	end
	function me.burst(e: any, n: number)
		-- (thrown, not drifting: embers and snow that rise by themselves are no blow)
		local ok, fast = pcall(function()
			return e.Speed.Max
		end)
		if ok and fast < 9 then
			return
		end
		emitted += n
		if n > most then
			-- (who threw it: the first lines of our own code above the emitter)
			most, by = n, {}
			for i = 4, 14 do
				local f, l = debug.info(i, "sl")
				if not f then
					break
				end
				local name = string.match(f, "([%w_]+)%.luau") or string.match(f, "([%w_]+)[^%w_]*$") or f
				if name ~= "stage_env" and name ~= "ear" and name ~= "FxWatch" and name ~= "C" and #by < 6 then
					table.insert(by, name .. ":" .. tostring(l))
				end
			end
		end
	end
	hear = me

	function ear.begin(name: string)
		r = { name = name, from = env.now, heard = {}, seen = {}, now = {}, most = 0, mostAt = 0, holes = {}, silences = {}, cues = {} }
		eye, emitted = nil, 0
		table.clear(lights)
		table.clear(lately)
		table.clear(words)
		return r
	end
	function ear.now(): any
		return r
	end
	function ear.mark(what: string)
		if r then
			seen(what)
		end
	end
	function ear.music(what: string)
		if r then
			table.insert(r.cues, { t = at(), what = what })
		end
	end
	function ear.frame()
		if not r then
			return
		end
		-- the sounds that go on
		local keep, n = {}, 0
		for _, e in r.now do
			local on = there(e.s) and (if e.loop then of(e.s).on_ == true else at() - e.t < e.ring)
			if on then
				local v = level(e.s)
				e.top = math.max(e.top, v)
				if v > 0.004 then
					n += 1
				end
				table.insert(keep, e)
			else
				e.over = at()
			end
		end
		r.now = keep
		if n > r.most then
			r.most, r.mostAt = n, at()
		end
		-- (what is heard at this moment: silence is none of it)
		if n == 0 then
			r.hush = r.hush or at()
		elseif r.hush then
			table.insert(r.silences, { r.hush, at() })
			r.hush = nil
		end
		-- the camera
		local cam = env.camera.CFrame
		if eye then
			local far = (cam.Position - eye.Position).Magnitude
			local turn = math.deg(math.acos(math.clamp(cam.LookVector:Dot(eye.LookVector), -1, 1)))
			if far > 12 or turn > 24 then
				seen("cut")
			end
		end
		eye = cam
		-- a burst
		if emitted >= 14 then
			-- (what goes on puffing on its own, a few times a second, is one thing: the first of them is heard)
			local who = table.concat(by, " < ")
			local before = lately[who]
			lately[who] = at()
			if not before or at() - before > 0.6 then
				seen("burst", emitted .. "  " .. who)
			end
		end
		emitted, most, by = 0, 0, {}
		-- a flash
		for _, d in env.workspace:GetDescendants() do
			if d.ClassName == "PointLight" then
				-- (a lamp that is put out for want of room and lit again is no flash; the pool's own flares are)
				local flare = d.Name == "FlareLight" or d.Parent ~= nil and d.Parent.Name == "FlareLight"
				local was, b = lights[d], if d.Enabled or not flare then d.Brightness * math.min(1, d.Range / 20) else 0
				if (was or (if flare then 0 else b)) + 2.5 < b then
					local p = d.Parent
					seen("flash", string.format("%.1f %s < %s", b, if p then p.Name else "?", if p and p.Parent then p.Parent.Name else "?"))
				end
				lights[d] = b
			end
		end
		-- words
		for _, d in env.playerGui:GetDescendants() do
			-- (a name, not the small line under it)
			if d.ClassName == "TextLabel" and #d.Text > 2 and (d.TextScaled or d.TextSize >= 26) and not string.find(string.lower(d.Text), "any key") then
				local up = if d.TextTransparency < 0.5 and d.Visible then d.Text else ""
				if up ~= "" and words[d] ~= up then
					seen("words", string.sub(string.gsub(up, "%s+", " "), 1, 26))
				end
				words[d] = up
			end
		end
	end
	function ear.stop(): any
		if r.hush then
			table.insert(r.silences, { r.hush, at() })
		end
		r.long = at()
		-- (what is drawn in its last instant belongs to what comes after it)
		for i = #r.seen, 1, -1 do
			if r.seen[i].t > r.long - 0.15 then
				table.remove(r.seen, i)
			end
		end
		for _, b in r.seen do
			local best = math.huge
			for _, e in r.heard do
				if not e.song and math.abs(e.t - b.t) < math.abs(best) then
					best = e.t - b.t
				end
			end
			b.off = best
			-- (a cut is heard only where it is meant to be: what lies under it goes on over it)
			if math.abs(best) > (if b.what == "words" then 0.35 else Ear.LATE) and b.what ~= "cut" then -- (letters take a moment to come up)
				table.insert(r.holes, b)
			end
		end
		local out = r
		r = nil
		return out
	end
	return ear
end

function Ear.print(r: any, long: boolean?)
	local lines = {}
	for _, e in r.heard do
		table.insert(lines, { e.t, string.format("  %6.2f  %-26s %4.2f x%.2f%s", e.t, e.name, e.top, e.pitch, if e.song then "  (music)" elseif e.loop then string.format("  .. %s", if e.over then string.format("%.2f", e.over) else "end") else "") })
	end
	for _, b in r.seen do
		table.insert(lines, { b.t - 0.001, string.format("  %6.2f                                             %s%s%s", b.t, string.upper(b.what), if b.how then " " .. (if type(b.how) == "number" then string.format("%.0f", b.how) else tostring(b.how)) else "", if math.abs(b.off) > Ear.LATE then "   << nothing heard" else "") })
	end
	for _, c in r.cues do
		table.insert(lines, { c.t, string.format("  %6.2f  music: %s", c.t, c.what) })
	end
	table.sort(lines, function(a, b)
		return a[1] < b[1]
	end)
	if long then
		for _, l in lines do
			print(l[2])
		end
	end
	local hush, hushAt = 0, 0
	for _, s in r.silences do
		if s[2] - s[1] > hush then
			hush, hushAt = s[2] - s[1], s[1]
		end
	end
	print(string.format("%-28s %5.1f s  %3d sounds  %2d at once (%.1f)  %3d seen, %2d with nothing heard  longest silence %.2f s (%.1f)  music: %d", r.name, r.long, #r.heard, r.most, r.mostAt, #r.seen, #r.holes, hush, hushAt, #r.cues))
end
-- LISTEN TO WHAT ANY TEST PLAYS: EAR=1 (or EAR=long) before a test that plays scenes through client/Cinematics
-- writes down each of them as it ends (tests/stage_env calls this as the director is loaded)
function Ear.over(env: any, Cine: any, long: boolean?)
	local ear = Ear.new(env)
	local Snd = env.load("SceneSfx")
	Snd._now = function()
		return env.now
	end
	local U = env.load("UiSounds")
	local mine: { any } = {}
	local play = U.play
	U.play = function(name, ...)
		table.insert(mine, { env.now, name })
		return play(name, ...)
	end
	local on: string?, from = nil, 0
	local function open(kind: any, d: any)
		on, from = tostring(kind) .. " " .. tostring(d.film or d.staging or d.way or d.rank or ""), env.now
		table.clear(mine)
		ear.begin(on)
	end
	-- (from before it starts: what lies under it is laid at once)
	local start = Cine.play
	Cine.play = function(d, ...)
		if not Cine.current() and type(d) == "table" then
			open(d.kind, d)
		end
		return start(d, ...)
	end
	local step = env.step
	env.step = function(dt)
		local cur = Cine.current()
		if cur and not on then
			open(cur.kind, cur.data or {})
		elseif on and not cur then
			ear.stop() -- (it never came up)
			on = nil
		end
		step(dt)
		if on then
			ear.frame()
			if not Cine.current() then
				local r = ear.now()
				for _, u in mine do
					table.insert(r.heard, { t = u[1] - from, name = "ui " .. u[2], vol = 0.3, top = 0.3, pitch = 1, ring = 0.6 })
				end
				ear.stop()
				Ear.print(r, long)
				for _, b in Ear.judge(r, { voices = 28, quiet = 1.5 }) do
					print("  EAR   " .. on .. ": " .. b)
				end
				on = nil
			end
		end
	end
end
-- what a scene should not have: { voices = 28, quiet = 1.5, late?, meant = { { from, to } } (quiet on purpose) }
function Ear.judge(r: any, o: any): { string }
	local bad = {}
	local function meant(t: number): boolean
		for _, m in o.meant or {} do
			if t >= m[1] - 0.01 and t <= m[2] + 0.01 then
				return true
			end
		end
		return false
	end
	for _, b in r.holes do
		if not meant(b.t) then
			table.insert(bad, string.format("%s at %.2f with nothing heard   %s", b.what, b.t, tostring(b.how or "")))
		end
	end
	for _, s in r.silences do
		if s[2] - s[1] > (o.quiet or 1.5) and not meant(s[1]) then
			table.insert(bad, string.format("%.1f s of silence from %.2f", s[2] - s[1], s[1]))
		end
	end
	if r.most > (o.voices or 28) then
		table.insert(bad, string.format("%d voices at once at %.2f", r.most, r.mostAt))
	end
	return bad
end
return Ear
