-- LifeSim client entry. The installer clones this script into each player's PlayerGui.
-- (BitLeveling) the opening plays first (a raid party walking into a Gate; Skip ends it), then
-- the live city starts alongside the app, and the app opens on the title screen (PLAY, then the
-- main menu: UI/TitleMenu). None of it does anything on a server without the live city.
task.spawn(function()
    local starter = game:GetService("StarterGui")
    repeat
        if pcall(starter.SetCore, starter, "ResetButtonCallback", false) then return end
        task.wait(.5)
    until not script.Parent
end)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("LifeSim")
local okCfg, Config = pcall(require, shared:WaitForChild("Config"))
local live = okCfg and type(Config) == "table" and type(Config.hunterLive) == "table" and Config.hunterLive.enabled ~= false
local bitLeveling = live or (okCfg and type(Config) == "table" and Config.pack == "BitLeveling")

-- (the report: Hunter/Health where the pack has it, else a stand-in that only runs things)
local Health: any = nil
pcall(function()
	local hunter = shared:FindFirstChild("Hunter")
	local mod = hunter and hunter:FindFirstChild("Health")
	if mod then
		Health = require(mod)
	end
end)
if not Health then
	Health = {
		run = function(_name: string, fn: any, ...: any)
			return pcall(fn, ...)
		end,
		ok = function() end,
		fail = function() end,
		print = function() end,
	}
end
Health.side = "client"
local function start(name: string, fn: () -> ())
	local ok, err = Health.run(name, fn)
	if not ok then
		warn("[BitLeveling] " .. name .. " failed to start: " .. tostring(err))
	end
	return ok
end

-- (BitLeveling) the loading screen, before anything else shows (client/UI/LoadingScreen): the
-- game loading, then the kit's clothes being built; it hands over to the opening (whose music
-- it starts, quietly), or to the title where there's no opening
local openingNext = live and Config.hunterLive.opening ~= false
local Loading: any, loadingScreen: any = nil, nil
if bitLeveling then
	-- (the game's own look from the first frame: the app applies the same theme when it's up)
	pcall(function()
		(require(script:WaitForChild("UI"):WaitForChild("Theme", 5) :: any) :: any).apply({ style = "hunter" })
	end)
	pcall(function()
		Loading = require(script:WaitForChild("UI"):WaitForChild("LoadingScreen", 5) :: any)
		loadingScreen = Loading.show(nil, {}) -- (the opening brings its own music)
	end)
end
-- (the title is up, or the app's own screen has moved on from its first words)
local function titleUp(): boolean
	local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
	local title = pg and pg:FindFirstChild("BitLevelingTitle", true)
	if not pg or title then
		-- (with the place behind it standing, or its own wait for it over)
		return not title or title:GetAttribute("Ready") == true
	end
	local main = pg:FindFirstChild("LifeSimMain")
	local first = main and main:FindFirstChild("Loading", true)
	return first ~= nil and first:IsA("GuiObject") and not first.Visible
end

-- (Studio) the checks that need nothing started (client/HealthChecks), then, once the rest has
-- started, the one block; a live game skips them
if bitLeveling and Health.studio and Health.studio() then
	task.spawn(function()
		local okChecks, Checks = pcall(function()
			return require(script:WaitForChild("HealthChecks", 5) :: any)
		end)
		if okChecks and Checks then
			local ok, err = pcall(Checks.run, Health, { shared = shared, client = script })
			if not ok then
				warn("[BitLeveling] health checks failed: " .. tostring(err))
			end
		end
	end)
end

-- (BitLeveling) one soft glow, whoever turns bloom on, and neon that doesn't blind (client/LightGuard)
start("lights", function()
	require(script:WaitForChild("LightGuard")).start()
end)
-- (BitLeveling) sound, before anything shows: the effects mix and its sources (Config.sfx), every
-- button's click and hover (UiSounds watches PlayerGui), and the 3D world's library (WorldSfx).
-- The app's own Sfx.start later is a no-op; a missing sound just stays quiet.
start("sound", function()
	if okCfg and type(Config) == "table" and type(Config.sfx) == "table" then
		require(script:WaitForChild("Sfx")).start(Config.sfx)
	end
	require(script:WaitForChild("UiSounds")).start()
	require(script:WaitForChild("WorldSfx")).start()
end)
-- (BitLeveling) the Blender meshes, built on this client from the data the place carries
-- (Hunter/KitFromData: nothing uploaded or imported) and laid over everything it shows (KitDresser):
-- started before the opening, so its party and its street wear them as they arrive. Where the
-- place doesn't allow EditableMesh, everything stays parts. (Config.kitFromData = false: off.)
if live or (okCfg and type(Config) == "table" and Config.pack == "BitLeveling") then
	-- (the tailored clothes: their meshes are built here, then laid over every outfit piece)
	pcall(function()
		local hunter = shared:FindFirstChild("Hunter")
		if hunter and hunter:FindFirstChild("Outfit") then
			require(hunter.Outfit).startClient()
			require(script:WaitForChild("FaceMoves")).start(require(script:WaitForChild("PlayerAnim"))) -- (faces blink, wince, shout)
		end
	end)
	-- (the inside of a Gate: dark, lit by its own lamps, in its own colour, with haze and motes)
	local okMood, errMood = pcall(function()
		require(script:WaitForChild("DungeonMood")).start()
	end)
	if not okMood then
		warn("[BitLeveling] dungeon mood didn't start: " .. tostring(errMood))
	end
	local ok, err = pcall(function()
		if Config.kitFromData == false then
			Health.ok("kit/mesh", "off (Config.kitFromData = false): parts only")
			return
		end
		local hunter = shared:FindFirstChild("Hunter")
		if hunter and hunter:FindFirstChild("KitFromData") then
			require(hunter:FindFirstChild("KitFromData")).start()
            if hunter:FindFirstChild("TailoredMeshes") then require(hunter.TailoredMeshes).start() end
			require(script:WaitForChild("KitDresser")).start({ hunter = hunter })
		end
	end)
end
-- (the loading screen waits for the game, then the kit's clothes: at most a few seconds, and
-- START NOW cuts it short; what isn't built yet shows as parts until it is)
if loadingScreen then
	start("loading", function()
		local steps: { any } = {
			{ text = "Opening the Gate", weight = 1, max = 10, done = function()
				return game:IsLoaded()
			end },
		}
		local hunter = shared:FindFirstChild("Hunter")
		local kfd = hunter and hunter:FindFirstChild("KitFromData")
		if kfd and Config.kitFromData ~= false then
			local codec = hunter:FindFirstChild("KitCodec")
			table.insert(steps, Loading.kitStep(require(kfd :: any), codec and require(codec :: any)))
		end
		Loading.run(loadingScreen, steps)
	end)
end
-- (the owner's opening: the street Gate, the party arriving, the raid; "short" unless the
-- settings say otherwise, SKIP INTRO any time. The loading screen lifts once the opening's first
-- shot is ready (its reveal), or the title is up where there's no opening)
local me = game:GetService("Players").LocalPlayer
-- (the server says which cut you get once your save is open: the whole one the first time)
if openingNext then
	local by = os.clock() + 6
	while me:GetAttribute("IntroPref") == nil and os.clock() < by do
		task.wait()
	end
end
local introPref = me:GetAttribute("IntroPref") or "short"
local playOpening = openingNext and introPref ~= "off"
local revealed = false
if loadingScreen then
	task.spawn(function()
		pcall(loadingScreen.finish, function()
			return revealed or titleUp()
		end, if playOpening then 25 else 15)
	end)
end
if playOpening then
	start("opening", function()
		pcall(function()
			require(script:WaitForChild("Sfx")).setVolume(me:GetAttribute("EffectsVolume") or 0.8)
		end)
		local movie = require(script:WaitForChild("OpeningCutscene"))
		movie.play(introPref, nil, function()
			revealed = true
		end, { ready = titleUp })
		local cam = game:GetService("Workspace").CurrentCamera
		Health.ok("opening", string.format("played and ended; the camera is %s again", if cam then cam.CameraType.Name else "?"))
	end)
	revealed = true
	-- (the opening's logo stays on the dark until the title is up: OpeningCutscene, opts.ready)
end
-- (BitLeveling) capes, robe tails and scarves made with bones swing (SmartBone-style)
task.spawn(start, "cloth", function()
	require(script:WaitForChild("ClothPhysics")).start()
	-- (what floats on a weapon: a staff's broken ring, an orb's hoops, a tassel)
	pcall(function()
		require(script:WaitForChild("WeaponIdle")).start()
	end)
	-- (the Graphics level: Auto's measuring and the world passes; UI/Settings and App set it)
	pcall(function()
		require(script:WaitForChild("Graphics")).start()
	end)
end)
if live then
	task.spawn(start, "city walk", function()
		-- (the backdrop the live city pauses while you walk it: the game's own. BitLeveling's
		-- is the Hunter skyline; the City pack's skyline is never loaded here)
		local own = if Config.pack == nil or Config.pack == "City" then "BackdropCity" else "BackdropSkyline"
		require(script:WaitForChild("HunterLive")).start({
			backdrops = { require(script:WaitForChild(own)) },
		})
	end)
	-- (flight over the city, a summoner's mount, the class UPGRADE prompt: client/Movement)
	task.spawn(start, "movement", function()
		require(script:WaitForChild("Movement")).start()
	end)
end
start("app", function()
	require(script:WaitForChild("App")).start()
end)
