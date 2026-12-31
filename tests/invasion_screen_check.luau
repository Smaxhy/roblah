--[[
	THE MONARCH INVASION ON A PLAYER'S SCREEN (client/Invasion), six in a row, from the first warning to the plate:
		lune run tests/invasion_screen_check             a computer, and a weak phone
		lune run tests/invasion_screen_check -- phone    only the weak phone (pc: only the computer)
		lune run tests/invasion_screen_check -- words    only where the words stand, on four screens
		lune run tests/invasion_screen_check -- clear    only what lies between the camera and you
	  - the crack, the letters under it and the low plate never lie over each other
	  - while it is on: the words, the wide bar, the scene and its music are there, and nothing of it breaks
	  - a piece of a fallen house between the camera and you is seen through, and whole again when it isn't
	  - after it: the world, the screen, the light, the camera and the music are what they were before it
	  - after six in a row the memory is what it was after the third
	  - how many parts, beams and particle makers it puts on the screen at its worst moment
	What the screen is told is tests/invasion_tape.json: what one player heard in a real run on the test server
	(tools/bench/invasion_record).
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox") :: any
local Stage = require("./stage_env")
local Loader = require("./loader")
local V, CF = roblox.Vector3.new, roblox.CFrame
local tape = serde.decode("json", fs.readFile("tests/invasion_tape.json"))
local only = nil
for _, a in process.args do
	only = if a ~= "--" then a else only
end
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	failures += if ok then 0 else 1
end
-- everything a run made and dropped is really dropped before it is counted
local function memory(): number
	-- (Lune sweeps as new things are made: until what it holds has been seen to fall by a good part four times.
	-- SMALL things: with big ones it can't keep up, reads 899 MB for 88, and once took 7 GB of the machine)
	local least, top, falls = math.huge, 0, 0
	for _ = 1, 120000 do
		local junk = table.create(600, 0)
		junk[1] = 1
		local now = collectgarbage("count")
		top = math.max(top, now)
		least = math.min(least, now)
		if now < top * 0.8 then
			falls, top = falls + 1, now
			if falls >= 4 then
				break
			end
		end
		if now > 1500 * 1024 then
			break
		end
	end
	return least / 1024
end

-- (the world's clock: Lune takes it once, so whoever plays now is asked)
local worldClock = function(): number
	return 0
end
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return worldClock()
end)

local function play(name: string, o: any)
	print(name)
	local env = Stage.new({ device = o.device, loud = true })
	local shift = 0
	worldClock = function()
		return env.now + shift
	end
	env.load("UI", "Theme").apply({ style = "hunter" })
	if o.low then
		pcall(function()
			env.load("Graphics").quality = "low"
		end)
		env.load("CombatFx").tier = function()
			return "low"
		end
	end
	local world = roblox.Instance.new("Folder")
	world.Name = "HunterLive"
	world.Parent = env.workspace
	local at = V(tape.at[1], tape.at[2], tape.at[3])
	local ground = roblox.Instance.new("Part")
	ground.Name, ground.Anchored, ground.Size, ground.CFrame = "Ground", true, V(900, 1, 900), CF.new(at.X, tape.floor - 0.5, at.Z)
	ground.Parent = world
	-- (the buildings it breaks: plain masses with a front, as the city's own are found by it)
	local houses: { [string]: any } = {}
	for _, r in tape.said do
		local q = r.d.monarch and r.d.monarch.ruin
		if q and not houses[q.at[1] .. "," .. q.at[3]] then
			local m = roblox.Instance.new("Model")
			m.Name = "Building"
			local mass = roblox.Instance.new("Part")
			mass.Name, mass.Anchored, mass.Size, mass.CFrame = "Mass", true, V(q.w, q.h, q.d), CF.new(q.at[1], q.at[2] + q.h / 2, q.at[3])
			mass.Parent = m
			m.PrimaryPart = mass
			m.Parent = world
			houses[q.at[1] .. "," .. q.at[3]] = m
		end
	end
	local Actors = env.load("Actors")
	local me = Actors.person(world, { name = "Tester", preset = "commander", weapon = { base = "moonlit_katana", stars = 4 }, rank = 3, class = "fighter" })
	me:place(CF.lookAt(V(at.X + 40, tape.floor, at.Z), V(at.X, tape.floor, at.Z)))
	local player = env.services.Players.LocalPlayer
	if not rawget(env.services.Players, "GetPlayers") then
		env.services.Players.GetPlayers = function()
			return { player }
		end
	end
	-- (Lune knows a part's Position only once it has been written)
	do
		local root = me.model:FindFirstChild("HumanoidRootPart")
		if not root then
			root = roblox.Instance.new("Part")
			root.Name, root.Transparency, root.Size, root.CFrame = "HumanoidRootPart", 1, V(2, 2, 1), me.root.CFrame
			root.Parent = me.model
		end
		root.Position = root.CFrame.Position
	end
	local hum = me.model:FindFirstChildOfClass("Humanoid") or roblox.Instance.new("Humanoid")
	hum.Parent = me.model
	hum.Health = 100
	player.Character = me.model
	local screen = roblox.Instance.new("ScreenGui")
	screen.Name = "Main"
	screen.Parent = env.playerGui
	local fxRoot = roblox.Instance.new("Folder")
	fxRoot.Name = "Fx"
	fxRoot.Parent = env.workspace
	local function sound() end
	local CombatWorld, Cine = env.load("CombatWorld"), env.load("Cinematics")
	pcall(CombatWorld.setup, { fx = fxRoot, gui = screen, root = fxRoot, sound = sound })
	pcall(function()
		env.load("CombatFx").setup({ root = fxRoot })
	end)
	pcall(Cine.configure, { root = fxRoot, sound = sound, cast = function()
		return nil
	end, walking = function()
		return true
	end })
	local Invasion = env.load("Invasion")
	local cam = env.camera
	cam.FieldOfView = 70
	cam.CFrame = CF.lookAt(V(at.X + 55, tape.floor + 9, at.Z), V(at.X, tape.floor + 14, at.Z))

	-- what there is: in the world, on the screen, in the light; and what listens or runs
	local function census(): { [string]: any }
		local out: { [string]: any } = {}
		for _, root in { env.workspace, env.playerGui, env.lighting } do
			local function walk(x: any, path: string)
				for _, c in x:GetChildren() do
					if c ~= me.model then
						local key = path .. "/" .. c.Name
						out[key] = (out[key] or 0) + 1
						walk(c, key)
					end
				end
			end
			walk(root, root.Name)
		end
		out["field of view"] = math.floor(cam.FieldOfView * 10 + 0.5) / 10
		out["music"] = tostring(Invasion.cue())
		out["scene running"] = tostring(Cine.active() ~= nil and Cine.active() ~= false)
		for _, k in { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient" } do
			out["light " .. k] = tostring(env.lighting[k])
		end
		local binds = 0
		for _ in env.binds do
			binds += 1
		end
		out["steps every frame"] = binds + env.RunService.Heartbeat:Count() + env.RunService.RenderStepped:Count()
		return out
	end
	-- (the game's own, made once by the first fight or scene and kept for good: they lie there and do nothing)
	local KEPT = { "Workspace/CombatFx", "Lighting/CinematicsBlur", "Lighting/CinematicsFocus", "Lighting/CinematicsGrade", "Lighting/CombatFxImpact", "Lighting/FxBloom", "Lighting/FxFocus", "Lighting/FxPunch", "Lighting/FxRays", "PlayerGui/ActorsWings", "PlayerGui/CombatFxFlash", "PlayerGui/HunterCinematics" }
	local function kept(k: string): boolean
		for _, name in KEPT do
			if string.sub(k, 1, #name) == name then
				return true
			end
		end
		return false
	end
	local function atRest(): string?
		for _, d in env.lighting:GetChildren() do
			local on = pcall(function()
				return d.Enabled
			end) and d.Enabled
			if on and d:IsA("BlurEffect") and d.Size > 0.01 then
				return d.Name .. " still blurs"
			elseif on and (d:IsA("SunRaysEffect") or d:IsA("DepthOfFieldEffect")) and string.sub(d.Name, 1, 2) == "Fx" then
				return d.Name .. " is still on"
			elseif on and d:IsA("ColorCorrectionEffect") and (math.abs(d.Brightness) > 0.01 or math.abs(d.Contrast) > 0.01 or math.abs(d.Saturation) > 0.01) then
				return d.Name .. " still colors the picture"
			end
		end
		return nil
	end
	local function diff(a: any, b: any): string?
		local said = {}
		for k, v in b do
			if a[k] ~= v and not kept(k) then
				table.insert(said, k .. " " .. tostring(a[k]) .. " > " .. tostring(v))
			end
		end
		for k, v in a do
			if b[k] == nil then
				table.insert(said, k .. " " .. tostring(v) .. " > nothing")
			end
		end
		table.sort(said)
		return if #said > 0 then table.concat(said, ", ", 1, math.min(8, #said)) else nil
	end
	-- a street that can be broken: a car, a lamp, a tree, the top of a tower
	local street = roblox.Instance.new("Folder")
	street.Name = "Street"
	street.Parent = world
	local things: { [string]: any } = {}
	for i, k in { "car", "lamp", "tree", "top" } do
		local m = roblox.Instance.new("Model")
		m.Name = k
		for j = 1, 3 do
			local q = roblox.Instance.new("Part")
			q.Anchored = true
			q.Size = if k == "top" then V(20, 8, 20) else V(3, 3, 3)
			q.CFrame = CF.new(at.X + 20 + i * 12, tape.floor + j * 3 + (if k == "top" then 60 else 0), at.Z + 20)
			q.Parent = m
			m.PrimaryPart = q
		end
		m.Parent = street
		things[k] = { m = m, cf = m:GetPivot() }
	end
	local function smash(now: number, i: number): any
		local a, floor = { at.X + 20 + (i % 4) * 12, tape.floor, at.Z + 20 }, tape.floor
		local kinds = {
			{ k = "car", things = { things.car.m }, at = a, way = { 1, 0, 0 }, t0 = now, lands = now + 0.9, high = 12, rest = { CF.new(a[1] + 20, floor, a[3] + 6):GetComponents() } },
			{ k = "lamp", things = { things.lamp.m }, at = a, way = { 0, 0, 1 }, t0 = now, lands = now + 0.7, tall = 15 },
			{ k = "tree", things = { things.tree.m }, at = a, way = { 0, 0, -1 }, t0 = now, lands = now + 1, tall = 18 },
			{ k = "wall", at = { a[1], floor + 9, a[3] }, out = { 1, 0, 0 }, w = 11, h = 10, foot = floor, color = { 0.6, 0.5, 0.45 }, long = 34, tall = 40, base = { a[1] - 15, floor, a[3] }, t0 = now },
			{ k = "rift", at = a, to = { a[1] - 60, floor, a[3] - 20 }, w = 7, t0 = now },
			{ k = "top", thing = things.top.m, at = { a[1], floor + 60, a[3] }, way = { 1, 0, 0 }, w = 24, d = 24, h = 24, floor = floor, reach = 20, t0 = now, lands = now + 2.4, color = { 0.6, 0.6, 0.65 } },
			{ k = "hydrant", at = a, t0 = now },
			{ k = "whole", at = a, t0 = now },
		}
		return { kinds[i % #kinds + 1], kinds[(i + 3) % #kinds + 1] }
	end
	for _ = 1, 20 do
		env.step(1 / 10)
	end
	local before = census()
	local held: { number } = {}
	local top = { parts = 0, beams = 0, emitters = 0, lights = 0 }
	local base = 0
	for _, d in env.workspace:GetDescendants() do
		base += if d:IsA("BasePart") then 1 else 0
	end
	for round = 1, 6 do
		local saw = { words = false, bar = false, scene = false, cues = {} :: any }
		local body = Actors.monster(world, "demon_noble", { scale = 2.4 })
		pcall(env.hunter("BossLooks").apply, body.model, "inv_" .. tape.lord, { rank = 4 })
		body.model.Name = "Monarch"
		body.model:SetAttribute("Boss", true)
		body.model:SetAttribute("Monarch", tape.lord)
		body.model:SetAttribute("Phase", 1)
		body:place(CF.new(at.X, tape.floor, at.Z))
		local bodyParts = 0
		for _, d in body.model:GetDescendants() do
			bodyParts += if d:IsA("BasePart") then 1 else 0
		end
		shift = tape.t0 - env.now
		local start, i, t, looked = env.now, 1, 0, 0
		local ends = tape.said[#tape.said].t + 1
		local function back(v: any): any
			if type(v) == "table" then
				local c = {}
				for k, x in v do
					c[tonumber(k) or k] = back(x)
				end
				return c
			end
			return v
		end
		local broke, nextBreak, left = 0, 0, nil
		while t < ends do
			t = env.now - start
			local part = (Invasion.state() or {}).name
			if (part == "stage1" or part == "stage2") and t >= nextBreak then
				nextBreak = t + 1.3
				broke += 1
				Invasion.on(screen, fxRoot, function()
					return { ok = true }
				end, function() end, sound, { smash = smash(tape.t0 + t, broke) })
				-- (and what the server leaves there: more wrecks than may burn at once)
				if not left then
					left = roblox.Instance.new("Folder")
					left.Name = "MonarchInvasion"
					for n = 1, 16 do
						local m = roblox.Instance.new("Model")
						m.Name = ({ "Wreck", "Wound", "Crown", "Spout" })[n % 4 + 1]
						local q = roblox.Instance.new("Part")
						q.Anchored = true
						q.CFrame = CF.new(at.X + n * 7, tape.floor + 1, at.Z - 30)
						q.Parent = m
						m.Parent = left
					end
					left.Parent = env.workspace
				end
			elseif part == "ending" and left then
				left:Destroy()
				left = nil
			end
			while tape.said[i] and tape.said[i].t <= t do
				local d = back(tape.said[i].d)
				i += 1
				if d.fx == "telegraph" then
					pcall(CombatWorld.telegraph, d)
				elseif d.fx == "telegraphEnd" then
					pcall(CombatWorld.telegraphEnd, d)
				else
					local m = d.monarch
					for _, q in { m.state or false, m.arrive or false, m.scene or false, m.fall or false } do
						if q and type(q.body) == "table" then
							q.body = body.model
						end
					end
					if m.ruin then
						m.ruin.model, m.ruin.far = houses[m.ruin.at[1] .. "," .. m.ruin.at[3]], nil
					end
					if m.scene and m.scene.lead then
						m.scene.lead.uid = player.UserId
					end
					if m.state and m.state.name == "stage2" then
						body.model:SetAttribute("Phase", 2)
					end
					Invasion.on(screen, fxRoot, function()
						return { ok = true }
					end, function() end, sound, m)
				end
			end
			env.step(1 / 15)
			saw.scene = saw.scene or Cine.active() == true or (Cine.active() ~= nil and Cine.active() ~= false)
			local cue = Invasion.cue()
			if cue then
				saw.cues[cue] = true
			end
			if t - looked > 1.5 then
				looked = t
				local parts, beams, emitters, lights = 0, 0, 0, 0
				local of: { [string]: number } = {} -- (what they are, for whoever looks for the most of them)
				for _, d in env.workspace:GetDescendants() do
					if d:IsA("BasePart") then
						parts += 1
					elseif d:IsA("Beam") then
						beams += if d.Enabled then 1 else 0
						local k = tostring(d.Parent and d.Parent.Name)
						of[k] = (of[k] or 0) + (if d.Enabled then 1 else 0)
					elseif d:IsA("ParticleEmitter") then
						emitters += if d.Enabled then 1 else 0
					elseif d:IsA("Light") then
						lights += 1
					end
				end
				if beams > top.beams then
					local list = {}
					for k, n in of do
						table.insert(list, { k, n })
					end
					table.sort(list, function(a, b)
						return a[2] > b[2]
					end)
					local said = {}
					for k = 1, math.min(6, #list) do
						table.insert(said, list[k][2] .. " " .. list[k][1])
					end
					top.when = string.format("at %.0f s (%s): %s", t, tostring((Invasion.state() or {}).name), table.concat(said, ", "))
				end
				top.parts, top.beams, top.emitters, top.lights = math.max(top.parts, parts - base), math.max(top.beams, beams), math.max(top.emitters, emitters), math.max(top.lights, lights)
				for _, d in env.playerGui:GetDescendants() do
					if d:IsA("TextLabel") and d.Text ~= "" then
						local s = string.upper(d.Text)
						saw.words = saw.words or string.find(s, "MONARCH INVASION", 1, true) ~= nil
						saw.bar = saw.bar or string.find(s, "CORROW", 1, true) ~= nil
					end
				end
			end
		end
		if round == 1 then
			check(saw.words, "the warning says what it is")
			check(saw.bar, "the wide bar has the Monarch's name on it")
			check(saw.scene, "the scene plays on this screen")
			check(broke >= 8, "the street breaks on this screen", broke)
			check(saw.cues.streetBreak and saw.cues.worldBoss and saw.cues.bossLast, "and every part has its music", tostring(saw.cues.streetBreak) .. " " .. tostring(saw.cues.worldBoss) .. " " .. tostring(saw.cues.bossLast))
		end
		body.model:Destroy()
		-- (the plate waits until it has been read: whoever plays on for a while never has to press it)
		for _ = 1, 600 do
			env.step(1 / 10)
		end
		for k, q in things do
			check(k == "top" or q.m.Parent == street and (q.m:GetPivot().Position - q.cf.Position).Magnitude < 0.01, round .. ": the " .. k .. " stands where it stood", q.m:GetPivot().Position)
		end
		local after = census()
		check(atRest() == nil, round .. ": no blur and no color is left over the picture", atRest())
		-- (the first fight starts the game's own few loops, the camera's and the effects', and they stay: no more after that)
		if round == 1 then
			before["steps every frame"] = after["steps every frame"]
			check(after["steps every frame"] <= 5, "only the game's own few loops go on", after["steps every frame"])
		end
		check(diff(before, after) == nil, round .. ": the world, the screen, the light, the camera and the music are as before", diff(before, after))
		env.forgetButtons()
		-- (twice, the lower: on a busy computer the sweep isn't through at the first, 151 and then 165 MB for what was
		-- 112. What is really kept is there both times)
		table.insert(held, math.min(memory(), memory()))
		print(string.format("        memory %.1f MB, waiting %d, easing %d", held[#held], #env.delayed, #env.tweens))
	end
	-- (the first two fill the game's own stores of shapes and pictures; from there on it has to stay level:
	-- eight in a row once held 90.0, 88.5, 88.5, 88.3, 88.3, 87.9 MB from the third on)
	for _ = 1, 3 do
		if held[6] - held[3] < 1.5 then
			break
		end
		held[6] = math.min(held[6], memory())
		print(string.format("        looked at again: %.1f MB", held[6]))
	end
	check(held[6] - held[3] < 1.5, string.format("the memory after six (%.1f MB) is what it was after three (%.1f MB)", held[6], held[3]), held[6] - held[3])
	check(#env.errors == 0, "nothing broke on the way", env.errors[1])
	local bad = {}
	for _, w in env.warnings do
		if string.find(tostring(w), "[Invasion]", 1, true) then
			table.insert(bad, tostring(w))
		end
	end
	check(#bad == 0, "and nothing complained", bad[1])
	print(string.format("        at its worst moment on this screen: %d parts more than the street without it (the Monarch's own body among them), %d beams, %d particle makers, %d lights", top.parts, top.beams, top.emitters, top.lights))
	print("        the most beams " .. tostring(top.when))
	check(top.parts <= o.parts, "no more parts than it can carry", top.parts)
end

-- THE WORDS: the sky's letters, the crack over them and the low plate each have a place of their own, for all
-- four of them, on every screen, from near and from far, looking down and looking up
local function places(name: string, W: number, H: number, device: string)
	local env = Stage.new({ device = device, loud = true })
	worldClock = function()
		return env.now
	end
	local cam = env.camera
	cam.ViewportSize = roblox.Vector2.new(W, H)
	cam.FieldOfView = 70
	env.load("UI", "Theme").apply({ style = "hunter" })
	local player = env.services.Players.LocalPlayer
	local body = roblox.Instance.new("Model")
	local root = roblox.Instance.new("Part")
	root.Name, root.Size = "HumanoidRootPart", V(2, 2, 1)
	root.Parent = body
	body.Parent = env.workspace
	player.Character = body
	local screen = roblox.Instance.new("ScreenGui")
	screen.Name = "Main"
	screen.Parent = env.playerGui
	local fxRoot = roblox.Instance.new("Folder")
	fxRoot.Parent = env.workspace
	local Invasion = env.load("Invasion")
	local Hud = env.load("Invasion", "Hud")
	local said: { string } = {}
	local small = math.huge
	local function wrong(what: string)
		if #said < 6 then
			table.insert(said, what)
		end
	end
	local function on(p: any): (number, number, boolean)
		local q = cam.CFrame:PointToObjectSpace(p)
		local f = H / 2 / math.tan(math.rad(35))
		return W / 2 + q.X / -q.Z * f, H / 2 - q.Y / -q.Z * f, q.Z < -1
	end
	for i, lord in { "corrow", "isaura", "marrowen", "saverne" } do
		for _, far in { 46, 150 } do
			root.CFrame = CF.lookAt(V(far, 3, 0), V(0, 3, 0))
			root.Position = root.CFrame.Position
			local began = env.now
			for _, part in { "warning", "waves", "ending" } do
				cam.CFrame = CF.lookAt(V(far + 13, 9, 0), V(0, 20, 0))
				Invasion.on(screen, fxRoot, function()
					return { ok = true }
				end, function() end, function() end, { state = { id = i * 10 + far, lord = lord, name = part, at = { 0, 0, 0 }, floor = 0, began = env.now, ends = env.now + 14, opened = began, rank = 4, label = "the 2nd Ave and 4th St crossing in Hillside", wave = 1, waves = 3, left = 12, of = 12, outcome = "won" } })
				for _ = 1, 75 do
					env.step(1 / 15)
				end
				local sky = Invasion.part("SkyTear"):measure()
				for _ = 1, 20 do
					-- (in a glitch everything jumps out of its place for a tenth of a second: it is meant to)
					if not (sky and sky.glitching) then
						break
					end
					env.step(1 / 30)
					sky = Invasion.part("SkyTear"):measure()
				end
				local plate = Hud.plate(W, H)
				local where = string.format("%s, %s, from %d", lord, part, far)
				if not sky or not next(sky.words) then
					wrong(where .. ": no letters in the sky")
					continue
				end
				for _, pitch in { -8, 4, 14 } do
					cam.CFrame = CF.new(far + 13, 9, 0) * CF.Angles(0, math.rad(90), 0) * CF.Angles(math.rad(pitch), 0, 0)
					local w, h = sky.size.X, sky.size.Y
					local topY, lowY, left, right = math.huge, -math.huge, math.huge, -math.huge
					for row, y in sky.words do
						for _, k in y do
							for _, x in { -0.5, 0.5 } do
								local sx, sy = on(sky.sign * V(x * w * 0.94, h * (0.5 - k), 0))
								topY, lowY, left, right = math.min(topY, sy), math.max(lowY, sy), math.min(left, sx), math.max(right, sx)
							end
						end
						if row == "Who" then
							-- (its letters are 48 of the 330 the sign is high)
							local _, a = on(sky.sign * V(0, 0, 0))
							local _, b = on(sky.sign * V(0, h * 48 / 330, 0))
							small = math.min(small, a - b)
						end
					end
					-- (the crack right over the letters: its lowest point there)
					local tear = -math.huge
					for _, p in sky.teeth do
						local sx, sy = on(p)
						if sx > left and sx < right then
							tear = math.max(tear, sy)
						end
					end
					if tear > topY - 1 then
						wrong(string.format("%s, %d degrees: the crack comes down to %.0f, the letters begin at %.0f", where, pitch, tear, topY))
					end
					if lowY > plate.y then
						wrong(string.format("%s, %d degrees: the letters come down to %.0f, the plate begins at %.0f", where, pitch, lowY, plate.y))
					end
					if left < 0 or right > W then
						wrong(string.format("%s: the letters go off the screen (%.0f to %.0f of %d)", where, left, right, W))
					end
				end
			end
			Invasion.clear("over")
			for _ = 1, 10 do
				env.step(1 / 10)
			end
		end
	end
	check(#said == 0, name .. ": the crack, the letters and the plate each have their own place, for all four", table.concat(said, "; "))
	check(small >= 9, string.format("%s: the smallest letters in the sky are %.0f high", name, small))
	-- the plate stands clear of the fight's own things
	local slots = env.load("HudSlots").reserved(W, H, false, device ~= "pc")
	local plate = Hud.plate(W, H)
	for _, k in { "self", "party", "bar", "moves", "movesTop" } do
		local r = slots[k]
		if r and not (device ~= "pc" and H < 480 and k == "moves") then
			local over = plate.x < r.x + r.w and r.x < plate.x + plate.w and plate.y < r.y + r.h and r.y < plate.y + plate.h
			check(not over, name .. ": the plate is clear of " .. k)
		end
	end
	check(plate.y > H * 0.45 and plate.y + plate.h <= H, name .. ": the plate is low in the picture", plate.y)
end
-- WHAT LIES BETWEEN THE CAMERA AND YOU (client/Invasion/Clear)
local function between()
	print("BETWEEN THE CAMERA AND YOU")
	local env = Stage.new({ device = "pc", loud = true })
	local Clear = env.load("Invasion", "Clear")
	local cam = env.camera
	local world = roblox.Instance.new("Folder")
	local city = roblox.Instance.new("Folder")
	city.Name, city.Parent = "HunterCity", env.workspace
	world.Name, world.Parent = "MonarchInvasion", city
	local function model(name: string): any
		local m = roblox.Instance.new("Model")
		m.Name, m.Parent = name, world
		return m
	end
	local function part(m: any, name: string, size: any, cf: any): any
		local p = roblox.Instance.new("Part")
		p.Name, p.Size, p.CFrame = name, size, cf
		p.Position = cf.Position
		p.Parent = m
		return p
	end
	local me = part(env.workspace, "Me", V(2, 2, 1), CF.new(0, 3, 0))
	local ruin, heap, crew = model("Ruin"), model("Heap"), model("Repair Crew")
	local wall = part(ruin, "Wall", V(20, 14, 1.6), CF.new(0, 7, 12))
	local aside = part(ruin, "Wall", V(1.6, 14, 20), CF.new(24, 7, 4))
	local floor = part(ruin, "Floor", V(60, 0.5, 60), CF.new(0, 0.4, 0))
	local chunk = part(heap, "Piece", V(7, 5, 6), CF.new(1, 12, 23) * CF.Angles(0.4, 0.7, 0))
	-- (a street lamp of the city, beside the lens; and a block that wears its shaped model already)
	local lamp = roblox.Instance.new("Model")
	lamp.Name, lamp.Parent = "Lamp7", city
	local pole = part(lamp, "Pole", V(0.5, 16, 0.5), CF.new(3, 8, 23.6))
	local block = part(heap, "Block", V(6, 6, 6), CF.new(0, 7, 15))
	block:SetAttribute("KitHidden", true)
	local man = part(crew, "Torso", V(2, 2, 1), CF.new(0, 5, 8))
	roblox.Instance.new("Humanoid").Parent = crew
	local it = Clear.new({ kit = { me = function()
		return me
	end } })
	local function look(at: any, to: any)
		cam.CFrame = CF.lookAt(at, to)
		for _ = 1, 12 do
			it:step(0.1)
			env.now += 0.1
		end
	end
	local function thin(p: any): boolean
		-- (Lune hands out the same part under more than one key)
		for q, s in it.thin do
			if q == p and s.want == 1 and s.k > 0.8 then
				return true
			end
		end
		return false
	end
	look(V(0, 12, 28), V(0, 4, 0))
	check(thin(wall), "a wall that still stands, on the line to you, is seen through")
	check(thin(chunk), "so is what lies right before the lens")
	check(thin(pole), "and a lamp post beside it")
	check(not thin(block), "a plain block under its shaped model stays as it is: given back, it would show")
	check(not thin(aside) and not thin(floor) and not thin(man), "nothing beside it is, nor the floor, nor who mends the street")
	look(V(0, 12, -28), V(0, 4, 0))
	check(next(it.thin) == nil, "from the other side, all of it is whole again")
	look(V(0, 12, 28), V(0, 4, 0))
	it:clear()
	check(next(it.thin) == nil, "and when it is over")
end
if only == nil or only == "clear" then
	between()
end
if only == nil or only == "words" then
	places("1920 x 1080", 1920, 1080, "pc")
	places("a small laptop", 1366, 768, "pc")
	places("a phone lying down", 844, 390, "phone")
	places("a phone held upright", 390, 844, "phone")
end

if only == nil or only == "pc" then
	play("A COMPUTER", { device = "pc", parts = 1500 })
end
if only == nil or only == "phone" then
	play("A WEAK PHONE", { device = "phone", low = true, parts = 900 })
end
print(if failures == 0 then "invasion_screen_check: all ok" else string.format("invasion_screen_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
