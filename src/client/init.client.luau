-- LifeSim client entry. The installer clones this script into each player's PlayerGui.
-- (BitLeveling) the opening plays first (a raid party walking into a Gate; Skip ends it), then
-- the live city starts alongside the app, and the app opens on the title screen (PLAY, then the
-- main menu: UI/TitleMenu). None of it does anything on a server without the live city.
-- Every system starts through Hunter/Health (a pcall each: one that breaks can't stop the rest),
-- and in Studio one "[BitLeveling] health:" block in Output says which started and which didn't,
-- the server's systems with them.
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
	pcall(function()
		Loading = require(script:WaitForChild("UI"):WaitForChild("LoadingScreen", 5) :: any)
		loadingScreen = Loading.show(nil, { music = if openingNext then Config.music else nil })
	end)
end
-- (the title is up, or the app's own screen has moved on from its first words)
local function titleUp(): boolean
	local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
	if not pg or pg:FindFirstChild("BitLevelingTitle", true) then
		return true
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
if bitLeveling then
	start("kit/mesh", function()
		if Config.kitFromData == false then
			Health.ok("kit/mesh", "off (Config.kitFromData = false): parts only")
			return
		end
		local hunter = shared:FindFirstChild("Hunter")
		if hunter and hunter:FindFirstChild("KitFromData") then
			require(hunter:FindFirstChild("KitFromData")).start()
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
	-- (the opening's screen is up; or the title, where there's no opening or it couldn't start)
	pcall(loadingScreen.finish, function()
		local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
		if openingNext and pg and pg:FindFirstChild("OpeningCutsceneGui") then
			return true
		end
		return titleUp()
	end, 15)
end
if openingNext then
	start("opening", function()
		local OC = require(script:WaitForChild("OpeningCutscene"))
		OC.play()
		-- (Studio's health block: it ran to its end, and gave the camera back)
		if OC.lastError then
			Health.fail("opening", "it ended, but a frame failed: " .. tostring(OC.lastError))
		else
			local cam = game:GetService("Workspace").CurrentCamera
			Health.ok("opening", string.format("played and ended; the camera is %s again", if cam then cam.CameraType.Name else "?"))
		end
	end)
	-- (a track the loading screen started that the opening never took up stops)
	pcall(function()
		local early = game:GetService("SoundService"):FindFirstChild("OpeningMusic")
		if early and early:GetAttribute("Early") then
			early:Destroy()
		end
	end)
	-- (from the opening's black to the title: black until the title is up)
	if Loading then
		pcall(Loading.curtain, nil, titleUp, 15)
	end
end
-- (BitLeveling) capes, robe tails and scarves made with bones swing (SmartBone-style)
task.spawn(start, "cloth", function()
	require(script:WaitForChild("ClothPhysics")).start()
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
end
start("app", function()
	require(script:WaitForChild("App")).start()
end)
