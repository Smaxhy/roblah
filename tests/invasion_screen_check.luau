--[[
	THE MONARCH INVASION ON A PLAYER'S SCREEN (client/Invasion), six in a row, from the first warning to the plate:
		lune run tests/invasion_screen_check             a computer, and a weak phone
		lune run tests/invasion_screen_check -- phone    only the weak phone
	  - while it is on: the words, the wide bar, the scene and its music are there, and nothing of it breaks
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
		while t < ends do
			t = env.now - start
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
			check(saw.cues.streetBreak and saw.cues.worldBoss and saw.cues.bossLast, "and every part has its music", tostring(saw.cues.streetBreak) .. " " .. tostring(saw.cues.worldBoss) .. " " .. tostring(saw.cues.bossLast))
		end
		body.model:Destroy()
		-- (the plate waits until it has been read: whoever plays on for a while never has to press it)
		for _ = 1, 600 do
			env.step(1 / 10)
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
		table.insert(held, memory())
		print(string.format("        memory %.1f MB, waiting %d, easing %d", held[#held], #env.delayed, #env.tweens))
	end
	-- (the first two fill the game's own stores of shapes and pictures; from there on it has to stay level:
	-- eight in a row once held 90.0, 88.5, 88.5, 88.3, 88.3, 87.9 MB from the third on)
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

if only ~= "phone" then
	play("A COMPUTER", { device = "pc", parts = 1500 })
end
play("A WEAK PHONE", { device = "phone", low = true, parts = 900 })
print(if failures == 0 then "invasion_screen_check: all ok" else string.format("invasion_screen_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
