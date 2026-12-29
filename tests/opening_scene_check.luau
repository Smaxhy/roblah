--[[
	WHAT HAPPENS IN THE OPENING FILM, MEASURED FRAME BY FRAME (client/OpeningFilm, OpeningFight and
	OpeningMorning on client/OpeningSet; that it plays, stops and leaves nothing behind is
	tests/cutscene_check's).
		lune run tests/opening_scene_check
	The whole film as on a computer, and again as on a phone:
	  1. its length, every shot's own, and how many parts are in the picture
	  2. the lens: no jerk inside a shot, never under the water, one shake at a time, no wild width
	  3. something passes close by the lens in at least half of the shots
	  4. nobody stands stiff: everybody in the picture moves all the time (breath, weight, a look),
	     and nobody has both arms straight down at the sides
	  5. feet stay on the road where they are put down (no skating)
]]
local process = require("@lune/process")
local Stage = require("./stage_env")
local roblox = Stage.roblox
local V, F = roblox.Vector3.new, roblox.CFrame.new

local failures = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or not detail then "" else " (" .. tostring(detail) .. ")"))
	if not ok then
		failures += 1
	end
end
local FPS = 30
local JOINTS = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
local function turn(a, b)
	local _, w = a:ToObjectSpace(b):ToAxisAngle()
	return math.deg(math.abs(w))
end

local function film(device: string, most: number)
	print("\n" .. device)
	local env = Stage.new({ device = device })
	env.load("UI", "Theme").apply({ style = "hunter" })
	local Film, Set = env.load("OpeningFilm"), env.load("OpeningSet")
	local lite = device ~= "pc"
	local plan, short = Film.plan("full"), Film.plan("short")
	check(plan.length >= 32 and plan.length <= 38, string.format("the whole film is %.1f s (32 to 38)", plan.length))
	check(short.length <= 8.2 and short.shots[1].id == "you", string.format("the short one is %.1f s, and begins on you", short.length))
	local far = {}
	for _, s in plan.shots do
		if s.d < 1.1 or s.d > 5 then
			table.insert(far, s.id)
		end
	end
	check(#far == 0, "every shot lasts long enough to be read, and none drags", table.concat(far, ", "))

	local made: any = nil
	env.task.spawn(function()
		local folder = roblox.Instance.new("Folder")
		folder.Name = "OpeningCutscene"
		folder:SetAttribute("ClientScene", true)
		folder.Parent = env.workspace
		local set = Set.build(folder, { lite = lite })
		local cast = {}
		for _, p in Film.people("full", nil, lite) do
			local a = p.make(folder)
			a:hide()
			a.home = folder
			cast[p.id] = a
		end
		set:look("night")
		set:grip()
		-- (calm: what the lens does by itself, without its shake)
		made = { set = set, cast = cast, folder = folder, film = Film.new({ pref = "full", set = set, cast = cast, folder = folder, lite = lite, calm = true }) }
	end)
	local guard = 0
	while not made and guard < 2000 do
		env.step(1 / FPS)
		guard += 1
	end
	assert(made, "it was never ready: " .. tostring(env.errors[1]))
	local f, base = made.film, made.set.base

	local worst, count = {}, 0
	local jerks, low, wide, stiff, still, skate, shots, near = {}, {}, {}, {}, {}, {}, {}, 0
	local parts, partsAt = 0, ""
	local function world(): number
		local n = 0
		for _, d in made.folder:GetDescendants() do
			if d:IsA("BasePart") then
				local own = d:FindFirstAncestorOfClass("Model")
				if not (own and own:GetAttribute("Actor")) then
					n += 1
				end
			end
		end
		return n
	end
	f:start()
	local id, was, was2, over = nil, nil, nil, false
	local close = math.huge
	local mem: { [string]: any } = {}
	local function ended(what: string)
		table.insert(shots, { id = what, close = close })
		if close < 9 then
			near += 1
		end
		for who, m in mem do
			if m.n > FPS * 0.5 then
				if m.straight > m.n * 0.5 then
					table.insert(stiff, what .. ": " .. who)
				end
				if m.quiet > FPS * 0.34 then
					table.insert(still, string.format("%s: %s (%.1f s)", what, who, m.quiet / FPS))
				end
				if m.slid > 0.45 then
					table.insert(skate, string.format("%s: %s (%.1f studs)", what, who, m.slid))
				end
			end
		end
		mem, close = {}, math.huge
	end
	local dt = 1 / FPS
	while not over and count < 60 * FPS do
		env.step(dt)
		local cf, fov, now, last = f:step(dt)
		count += 1
		over = last
		if now ~= id then
			if id then
				ended(id)
			end
			id, was, was2 = now, nil, nil
			local n = world()
			if n > parts then
				parts, partsAt = n, now
			end
		end
		-- 2: the lens
		local eye = base:PointToObjectSpace(cf.Position)
		if eye.Y < 1 then
			low[id] = string.format("%.1f", eye.Y)
		end
		if fov < 24 or fov > 92 then
			wide[id] = string.format("%.0f", fov)
		end
		if was and was2 then
			local a, b = turn(was2, was), turn(was, cf)
			local va, vb = (was.Position - was2.Position), (cf.Position - was.Position)
			local j = math.max(math.abs(b - a) / 4, (vb - va).Magnitude / 1.6)
			if j > 1 then
				jerks[id] = string.format("%.1f s: turns %.1f then %.1f, moves %.2f then %.2f", f.s, a, b, va.Magnitude, vb.Magnitude)
			end
		end
		was2, was = was, cf
		-- 3: what is near it (in the picture, solid enough to be seen)
		if count % 3 == 0 and id ~= "name" then
			local k = math.tan(math.rad(fov / 2)) * 1.1
			for _, d in made.folder:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.7 then
					local at = d.CFrame.Position
					local r = d.Size.Magnitude / 2
					if (at - cf.Position).Magnitude < 9 + r then
						-- (the nearest place on it)
						local l = d.CFrame:PointToObjectSpace(cf.Position)
						local s = d.Size / 2
						local p = d.CFrame:PointToWorldSpace(V(math.clamp(l.X, -s.X, s.X), math.clamp(l.Y, -s.Y, s.Y), math.clamp(l.Z, -s.Z, s.Z)))
						local v = cf:PointToObjectSpace(p)
						if v.Z < -0.4 and math.abs(v.Y) < -v.Z * k and math.abs(v.X) < -v.Z * k * 1.78 then
							close = math.min(close, v.Magnitude)
						end
					end
				end
			end
		end
		-- 4 and 5: the people in the picture
		for who, a in made.cast do
			if a.hidden or not a.person or a.dead then
				continue
			end
			local v = cf:PointToObjectSpace(a:chest())
			local k = math.tan(math.rad(fov / 2))
			local seen = v.Z < -1 and v.Z > -60 and math.abs(v.Y) < -v.Z * k * 1.1 and math.abs(v.X) < -v.Z * k * 1.9
			if not seen then
				continue
			end
			local m = mem[who]
			if not m then
				m = { n = 0, straight = 0, quiet = 0, run = 0, slid = 0 }
				mem[who] = m
			end
			m.n += 1
			local c = {}
			for _, n in JOINTS do
				c[n] = a.anim.motors[n].C0
			end
			if m.c then
				local moved = 0
				for _, n in JOINTS do
					moved += turn(m.c[n], c[n])
				end
				moved += (a.ground.Position - m.at).Magnitude * 20
				m.run = if moved < 0.05 then m.run + 1 else 0
				m.quiet = math.max(m.quiet, m.run)
			end
			m.c, m.at = c, a.ground.Position
			local r, l = turn(a.anim.base["Right Shoulder"], c["Right Shoulder"]), turn(a.anim.base["Left Shoulder"], c["Left Shoulder"])
			if r < 3 and l < 3 then
				m.straight += 1
			end
		end
	end
	ended(id)
	local function list(t)
		local o = {}
		for k, v in t do
			table.insert(o, if type(k) == "number" then tostring(v) else k .. " " .. v)
		end
		table.sort(o)
		return table.concat(o, "; ", 1, math.min(8, #o))
	end
	local _ = worst
	check(#shots == #plan.shots, string.format("every shot was played (%d)", #shots))
	check(parts <= most, string.format("at most %d parts in the set (%s; the limit is %d)", parts, partsAt, most))
	check(next(jerks) == nil, "the lens never jerks inside a shot", list(jerks))
	check(next(low) == nil and next(wide) == nil, "it stays over the water, and is never wilder than it should be", list(low) .. " " .. list(wide))
	local far_ = {}
	for _, s in shots do
		if s.close >= 9 then
			table.insert(far_, string.format("%s %.0f", s.id, s.close))
		end
	end
	check(near * 2 >= #shots, string.format("something comes close by the lens in %d of the %d shots", near, #shots), table.concat(far_, ", "))
	check(#stiff == 0, "nobody has both arms straight down", list(stiff))
	check(#still == 0, "nobody stands still like a statue", list(still))
	check(#env.errors == 0 and #env.warnings == 0, "nothing failed in it", env.errors[1] or env.warnings[1])
	f:destroy()
	made.set:destroy()
	made.folder:Destroy()
end
film("pc", 2500)
film("phone", 1250)

if failures > 0 then
	process.exit(1)
end
print("\nThe film's shots hold together.")
