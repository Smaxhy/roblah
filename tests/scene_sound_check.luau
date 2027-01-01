--[[
	WHAT EVERY SCENE SOUNDS LIKE (client/SceneSfx over client/Cinematics, heard by tests/ear).
		lune run tests/scene_sound_check [long] [ways|changes|last|you|gates|big] [name...]
	Nothing can be heard here. Each scene is played from end to end and what was played is written down
	beside what was seen (cuts, bursts, flashes, words), and then:
	  1. every scene has a floor under it (its place's own air), there from its first moment to its last,
	     and gone after it
	  2. nothing big is seen without something heard within LATE seconds
	  3. no silence longer than QUIET
	  4. the name comes on the end of a rise, not out of nowhere
	  5. never more than VOICES at once, no sound that isn't in the bank
	  6. a skip takes all of it with it
]]
local process = require("@lune/process")
local Stage = require("./stage_env")
local Ear = require("./ear")
local Loader = require("./loader")
local roblox = Stage.roblox
local V, CF = roblox.Vector3.new, roblox.CFrame
local Enum = roblox.Enum
local QUIET, VOICES, LATE = 1.5, 28, 0.15

local long, only, groups = false, {}, {}
for _, a in process.args do
	if a == "long" then
		long = true
	elseif table.find({ "ways", "changes", "last", "you", "gates", "big" }, a) then
		groups[a] = true
	else
		only[a] = true
	end
end
local failures = 0
local function check(ok, msg, more)
	if not ok or long then
		print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	end
	if not ok then
		failures += 1
	end
	return ok
end
local env = Stage.new({ device = "laptop" })
local ear = Ear.new(env)
Ear.LATE = LATE
env.load("UI", "Theme").apply({ style = "hunter" })
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
local Scenes = Loader.require(env.shared.Games.BitLeveling.BossScenes)
local Ent = Loader.require(env.shared.Games.BitLeveling.BossEntrances)
local Actors = env.load("Actors")
local Cine = env.load("Cinematics")
local Ways = env.load("BossStagings")
local W = env.load("WorldSfx")
local Snd = env.load("SceneSfx")
Snd._now = function()
	return env.now
end
-- (the interface's own family: noted, it goes through Roblox's sound service)
local U = env.load("UiSounds")
local uiHeard: { any } = {}
local uiPlay = U.play
U.play = function(name, ...)
	table.insert(uiHeard, { env.now, name })
	return uiPlay(name, ...)
end
local cam = env.camera
local player = env.services.Players.LocalPlayer
env.services.Players.GetPlayers = function()
	return { player }
end

-- a floor, a ceiling and four walls far off
local SIZE, TALL = 190, 80
local function cast(from, dir)
	local best = nil
	local function plane(n, d)
		local down = dir:Dot(n)
		if math.abs(down) > 1e-6 then
			local k = (d - from:Dot(n)) / down
			if k > 0 and k <= 1 and (not best or k < best) then
				best = k
			end
		end
	end
	plane(V(0, 1, 0), 0)
	plane(V(0, 1, 0), TALL)
	for _, s in { -1, 1 } do
		plane(V(1, 0, 0), s * SIZE / 2)
		plane(V(0, 0, 1), s * SIZE / 2)
	end
	return best and best * dir.Magnitude or nil
end
local whereNow, walking = "dungeon", true
Cine.configure({
	root = env.workspace, cast = cast,
	clock = function()
		return env.now
	end,
	walking = function()
		return walking
	end,
	where = function()
		return whereNow
	end,
	settings = function()
		return { cutscenes = "full" }
	end,
	hud = function()
		return function() end
	end,
	controls = function() end,
	menu = function()
		return false
	end,
	vote = function() end,
})
local me, boss, id, scene
local function setUp(bossId: string?)
	Cine.abort()
	Cine.forget()
	for _, a in { me, boss } do
		pcall(function()
			a.model:Destroy()
		end)
	end
	me, boss, id, scene = nil, nil, nil, nil
	local mine = 0
	if bossId then
		id, scene = bossId, Scenes.bosses[bossId]
		boss = Actors.monster(env.workspace, scene.kind)
		boss.model:ScaleTo(scene.scale)
		boss.rise *= scene.scale
		boss.lift = scene.hover
		boss:place(CF.new(0, 0, -20) * CF.Angles(0, math.pi, 0))
		boss.model:SetAttribute("Boss", true)
		mine = -4 + scene.tall * 1.1
	end
	me = Actors.person(env.workspace, { name = "Tester", preset = "commander", rank = 4 })
	me:place(CF.new(0, 0, mine))
	env.settle(if boss then { boss, me } else { me })
	local hum = me.model:FindFirstChildOfClass("Humanoid")
	if not hum then
		hum = roblox.Instance.new("Humanoid")
		hum.Parent = me.model
	end
	hum.MaxHealth, hum.Health = 100, 100
	player.Character = me.model
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	local at = me.root.CFrame.Position
	cam.CFrame = Cine.aim(at + V(0, 5.3, 12), at + V(0, 1.5, 0))
end
local function step(dt)
	env.step(dt)
	if boss and boss.alive ~= false and boss.model.Parent then
		boss:step(dt)
	end
	Cine.watchdog(dt)
end

-- ── the scenes ──
local list: { any } = {}
local n = 0
local function bossData(over: any): any
	n += 1
	local d = { kind = "bossIntro", boss = id, theme = scene.theme, seen = false, at = boss.root.CFrame.Position, body = boss.model, title = "Boss " .. n, sub = "Of the test", rank = scene.rank or 4, hold = 7.4, encounter = "e" .. n, monster = scene.kind }
	for k, v in over do
		d[k] = v
	end
	return d
end
local bossOf = {}
do
	local ids = {}
	for bossId in Scenes.bosses do
		table.insert(ids, bossId)
	end
	table.sort(ids)
	for _, bossId in ids do
		local s = Scenes.bosses[bossId]
		local w = Ent.pick(bossId, s.kind, s.theme)
		bossOf[w] = bossOf[w] or bossId
	end
	for name in Ways do
		table.insert(list, { "ways", "in " .. name, bossOf[name] or "orc_warlord", { staging = name } })
	end
	for w in env.load("BossPhases").ways do
		table.insert(list, { "changes", "change " .. w, "orc_warlord", { kind = "bossPhase", way = w, phase = 2, of = 3, hold = Ent.PHASE, line = "It changes." } })
	end
	local Last = env.load("LastBlow")
	local by = {}
	for _, bossId in ids do
		local f = Last.fallOf(Scenes.bosses[bossId].kind)
		by[f] = by[f] or bossId
	end
	local i = 0
	local classes = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
	local falls = {}
	for f in Last.FALLS do
		table.insert(falls, f)
	end
	table.sort(falls)
	for _, f in falls do
		i += 1
		table.insert(list, { "last", "last " .. f, by[f] or "hollow_king", { kind = "lastBlow", killer = player.UserId, who = "Tester", hold = Ent.FALL }, classes[(i - 1) % 6 + 1] })
	end
	for r = 1, 6 do
		table.insert(list, { "you", "rank " .. r, nil, { kind = "rankUp", rank = r, from = r - 1 } })
	end
	for t, el in { "steel", "shadow", "fire" } do
		table.insert(list, { "you", "class " .. t, nil, { kind = "classUp", tier = t, title = "Iron Wall", class = "tanker", element = el } })
		table.insert(list, { "you", "crowning " .. t, nil, { kind = "crowning", tier = t, title = "The Long Night", element = el, class = "mage", subclass = "Oath" } })
	end
	local at = { 0, 8, -34 }
	for _, r in { 2, 5 } do
		table.insert(list, { "gates", "enter " .. r, nil, { kind = "gateEnter", rank = r, title = "The Drowned Halls", sub = "Clear it", theme = "cave" } })
		table.insert(list, { "gates", "cleared " .. r, nil, { kind = "gateCleared", rank = r, title = "The Drowned Halls" } })
		table.insert(list, { "gates", "failed " .. r, nil, { kind = "gateFailed", rank = r, title = "The Drowned Halls" } })
	end
	table.insert(list, { "gates", "enter red", nil, { kind = "gateEnter", rank = 4, red = true, title = "Red Gate", sub = "No way out" } })
	table.insert(list, { "gates", "doorCloses", nil, { kind = "doorCloses", rank = 4, at = { 0, 0, 40 }, look = { 0, 4, -40 }, title = "THE DOOR CLOSES" } })
	table.insert(list, { "gates", "gateOpen", nil, { kind = "gateOpen", rank = 5, at = at, title = "A-rank Gate" }, nil, "city" })
	table.insert(list, { "big", "worldBoss", "orc_warlord", { kind = "worldBoss", rank = 5, title = "The Walking Hill" }, nil, "city" })
	table.insert(list, { "big", "crownRise", nil, { kind = "crownRise", rank = 6, at = at, title = "A crown rises" }, nil, "city" })
end
table.sort(list, function(a, b)
	return if a[1] == b[1] then a[2] < b[2] else a[1] < b[1]
end)

local function d_only(q: any): boolean
	-- (words on the screen only: there is no scene to lay a floor under)
	return q[4].kind == "gateEnter"
end
local made = 0
for _, q in list do
	if (next(groups) and not groups[q[1]]) or (next(only) and not only[q[2]] and not only[(string.gsub(q[2], "^%S+ ", ""))]) then
		continue
	end
	setUp(q[3])
	whereNow = q[6] or "dungeon"
	if q[5] then
		me.model:SetAttribute("Class", q[5])
		boss.model:SetAttribute("FilmedEnd", true)
	end
	-- (what the scene before left behind burns out first: a mark on the floor glows on for some seconds)
	for _ = 1, 80 do
		step(1 / 20)
	end
	ear.begin(q[2])
	local from = env.now
	table.clear(uiHeard)
	local r = ear.now()
	local d = if q[3] then bossData(q[4]) else table.clone(q[4])
	if not check(Cine.play(d), q[2] .. ": it plays") then
		ear.stop()
		continue
	end
	made += 1
	local t = 0
	while Cine.showing() and t < 14 do
		step(1 / 30)
		ear.frame()
		t += 1 / 30
	end
	-- (the interface's sounds count as heard: a name has its slam)
	for _, u in uiHeard do
		table.insert(r.heard, { t = u[1] - from, name = "ui " .. u[2], vol = 0.3, top = 0.3, pitch = 1, ring = 0.6 })
	end
	ear.stop()
	if long then
		print("")
	end
	Ear.print(r, long)
	if Cine.current() == nil and not d_only(q) then
		-- 1. a floor from the first moment to the last, and gone after it
		local first, bed = math.huge, nil
		for _, e in r.heard do
			if e.loop and W.SOUNDS[e.name] and W.SOUNDS[e.name].bed then
				first, bed = math.min(first, e.t), e
			end
		end
		check(first < 0.1, q[2] .. ": a floor under it from the start", first)
		for _ = 1, 30 do
			step(1 / 30)
		end
		local on = false
		pcall(function()
			on = bed ~= nil and bed.s.Parent ~= nil
		end)
		check(not on, q[2] .. ": and none after it")
		check(Snd.on() == nil, q[2] .. ": nothing is left on")
	end
	for _, b in Ear.judge(r, { voices = VOICES, quiet = QUIET }) do
		check(false, q[2] .. ": " .. b)
	end
	for _, e in r.heard do
		check(W.SOUNDS[e.name] or e.song or string.find(e.name, "^Ui") or not string.find(e.name, "%."), q[2] .. ": every sound is in the bank", e.name)
		check(W.CAST[e.name] == nil, q[2] .. ": no chime, sparkle or beep in it", e.name)
	end
end
for _, w in env.warnings do
	print("    warned: " .. tostring(w))
end
for _, e in env.errors do
	check(false, "no errors", e)
end
print(string.format("scene_sound_check: %d scenes, %d FAILED", made, failures))
if failures > 0 then
	process.exit(1)
end
