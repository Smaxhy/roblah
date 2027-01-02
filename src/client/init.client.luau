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
-- (a server that is stuck on its way up, or broke: where, in this log too. src/Install.server writes it)
pcall(function()
	for name, what in { LifeSimStart = "the server's start: ", LifeSimTrouble = "the server: " } do
		local function tell()
			local words = ReplicatedStorage:GetAttribute(name)
			if type(words) == "string" then
				warn("[BitLeveling] " .. what .. words)
			end
		end
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(tell)
		tell()
	end
end)
-- EVERYTHING IS HERE BEFORE ANYTHING STARTS. This script can run while the rest is still arriving, and a
-- screen that asks for a piece that isn't there yet breaks for good. The installer says how many
-- pieces there are ("Pieces"); the first screen (src/first) is up meanwhile. When nothing new has
-- come for a while the start goes on with what there is.
local function arrived(root: Instance, quiet: number, max: number)
	local want = root:GetAttribute("Pieces")
	if type(want) ~= "number" then
		return
	end
	local by, last, since = os.clock() + max, -1, os.clock()
	while os.clock() < by do
		local n = #root:GetDescendants()
		if n >= want then
			return
		end
		if n ~= last then
			last, since = n, os.clock()
		elseif os.clock() - since > quiet then
			local ok, loaded = pcall(function()
				return game:IsLoaded()
			end)
			if loaded or not ok then
				break
			end
		end
		task.wait(0.05)
	end
	warn(string.format("[BitLeveling] %s: %d of %d pieces are here; starting anyway", root.Name, #root:GetDescendants(), want))
end
arrived(script, 6, 90)
arrived(shared, 6, 90)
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
		-- (the one that has been up since the first moment, src/first: taken over as it stands, its bar goes on)
		pcall(function()
			local mod = game:GetService("ReplicatedFirst"):FindFirstChild("LoadingScreen", true)
			local there = mod and (require(mod :: any) :: any) or nil
			if there and there.current and not there.current.finished and there.current.gui.Parent then
				Loading, loadingScreen = there, there.current
			end
		end)
		if not loadingScreen then
			Loading = require(script:WaitForChild("UI"):WaitForChild("LoadingScreen", 5) :: any)
			local now = Loading.current
			loadingScreen = if now and not now.finished and now.gui.Parent then now else Loading.show(nil, {}) -- (the opening brings its own music)
		end
		loadingScreen.taken = true
		loadingScreen.step(Loading.WORDS)
		pcall(function()
			Loading.Ready = require(script:WaitForChild("FigureReady", 5) :: any)
		end)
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
	-- (the flames, falls and doors of light the server builds, drawn as fire, water and light)
	pcall(function()
		require(script:WaitForChild("WorldGlow")).start()
	end)
	if not okMood then
		warn("[BitLeveling] dungeon mood didn't start: " .. tostring(errMood))
	end
	pcall(function()
		require(script:WaitForChild("IslandSkin")).start()
	end)
	-- (Kettlehorn's lava, its smoke and its breath: client/LavaWorld waits for the island)
	pcall(function()
		require(script:WaitForChild("LavaWorld")).watch()
	end)
	local ok, err = pcall(function()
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
-- (the loading screen waits only for what comes next: your save and the film, or with no film your save, the city and your
-- figure. Everything else goes on behind it. START NOW cuts it short after a few seconds)
local me = game:GetService("Players").LocalPlayer
local openingPrep: any = nil
if loadingScreen then
	start("loading", function()
		-- (the opening is made ready under this screen: its street, everybody in it, its music. What it
		-- is, whole or short, comes with your save)
		local function scene(): (boolean, number?)
			if not openingNext or me:GetAttribute("IntroPref") == "off" then
				return true
			end
			local pref = me:GetAttribute("IntroPref")
			if not pref then
				return false, 0
			end
			if not openingPrep then
				-- (who is in it: the Hunter of your own save, where there is one)
				local movie = require(script:WaitForChild("OpeningCutscene", 5) :: any)
				local ok, Boot = pcall(function()
					return require(script:FindFirstChild("Boot") :: any) :: any
				end)
				local hello = if ok then Boot.hello else nil
				openingPrep = (require(script:WaitForChild("OpeningSeven", 5) :: any) :: any).prepare(movie.mine(hello and hello.life))
			end
			local d, t = openingPrep.count()
			return openingPrep.whole(), d / math.max(1, t)
		end
		local Boot: any = nil
		pcall(function()
			Boot = require(script:WaitForChild("Boot", 5) :: any)
			Boot.begin()
		end)
		local hunter = shared:FindFirstChild("Hunter")
		-- (nothing else moves on this screen: the models are built three times as fast under it)
		local kfd: any, garb: any = nil, nil
		pcall(function()
			kfd = require(hunter:FindFirstChild("KitFromData") :: any)
		end)
		pcall(function()
			garb = require(hunter:FindFirstChild("GarbClient") :: any)
		end)
		local purse: any = nil
		pcall(function()
			purse = require(hunter:FindFirstChild("FramePurse") :: any)
			purse.rush = 4
		end)
		local pace = { kfd and kfd.BUDGET, garb and garb.HURRY, kfd and kfd.ARMS_BUDGET }
		pcall(function()
			kfd.BUDGET, kfd.ARMS_BUDGET = kfd.BUDGET * 3, kfd.ARMS_BUDGET * 3
		end)
		pcall(function()
			garb.HURRY *= 2.5
		end)
		local warmed = false
		task.spawn(function()
			-- (the app's screens and the city's code are read in, and the street the opening and the title
			-- stand in is built)
			pcall(function()
				require(script:WaitForChild("App", 5) :: any)
			end)
			if live then
				task.wait()
				pcall(function()
					require(script:WaitForChild("HunterLive", 5) :: any)
				end)
			end
			pcall(function()
				local own = if Config.pack == nil or Config.pack == "City" then nil else script:FindFirstChild("BackdropSkyline")
				if own and live then
					local Sky = require(own) :: any
					Sky.build()
					while not Sky.isReady() do
						task.wait(0.1)
					end
				end
			end)
			warmed = true
		end)
		local function fitting(room: Instance)
			local Actors = require(script:WaitForChild("Actors", 5) :: any)
			local hello = Boot and Boot.hello
			local life = hello and hello.life
			local ap = life and life.alive and life.appearance
			if type(ap) == "table" and type(ap.r6) == "table" then
				local o: any = {}
				pcall(function()
					o = table.clone(require(hunter:FindFirstChild("OneLook") :: any).opts(ap))
				end)
				o.look, o.name = ap.r6, "You"
				Actors.person(room, o)
			else
				-- (nobody yet: the Hunter the opening ends on, who stands on the title)
				local G = require(script:WaitForChild("OpeningCutscene", 5) :: any).GROWN
				Actors.person(room, { name = "You", preset = G.preset, look = G.look, weapon = { base = G.weapon, stars = 3 }, rank = G.rank, class = G.class })
			end
		end
		local figure = Loading.figureStep(loadingScreen, fitting)
		-- (is the film next? Then it dresses your Hunter itself, and the title's place has its seven seconds)
		local function filmNext(): boolean
			return openingNext and me:GetAttribute("IntroPref") ~= "off"
		end
		local ok, err = pcall(Loading.run, loadingScreen, {
			{ weight = 1, max = 12, done = function()
				return not Boot or Boot.hello ~= nil
			end },
			{ weight = 6, max = 14, done = function()
				if filmNext() then
					return scene()
				end
				return true
			end },
			-- (the city behind the title: a moment's wait if the film is next, so it has an easy start)
			{ weight = 1, max = 2, done = function()
				return warmed or not filmNext()
			end },
			{ weight = 3, max = 10, done = function(): (boolean, number?)
				if filmNext() then
					return true
				end
				local done, part = figure.done()
				return done and warmed, part
			end },
		})
		pcall(function()
			kfd.BUDGET, kfd.ARMS_BUDGET = pace[1], pace[3]
		end)
		pcall(function()
			garb.HURRY = pace[2]
		end)
		pcall(function()
			purse.rush = 1
		end)
		if not ok then
			error(err, 0)
		end
	end)
end
-- (the opening plays every time you come in, unless your settings say off or you come to a friend: server/init. SKIP ends it
-- at any moment. The loading screen lifts once its first picture stands, or the title is up where there is no opening)
if openingNext then
	local by = os.clock() + 4
	while me:GetAttribute("IntroPref") == nil and os.clock() < by do
		task.wait()
	end
end
local introPref = me:GetAttribute("IntroPref") or "short"
local playOpening = openingNext and introPref ~= "off"
local revealed = false
if openingPrep and not playOpening then
	pcall(openingPrep.destroy)
	openingPrep = nil
end
if loadingScreen then
	task.spawn(function()
		pcall(loadingScreen.finish, function()
			return revealed or (not playOpening and titleUp())
		end, if playOpening then 45 else 15)
	end)
end
-- THE MENU FIRST, THEN THE STREET. The city's own code, flying and swinging cloth used to be started here,
-- before the menu: on a slow computer the title waited in the dark for things nobody had asked for yet.
-- They start once the app has made its first screen (it often still waits for its figure then), and
-- after ten seconds whatever happens
local menuMade = false
local filming = playOpening -- (and nothing heavy begins while the opening plays)
task.spawn(function()
	local by = os.clock() + (if playOpening then 30 else 10)
	while (not menuMade or filming) and os.clock() < by do
		task.wait()
	end
	-- (BitLeveling) capes, robe tails and scarves made with bones swing (SmartBone-style)
	task.spawn(start, "cloth", function()
		require(script:WaitForChild("ClothPhysics")).start()
		-- (what floats on a weapon: a staff's broken ring, an orb's hoops, a tassel)
		pcall(function()
			require(script:WaitForChild("WeaponIdle")).start()
			require(script:WaitForChild("WeaponShift")).start()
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
end)
-- THE OPENING (client/OpeningSeven): seven seconds, with the way into the menu in them. So the menu is made first, under the
-- loading screen; then the film plays over it, and its last moment lifts off a title that stands there ready. It runs in a
-- thread of its own, with a time it must be over by: nothing in it can keep anybody from the menu
if playOpening then
	task.spawn(function()
		local until_ = os.clock() + 12
		while not titleUp() and os.clock() < until_ do
			task.wait()
		end
		local over, called = false, false
		task.spawn(function()
			start("opening", function()
				pcall(function()
					require(script:WaitForChild("Sfx")).setVolume(me:GetAttribute("EffectsVolume") or 0.8)
				end)
				local good = (require(script:WaitForChild("OpeningSeven", 10) :: any) :: any).play({
					prep = openingPrep,
					reveal = function()
						revealed = true
						-- (until its curtain is really gone: it would lie over the first second)
						local gone = os.clock() + 2
						while loadingScreen and loadingScreen.gui and loadingScreen.gui.Parent and os.clock() < gone do
							task.wait()
						end
					end,
					cancelled = function()
						return called
					end,
				})
				local cam = game:GetService("Workspace").CurrentCamera
				Health.ok("opening", string.format("%s; the camera is %s again", if good then "played" else "skipped or not shown", if cam then cam.CameraType.Name else "?"))
			end)
			over = true
		end)
		local by = os.clock() + 30
		while not over and os.clock() < by do
			task.wait()
		end
		if not over then
			called = true
			warn("[BitLeveling] the opening didn't end by itself: the menu goes on without it")
			task.wait(1)
		end
		-- (however it ended: every screen it hid is on, and nothing of it lies over them)
		pcall(function()
			local seven = require(script:FindFirstChild("OpeningSeven") :: any) :: any
			if called then
				seven.clear()
			else
				task.delay(0.6, seven.clear) -- (its dark is still going: a third of a second)
			end
		end)
		revealed = true
		filming = false
		if openingPrep then
			pcall(openingPrep.destroy)
		end
	end)
end
-- (and from then on somebody looks: two seconds with no screen of the game up, and the menu is brought back)
if live then
	task.spawn(function()
		local by = os.clock() + 90
		while (filming or not menuMade or (loadingScreen and loadingScreen.gui.Parent)) and os.clock() < by do
			task.wait(0.25)
		end
		local ok, err = pcall(function()
			(require(script:WaitForChild("MenuGuard", 5) :: any) :: any).start()
		end)
		if not ok then
			warn("[BitLeveling] the menu's guard: " .. tostring(err))
		end
	end)
end
-- THE MENU COMES UP, WHATEVER HAPPENS. The app is started; if it breaks before its first screen, or
-- shows none for a long while, what it made is cleared and it starts again, once by itself, then
-- each time TRY AGAIN is pressed.
start("menu", function()
	local App: any = nil
	local function rescue(why: string)
		local pg = me:FindFirstChild("PlayerGui")
		local pressed = false
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "BitLevelingRescue", true, false, 300
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Parent = pg
		local ok, w = pcall(function()
			return (require(script:WaitForChild("UI"):WaitForChild("TitleMenu", 5) :: any) :: any).waiting(gui, function()
				pressed = true
			end)
		end)
		if ok then
			w.say(why)
		else
			-- (not even that: two plain words and a button)
			local b = Instance.new("TextButton")
			b.Name, b.Size, b.Text, b.TextSize = "TryAgain", UDim2.fromScale(1, 1), why .. "  Tap to try again.", 22
			b.Parent = gui
			b.Activated:Connect(function()
				pressed = true
			end)
		end
		while not pressed do
			task.wait(0.1)
		end
		gui:Destroy()
	end
	local tries = 0
	while true do
		tries += 1
		local ended, fine = false, false
		task.spawn(function()
			fine = start(if tries == 1 then "app" else "app, try " .. tries, function()
				App = require(script:WaitForChild("App", 20) :: any)
				App.start()
			end)
			ended = true
			menuMade = true
		end)
		local by = os.clock() + 40
		while not ended and not titleUp() and os.clock() < by do
			task.wait(0.1)
		end
		-- (its first screen is up; a break after that is told apart from one before it)
		while titleUp() and not ended do
			task.wait(0.1)
		end
		if ended and fine then
			break
		end
		if App then
			pcall(App.reset)
		end
		if tries >= 2 then
			rescue("Something didn't load.")
		end
	end
end)
