--[[
	THE OPENING, PLAYED START TO FINISH, AND STOPPED AT EVERY MOMENT (client/OpeningCutscene).
		lune run tests/cutscene_check
	On the whole client's real modules over a fake clock (tests/stage_env): the skyline's city, the
	game's own people and beasts, their poses.
	  1. both cuts play to the end with nothing failing, in the time they say (full about 25 s,
	     short under 8), and leave nothing behind: camera, light, music, people, screen
	  2. SKIP works at every moment: every half second of both, by the button, a key and a pad
	  3. nobody stands in anybody, no car or other moving thing is on the road with them, and the
	     camera is never inside a wall or a body, in any frame
	  4. a part of it that breaks (no people, a broken cue) still ends, camera given back
	  5. the words on it are few and short; the name is the game's
]]

local process = require("@lune/process")
local Stage = require("./stage_env")
local roblox = Stage.roblox
local Vector3 = roblox.Vector3

local failures = 0
local function check(ok, msg)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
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

-- plays it; onFrame(t since the first frame, skip) may stop it. Gives { t = how long, ended, words }
local function play(pref, onFrame, limit)
	table.clear(people)
	local r = { words = {}, ended = false }
	local began = nil
	env.task.spawn(function()
		Opening.play(pref, nil, function()
			began = began or env.now
		end)
		r.ended = true
		r.t = env.now - (began or env.now)
	end)
	local stop = env.now + (limit or 60)
	while not r.ended and env.now < stop do
		env.step(1 / FPS)
		local gui = env.playerGui:FindFirstChild("OpeningCutsceneGui")
		local cap = gui and gui:FindFirstChild("Caption")
		if cap and cap.Text ~= "" then
			r.words[cap.Text] = true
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
local function leftovers()
	env.run(3, FPS)
	local out = {}
	if Skyline.held() then
		table.insert(out, "the camera is still held")
	end
	if env.workspace:FindFirstChild("OpeningCutscene") then
		table.insert(out, "its people")
	end
	if env.lighting:FindFirstChild("OpeningGrade") then
		table.insert(out, "its light")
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
local function radius(a)
	return if a.person then 1.15 * a.scale else 3.2
end
-- (every solid part of the city near the shots, for the camera; and what moves among them)
local function cityParts()
	local out = {}
	local root = env.workspace:FindFirstChild("LifeSimSkyline")
	for _, d in (root and root:GetDescendants()) or {} do
		if d:IsA("BasePart") and d.Transparency < 0.6 and d.Size.Magnitude > 1.5 then
			table.insert(out, d)
		end
	end
	return out
end
for _, pref in { "full", "short" } do
	local plan = Opening.plan(pref)
	local touching, inside, close = {}, {}, {}
	local solid, at0 = nil, nil
	local frames, moved = 0, {}
	local r = play(pref, function(t)
		frames += 1
		local up = {}
		for _, a in people do
			if a.model.Parent and a.model.Parent.Name == "OpeningCutscene" then
				table.insert(up, a)
			end
		end
		for i, a in up do
			for j = i + 1, #up do
				local b = up[j]
				local d = a.ground.Position - b.ground.Position
				if math.abs(d.Y) < 5 and Vector3.new(d.X, 0, d.Z).Magnitude < radius(a) + radius(b) then
					touching[a.model.Name .. "/" .. b.model.Name] = string.format("%.1f s", t)
				end
			end
		end
		if frames % (FPS * 2) == 7 then
			watch.look()
		end
		local eye = env.camera.CFrame.Position
		for _, a in up do
			local d = eye - a:chest()
			if d.Magnitude < 1.7 * a.scale then
				close[a.model.Name] = string.format("%.1f s", t)
			end
		end
		if frames % 6 == 1 then
			solid = solid or cityParts()
			for _, p in solid do
				local l = p.CFrame:PointToObjectSpace(eye)
				local s = p.Size / 2
				if math.abs(l.X) < s.X + 0.2 and math.abs(l.Y) < s.Y + 0.2 and math.abs(l.Z) < s.Z + 0.2 then
					inside[p.Name] = string.format("%.1f s", t)
				end
			end
		end
		-- (what moves: compared each second)
		if frames % FPS == 1 then
			local now = {}
			for i, p in solid or {} do
				now[i] = p.CFrame.Position
				local was = at0 and at0[i]
				if was and (was - now[i]).Magnitude > 0.5 and now[i].Y - Skyline.point(0, 0, 0).Y < 20 then
					local near = Skyline.point(600, 0, 735) - now[i]
					if Vector3.new(near.X, 0, near.Z).Magnitude < 55 then
						moved[p.Name] = string.format("%.1f s", t)
					end
				end
			end
			at0 = now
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
	check(if pref == "full" then plan.length <= 27 else plan.length <= 8, "and that's short enough")
	check(next(touching) == nil, "nobody stands in anybody" .. list(touching))
	check(next(inside) == nil, "the camera is never inside a wall" .. list(inside))
	check(next(close) == nil, "nor in a body" .. list(close))
	check(next(moved) == nil, "nothing else moves on the road with them" .. list(moved))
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
	for _, pref in { "full", "short" } do
		local plan = Opening.plan(pref)
		local t = 0
		while t < plan.length - 2 do
			tries += 1
			local at, pressed = t, nil
			local r = play(pref, function(now)
				if not pressed and now >= at then
					pressed = env.now
					local gui = env.playerGui:FindFirstChild("OpeningCutsceneGui")
					local way = tries % 3
					if way == 0 then
						env.press(gui.Skip)
					elseif way == 1 then
						env.key(roblox.Enum.KeyCode.Space)
					else
						env.key(roblox.Enum.KeyCode.ButtonA, roblox.Enum.UserInputType.Gamepad1)
					end
				end
			end)
			local took = env.now - (pressed or 0)
			if not r.ended or not pressed or took > 0.5 or Skyline.held() then
				table.insert(bad, string.format("%s at %.1f s (%.2f s)", pref, at, took))
			end
			t += if pref == "full" then 1 else 0.5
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
	local step = Actors.step
	local n = 0
	Actors.step = function(self, dt)
		n += 1
		if n > 200 then
			error("a broken frame")
		end
		return step(self, dt)
	end
	r = play("short", nil, 40)
	Actors.step = step
	left = leftovers()
	check(r.ended and #left == 0, "with a body that breaks every frame, it still ends and gives the camera back")
end

if failures > 0 then
	process.exit(1)
end
print("\nThe opening plays, stops when asked, and always gives the camera back.")
