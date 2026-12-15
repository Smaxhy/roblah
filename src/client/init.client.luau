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
	-- (the tailored clothes: their meshes are built here, then laid over every outfit piece)
	pcall(function()
		local hunter = shared:FindFirstChild("Hunter")
		if hunter and hunter:FindFirstChild("Outfit") then
			require(hunter.Outfit).startClient()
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
			return
		end
		local hunter = shared:FindFirstChild("Hunter")
		if hunter and hunter:FindFirstChild("KitFromData") then
			require(hunter:FindFirstChild("KitFromData")).start()
            if hunter:FindFirstChild("TailoredMeshes") then require(hunter.TailoredMeshes).start() end
			require(script:WaitForChild("KitDresser")).start({ hunter = hunter })
		end
	end)
	if not ok then
		warn("[BitLeveling] the mesh kit failed to start (parts are used): " .. tostring(err))
	end
end
if live and Config.hunterLive.opening ~= false then
    local me=game:GetService("Players").LocalPlayer
    local cover=Instance.new("ScreenGui")
    cover.Name="Joining" cover.IgnoreGuiInset=true cover.DisplayOrder=119 cover.Parent=me:WaitForChild("PlayerGui")
    local b=Instance.new("TextButton")
    b.Size=UDim2.fromScale(1,1) b.BackgroundColor3=Color3.fromRGB(6,14,26) b.Font=Enum.Font.GothamBold
    b.TextSize=17 b.TextColor3=Color3.fromRGB(142,226,223) b.AutoButtonColor=false
    b.Text="B I T L E V E L I N G" b.Parent=cover
    local rail=Instance.new("Frame",b)
    rail.AnchorPoint=Vector2.new(.5,0) rail.Position=UDim2.new(.5,0,.5,28) rail.Size=UDim2.fromOffset(192,2)
    rail.BackgroundColor3=Color3.fromRGB(28,53,71) rail.BorderSizePixel=0
    local fill=rail:Clone() fill.AnchorPoint=Vector2.zero fill.Position=UDim2.new() fill.Size=UDim2.fromScale(.04,1)
    fill.BackgroundColor3=b.TextColor3 fill.Parent=rail
    local hint=Instance.new("TextLabel",b) hint.BackgroundTransparency=1 hint.Size=UDim2.new(1,0,0,24)
    hint.Position=UDim2.new(0,0,.5,44) hint.Font=Enum.Font.GothamMedium hint.TextSize=12
    hint.TextColor3=Color3.fromRGB(157,184,205) hint.Text="SKIP INTRO"
    local function progress(n)
        if cover.Parent then game:GetService("TweenService"):Create(fill,TweenInfo.new(.32),{Size=UDim2.fromScale(n,1)}):Play() end
    end
    local skip=false
    b.Activated:Connect(function() skip=true end)
    cover.ResetOnSpawn=false
    local ok, err = pcall(function()
        local movie=require(script:WaitForChild("OpeningCutscene"))
        local kit=require(shared.Hunter.KitFromData)
        local deadline=os.clock()+25
        local function ready(key)
            local state=kit.state(key)
            return state=="ready" or state=="published"
        end
        local last=0
        repeat
            local n=(ready("kit") and .45 or .06)+(ready("world") and .32 or .04)
            if n~=last then progress(n) last=n end
            task.wait(.08)
        until skip or me:GetAttribute("IntroPref")=="off" or os.clock()>deadline or (ready("kit") and ready("world") and game:IsLoaded())
        if not ready("kit") or not ready("world") then skip=true end
        local pref=me:GetAttribute("IntroPref") or "short"
        require(script.Sfx).setVolume(me:GetAttribute("EffectsVolume") or .8)
        if not skip and pref~="off" then
            progress(.84)
            movie.play(pref,function() return skip end,function() progress(1) task.wait(.32) cover:Destroy() end)
        end
	end)
    cover:Destroy()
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
