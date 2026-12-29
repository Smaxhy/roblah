--[[
	YOUR OWN PICTURES, SOUNDS, ANIMATIONS, PARTICLES AND FUNCTIONS in the Monarch Invasion (Hunter/Invasion/Hooks):
	every line of that file is filled in with a stand-in, and the whole event is played on one screen
	(tests/invasion_tape.json):
	  - each of them is really used: no line in the file does nothing
	  - a sound or a picture that doesn't load: the game's own is there instead, and it is said once
	  - a particle that isn't in the folder, a function that breaks: said once, and the event goes on
		lune run tests/invasion_hooks_check
	Exit code 1 on any failure. (The ids in here are stand-ins for this test: nothing with them exists.)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox") :: any
local Stage = require("./stage_env")
local Loader = require("./loader")
local V, CF = roblox.Vector3.new, roblox.CFrame
local tape = serde.decode("json", fs.readFile("tests/invasion_tape.json"))
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	failures += if ok then 0 else 1
end
-- (the names as the owner reads them: an empty line is nil, so they are read from the file itself)
local LINES: { { string } } = {}
do
	local group = nil
	for line in string.gmatch(fs.readFile("src/shared/Hunter/Invasion/Hooks.luau"), "[^\n]+") do
		local g = string.match(line, "^\t(%a+) = {")
		local name = string.match(line, "^\t\t([%w_]+) = nil,")
		if g then
			group = g
		elseif name and group then
			table.insert(LINES, { group, name })
		end
	end
end
local MODE = nil
for _, a in process.args do
	MODE = if a == "good" or a == "wrong" then a else MODE
end
if not MODE then
	for _, m in { "good", "wrong" } do
		local run = process.exec("lune", { "run", "tests/invasion_hooks_check", "--", m }, { env = { PATH = process.env.PATH, HOME = process.env.HOME } })
		for line in string.gmatch(run.stdout .. run.stderr, "[^\n]+") do
			print(line)
		end
		failures += if run.ok then 0 else 1
	end
	print(if failures == 0 then "\ninvasion_hooks_check: all passed" else "\ninvasion_hooks_check: " .. failures .. " of 2 failed")
	process.exit(if failures == 0 then 0 else 1)
end

local worldClock = function(): number
	return 0
end
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return worldClock()
end)
local env = Stage.new({ device = "pc", loud = false })
-- (what Lune's own instances don't do)
for _, m in { "Play", "Stop" } do
	pcall(roblox.implementMethod, "Sound", m, function() end)
end
local moved: { [string]: boolean } = {} -- the animations that were played
pcall(roblox.implementMethod, "Animator", "GetPlayingAnimationTracks", function()
	return {}
end)
pcall(roblox.implementMethod, "Animator", "LoadAnimation", function(_self, a: any)
	return { Play = function()
		moved[a.AnimationId] = true
	end, Stop = function() end }
end)
local shift = 0
worldClock = function()
	return env.now + shift
end
env.load("UI", "Theme").apply({ style = "hunter" })
local Hooks = Loader.require(env.shared.Hunter.Invasion.Hooks)
local good = MODE == "good"
local used: { [string]: number } = {}
local idOf: { [string]: string } = {}
local coming: { any } = {}
local known = false -- (it has been found out which of them don't come)
local sky: any = nil -- the tear and the words after that
local box = roblox.Instance.new("Folder")
box.Name = "InvasionFx"
for i, l in LINES do
	local group, name = l[1], l[2]
	local key = group .. "." .. name
	if group == "on" then
		Hooks[group][name] = function(...)
			used[key] = (used[key] or 0) + 1
			if not good then
				error("a mistake in the owner's own function")
			end
		end
	elseif group == "particles" then
		Hooks[group][name] = "Own_" .. name
		if good then
			local e = roblox.Instance.new("ParticleEmitter")
			e.Name, e.Rate = "Own_" .. name, 0
			e.Parent = box
		end
	else
		local id = "rbxassetid://" .. (900000 + i)
		Hooks[group][name], idOf[id] = id, key
	end
end
do
	local rs = env.services.ReplicatedStorage
	local find = rs.FindFirstChild
	rs.FindFirstChild = function(self: any, name: string)
		return if name == "InvasionFx" then box else find(self, name)
	end
	env.services.ContentProvider = { PreloadAsync = function(_, list, each)
		if not good and each then
			-- (it takes a while to find out)
			for _, id in list do
				if idOf[id] then
					table.insert(coming, { at = env.now + 2, tell = function()
						each(id, roblox.Enum.AssetFetchStatus.Failure)
					end })
				end
			end
		end
	end }
end
local world = roblox.Instance.new("Folder")
world.Name = "HunterLive"
world.Parent = env.workspace
-- (what the server puts in the street: the ruins, the craters)
local left = roblox.Instance.new("Folder")
left.Name = "MonarchInvasion"
left.Parent = env.workspace
local at = V(tape.at[1], tape.at[2], tape.at[3])
local ground = roblox.Instance.new("Part")
ground.Name, ground.Anchored, ground.Size, ground.CFrame = "Ground", true, V(900, 1, 900), CF.new(at.X, tape.floor - 0.5, at.Z)
ground.Parent = world
local Actors, Cine, Invasion = env.load("Actors"), env.load("Cinematics"), env.load("Invasion")
local me = Actors.person(world, { name = "Tester", preset = "commander", weapon = { base = "moonlit_katana", stars = 4 }, rank = 3, class = "fighter" })
me:place(CF.lookAt(V(at.X + 40, tape.floor, at.Z), V(at.X, tape.floor, at.Z)))
local player = env.services.Players.LocalPlayer
env.services.Players.GetPlayers = function()
	return { player }
end
player.Character = me.model
local screen = roblox.Instance.new("ScreenGui")
screen.Name = "Main"
screen.Parent = env.playerGui
local fxRoot = roblox.Instance.new("Folder")
fxRoot.Name = "Fx"
fxRoot.Parent = env.workspace
local ours = 0
local function sound(id: any)
	if idOf[id] then
		used[idOf[id]] = (used[idOf[id]] or 0) + 1
	else
		ours += if known then 1 else 0
	end
end
pcall(function()
	env.load("CombatFx").setup({ root = fxRoot })
end)
pcall(Cine.configure, { root = fxRoot, sound = sound, cast = function()
	return nil
end, walking = function()
	return true
end })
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
local body = Actors.monster(world, "demon_noble", { scale = 2.4 })
pcall(env.hunter("BossLooks").apply, body.model, "inv_" .. tape.lord, { rank = 4 })
body.model.Name = "Monarch"
body:place(CF.new(at.X, tape.floor, at.Z))
env.camera.CFrame = CF.lookAt(V(at.X + 55, tape.floor + 9, at.Z), V(at.X, tape.floor + 14, at.Z))
-- (what is in the world now: a sound that loops, a picture on a beam, one of their own particles, an animation)
local function look()
	for _, d in env.workspace:GetDescendants() do
		local id = if d:IsA("Sound") then d.SoundId elseif d:IsA("Beam") then d.Texture elseif d:IsA("Animation") then d.AnimationId else nil
		if id and idOf[id] then
			used[idOf[id]] = (used[idOf[id]] or 0) + 1
		elseif d:IsA("ParticleEmitter") and string.sub(d.Name, 1, 4) == "Own_" then
			local key = "particles." .. string.sub(d.Name, 5)
			used[key] = (used[key] or 0) + 1
		end
	end
	for _, d in env.playerGui:GetDescendants() do
		local id = if d:IsA("ImageLabel") then d.Image else nil
		if id and idOf[id] then
			used[idOf[id]] = (used[idOf[id]] or 0) + 1
		end
	end
	for _, d in env.workspace:GetDescendants() do
		if d:IsA("ImageLabel") and idOf[d.Image] then
			used[idOf[d.Image]] = (used[idOf[d.Image]] or 0) + 1
		end
	end
end
shift = tape.t0 - env.now
local start, i, t, hitAt = env.now, 1, 0, 0
local ends = tape.said[#tape.said].t + 1
local ruined = false
while t < ends do
	t = env.now - start
	while tape.said[i] and tape.said[i].t <= t do
		local d = back(tape.said[i].d)
		i += 1
		local m = d.monarch
		if m then
			for _, q in { m.state or false, m.arrive or false, m.scene or false, m.fall or false } do
				if q and type(q.body) == "table" then
					q.body = body.model
				end
			end
			if m.ruin then
				local house = roblox.Instance.new("Model")
				local mass = roblox.Instance.new("Part")
				mass.Anchored, mass.Size, mass.CFrame = true, V(m.ruin.w, m.ruin.h, m.ruin.d), CF.new(m.ruin.at[1], m.ruin.at[2] + m.ruin.h / 2, m.ruin.at[3])
				mass.Parent = house
				house.PrimaryPart = mass
				house.Parent = world
				m.ruin.model, m.ruin.far, ruined = house, nil, true
				local ruin = roblox.Instance.new("Model")
				ruin.Name = "Ruin"
				for k, v in { X = m.ruin.at[1], Y = m.ruin.at[2], Z = m.ruin.at[3], W = m.ruin.w, D = m.ruin.d } do
					ruin:SetAttribute(k, v)
				end
				ruin.Parent = left
			end
			if m.scene and m.scene.lead then
				m.scene.lead.uid = player.UserId
			end
			Invasion.on(screen, fxRoot, function()
				return { ok = true }
			end, function() end, sound, m)
		end
	end
	-- (Lune knows a part's Position only once it has been written)
	local root = me.model:FindFirstChild("HumanoidRootPart")
	if root then
		root.Position = root.CFrame.Position
	end
	for k = #coming, 1, -1 do
		if coming[k].at <= env.now then
			table.remove(coming, k).tell()
		end
	end
	if not good and not known and t > 3 then
		known = true
		table.clear(used)
		sky = { hole = 0, words = false }
		for _, d in env.workspace:GetDescendants() do
			if d.Name == "Hole" and d.Transparency < 0.1 then
				sky.hole += 1
			elseif d.Name == "Main" and d:FindFirstAncestor("MonarchLetters") then
				sky.words = d.Visible
			end
		end
	end
	env.step(1 / 15)
	local st = Invasion.state()
	if st and (st.name == "stage1" or st.name == "stage2") and t > hitAt then
		-- (a light blow, and now and then a heavy one)
		hitAt = t + 0.6
		Invasion.on(screen, fxRoot, nil, nil, sound, { blow = { n = 200, share = if math.floor(t) % 3 == 0 then 0.05 else 0.002 } })
	end
	if math.floor(t * 15) % 3 == 0 then
		look()
	end
end
for id in moved do
	if idOf[id] then
		used[idOf[id]] = 1
	end
end
local not_ = {}
for _, l in LINES do
	local key = l[1] .. "." .. l[2]
	if not used[key] then
		table.insert(not_, key)
	end
end
local said: { [string]: number } = {}
for _, w in env.warnings do
	said[w] = (said[w] or 0) + 1
end
local twice, other = {}, {}
for w, n in said do
	if n > 1 then
		table.insert(twice, n .. " x " .. w)
	end
	if not string.find(w, "Hooks", 1, true) and not string.find(w, "your own", 1, true) then
		table.insert(other, w)
	end
end
if good then
	print("every line filled in")
	check(#LINES >= 34 and ruined, #LINES .. " lines in the file")
	check(#not_ == 0, "each of them is used", table.concat(not_, ", "))
	check(next(said) == nil and #env.errors == 0, "and nothing complains", next(said) or env.errors[1])
else
	print("every one of them wrong")
	local heard = {}
	for key in used do
		if string.sub(key, 1, 3) ~= "on." then
			table.insert(heard, key)
		end
	end
	check(sky.hole > 10 and sky.words, "the game's own tear and words are in the sky", sky.hole .. " " .. tostring(sky.words))
	check(ours > 20, "the game's own sounds are there instead: " .. ours)
	check(#heard == 0, "once that is known, none of the wrong ones is left anywhere", table.concat(heard, ", "))
	check(next(said) ~= nil and #twice == 0, "each is said, and only once", table.concat(twice, "; "))
	check(#other == 0 and #env.errors == 0, "and nothing else breaks", other[1] or env.errors[1])
end
process.exit(if failures == 0 then 0 else 1)
