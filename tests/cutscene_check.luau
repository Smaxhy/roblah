--[[
	THE OPENING, PLAYED START TO FINISH, AND STOPPED AT EVERY MOMENT (client/OpeningCutscene).
		lune run tests/cutscene_check
	On the whole client's real modules over a fake clock (tests/stage_env): the film's own bridge, the
	game's own people and the giant, their poses. (What happens in it, frame by frame: how close, how
	still, how many parts: tests/opening_scene_check.)
	  1. both cuts play to the end with nothing failing, in the time they say (full 32 to 38 s, short
	     about 8), and leave nothing behind: camera, light, music, people, screen, the menu's city back
	  2. SKIP works at every moment: in every shot of both, and while it is still getting ready, by the
	     button, a key and a pad
	  3. nobody stands in anybody, and the camera is never inside a wall or a body, in any frame
	  4. a part of it that breaks (no people, a broken frame) still ends, camera given back
	  6. nobody is seen half made: they are dressed in the wings first; late, the short cut or none
	  5. the words on it are few and short; the name is the game's
]]

local process = require("@lune/process")
local Stage = require("./stage_env")
local roblox = Stage.roblox
local Vector3 = roblox.Vector3

local failures = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or not detail then "" else " (" .. tostring(detail) .. ")"))
	if not ok then
		failures += 1
	end
end

local env = Stage.new({ device = "pc" })
env.load("UI", "Theme").apply({ style = "hunter" })
-- (everyone the film builds stays the plain R6 character: looked at every couple of seconds)
local watch = require("./r6_watch")(env.hunter("R6Rig"))
local Actors = env.load("Actors")
local people = {}
local realPerson, realMonster = Actors.person, Actors.monster
local broken = false
Actors.person = function(...)
	if broken then
		return nil
	end
	local a = realPerson(...)
	table.insert(people, a)
	return a
end
Actors.monster = function(...)
	local a = realMonster(...)
	table.insert(people, a)
	return a
end
local Opening = env.load("OpeningCutscene")
local Skyline = env.load("BackdropSkyline")
local FPS = 20
-- (the camera as the game had it before the film)
local Type = roblox.Enum.CameraType
env.camera.CameraType, env.camera.FieldOfView = Type.Custom, 70
local function held()
	return env.camera.CameraType ~= Type.Custom or math.abs(env.camera.FieldOfView - 70) > 1e-3
end

-- plays it; onFrame(t since the first frame, skip) may stop it. Gives { t = how long, ended, words }
local function play(pref, onFrame, limit, opts)
	table.clear(people)
	local r = { words = {}, ended = false }
	local began = nil
	env.task.spawn(function()
		Opening.play(pref, nil, function()
			began = began or env.now
			r.began = began
		end, opts)
		r.ended = true
		r.t = env.now - (began or env.now)
	end)
	local stop = env.now + (limit or 60)
	while not r.ended and env.now < stop do
		env.step(1 / FPS)
		local gui = env.playerGui:FindFirstChild("OpeningCutsceneGui")
		local cap = gui and gui:FindFirstChild("Caption")
		if cap and cap.Text ~= "" then
			if not began then
				r.waiting = cap.Text -- (said over the dark while it's set up: not one of the film's lines)
			elseif cap.Text ~= r.waiting then
				r.words[cap.Text] = true
			end
		end
		local w = gui and gui:FindFirstChild("Word", true)
		if w then
			r.logo = w:GetAttribute("Says")
		end
		if began and onFrame and not r.ended then
			onFrame(env.now - began)
		end
	end
	return r
end
local clock = env.lighting.ClockTime
local function leftovers()
	env.run(3, FPS)
	local out = {}
	if held() then
		table.insert(out, "the camera is still held")
	end
	for _, name in { "OpeningCutscene", "OpeningWings" } do
		if env.workspace:FindFirstChild(name) then
			table.insert(out, "its set and people (" .. name .. ")")
		end
	end
	for _, d in env.lighting:GetDescendants() do
		if string.sub(d.Name, 1, 7) == "Opening" then
			table.insert(out, "its light")
		end
	end
	if math.abs(env.lighting.ClockTime - (clock or env.lighting.ClockTime)) > 1e-3 then
		table.insert(out, "its hour of the day")
	end
	if Skyline.isReady() and not env.workspace:FindFirstChild("LifeSimSkyline") then
		table.insert(out, "the menu's city is still away")
	end
	if env.playerGui:FindFirstChild("OpeningCutsceneGui") then
		table.insert(out, "its screen")
	end
	if env.services.SoundService and env.services.SoundService:FindFirstChild("OpeningMusic") then
		table.insert(out, "its music")
	end
	return out
end

-- ── 1 and 3: the whole of it, measured ──
for _, pref in { "full", "short" } do
	local plan = Opening.plan(pref)
	local touching, inside, close = {}, {}, {}
	local frames, solid = 0, {}
	local eyeWas = Vector3.zero
	local r = play(pref, function(t)
		frames += 1
		local up = {}
		for _, a in people do
			if a.person and a.model.Parent and a.model.Parent.Name == "OpeningCutscene" then
				table.insert(up, a)
			end
		end
		for i, a in up do
			for j = i + 1, #up do
				local b = up[j]
				local d = a.ground.Position - b.ground.Position
				-- (a child sits on somebody's shoulders)
				if math.abs(d.Y) < 2.4 * math.min(a.scale, b.scale) and Vector3.new(d.X, 0, d.Z).Magnitude < 1.05 * (a.scale + b.scale) then
					touching[a.model.Name .. "/" .. b.model.Name] = string.format("%.1f s", t)
				end
			end
		end
		if frames % (FPS * 2) == 7 then
			watch.look()
		end
		local eye = env.camera.CFrame.Position
		for _, a in up do
			if (eye - a:chest()).Magnitude < 1.5 * a.scale or (eye - (a.ground * roblox.CFrame.new(0, 4.5 * a.scale, 0)).Position).Magnitude < 1.1 * a.scale then
				close[a.model.Name] = string.format("%.1f s", t)
			end
		end
		-- (what stands near the lens: looked for twice a second and at every cut, measured every frame)
		if frames % 10 == 1 or (eye - eyeWas).Magnitude > 6 then
			solid = {}
			local root = env.workspace:FindFirstChild("OpeningCutscene")
			local set = root and root:FindFirstChild("OpeningSet")
			for _, d in (set and set:GetDescendants()) or {} do
				if d:IsA("BasePart") and d.Transparency < 0.6 and d.Size.Magnitude > 1.5 and (d.CFrame.Position - eye).Magnitude < d.Size.Magnitude / 2 + 25 then
					table.insert(solid, d)
				end
			end
		end
		eyeWas = eye
		for _, p in solid do
			-- (the night is taken away as the morning comes)
			local there, l, s = pcall(function()
				return p.CFrame:PointToObjectSpace(eye), p.Size / 2
			end)
			if there and math.abs(l.X) < s.X + 0.15 and math.abs(l.Y) < s.Y + 0.15 and math.abs(l.Z) < s.Z + 0.15 then
				inside[p.Name] = string.format("%.1f s", t)
			end
		end
	end)
	local function list(t)
		local o = {}
		for k, v in t do
			table.insert(o, k .. " at " .. v)
		end
		return if #o > 0 then ": " .. table.concat(o, ", ") else ""
	end
	check(r.ended and math.abs((r.t or 99) - plan.length) < 1.2, string.format("%s plays to the end in %.1f s (planned %.1f)", pref, r.t or -1, plan.length))
	check(if pref == "full" then plan.length >= 32 and plan.length <= 38 else plan.length <= 8.2, "and that's as long as it should be")
	check(next(touching) == nil, "nobody stands in anybody" .. list(touching))
	check(next(inside) == nil, "the camera is never inside a wall" .. list(inside))
	check(next(close) == nil, "nor in a body" .. list(close))
	check(r.logo == "BITLEVELING", "it ends on the name")
	local n, long = 0, 0
	for w in r.words do
		n += 1
		long = math.max(long, #w)
	end
	check(n == (if pref == "full" then 3 else 1) and long <= 44, string.format("few words (%d lines, the longest %d letters)", n, long))
	local left = leftovers()
	check(#left == 0, "nothing is left behind" .. (if #left > 0 then ": " .. table.concat(left, ", ") else ""))
end
check(#env.warnings == 0 and #env.errors == 0, "no cue failed" .. (if #env.warnings + #env.errors > 0 then ": " .. tostring(env.warnings[1] or env.errors[1]) else ""))

watch.done(check, "the film's people", 9)

-- ── 2: stopped at every moment ──
do
	local bad = {}
	local tries = 0
	local function try(name, pref, from, after)
		tries += 1
		local pressed, seen = nil, nil
		local ended = false
		env.task.spawn(function()
			Opening.play(pref, nil, function()
				seen = seen or env.now
			end, { from = from })
			ended = true
		end)
		local t0, stop = env.now, env.now + 25
		while not ended and env.now < stop do
			env.step(1 / FPS)
			-- (after: seconds into the shot; nil: while it is still black, getting ready)
			if not pressed and (if after then seen and env.now - seen >= after else env.now - t0 >= 0.1) then
				pressed = env.now
				local gui = nil
				for _, g in env.playerGui:GetChildren() do
					if g.Name == "OpeningCutsceneGui" then
						gui = g -- (the last: the one before may still be fading out)
					end
				end
				local way = tries % 3
				if way == 0 then
					env.press(gui.Skip)
				elseif way == 1 then
					env.key(roblox.Enum.KeyCode.Space)
				else
					env.key(roblox.Enum.KeyCode.ButtonA, roblox.Enum.UserInputType.Gamepad1)
				end
			end
		end
		local took = env.now - (pressed or 0)
		if not ended or not pressed or took > 0.5 or held() then
			table.insert(bad, string.format("%s (%.2f s)", name, took))
		end
	end
	for _ = 1, 3 do
		try("getting ready", "full", nil, nil) -- (each way of pressing)
	end
	for _, pref in { "full", "short" } do
		for i, s in Opening.plan(pref).shots do
			if s.id ~= "name" and (pref == "short" or i % 2 == 1) then
				try(pref .. " " .. s.id, pref, s.id, if i % 4 == 1 then 0.05 else s.d * 0.6)
			end
		end
	end
	local left = leftovers()
	check(#bad == 0 and #left == 0, string.format("skip works at every moment (%d tried: button, key, pad), and gives the camera back", tries) .. (if #bad > 0 then ": not " .. table.concat(bad, ", ") else "") .. (if #left > 0 then ": left " .. table.concat(left, ", ") else ""))
end

-- ── 4: broken ──
do
	broken = true
	local r = play("full", nil, 60)
	broken = false
	local left = leftovers()
	check(r.ended and #left == 0, "with nobody to build, it still ends and gives the camera back")
	local Set = env.load("OpeningSet")
	local step = Set.step
	local n = 0
	Set.step = function(self, dt, eye)
		n += 1
		if n > 40 then
			error("a broken frame")
		end
		return step(self, dt, eye)
	end
	r = play("short", nil, 40)
	Set.step = step
	left = leftovers()
	check(r.ended and #left == 0, "with a frame that breaks, it still ends and gives the camera back")
end

-- ── 6: nobody is shown half made ──
-- (on a real client the clothes and the body are meshes made over many frames, and only for somebody
-- who is in the game: client/Actors keeps whoever isn't on yet in the wings, not nowhere)
do
	local Ready = env.load("FigureReady")
	local count = Ready.count
	local nowhere, unready, seen = 0, 0, 0
	local dressedAt = {}
	-- (each takes three seconds in the game to be dressed, and starts over when it's taken out of it)
	Ready.count = function(m)
		local at = m
		while at and at ~= env.playerGui and at ~= env.workspace do
			at = at.Parent
		end
		if not at then
			dressedAt[m] = nil
			nowhere += 1
			return 0, 10
		end
		dressedAt[m] = dressedAt[m] or env.now
		return math.min(10, math.floor((env.now - dressedAt[m]) / 0.3)), 10
	end
	local prep = Opening.prepare("full")
	for _ = 1, 20 * 12 do
		env.step(1 / 20)
		if prep.whole("full") then
			break
		end
	end
	check(prep.whole("full") and #prep.need == 9, string.format("made ready under the loading screen: the %d it needs whole, in the wings, and %d more", #prep.need, #prep.all - #prep.need), prep.why)
	local hung = {}
	for id, a in prep.cast do
		local ok, why = a:whole()
		if not ok then
			table.insert(hung, id .. " " .. tostring(why))
		end
	end
	check(#hung == 0, "each has six limbs on their joints and an anchored root " .. table.concat(hung, ", "))
	local r = play("full", function()
		for _, a in prep.all do
			if not a.hidden and a.model.Parent then -- (the beast, once it's shattered, is gone)
				seen += 1
				-- (clothes and a body are a person's; a monster has its model, or it isn't whole)
				local d, t = 1, 1
				if a.person then
					d, t = Ready.count(a.model)
				elseif not a:whole() then
					d = 0
				end
				if d < t then
					unready += 1
				end
			end
		end
	end, 60, { prep = prep })
	check(r.ended and r.t > 30 and seen > 500 and unready == 0 and nowhere == 0, string.format("the whole film: nobody on screen half made, in any frame (%d looks, %d not whole, %d out of the game)", seen, unready, nowhere))
	-- the others are late: the short cut, which only needs you
	Ready.count = function(m)
		return if m.Name == "You" then 10 else 4, 10
	end
	r = play("full", nil, 60)
	check(r.ended and r.t > 5 and r.t < 9, string.format("the others aren't whole in time: the short cut (%.1f s)", r.t or -1))
	-- nobody is whole: no film
	Ready.count = function()
		return 4, 10
	end
	local t0 = env.now
	r = play("full", nil, 60)
	check(r.ended and r.t < 1 and env.now - t0 < 14, string.format("nobody is whole in time: straight on, nothing shown (%.1f s)", env.now - t0))
	Ready.count = count
	local left = leftovers()
	check(#left == 0, "and nothing is left behind " .. table.concat(left, ", "))
	table.clear(env.warnings)
end

if failures > 0 then
	process.exit(1)
end
print("\nThe opening plays, stops when asked, and always gives the camera back.")
