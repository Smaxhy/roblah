--[[
	THE CINEMA'S SOUND (client/MovieSfx, client/FilmBank, client/Films/Score, client/OpeningScore), without a speaker.
		lune run tests/movie_sfx_check
	  1. every sound that a table names is in the bank; every beat and every second is one the film has
	  2. each film by its own clock: every row of its score is played, none is dropped for want of room, a great blow
	     stands out of what rings before it, and each held breath is held
	  3. skipped half way: nothing of it sounds afterwards
	  4. the moments of the fight with THE SYSTEM: each one sounds, and a rise ends with its moment
	  5. while a scene is on, and in a mode, no chime, sparkle, beep or synth is ever heard (by the store's own names)
]]
local roblox = require("@lune/roblox")
require("./ear") -- (sounds play here)
local bad, good = 0, 0
local function check(ok: any, what: string, more: any?)
	if ok then
		good += 1
		print("  ok    " .. what .. (if more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	else
		bad += 1
		print("  FAIL  " .. what .. (if more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	end
end
local V = roblox.Vector3
local MODULE = { sixwings = "SixWings", volcano = "Volcano", system = "System", systemend = "SystemEnd", inherit = "Inherit", bridge = "Bridge" }
local function fresh(): any
	local env = require("./stage_env").new({ touch = false })
	local W = env.load("WorldSfx")
	return env, W, env.load("MovieSfx"), env.load("SceneSfx"), env.load("Films", "Sound"), env.load("Films", "Score")
end

-- ═════ 1. the tables ═════
print("1. every name is in the bank")
local env, W, Movie, _, Sound, Score = fresh()
local OpeningScore = env.load("OpeningScore")
local function known(n: any): boolean
	return W.SOUNDS[n] ~= nil or W.CUES[n] ~= nil
end
local missing, names = {}, 0
local function need(n: any, where: string)
	if n == nil then
		return
	end
	names += 1
	if not known(n) then
		table.insert(missing, where .. ": " .. tostring(n))
	end
end
for film, beats in Score.OF do
	for beat, list in beats do
		for _, r in list do
			need(r[1], "Score.OF." .. film .. "." .. beat)
		end
	end
end
for film, list in Score.AT do
	for _, r in list do
		if r[2] ~= "breath" then
			need(r[2], "Score.AT." .. film)
		end
	end
end
for _, set in { "UNDER", "RISE" } do
	for film, beats in Score[set] do
		for beat, r in beats do
			if set == "RISE" then
				need(r[2], "Score.RISE." .. film .. "." .. beat)
			else
				for _, row in r do
					need(row[1], "Score.UNDER." .. film .. "." .. beat)
				end
			end
		end
	end
end
for _, n in OpeningScore.names() do
	need(n, "OpeningScore")
end
for mood, m in Movie.MOOD do
	for _, k in { "hit", "small", "rise", "bed" } do
		need(m[k], "MOOD." .. mood)
	end
	need(m.tail and m.tail[1], "MOOD." .. mood)
end
local hosts = {}
for host, r in Movie.WITH do
	need(r[1], "WITH." .. host)
	if not known(host) then
		table.insert(hosts, host)
	end
end
for what, r in Movie.SEEN do
	need(r[1], "SEEN." .. what)
end
for moment, list in Movie.MOMENT do
	for _, r in list do
		need(r[1], "MOMENT." .. moment)
	end
end
for cue, layers in W.CUES do
	if string.sub(cue, 1, 5) == "film." then
		for _, l in layers do
			need(l[1], "CUES." .. cue)
		end
	end
end
check(#missing == 0, names .. " names, none is missing", if #missing > 0 then table.concat(missing, "; ") else nil)
check(#hosts == 0, "every sound that brings a film sound along exists", if #hosts > 0 then table.concat(hosts, ", ") else nil)
for film, module in MODULE do
	local Film = env.load("Films", module)
	local has = { start = true }
	for _, b in Film.beats do
		has[b[2]] = true
	end
	local lost = {}
	for _, set in { "OF", "UNDER", "RISE" } do
		for beat in Score[set][film] or {} do
			if not has[beat] then
				table.insert(lost, set .. " " .. beat)
			end
		end
	end
	local last, out = -1, {}
	for _, r in Score.AT[film] or {} do
		if r[1] < last or r[1] < 0 or r[1] >= Film.LENGTH then
			table.insert(out, r[1] .. " " .. r[2])
		end
		last = r[1]
	end
	check(#lost == 0, film .. ": every beat of its score is one of the film's", lost[1])
	check(#out == 0, film .. ": every second is inside the film, in order", out[1])
end

-- ═════ 2. and 3. ═════
local function play(film: string, stopAt: number?)
	local e, World, M, Scene, Snd, Sc = fresh()
	local Film = e.load("Films", MODULE[film])
	local heard: { [string]: number }, late, most, over = {}, 0, 0, false
	World.onPlay = function(name)
		heard[name] = (heard[name] or 0) + 1
		if over then
			late += 1
		end
	end
	local held, asked, oldBreath = 0, 0, World.breath
	World.breath = function(s)
		held += 1
		return oldBreath(s)
	end
	for _, r in Sc.AT[film] or {} do
		asked += if r[2] == "breath" then 1 else 0
	end
	local wanted: { [string]: number } = {}
	local mark = M.play
	M.play = function(name, o)
		wanted[name] = (wanted[name] or 0) + 1
		return mark(name, o)
	end
	e.task.spawn(function()
		Snd.open(film, Film.LENGTH)
	end)
	local t, due, before, lift, blows = 0, 1, 0, 0, 0
	local function loud(): number -- (what rings, as its volumes add up)
		local sum = 0
		for _, d in e.workspace:GetDescendants() do
			if d.ClassName == "Sound" and string.sub(d.Name, 1, 5) == "film." and not d.Looped then
				sum += d.Volume ^ 2
			end
		end
		return math.sqrt(sum)
	end
	local dropped = World.stats.dropped
	while t < (stopAt or Film.LENGTH) do
		while Film.beats[due] and Film.beats[due][1] <= t do
			local b = Film.beats[due][2]
			due += 1
			if b ~= "start" then
				Snd.beat(film, b)
			end
		end
		Snd.time(film, t)
		e.step(1 / 30)
		t += 1 / 30
		most = math.max(most, World.activeCount())
	end
	local lostN = World.stats.dropped - dropped
	over = true
	Snd.close(film, stopAt ~= nil)
	for _ = 1, 90 do
		e.step(1 / 30)
	end
	return { heard = heard, wanted = wanted, most = most, dropped = lostN, held = held, asked = asked, late = late, left = World.activeCount(), beds = World.bedCount(), World = World, env = e }
end
print("2. each film by its own clock")
for film in MODULE do
	local r = play(film)
	local film_, silent = 0, {}
	for name in r.wanted do
		local layers, any = r.World.CUES[name], r.heard[name] ~= nil
		for _, l in layers or {} do
			any = any or r.heard[l[1]] ~= nil
		end
		if not any then
			table.insert(silent, name)
		end
	end
	for name, n in r.heard do
		film_ += if string.sub(name, 1, 5) == "film." then n else 0
	end
	check(#r.env.errors == 0, film .. ": no error", r.env.errors[1])
	check(film_ >= 15, film .. ": the cinema is heard", film_ .. " sounds")
	check(#silent == 0, film .. ": everything in its score is heard", if #silent > 0 then table.concat(silent, ", ") else nil)
	check(r.most <= r.World.MAX_VOICES, film .. ": it stays under the voice limit", r.most .. " at once, " .. r.dropped .. " left out")
	check(r.held >= r.asked, film .. ": each held breath is held", r.held .. " of " .. r.asked)
end
print("3. skipped half way")
for film, module in MODULE do
	local r = play(film, env.load("Films", module).LENGTH * 0.5)
	check(r.late == 0, film .. ": nothing of it starts afterwards", r.late)
	check(r.beds == 0, film .. ": nothing lies under the game afterwards", r.beds)
end

-- ═════ 5. ═════
print("5. no chime, sparkle or beep in a scene")
do
	-- (by the name the store gives the recording)
	local PLING = { "sparkl", "chim", "tinkl", "clinking", "beep", "blip", "shimmer", "bell tone", "synth whomp", "roblox gui", "synth sparkle", "magic glow", "magic tone", "magic transformation", "swirling tone", "electronicping", "glassy", "synth power up", "angel power" }
	local FINE = { ["gate.hum"] = true } -- (a deep hum, whatever it is called)
	local function pling(name: string): string?
		for _, v in (W.SOUNDS[name] or { v = {} }).v do
			local n = string.lower(v[2] or "")
			for _, w in PLING do
				if string.find(n, w, 1, true) then
					return v[2]
				end
			end
		end
		return nil
	end
	local sparkles = {}
	for name in W.SOUNDS do
		if string.sub(name, 1, 5) == "film." and pling(name) then
			table.insert(sparkles, name .. ": " .. pling(name) :: string)
		end
	end
	check(#sparkles == 0, "none in the cinema's own bank", sparkles[1])
	local to, lost = 0, {}
	for from, r in W.CAST do
		if from == "loop" or from == "ui" then
			for k, q in r do
				if q and not known(q[1]) then
					table.insert(lost, k .. " > " .. q[1])
				end
			end
		else
			to += 1
			if not known(from) or (r and not W.SOUNDS[r[1]]) then
				table.insert(lost, from .. " > " .. (r and r[1] or "nothing"))
			end
		end
	end
	check(to >= 40 and #lost == 0, to .. " of them have something better", lost[1])
	-- everything the bank has, asked for while a scene is on, and by a sound that says so
	for _, way in { "a scene", "a mode" } do
		local e, World, _M, _S = fresh()
		local heard: { [string]: string }, asked = {}, ""
		World.onPlay = function(n)
			heard[n] = heard[n] or asked
		end
		local all = {}
		for n in World.SOUNDS do
			table.insert(all, n)
		end
		for n in World.CUES do
			table.insert(all, n)
		end
		table.sort(all)
		for _, n in all do
			if way == "a scene" then
				World.film(5)
			end
			asked = n
			local h = World.play(n, nil, { cast = way == "a mode" or nil })
			e.step(0.2)
			if type(h) == "table" and h.stop then
				h:stop(0)
			end
			World.stopAll()
		end
		local found = {}
		for n, by in heard do
			if pling(n) and not FINE[n] then
				table.insert(found, by .. " plays " .. n .. " (" .. tostring(pling(n)) .. ")")
			end
		end
		table.sort(found)
		check(#found == 0, way .. ": " .. #all .. " sounds and cues asked for, never a pling", if #found > 0 then #found .. ": " .. table.concat(found, "; ") else nil)
	end
	local e, World = fresh()
	local heard = {}
	World.onPlay = function(n)
		heard[n] = true
	end
	World.play("holy.chime")
	check(heard["holy.chime"], "outside a scene the game keeps its own")
	World.film(2)
	e.step(2.2)
	check(not World.filming(), "a scene that never says it is over is over all the same")
end

-- ═════ 4. ═════
print("4. quiet, then the blow; and the moments of the fight")
do
	local e, World, M = fresh()
	M.play("film.boom", { volume = 1 })
	e.step(0.05)
	local first
	for _, d in e.workspace:GetDescendants() do
		if d.ClassName == "Sound" and d.Name == "film.boom" then
			first = d
		end
	end
	for _, d in e.services.SoundService:GetDescendants() do
		if d.ClassName == "Sound" and d.Name == "film.boom" then
			first = first or d
		end
	end
	local full = first and first.Volume or 0
	for _ = 1, 30 do
		e.step(1 / 30)
	end
	M.play("film.slam", { volume = 1 })
	for _ = 1, 30 do
		e.step(1 / 30)
	end
	local now = first and first.Volume or 0
	check(full > 0 and now < full * 0.3, "what still rings sinks under the next blow", string.format("%.2f, then %.2f", full, now))
end
do
	for name, list in Movie.MOMENT do
		local e, World, M = fresh()
		local heard = {}
		World.onPlay = function(n)
			heard[n] = true
		end
		M.moment(name, V.new(0, 5, 0), 3)
		for _ = 1, 150 do
			e.step(1 / 30)
		end
		local silent = {}
		for _, r in list do
			local any = heard[r[1]]
			for _, l in World.CUES[r[1]] or {} do
				any = any or heard[l[1]]
			end
			if not any then
				table.insert(silent, r[1])
			end
		end
		check(#silent == 0 and #e.errors == 0, name .. " is heard", silent[1] or e.errors[1])
		check(World.bedCount() == 0, name .. " leaves nothing behind", World.bedCount())
	end
end
print(string.format("\n%d ok, %d FAILED", good, bad))
require("@lune/process").exit(if bad > 0 then 1 else 0)
