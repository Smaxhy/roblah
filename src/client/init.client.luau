-- LifeSim client entry. The installer clones this script into each player's PlayerGui.
-- (BitLeveling) the opening plays first (a raid party walking into a Gate; Skip ends it), then
-- the live city starts alongside the app, and the app opens on the title screen (PLAY, then the
-- main menu: UI/TitleMenu). None of it does anything on a server without the live city.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("LifeSim")
local okCfg, Config = pcall(require, shared:WaitForChild("Config"))
local live = okCfg and type(Config) == "table" and type(Config.hunterLive) == "table" and Config.hunterLive.enabled ~= false
-- (BitLeveling) one soft glow, whoever turns bloom on, and neon that doesn't blind (client/LightGuard)
pcall(function()
	require(script:WaitForChild("LightGuard")).start()
end)
-- (BitLeveling) sound, before anything shows: the effects mix and its sources (Config.sfx), every
-- button's click and hover (UiSounds watches PlayerGui), and the 3D world's library (WorldSfx).
-- The app's own Sfx.start later is a no-op; a missing sound just stays quiet.
do
	local ok, err = pcall(function()
		if okCfg and type(Config) == "table" and type(Config.sfx) == "table" then
			require(script:WaitForChild("Sfx")).start(Config.sfx)
		end
		require(script:WaitForChild("UiSounds")).start()
		require(script:WaitForChild("WorldSfx")).start()
	end)
	if not ok then
		warn("[BitLeveling] sound failed to start: " .. tostring(err))
	end
end
-- (BitLeveling) the Blender meshes, built on this client from the data the place carries
-- (Hunter/KitFromData: nothing uploaded or imported) and laid over everything it shows (KitDresser):
-- started before the opening, so its party and its street wear them as they arrive. Where the
-- place doesn't allow EditableMesh, everything stays parts. (Config.kitFromData = false: off.)
if live or (okCfg and type(Config) == "table" and Config.pack == "BitLeveling") then
	local ok, err = pcall(function()
		if Config.kitFromData == false then
			return
		end
		local hunter = shared:FindFirstChild("Hunter")
		if hunter and hunter:FindFirstChild("KitFromData") then
			require(hunter:FindFirstChild("KitFromData")).start()
			require(script:WaitForChild("KitDresser")).start({ hunter = hunter })
		end
	end)
	if not ok then
		warn("[BitLeveling] the mesh kit failed to start (parts are used): " .. tostring(err))
	end
end
if live and Config.hunterLive.opening ~= false then
	local ok, err = pcall(function()
		require(script:WaitForChild("OpeningCutscene")).play()
	end)
	if not ok then
		warn("[BitLeveling] opening cutscene failed: " .. tostring(err))
	end
end
-- (BitLeveling) capes, robe tails and scarves made with bones swing (SmartBone-style)
task.spawn(function()
	local ok, err = pcall(function()
		require(script:WaitForChild("ClothPhysics")).start()
	end)
	if not ok then
		warn("[BitLeveling] cloth physics failed: " .. tostring(err))
	end
end)
if live then
	task.spawn(function()
		local ok, err = pcall(function()
			-- (the backdrop the live city pauses while you walk it: the game's own. BitLeveling's
			-- is the Hunter skyline; the City pack's skyline is never loaded here)
			local own = if Config.pack == nil or Config.pack == "City" then "BackdropCity" else "BackdropSkyline"
			require(script:WaitForChild("HunterLive")).start({
				backdrops = { require(script:WaitForChild(own)) },
			})
		end)
		if not ok then
			warn("[BitLeveling] live city client failed: " .. tostring(err))
		end
	end)
end
require(script:WaitForChild("App")).start()
