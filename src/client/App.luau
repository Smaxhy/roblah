--[[
	Client app: builds the UI layers, talks to the server, routes screens.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local SocialService = game:GetService("SocialService")
local MarketplaceService = game:GetService("MarketplaceService")
local TextChatService = game:GetService("TextChatService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local UI = script.Parent:WaitForChild("UI")
local Theme = require(UI:WaitForChild("Theme"))
local Kit = require(UI:WaitForChild("Kit"))
local Motion = require(UI:WaitForChild("Motion"))
local Hud = require(UI:WaitForChild("Hud"))
local EventCard = require(UI:WaitForChild("EventCard"))
local ClashView = require(UI:WaitForChild("ClashView"))
local BattleView = require(UI:WaitForChild("BattleView"))
local DuelView = require(UI:WaitForChild("DuelView"))
-- (BitLeveling) a fight that isn't walked is one plain card, not a turn-by-turn screen
local FightView = require(UI:WaitForChild("FightView"))
local Sheets = require(UI:WaitForChild("Sheets"))
local Screens = require(UI:WaitForChild("Screens"))
local Prompt = require(UI:WaitForChild("Prompt"))
local Social = require(UI:WaitForChild("Social"))
local Celebrate = require(UI:WaitForChild("Celebrate"))
local Alerts = require(UI:WaitForChild("Alerts"))
local Notices = require(script.Parent:WaitForChild("Notices")) :: any -- (what comes up by itself, in one queue)
local Layout = require(UI:WaitForChild("Layout"))
local Format = require(UI:WaitForChild("Format"))
local SidePanel = require(UI:WaitForChild("SidePanel"))
local SurnameRoll = require(UI:WaitForChild("SurnameRoll"))
local Settings = require(UI:WaitForChild("Settings"))
local AdminMenu = require(UI:WaitForChild("AdminMenu"))
local Intro = require(UI:WaitForChild("Intro"))
-- (BitLeveling) the title screen and main menu, when the game's live city is on
local okTitle, TitleMenu = pcall(function()
	return require(UI:WaitForChild("TitleMenu", 2))
end)
local QuickStart = require(UI:WaitForChild("QuickStart"))
local Lobby = require(UI:WaitForChild("Lobby"))
local Guide = require(UI:WaitForChild("Guide"))
local BirthReveal = require(UI:WaitForChild("BirthReveal"))
local RankDay = require(UI:WaitForChild("RankDay"))
local Cutscene = require(UI:WaitForChild("Cutscene"))
local Stage = require(UI:WaitForChild("Stage"))
-- (BitLeveling) the fights' own cutscenes, filmed in a Gate (UI/Stage's are the other pack's)
local okCine, FightCine = pcall(function()
	return require(UI:WaitForChild("FightCine", 2))
end)
if not okCine then
	FightCine = nil
end
local function cineOn(c: any): boolean
	if not FightCine then
		return false
	end
	local ok, on = pcall(FightCine.enabled, c)
	return ok and on == true
end
local Fx3D = require(UI:WaitForChild("Fx3D"))
local World3D = require(UI:WaitForChild("World3D"))
-- (walking the live city, or inside a Gate: the life screens are put away, so none of their
-- scenes may play there. They used to: going into a Gate from a card played the card's fight
-- film on a hidden screen, with the camera held on its stage, before the dungeon was shown.)
local function inLiveCity(): boolean
	local ok, on = pcall(function()
		local m = script.Parent:FindFirstChild("HunterLive")
		return m ~= nil and Theme.isHunter() and (require(m) :: any).walking == true
	end)
	return ok and on == true
end
World3D.walkingHook = inLiveCity
local Tip = require(UI:WaitForChild("Tip"))
local Layers = require(UI:WaitForChild("Layers")) :: any -- (who has the screen)
local Emblem = require(UI:WaitForChild("Emblem"))
local OfficeSheet = require(UI:WaitForChild("OfficeSheet"))
-- (v0.19) the party and the people in your life (BitLeveling: Engine/Party, server/HunterParty)
local PartySheet = require(UI:WaitForChild("PartySheet"))
local NpcProfile = require(UI:WaitForChild("NpcProfile"))
-- (guilds) the Hunter app's Gate alerts, your guild, the directory and the licence auction
local okGuild, GuildUi = pcall(function()
	return require(UI:WaitForChild("GuildUi", 2))
end)
local DeathScene = require(UI:WaitForChild("DeathScene"))
local ChapterCard = require(UI:WaitForChild("ChapterCard"))
local Tutorial = require(UI:WaitForChild("Tutorial"))
-- (blueprint) the backdrop behind the UI is the game's own (pack.backdrop, sent with hello) and
-- is only loaded once it's known: "skyline" (BitLeveling's Hunter city, client/BackdropSkyline),
-- "city" (the City pack's skyline, client/BackdropCity), "crater" (a lit crater town,
-- client/Backdrop) or "none". A game never loads another game's backdrop.
local BACKDROP_MODULES = { skyline = "BackdropSkyline", city = "BackdropCity", crater = "Backdrop" }
local function backdropModule(style: string?): any?
	local name = style and BACKDROP_MODULES[style]
	if not name then
		return nil
	end
	-- (a build leaves out the other games' backdrops: tools/newgame. Not there, there's none)
	local mod = script.Parent:FindFirstChild(name) or script.Parent:WaitForChild(name, 5)
	if not mod then
		warn("[LifeSim] backdrop " .. tostring(name) .. " isn't in this build: no backdrop behind the menus")
		return nil
	end
	local ok, m = pcall(function()
		return require(mod)
	end)
	if not ok then
		warn("[LifeSim] backdrop " .. tostring(name) .. " failed to load: " .. tostring(m))
		return nil
	end
	return m
end
local Net = require(script.Parent:WaitForChild("Net")) :: any
local Boot = require(script.Parent:WaitForChild("Boot")) :: any
local Music = require(script.Parent:WaitForChild("Music"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
-- (BitLeveling) a Hunter rank that rises (an awakening, a re-awakening) is a moment in the city
local okCine, Cinematics = pcall(function()
	return require(script.Parent:WaitForChild("Cinematics", 2))
end)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local App: any = {}
local started = false
local run = 0 -- (which start this is: an app that broke and was started again lets go of the old one)
App.LAYERS = { "LifeSimMain", "LifeSimBack", "LifeSimSide", "LifeSimSheets", "HunterTools", "LifeSimModal", "LifeSimClash", "LifeSimCinema", "LifeSimToast", "LifeSimGear", "LifeSimParty", "LifeSimTutorial", "LifeSimIntro", "LifeSimFX", "LifeSimWaiting", "LifeSimQuickBar", "LifeSimModMenu", "WardrobeLayer" }

-- a part of the screen that isn't the menu: when it breaks it's named in the Output and `spare`
-- stands in, and the rest goes on (the owner's play-test: "menus that dont load")
local function part(name: string, fn: () -> any, spare: any?): any
	local ok, res = xpcall(fn, function(err)
		return tostring(err) .. "\n" .. debug.traceback()
	end)
	if ok then
		return res
	end
	warn("[BitLeveling] the app went on without its " .. name .. ": " .. tostring(res))
	return spare
end

local function layerGui(playerGui: Instance, name: string, order: number, shifted: boolean?)
	local gui: ScreenGui = new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = order,
		Parent = playerGui,
	})
	local column = new("Frame", {
		Name = "Column",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = gui,
	})
	column:SetAttribute("Column", true)
	local scale = new("UIScale", { Parent = column })
	local function fit()
		local abs = gui.AbsoluteSize
		if abs.X <= 0 or abs.Y <= 0 then
			return
		end
		-- fit the screen (a wide one is filled edge to edge), with the player's size setting
		local s = Layout.scaleFor(abs)
		scale.Scale = s
		-- the life column is as wide as the middle panel when the screen has three
		local full = shifted and Layout.mainWidth ~= nil
		local roomy = abs.X / s >= 1100 -- a wide canvas: cards and sheets get more room to read in
		local w = math.min(if full then Layout.mainWidth :: number elseif roomy then 660 else Theme.sizes.columnWidth, abs.X / s - 16)
		local h = abs.Y / s - (if full then 2 * Layout.MARGIN else 16)
		column.Size = UDim2.fromOffset(w, h)
		-- the life column steps left on a wide screen so it and the hub sit centered together;
		-- with three panels it never steps so far that the left one (beside it) leaves the screen
		local shift = if shifted then Layout.mainShift else 0
		if full and Layout.leftWidth then
			local half = abs.X / s / 2
			shift = math.max(shift, Layout.MARGIN + (Layout.leftWidth :: number) + Layout.GAP + w / 2 - half)
		end
		column.Position = UDim2.new(0.5, shift * s, 0.5, 0)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	Layout.changed:Connect(fit)
	fit()
	return gui, column
end

-- the app broke before its first screen: everything it made goes, and start() may run again
function App.reset()
	run += 1
	started = false
	App.ctx = nil
	pcall(function()
		table.clear(Sheets.stack)
	end)
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	for _, name in App.LAYERS do
		local gui = pg and pg:FindFirstChild(name)
		while gui do
			gui:Destroy()
			gui = pg:FindFirstChild(name)
		end
	end
end

function App.start()
	if started then
		return
	end
	started = true
	run += 1
	local mine = run

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

	pcall(function()
		playerGui.ScreenOrientation = Enum.ScreenOrientation.Portrait
	end)
	for _, coreType in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(coreType, false)
		end)
	end

	local Shared = ReplicatedStorage:WaitForChild("LifeSim")
	local Config = require(Shared:WaitForChild("Config"))
	local Remotes = Shared:WaitForChild("Remotes")
	-- (client/Net: a time limit on every question, so no screen waits on the server for good)
	local Request = Net.wrap(Remotes:WaitForChild("Request"))
	local Push = Remotes:WaitForChild("Push") :: RemoteEvent
	Music.start(Config.music)
	Sfx.start(Config.sfx)
	Sfx.setDucker(Music.duck) -- (v0.18) big moments dip the music under them

	-- background: soft vignette so the column reads over the city
	local back = new("ScreenGui", {
		Name = "LifeSimBack",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		DisplayOrder = 1,
		Parent = playerGui,
	})
	local shade = new("Frame", {
		BackgroundColor3 = C.shade,
		BackgroundTransparency = if Config.backdrop then 0.25 else 0,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = back,
	})
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.3, 0.75),
			NumberSequenceKeypoint.new(0.7, 0.75),
			NumberSequenceKeypoint.new(1, 0.1),
		}),
		Parent = shade,
	})
	-- the City pack gets its own skyline (built once the districts are known, after hello)
	-- (blueprint) which backdrop is the game's own choice (pack.backdrop: "city", "crater" or
	-- "none", sent with hello); the old packs default to theirs
	local NO_BACKDROP = { build = function() end, setArea = function() end, cinematic = function() end }
	local cityBackdrop = Config.pack == nil or Config.pack == "City"
	local Backdrop: any = NO_BACKDROP

	local _, mainColumn = layerGui(playerGui, "LifeSimMain", 5, true)
	-- the side panels (lore, the city, you): docked on wide screens, a drawer on phones
	local sideGui = new("ScreenGui", {
		Name = "LifeSimSide",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 6,
		Parent = playerGui,
	})
	local _, sheetColumn = layerGui(playerGui, "LifeSimSheets", 36)
    local _,quickColumn=layerGui(playerGui,"HunterTools",51)
	local _, modalColumn = layerGui(playerGui, "LifeSimModal", 8)
	local _, clashColumn = layerGui(playerGui, "LifeSimClash", 9)
	local cinemaGui = new("ScreenGui", {
		Name = "LifeSimCinema",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 30,
		Parent = playerGui,
	})
	-- (UI/Layers: while a scene plays, no window is over it)
	cinemaGui.ChildAdded:Connect(function(c)
		if c:IsA("GuiObject") then
			Layers.open(c, { kind = "scene" })
		end
	end)
	-- (over every sheet and menu: the answer to a press is no use under the thing you pressed)
	local _, toastColumn = layerGui(playerGui, "LifeSimToast", 46)
	-- the Gear page wherever you are: over the walked city and inside a Gate (the BAG, the
	-- dungeon HUD's GEAR) it opens here, on a layer the walk keeps on (client/HunterLive KEEP_ON)
	local _, gearColumn = layerGui(playerGui, "LifeSimGear", 11)
	-- (v0.19) the PARTY screen and people's profiles: whole-screen, over the sheets, under fights
	local partyGui = new("ScreenGui", {
		Name = "LifeSimParty",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 8,
		Parent = playerGui,
	})
	local tutorialGui = new("ScreenGui", {
		Name = "LifeSimTutorial",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 15,
		Parent = playerGui,
	})
	local introGui = new("ScreenGui", {
		Name = "LifeSimIntro",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 20,
		Parent = playerGui,
	})

	-- hover and tap explanations are drawn over everything but the intro
	Tip.setLayer(tutorialGui)

	-- full-screen effects: damage flash and sanity static
	local fxGui = new("ScreenGui", {
		Name = "LifeSimFX",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		DisplayOrder = 11,
		Parent = playerGui,
	})
	local flashFrame = new("Frame", {
		BackgroundColor3 = C.crimson,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = fxGui,
	})
	local fx = {}
	function fx.flash(color: Color3, intensity: number)
		if not Kit.effects then
			return
		end
		flashFrame.BackgroundColor3 = color
		flashFrame.BackgroundTransparency = 1 - math.clamp(intensity, 0.05, 0.6)
		Kit.tween(flashFrame, 0.45, { BackgroundTransparency = 1 })
	end
	function fx.static(amount: number)
		if not Kit.effects then
			return
		end
		local bars = math.floor(4 + amount * 8)
		for _ = 1, bars do
			local bar = new("Frame", {
				BackgroundColor3 = if math.random() < 0.5 then C.text else C.strange,
				BackgroundTransparency = 0.55 + math.random() * 0.35,
				BorderSizePixel = 0,
				Position = UDim2.new(math.random() * 0.3 - 0.1, 0, math.random(), 0),
				Size = UDim2.new(0.6 + math.random() * 0.6, 0, 0, math.random(2, 7)),
				Parent = fxGui,
			})
			task.delay(0.05 + math.random() * 0.25, function()
				bar:Destroy()
			end)
		end
	end

	-- sound effects (Config.sfx); a few older names map onto the new set
	-- (client/UiSounds: the one family of the interface; a fight's own names are Config.sfx's)
	local FAMILY = { ageUp = "year", win = "statUp", lose = "loss" }
	local function sound(name: string)
		if FAMILY[name] or not Sfx.has(name) then
			Motion.sound(FAMILY[name] or name)
		else
			Sfx.play(name)
		end
	end

	-- toast: every notice is one card in one stack (UI/Alerts: a level's colour, icon and sound,
	-- the same one again merged as "x3", a danger one kept until tapped). The stack is named
	-- "Toasts": a celebration banner, UI/Celebrate, steps it down under itself while it shows.
	Alerts.mount(toastColumn)
	-- toast(text) | toast(text, "good") | toast(text, color) (an old caller's colour: red is a
	-- warning, green good) | toast(text, { level, title, sticky, key, ... })
	local function toast(text: string, how: any?)
		local opts = if type(how) == "table" then how elseif type(how) == "string" then { level = how } else { level = Alerts.level(how) }
		Alerts.push(text, opts)
	end
	-- (client/Notices) a fight or a scene of the life: notices wait for its end
	Notices.money = Format.money

	local state = { info = nil, meta = nil, life = nil, busy = false, world = nil, crew = nil }
	local ctx = { state = state, info = nil, actions = {}, sound = sound, toast = toast, fx = fx }
	Notices.fightWhen("life", function()
		-- (one that is on the screen: walked into a Gate, its own screen is off, and stayed "open" for a
		-- Hunter who had left the others to it, so nothing was said to them till the raid was over)
		return cinemaGui.Enabled ~= false and (state.battleOpen == true or state.duelOpen == true)
	end)
	Notices.busyWhen("life", function()
		return state.cinema == true or state.applying == true
	end)
	-- (the tour points at the screen: a card over it covered its words and its NEXT)
	Notices.busyWhen("tour", function()
		return Tutorial.running == true
	end)
	ctx.prompt = function(opts)
		return Prompt.show(modalColumn, opts)
	end
	App.ctx = ctx -- exposed for tests and for your own add-on scripts
	-- (what a page kept of the last answer is about this life: UI/Kit, Kit.ask)
	Kit.whose = function(): string
		return if state.life then tostring(state.life.id) else "none"
	end

	-- A SCENE THAT BREAKS LEAVES NOTHING BEHIND. One that failed half way stayed on the screen for good, over
	-- everything, and the life behind it waited for its end. -> did it play to its end, what it gave back
	local function scene(layer: any, fn: any, ...: any): (boolean, any)
		local had = {}
		for _, c in layer:GetChildren() do
			had[c] = true
		end
		state.cinema = true
		local ok, res = pcall(fn, ...)
		state.cinema = false
		if not ok then
			warn("[LifeSim] a scene: " .. tostring(res))
			for _, c in layer:GetChildren() do
				if not had[c] and c:IsA("GuiObject") then
					pcall(c.Destroy, c)
				end
			end
		end
		return ok, res
	end

	local loading = Screens.loading(ctx, mainColumn)
	loading.frame.Visible = true

	local function call(action: string, payload: any?)
		-- (a look-up, or a small setting saved, waits for nobody and holds nobody up)
		if Net.isRead(action, payload) then
			local ok, res = pcall(function()
				return Request:InvokeServer(action, payload)
			end)
			if not ok or type(res) ~= "table" then
				return nil
			end
			state.lastError = if res.ok then nil else res.error
			return if res.ok then res else nil
		end
		if state.busy then
			-- (the same press twice is one press; another one waits its turn: it used to be dropped
			-- without a word, and the button seemed dead)
			if state.doing == action then
				return nil
			end
			local by = os.clock() + 8
			while state.busy and os.clock() < by do
				task.wait()
			end
			if state.busy then
				toast("One thing at a time. Try again.", "warning")
				return nil
			end
		end
		state.busy, state.doing = true, action
		if ctx.hud then
			ctx.hud:setBusy(true)
		end
		local ok, res = pcall(function()
			return Request:InvokeServer(action, payload)
		end)
		state.busy, state.doing = false, nil
		if ctx.hud then
			ctx.hud:setBusy(false)
		end
		if not ok or type(res) ~= "table" then
			toast(if Theme.isHunter() then "No answer. Try again." else "Lost the thread. Try again.", "warning")
			return nil
		end
		state.lastError, state.lastNeed, state.lastLate = nil, nil, nil
		if not res.ok then
			state.lastError, state.lastNeed, state.lastLate = res.error, res.need, res.late
			toast(res.error or "That didn't work.", "warning")
			return nil
		end
		return res
	end

	-- first contact (retry while the save loads)
	-- (client/Boot asked while the loading screen was up; then the server is told the opening is
	-- over, on its own, so nothing waits for that. No answer yet: the title comes up all the same,
	-- with TRY AGAIN, and it keeps asking)
	local hello = Boot.take(0)
	if hello then
		task.spawn(function()
			pcall(function()
				Request:InvokeServer("openingDone", { openingFinished = true })
			end)
		end)
	else
		local waiting: any, asking = nil, false
		local said = "Finding your save"
		local function askNow()
			if asking or hello then
				return
			end
			asking = true
			local ok, res = pcall(function()
				return Request:InvokeServer("hello", { openingFinished = true })
			end)
			asking = false
			if ok and type(res) == "table" and res.ok then
				hello = hello or res
			else
				said = if ok and type(res) == "table" and type(res.error) == "string" then res.error else "Waiting for the server"
			end
		end
		local began, askedAt = os.clock(), -math.huge
		while not hello do
			if mine ~= run then
				return
			end
			if not asking and os.clock() - askedAt > 2 then
				askedAt = os.clock()
				task.spawn(askNow)
			end
			if hello then
				break
			end
			if not waiting and okTitle and TitleMenu.waiting and os.clock() - began > 3 then
				local layer = new("ScreenGui", { Name = "LifeSimWaiting", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 40, Parent = playerGui })
				local okW, w = pcall(TitleMenu.waiting, layer, function()
					askedAt = os.clock()
					task.spawn(askNow)
				end)
				waiting = if okW then w else { say = function() end, destroy = function() end }
			end
			pcall(loading.setStatus, said)
			if waiting then
				pcall(waiting.say, said)
			end
			task.wait(0.1)
		end
		if waiting then
			task.delay(0.2, function()
				pcall(waiting.destroy)
				local layer = playerGui:FindFirstChild("LifeSimWaiting")
				if layer then
					layer:Destroy()
				end
			end)
		end
	end
	if mine ~= run then
		return
	end

	state.info = hello.info
	ctx.info = hello.info
	state.meta = hello.meta
	-- (the opening) today's three goals (server/Opening)
	state.dailyGoals = hello.dailyGoals
	-- (the skill sky's first-look hint, once: client/UI/ProgressionPanel reads it off the player)
	pcall(function()
		local flags = hello.meta and hello.meta.flags
		player:SetAttribute("SkyHintDone", (flags and flags.skyHintDone) == true)
		player:SetAttribute("StringsKnown", (flags and flags.stringsKnown) == true) -- (client/UI/StringsHud's lesson)
	end)
	state.talent = hello.talent
	-- (blueprint) the game's look: its colors, its places to fight, its effects, its backdrop
	pcall(Theme.apply, hello.info.theme)
	-- (the places' parts came packed to cross the remote whole: Shared/Wire.luau)
	pcall(function()
		local wire = Shared:FindFirstChild("Wire")
		if wire then
			hello.info.places = require(wire :: ModuleScript).unpack(hello.info.places)
		end
	end)
	pcall(Stage.usePlaces, hello.info.places)
	-- (BitLeveling) the game's own scene kit: its card banners and fight sets (UI/HunterScenes)
	pcall(Stage.useKit, hello.info.sceneKit)
	-- (blueprint) the 2D banner of a card set in one of the game's places draws that place's scene
	pcall(function()
		local SceneArt = require(script.Parent:WaitForChild("SceneArt")) :: any
		-- (a game that doesn't draw its places as flat pictures builds them from parts instead)
		SceneArt.diorama = if hello.info.noFlatArt
			then function(parent, scene, seed, opts)
				-- (a place of the game's own is built as itself; the alias is only for flat art)
				local own = table.find(Stage.setIds(), scene) ~= nil or Stage.ownsScene(scene)
				return Stage.diorama(ctx, parent, if own then scene elseif SceneArt.alias and SceneArt.alias[scene] then SceneArt.alias[scene] else scene, seed, opts)
			end
			else nil
		SceneArt.alias = SceneArt.alias or {}
		for _, place in hello.info.places or {} do
			if type(place) == "table" and type(place.id) == "string" then
				SceneArt.alias[place.id] = if type(place.scene) == "string" then place.scene else "street"
			end
		end
	end)
	pcall(function()
		require(UI:WaitForChild("Fx3D")).useVfx(hello.info.vfx)
	end)
	local backdropStyle = hello.info.backdrop or (if cityBackdrop then "city" else "crater")
	-- (Config.backdrop = false: nothing is loaded or built at all)
	Backdrop = (Config.backdrop and backdropModule(backdropStyle)) or NO_BACKDROP
	local title=nil
 local backdropStarted=false
 local function ensureBackdrop()
  if backdropStarted or Backdrop==NO_BACKDROP then return end
  backdropStarted=true
  task.spawn(function()
   local ok, err = pcall(Backdrop.build, hello.info.city and hello.info.city.districts)
			if not ok then
				warn("[LifeSim] backdrop failed: " .. tostring(err))
			end
		end)
	end
	if not (Config.hunterLive and Config.hunterLive.enabled~=false and Config.hunterLive.titleMenu~=false) then ensureBackdrop() end
 loading.setTitle(hello.info.meta.title)

	local hud = Hud.build(ctx, mainColumn)
	ctx.hud = hud
	if Config.hunterLive and Config.hunterLive.enabled ~= false then
		-- (the drawn city is behind your life: there from the first frame, and nothing is black)
		back.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		hud:setPlace(back)
	end
	Alerts.room = function(h: number)
		return hud:roomForAlert(h)
	end
	-- (v0.19) PARTY on the life screen, beside this year's DO and PEOPLE: who's with you (a pack
	-- with a party only: the life's view has `party`)
	do
		-- (what you press is a thumb high on a phone; what you see is the pill in the middle of it)
		local pill = new("TextButton", { Name = "Party", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, if Kit.thumb() >= 44 then 44 else 24), AutomaticSize = Enum.AutomaticSize.X, Text = "", LayoutOrder = 3, Visible = false, Parent = hud.yearStrip })
		local said = new("TextLabel", {
			Name = "Say",
			BackgroundColor3 = C.panelHi,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(0, 20),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = "PARTY",
			RichText = true,
			FontFace = F.display,
			TextSize = 12,
			TextColor3 = C.sub,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Parent = pill,
		}, {
			Kit.corner(5),
			Kit.padding(0, 10, 0, 10),
		})
		pill.MouseEnter:Connect(function()
			said.TextColor3 = C.text
		end)
		pill.MouseLeave:Connect(function()
			said.TextColor3 = C.sub
		end)
		Tip.attach(pill, "PARTY", "Up to four people who follow you into the Gates. Ask anyone you know: they say yes or no.")
		pill.Activated:Connect(function()
			local acts: any = ctx.actions
			if acts.openParty then
				acts.openParty()
			end
		end)
		ctx.partyPill = pill
		local baseSetLife = hud.setLife
		hud.setLife = function(self: any, life: any)
			baseSetLife(self, life)
			local sum = life and life.party
			pill.Visible = sum ~= nil and life.alive == true and (life.age or 0) >= 16
			if sum then
				said.Text = string.format("PARTY %d/%d", sum.count or 0, sum.max or 4) .. (if (sum.hurt or 0) > 0 then string.format("  <font color=\"" .. Kit.tone.warn .. "\">%d HURT</font>", sum.hurt) else "")
			end
			if PartySheet.isOpen() and life and not life.alive then
				PartySheet.close()
			end
		end
	end
	state.world = hello.world
	state.crew = hello.crew
	state.isAdmin = hello.isAdmin == true
	-- (whoever can switch the models on is told when Roblox is blocking them)
	if Theme.isHunter() and (state.isAdmin or game:GetService("RunService"):IsStudio()) then
		pcall(function()
			(require(script.Parent:WaitForChild("UI"):WaitForChild("MeshNotice")) :: any).start(playerGui)
		end)
	end
	-- (Studio, and nothing is being saved: said on the screen, with what to do)
	if type(hello.notSaved) == "string" then
		pcall(function()
			(require(script.Parent:WaitForChild("UI"):WaitForChild("SaveNotice")) :: any).show(playerGui, hello.notSaved)
		end)
	end
	state.surnames = hello.surnames
	hud.setWorld(state.world)

	-- settings apply right away and again whenever they change
	local function applySettings(settings)
		settings = settings or {}
		local on = settings.music ~= false
		Music.setEnabled(on)
		Music.setVolume(settings.musicVolume or 0.6)
		hud:setMusicLabel(on)
		Sfx.setVolume(settings.sfxVolume or 0.8)
		pcall(function()
			require(script.Parent:WaitForChild("UiSounds")).setVolume(settings.uiVolume)
		end)
		Kit.effects = settings.effects ~= false
		Kit.auras = settings.auras ~= false -- (client/CrownAura)
		Notices.setMode(settings.notices or "important")
		Motion.configure(settings) -- (UI/Motion) reduced motion, and Lite effects: less moves
		Fx3D.setQuality(settings.vfx)
		-- (the Graphics level: client/Graphics turns the other modules' quality knobs)
		pcall(function()
			require(script.Parent:WaitForChild("Graphics")).set(settings.graphics)
		end)
		Layout.setPref(settings.uiScale or "auto")
		-- (BitLeveling) the camera's shake and the cutscenes' length, as saved
		if settings.camShake then
			Kit.cameraShake = settings.camShake
			Kit.shakeScale = ({ full = 1, gentle = 0.45, off = 0 })[settings.camShake] or 1
		end
		if settings.cineLength then
			Kit.cineLength = settings.cineLength
		end
		-- the player's own keys and camera options (client/Binds; Settings > Controls)
		pcall(function()
			require(script.Parent:FindFirstChild("Binds") :: any).apply(settings.controls)
		end)
	end
	part("settings", function()
		applySettings(hello.meta and hello.meta.settings)
	end)

	-- the side panels
	ctx.sheetLayer = sheetColumn
	ctx.cinemaLayer = cinemaGui -- (v0.14) full-screen cutscenes (UI/Stage.luau)
	local side = SidePanel.build(ctx, sideGui)
	-- on a wide screen the hub carries the tabs and the activities; the HUD slims down
	local onLifeScreen = false
	local function applyShift()
		if onLifeScreen and side.wide then
			Layout.setMain(side.shift or 0, side.mainWidth, side.leftWidth)
		else
			Layout.setMain(0, nil, nil)
		end
	end
	side.onWideChanged = function(wide: boolean)
		hud:setWide(wide, side.leftWidth)
		applyShift()
	end
	hud:setWide(side.wide, side.leftWidth)
	ctx.side = side
	part("side panels' first words", function()
		side:setMeta(state.meta)
		side:setSurnames(state.surnames)
		side:setChronicle(hello.chronicle or {})
		side:setHolds(hello.holds or {})
		side:setDaily(hello.dailyEvent)
		side:setWorld(state.world)
	end)

	ctx.celebrate = function(title: string, sub: string?, color: Color3?, extra: any?)
		local opts = { title = title, sub = sub, color = color or C.accentHi }
		for k, v in extra or {} do
			opts[k] = v -- (sound: the cue it plays, hold: how long it stays)
		end
		Celebrate.banner(ctx, toastColumn, opts)
	end
	-- the big moments of a life, on the one stage (UI/Moments: docs/GUI.md)
	ctx.moment = function(opts: any): any
		local layer = opts.layer or cinemaGui
		local sting = ({ class = "awakening", subclass = "awakening", rank = "rankUp", exam = "rankUp" })[opts.kind or ""]
		if sting then
			Music.sting(sting)
		end
		return require(script.Parent:WaitForChild("UI"):WaitForChild("Moments")).play(layer, opts)
	end
	-- UI modules play sound effects through ctx.sfx("parry") (Config.sfx)
	ctx.sfx = function(name: string, opts: any?)
		Sfx.play(name, opts)
	end
	ctx.music = function(place: string)
		local places = Config.music and Config.music.places
		if places and places[place] then
			Music.setMood(places[place])
		end
	end

	-- city news goes into the chat as a system message
	local NEWS_COLORS = { news = "#E0B050", good = "#7AC28C", admin = "#E2564C", accent = "#EDC472", danger = "#E2564C", strange = "#60BAB2" }

	-- chat tags: each player's title in their current life ("[Grade 7 Fixer]"), set by the
	-- server from game data. Config.chatTags = false turns them off (or if your place sets
	-- its own OnIncomingMessage).
	if Config.chatTags ~= false then
		pcall(function()
			TextChatService.OnIncomingMessage = function(message: TextChatMessage)
				local props = Instance.new("TextChatMessageProperties")
				local source = message.TextSource
				local speaker = source and Players:GetPlayerByUserId(source.UserId)
				local tag = speaker and speaker:GetAttribute("LifeSimTag")
				if type(tag) == "string" and tag ~= "" then
					props.PrefixText = string.format('<font color="' .. Kit.tone.gold .. '">[%s]</font> %s', Format.escape(tag), message.PrefixText)
				end
				return props
			end
		end)
	end
	local function chatNews(text: string, tone: string?)
		if Config.chatNews == false then
			return
		end
		local color = NEWS_COLORS[tone or "news"] or NEWS_COLORS.news
		-- (BitLeveling's news is the Hunter news, not the City's)
		local tag = if Theme.isHunter() then "NEWS" else "CITY"
		local line = string.format('<font color="%s"><b>[%s]</b></font> %s', color, tag, Format.escape(text))
		local ok = pcall(function()
			local channels = TextChatService:FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if not general then
				error("no chat channel")
			end
			(general :: any):DisplaySystemMessage(line)
		end)
		if not ok then
			pcall(function()
				StarterGui:SetCore("ChatMakeSystemMessage", { Text = (if Theme.isHunter() then "[News] " else "[City] ") .. text, Color = Color3.fromRGB(224, 176, 80) }) -- art: Roblox's own chat
			end)
		end
	end

	-- gamepads: B closes the top sheet; new sheets take the selection
	ContextActionService:BindAction("LifeSimBack", function(_, inputState)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		if Layers.back() then
			return Enum.ContextActionResult.Sink
		end
		if side.drawer and side.drawer.isOpen then
			side:closeDrawer()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)
	-- (a computer) Backspace does the same: the sheet on top goes, then the drawer. Not Esc:
	-- Roblox opens its own menu on Esc and a game cannot stop it, so Esc stays the menu's key
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.Backspace then
			return
		end
		local okBox, box = pcall(function()
			return UserInputService:GetFocusedTextBox()
		end)
		if okBox and box ~= nil then
			return
		end
		if Layers.back() then
			return
		elseif side.drawer and side.drawer.isOpen then
			side:closeDrawer()
		end
	end)
	Sheets.focus = function(panel: Instance)
		if not UserInputService.GamepadEnabled then
			return
		end
		for _, d in panel:GetDescendants() do
			if d:IsA("GuiButton") and d.Visible and d.Name ~= "Button" then
				pcall(function()
					GuiService.SelectedObject = d
				end)
				return
			end
		end
	end
	local function noScreen(): any
		return { frame = new("Frame", { Name = "Missing", BackgroundTransparency = 1, Visible = false, Parent = mainColumn }), refresh = function() end, show = function() end, refreshTalent = function() end, openTab = function() end, look = function() end }
	end
	local newLifeScreen = part("long creator", function()
		return Screens.newLife(ctx, mainColumn, sheetColumn)
	end) or noScreen()
	local quickScreen = part("creator", function()
		return QuickStart.new(ctx, mainColumn)
	end) or noScreen()
	local deathScreen = part("death screen", function()
		return Screens.death(ctx, mainColumn)
	end) or noScreen()
	local menuHolder = new("Frame", {
		Name = "Menu",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = mainColumn,
	})
	Notices.atTitle = function(): boolean
		return menuHolder.Visible == true
	end
	-- the lobby (starting lives together): a whole screen, laid out like the menu
	local lobbyHolder = new("Frame", {
		Name = "LobbyScreen",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = mainColumn,
	})
	-- The side panels are hidden on the menu, so on a wide screen it spreads across the whole
	-- canvas (logical px, the same canvas Layout.panels lays the life screen out on).
	local menuShape = ""
	local function menuGui(): any
		local p = mainColumn.Parent
		while p and not p:IsA("ScreenGui") do
			p = p.Parent
		end
		return p
	end
	local function sizeMenu(): (boolean, number)
		menuHolder.AnchorPoint = Vector2.new(0.5, 0)
		menuHolder.Position = UDim2.fromScale(0.5, 0)
		local gui = menuGui()
		local abs = if gui then gui.AbsoluteSize else Vector2.zero
		if abs.X <= 0 or abs.Y <= 0 then
			menuHolder.Size = UDim2.fromScale(1, 1)
			lobbyHolder.Size = menuHolder.Size
			menuShape = "column"
			return false, 0
		end
		local s = Layout.scaleFor(abs)
		local w, h = abs.X / s, abs.Y / s
		-- (two columns need something for the second one: a pack without game modes keeps the
		-- single column)
		local info = ctx.info or {}
		local wide = w >= 1100 and #(info.modes or {}) > 0
		menuHolder.Size = if wide then UDim2.new(0, math.min(w - 72, 1240), 1, 0) else UDim2.fromScale(1, 1)
		lobbyHolder.Size = menuHolder.Size
		menuShape = if wide then string.format("wide %d", math.floor(h / 40)) else "column"
		return wide, h - 16
	end

	local screens = {
		loading = loading.frame,
		hud = hud.root,
		newLife = newLifeScreen.frame,
		quick = quickScreen.frame,
		death = deathScreen.frame,
		menu = menuHolder,
		lobby = lobbyHolder,
	}
	local currentScreen = "loading"
	local function districtInfo(id: string?)
		for _, d in (state.info and state.info.city and state.info.city.districts) or {} do
			if d.id == id then
				return d
			end
		end
		return nil
	end
	local function runPending()
		local life = state.life
		if life and life.run and life.run.stage then
			return life.run, false
		end
		local crew = state.crew
		if crew and crew.run and crew.run.stage then
			return crew.run, true
		end
		return nil, false
	end
	local function runKind(): string?
		local run = runPending()
		return run and run.kind
	end

	-- (the skyline) what of a life the backdrop shows: its year and age, the Gate era, this year's
	-- Gates in its city, the world's twists, the card in front of you
	local function backdropLife(life: any): any
		local hw = life.hw
		return {
			id = life.id,
			age = life.age,
			year = life.year,
			gateYear = hw and hw.gateYear,
			beforeGates = hw and hw.beforeGates,
			here = hw and hw.here,
			twists = life.reveal and life.reveal.twists,
			pending = life.pending and life.pending.id,
		}
	end

	-- music and the backdrop follow where you are and what's going on
	local function updateScene()
		local mcfg = Config.music
		local life = state.life
		if mcfg then
			local places = mcfg.places or {}
			local mood = nil
			if currentScreen == "death" then
				mood = places.death
			elseif currentScreen == "quick" or currentScreen == "newLife" or currentScreen == "lobby" then
				mood = places.creator
			elseif currentScreen ~= "hud" then
				mood = places.menu
			elseif life then
				local kind = runKind()
				local d = life.district and districtInfo(life.district.id)
				if kind then
					mood = places[kind] or places.mission
				elseif state.world and mcfg.worldEvents and mcfg.worldEvents[state.world.id] then
					mood = mcfg.worldEvents[state.world.id]
				elseif state.world and mcfg.worldEventTones and mcfg.worldEventTones[state.world.tone or ""] then
					-- a world event with no mood of its own plays by its tone
					mood = mcfg.worldEventTones[state.world.tone or ""]
				elseif d and d.music then
					mood = d.music
				elseif Music.grieving(life) then
					mood = places.sad
				elseif life.age < 13 then
					mood = places.childhood
				elseif life.age < 18 then
					mood = places.school
				elseif life.side and life.side.rich then
					mood = places.charter
				else
					mood = places.gutters
				end
			end
			if currentScreen == "death" then
				Music.cut(mood)
			else
				Music.setMood(mood)
			end
		end
		-- (the skyline) a screen full of words gets a calmer view behind it
		local busy = #Sheets.stack > 0 or (currentScreen ~= "hud" and currentScreen ~= "menu" and currentScreen ~= "death" and currentScreen ~= "loading")
		if life and life.district then
			local d = districtInfo(life.district.id)
			local index = 1
			for i, dd in (state.info and state.info.city and state.info.city.districts) or {} do
				if dd.id == life.district.id then
					index = i
				end
			end
			pcall(Backdrop.setArea, {
				district = life.district.id,
				index = index,
				side = if life.side and life.side.rich then "charter" else "gutters",
				world = state.world and state.world.id,
				run = runKind(),
				custom = d and d.backdrop,
				-- (BitLeveling's skyline: the hour, the weather, the era and this year's Gates;
				-- the City pack's skyline ignores these)
				screen = currentScreen,
				busy = busy,
				life = backdropLife(life),
			})
		elseif backdropStyle == "skyline" then
			pcall(Backdrop.setArea, { screen = currentScreen, busy = busy })
		end
	end

    local previousChat=nil
	local function showScreen(name: string)
        pcall(function()
            local chat=game:GetService("StarterGui")
            if name=="menu" or name=="newLife" or name=="quick" or name=="lobby" then
                if previousChat==nil then previousChat=chat:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) end
                chat:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false)
            elseif previousChat~=nil then
                chat:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,previousChat)
                previousChat=nil
            end
        end)
  if name~='menu' and name~='loading' then
   if title then title.destroy() title=nil end
   ensureBackdrop()
  end
		for key, frame in screens do
			frame.Visible = key == name
		end
		if name ~= "loading" then
			loading.stop()
		end
		-- (v0.18) a life that ends is the whole screen: no drawer or sheet left over it, so the
		-- way back to the menu is the first thing you see (on a phone the drawer covered it)
		if name == "death" and currentScreen ~= "death" then
			pcall(function()
				side:closeDrawer()
			end)
			for _ = 1, 8 do
				local top = Sheets.stack[#Sheets.stack]
				if not top then
					break
				end
				top()
			end
		end
		currentScreen = name
		if name == "menu" and quickScreen.warm then
			-- (whoever the creator will open with has their clothes made by then)
			task.delay(2.5, function()
				if currentScreen == "menu" then
					pcall(quickScreen.warm)
				end
			end)
		end
		-- the side panels belong to the life screen (and the death screen's look back)
		part("side panels", function()
			side:setVisible(name == "hud" or name == "death")
			onLifeScreen = name == "hud" or name == "death"
			applyShift()
		end)
		part("music and backdrop", updateScene)
	end

	-- big moments: a stamped banner, sparks and a burst of hero music
	local CELEBRATIONS = {
		ambition = { title = "Ambition met", color = C.accentHi },
		expedition = { title = Theme.word("Expedition", "Expedition") .. " complete", color = C.strange },
		purchase = { title = "Unlocked", color = Theme.tint.gold },
		quest = { title = "Quest", color = C.strange },
		-- (the opening) a first step done, and its small reward (Games/BitLeveling/Opening)
		goal = { title = "Goal done", color = Theme.tint.gold },
	}
	local function moment()
		-- celebrations keep the music as it is (it used to switch to a hero track); a sound instead
		Sfx.play("confirm")
	end
	-- what a year brought: several are one card, "This year" (client/Notices); the year log has them all
	local function celebrate(entries)
		for _, e in entries or {} do
			local c = e.celebrate and CELEBRATIONS[e.celebrate]
			local color = if e.color then Theme.rgb(e.color) else C.accentHi
			local o: any = nil
			if c then
				o = { title = c.title, sub = e.banner or e.text, color = c.color, line = e.banner or e.text }
			elseif e.kind == "gift" then
				o = { title = e.title or "Your gift wakes", sub = e.text, color = color }
			elseif e.kind == "renown" then
				o = { title = e.title or "Renown", sub = e.text, color = color }
			elseif e.kind == "feat" then
				-- (v0.13) a feat, in its tier's color
				local tierWord = if e.tier then string.upper(string.sub(e.tier, 1, 1)) .. string.sub(e.tier, 2) else "Feat"
				o = { title = tierWord .. " feat: " .. (e.title or ""), sub = e.text, color = color }
			elseif e.kind == "phase" then
				o = { title = e.title or "A new part of life", sub = e.text, color = color }
			elseif e.kind == "episodeEnd" then
				o = { title = (if Theme.isHunter() then "" else "Episode: ") .. (e.title or ""), sub = e.text, color = color }
			elseif e.kind == "system" and e.tone == "good" and type(e.text) == "string" and string.sub(e.text, 1, 8) == "Promoted" then
				o = { title = "Promoted", sub = e.text, color = C.money }
			end
			if o then
				o.group = "This year"
				-- (finished goals of the Journal go together: what to do is the title, their names the text)
				local goal = c and type(o.line) == "string" and string.match(o.line, "^Journal: (.+) complete%.")
				if goal then
					o.group, o.line, o.title, o.sub = "Claim in your Journal", goal, "Claim in your Journal", goal
				end
				Celebrate.banner(ctx, toastColumn, o)
			end
		end
	end

	local closeEvent = nil
	local applyResponse
	local askOfficeName

	-- (v0.18) a view of the same life older than the one on screen (Sim:view numbers them)
	local function staleLife(l): boolean
		local cur = state.life
		return type(l) == "table" and type(l.seq) == "number" and cur ~= nil and type(cur.seq) == "number"
			and l.id == cur.id and l.seq < cur.seq
	end

	local playedScene = nil -- the last card whose cutscene played (one showing per card)
	local playedRankDay = nil -- (BitLeveling) the Rank Day orb's cutscene, once per card
	local function openEvent()
		local life = state.life
		if closeEvent or not life or not life.pending then
			return
		end
		-- (out in the city these screens are away: it comes up when you are back, HL.onHome. But for a
		-- card that somebody in the street has for you, StreetTales: that one comes up right there)
		if inLiveCity() then
			if not life.pending.street then
				return
			end
			state.streetCard = life.pending.title
			local okCity, errCity = pcall(function()
				(require(script.Parent:WaitForChild("HunterLive")) :: any).cardLayer(true)
			end)
			if not okCity then
				warn("[LifeSim] a card in the street: " .. tostring(errCity))
				return
			end
		end
		-- (BitLeveling) Rank Day, the Leveler and a re-assessment: the orb's cutscene first
		-- (UI/RankDay), once per card
		local rdKind = RankDay.kindOf(life.pending.id)
		local rdKey = tostring(life.pending.id) .. "|" .. tostring(life.age)
		if rdKind and playedRankDay ~= rdKey and not state.cinema then
			playedRankDay = rdKey
			scene(cinemaGui, RankDay.play, ctx, cinemaGui, life.pending)
			life = state.life
			if closeEvent or not life or not life.pending then
				return
			end
		end
		-- (BitLeveling) a moment of a childhood that is walked, not read (client/Childhood). Skipped, or if it
		-- can't be: the card, as any other
		if life.pending.walk and not state.cinema then
			state.cinema = true
			local okWalk, played = pcall(function()
				return (require(script.Parent:WaitForChild("Childhood")) :: any).play(ctx, cinemaGui, life.pending, call)
			end)
			state.cinema = false
			if not okWalk then
				warn("[LifeSim] a walk: " .. tostring(played))
			elseif played then
				applyResponse(played)
				return
			end
			life.pending.walk = nil
			life = state.life
			if closeEvent or not life or not life.pending then
				return
			end
		end
		-- (v0.14) a card with a scene: you walk up to whoever it's about, then the card
		local pending = life.pending
		state.lastArt = pending.art or (pending.scene and pending.scene.set) or state.lastArt
		if pending.scene and pending.scene.key ~= playedScene and not state.cinema and Stage.enabled(ctx, "meet") then
			playedScene = pending.scene.key
			scene(cinemaGui, Stage.meet, ctx, cinemaGui, pending.scene)
			life = state.life
			if closeEvent or not life or not life.pending then
				return
			end
		end
		closeEvent = EventCard.show(ctx, modalColumn, life.pending, function(index: number, approach: string?, hands: any?)
			closeEvent = nil
			task.spawn(function()
				-- (hands: what was pressed on a card you do yourself; the server plays it over)
				local res = call("choose", { index = index, approach = approach, hands = hands })
				if res then
					applyResponse(res)
				elseif state.lastError == "Nothing to decide." and ctx.actions.resync then
					-- (v0.18) the server has nothing waiting: this card was stale. Take its word.
					ctx.actions.resync()
				elseif state.life and state.life.pending then
					openEvent()
				end
			end)
		end)
	end

	-- A card the server is waiting on must be on screen. Whatever closed it or kept it from
	-- opening (an update that arrived mid-animation, an expedition card in the way, a screen
	-- change), this puts it back. Called after every update, by the DECIDE button, and on a
	-- slow tick, so "decide first" always comes with something to decide.
	local stuckSince = nil
	local function ensureDecision(force: boolean?)
		local life = state.life
		if currentScreen ~= "hud" or not life or not life.alive or not life.pending then
			stuckSince = nil
			return
		end
		-- (v0.18) a flag can outlive whatever set it (a scene or a fight screen that failed or is
		-- already gone). When nothing is actually showing on the cinema layer, a flag that has
		-- held for 15 seconds, or any flag at all when the player pressed DECIDE, is let go
		local blocked = state.battleOpen or state.duelOpen or state.applying or state.cinema
		if blocked then
			-- (a scene on the 3D stage may have nothing on the cinema layer between its captions)
			local showing = World3D.current() ~= nil
			for _, c in cinemaGui:GetChildren() do
				if c:IsA("GuiObject") and c.Visible then
					showing = true
				end
			end
			stuckSince = stuckSince or os.clock()
			if not showing and (force or os.clock() - stuckSince > 15) then
				state.battleOpen, state.duelOpen, state.applying, state.cinema = false, false, false, false
				blocked = false
			end
		end
		if not blocked then
			stuckSince = nil
		end
		if state.battleOpen or state.duelOpen then
			return
		end
		if state.busy or state.applying or state.cinema then
			return
		end
		if closeEvent and not modalColumn:FindFirstChild("EventCard", true) then
			closeEvent = nil -- the card was taken down with something else
		end
		if not closeEvent then
			openEvent()
		end
	end
	ctx.actions.showDecision = ensureDecision
	-- (UI/GuildInvite) a screen over the card that answers it: the card goes, the choice is made
	function ctx.actions.answerCard(index: number): any
		if closeEvent then
			closeEvent()
			closeEvent = nil
		end
		local res = call("choose", { index = index })
		if res then
			applyResponse(res)
		end
		return res
	end
	-- (UI/PlayedCard) one step of a card that's played: what the card says next; or nil and true when
	-- that was the end of it after all; or nil when no answer came (press again)
	function ctx.actions.cardStep(index: number): (any, boolean?)
		local res = call("choose", { index = index })
		if res and res.step then
			if state.life then
				state.life.pending = res.step
			end
			return res.step
		elseif res then
			closeEvent = nil
			task.defer(applyResponse, res)
			return nil, true
		end
		return nil
	end
	-- (v0.18) for tests and the mod menu: where the decision stands on this screen
	function ctx.actions.decisionState()
		return {
			screen = currentScreen,
			cardHeld = closeEvent ~= nil,
			cardOnScreen = modalColumn:FindFirstChild("EventCard", true) ~= nil,
			stuckSince = stuckSince,
		}
	end

	-- (v0.18) the server is waiting on a card this screen never got (or never showed): fetch the
	-- life again, and put the card up
	local function resync()
		local ok, res = pcall(function()
			return Request:InvokeServer("hello")
		end)
		if ok and type(res) == "table" and res.ok and res.life then
			applyResponse({ ok = true, life = res.life })
			task.defer(ensureDecision, true)
		end
	end
	ctx.actions.resync = resync
	task.spawn(function()
		while mine == run do
			task.wait(2)
			ensureDecision()
		end
	end)

	-- a fight gets the full clash screen; any other risky choice is a quick check
	local function playClash(clash)
		if clash.fight or not (state.info and state.info.quickChecks) then
			local places = (Config.music and Config.music.places) or {}
			local boss = clash.boss == true or ((clash.foe and clash.foe.coins or 0) >= 4)
			clash.boss = boss
			if boss then
				Sfx.play("bossStart")
			end
			Music.moment((if boss then places.boss else nil) or places.fight or "battle", 90)
			-- (v0.14) a real fight is acted out: you and your foe walk in and square off, and
			-- after the coins, how it ended
			local acted = clash.fight and Stage.enabled(ctx, "fight")
			local place = nil
			local life = state.life
			if life and life.district then
				place = string.format("%s %d  ·  %s", (state.info.city and state.info.city.word) or "District", life.district.number or 0, (life.side and life.side.short) or "")
			end
			local fallback = if life and life.side and life.side.id == "nest" then "nest" else "street"
			local cine = acted and cineOn(ctx)
			if acted then
				state.cinema = true
				local filmed = cine and FightCine.clash(ctx, cinemaGui, clash, { art = state.lastArt })
				if not filmed then
					Stage.fightIntro(ctx, cinemaGui, clash, { art = state.lastArt, fallbackSet = fallback, kicker = place })
				end
				state.cinema = false
			end
			-- (a game whose fights are fought for real, in the world, settles a card's small fight
			-- with the short result card: no rounds of numbers)
			if state.info and state.info.plainFights then
				ClashView.check(ctx, clashColumn, clash)
			else
				ClashView.play(ctx, clashColumn, clash)
			end
			if acted then
				state.cinema = true
				local filmed = cine and FightCine.outcome(ctx, cinemaGui, clash, { art = state.lastArt })
				if not filmed then
					Stage.fightOutro(ctx, cinemaGui, clash, { art = state.lastArt, fallbackSet = fallback })
				end
				state.cinema = false
			end
			Music.endMoment()
		else
			ClashView.check(ctx, clashColumn, clash)
		end
	end

	-- lore found: a banner per entry (titles from the catalog)
	local codexCache = nil
	local function loreFound(ids)
		codexCache = nil
		local titles = {}
		for _, id in ids or {} do
			for _, e in (state.info.codex and state.info.codex.entries) or {} do
				if e.id == id then
					table.insert(titles, e.title)
				end
			end
		end
		if #titles > 0 then
			Celebrate.banner(ctx, toastColumn, { title = Theme.word("archive", "Archive"), sub = if #titles > 2 then string.format("New pages: %s and %d more", titles[1], #titles - 1) elseif #titles == 2 then "New pages: " .. table.concat(titles, ", ") else "New page: " .. titles[1], color = C.strange, notice = "small" })
			side:markNew("more", #titles) -- (the Archive lives under MORE: its tab gets a badge)
		end
	end

	-- (v0.16) BOSS BATTLES in turns (UI/BattleView.luau; BitLeveling: UI/FightView.luau): opened by a choose response (or a
	-- push, for a fight you joined), updated every turn, closed with its end
	local battleView = nil
	local bossIntroSeen = {}
	local dungeonAsked = 0
	-- the server has no such fight (it ended while a press was on its way, or its room never opened):
	-- its screen goes too, it would only stand there and refuse every press
	local function fightGone(): boolean
		if state.lastError ~= "There's no fight going on." then
			return false
		end
		if battleView then
			battleView:close()
		end
		battleView = nil
		state.battleOpen = false
		return true
	end
	local function openBattle(view)
		-- (BitLeveling) a raid that is WALKED has no fight screen: the Hunter's own character is
		-- inside the Gate (server/HunterLive/Dungeon.luau). If this player isn't in there (they
		-- came back mid-raid), ask to be put back in. Only the fight itself says it's walked: a
		-- fight in turns (a duel's, the mod menu's, a boss on a card) always gets its screen, even
		-- while the character still stands in a Gate the server is about to close.
		if view and view.physical then
			if battleView then
				battleView:close()
				battleView = nil
				state.battleOpen = false
			end
			local ch = Players.LocalPlayer.Character
			if not (ch and ch:GetAttribute("Dungeon")) and os.clock() - dungeonAsked > 4 then
				dungeonAsked = os.clock()
				task.spawn(function()
					call("dungeonEnter", {})
				end)
			end
			return
		end
		if not battleView then
			local places = (Config.music and Config.music.places) or {}
			Music.moment(places.boss or places.fight or "battle", 600)
			Sfx.play("bossStart")
			-- (v0.18) a boss gets an entrance: its own scene on its own ground, once per fight
			local key = tostring(view and view.boss and view.boss.id) .. ":" .. tostring(state.life and state.life.age)
			if view and view.boss and (tonumber(view.turn) or 1) <= 1 and not bossIntroSeen[key] and Stage.enabled(ctx, "fight") then
				bossIntroSeen[key] = true
				state.cinema = true
				local ok,why=pcall(Stage.bossIntro,ctx, cinemaGui, view.boss, { kicker = view.title })
    if not ok then warn(why) end
				state.cinema = false
			end
			-- (BitLeveling: the fight in turns, by hand, UI/FightView: attack, a skill, guard, a
			-- potion, orders, pull out, with its timing taps and boss moments)
			local plain = state.info and state.info.plainFights
			local open = if plain then function(c, layer, h)
				return FightView.open(c, layer, h, "battle")
			end else BattleView.open
			battleView = open(ctx, cinemaGui, {
				onAct = function(action: string, approach: string?)
					task.spawn(function()
						local res = call("battleAct", { action = action, approach = approach })
						if res then
							applyResponse(res)
						else
							fightGone()
						end
					end)
				end,
				onTurn = function(choice)
					task.spawn(function()
						local res = call("battleTurn", choice)
						if res then
							applyResponse(res)
						elseif not fightGone() and battleView and battleView.unlock then
							battleView:unlock()
						end
					end)
				end,
				onGame = function(result)
					task.spawn(function()
						local res = call("battleGame", { result = result })
						if res then
							applyResponse(res)
						elseif not fightGone() and battleView and battleView.unlock then
							battleView:unlock()
						end
					end)
				end,
				onGo = function()
					task.spawn(function()
						local res = call("battleGo", {})
						if res then
							applyResponse(res)
						else
							fightGone()
						end
					end)
				end,
				onClose = function()
					battleView = nil
					state.battleOpen = false
					Music.endMoment()
				end,
			})
			state.battleOpen = true
		end
		battleView:set(view)
	end
	local function finishBattle(done)
		local bv = battleView
		if bv then
			sound(if done and done.outcome == "won" then "win" else "lose")
			bv:done(done)
		end
		battleView = nil
		state.battleOpen = false
	end
	local function closeBattle()
		if battleView then
			battleView:close()
		end
		battleView = nil
		state.battleOpen = false
	end
	ctx.battleOpen = function()
		return battleView ~= nil
	end

	-- (v0.17) DUELS in turns (UI/DuelView.luau; BitLeveling: UI/FightView.luau): opened when a duel starts, updated every
	-- turn (your move, or theirs pushed to you), finished with its end
	local duelView = nil
	local function openDuel(view)
		-- (a duel fought for real has no screen of its own: both characters are in the sparring
		-- hall, server/HunterLive/Arena.luau, and the live HUD shows it)
		if view and view.live then
			if duelView then
				duelView:close()
				duelView = nil
				state.duelOpen = false
			end
			return
		end
		if not duelView then
			local places = (Config.music and Config.music.places) or {}
			Music.moment(places.fight or "battle", 600)
			Sfx.play("bossStart")
			local plain = state.info and state.info.plainFights
			local open = if plain then function(c, layer, h)
				return FightView.open(c, layer, h, "duel")
			end else DuelView.open
			duelView = open(ctx, cinemaGui, {
				onAct = function(action: string, approach: string?)
					task.spawn(function()
						local res = call("duelAct", { action = action, approach = approach })
						if res then
							applyResponse(res)
						end
					end)
				end,
				onTurn = function(choice)
					task.spawn(function()
						local res = call("duelAct", { action = choice.action, skill = choice.skill, timing = choice.timing })
						if res then
							applyResponse(res)
						elseif duelView and duelView.unlock then
							duelView:unlock()
						end
					end)
				end,
				onGo = function()
					task.spawn(function()
						local res = call("duelGo", {})
						if res then
							applyResponse(res)
						end
					end)
				end,
				onClose = function()
					duelView = nil
					state.duelOpen = false
					Music.endMoment()
				end,
			})
			state.duelOpen = true
		end
		duelView:set(view)
	end
	local function finishDuel(view)
		local dv = duelView
		if dv then
			sound(if view and view.won then "win" else "lose")
			task.spawn(function()
				dv:done(view)
			end)
		end
		duelView = nil
		state.duelOpen = false
	end
	ctx.duelOpen = function()
		return duelView ~= nil
	end

	-- (BitLeveling) what a life just unlocked for your character: a short moment (Hunter/Unlocks)
	local function unlockedMoment(u: any)
		local new = 0
		for _, st in u.sets or {} do
			new += math.max(1, tonumber(st.count) or 1)
		end
		local pieces = #(u.pieces or {})
		if new + pieces > 0 then
			Notices.gain({ outfits = new, pieces = pieces })
		end
	end

	ctx.unlockedMoment = unlockedMoment
	local function applyInner(res)
		if res.meta then
			state.meta = res.meta
			side:setMeta(state.meta)
		end
		-- (the opening) today's goals, and a banner for each one just done (server/Opening)
		if res.dailyGoals then
			state.dailyGoals = res.dailyGoals
		end
		if type(res.opened) == "table" then
			Notices.opened(res.opened)
			res.opened = nil
		end
		for _, d in res.dailyDone or {} do
			Celebrate.banner(ctx, toastColumn, { title = if d.bonus then "Daily bonus" else "Daily goal done", sub = d.text, color = Theme.tint.blue, notice = "small" })
		end
		if res.unlocked and Theme.isHunter() then
			pcall(unlockedMoment, res.unlocked)
		end
		if res.talent then
			state.talent = res.talent
		end
		-- (a birth: the family name it carries, and the creator's spins used up)
		if res.surnames then
			state.surnames = res.surnames
			side:setSurnames(state.surnames)
		end
		if res.crew ~= nil then
			state.crew = res.crew or nil
			hud:setCrewAge(state.crew and state.crew.age)
		end
		local live = res.dungeon == true or inLiveCity()
		if res.clash and not live then
			-- (one that breaks takes its card with it, and the life goes on)
			local okClash, errClash = pcall(playClash, res.clash)
			if not okClash then
				warn("[LifeSim] a fight's card: " .. tostring(errClash))
				state.cinema = false
				for _, c in clashColumn:GetChildren() do
					if c:IsA("GuiObject") then
						c:Destroy()
					end
				end
				for _, c in cinemaGui:GetChildren() do
					if c:IsA("GuiObject") and not battleView and not duelView then
						c:Destroy()
					end
				end
				for _, c in clashColumn.Parent:GetChildren() do
					if c.Name == "Scrim" then
						c:Destroy()
					end
				end
			end
		end
		if res.codexNew then
			loreFound(res.codexNew)
		end
		if res.life and not staleLife(res.life) then
			if okCine and Cinematics then
				pcall(Cinematics.lifeChanged, state.life, res.life)
			end
			state.life = res.life
		end
		-- (v0.16) a boss battle: its end, or this turn of it
		if res.battleDone then
			finishBattle(res.battleDone)
		elseif res.battle == false then
			closeBattle()
		elseif type(res.battle) == "table" and res.battle.boss then
			openBattle(res.battle)
		elseif res.life and type(res.life.battle) == "table" and res.life.battle.boss then
			openBattle(res.life.battle)
		end
		-- (v0.17) a duel: its end, or this turn of it
		if res.duelDone then
			finishDuel(res.duelDone)
		elseif type(res.duel) == "table" and res.duel.me then
			openDuel(res.duel)
		end
		if res.log then
			hud:resetLog(res.log)
		elseif res.entries then
			hud:appendEntries(res.entries)
			celebrate(res.entries)
		end
		if res.entries and not res.skipCards and not live then
			for _, e in res.entries do
				if e.kind == "chapter" or e.kind == "intervallo" then
					scene(cinemaGui, ChapterCard.play, ctx, cinemaGui, e)
				elseif e.kind == "cutscene" then
					-- a turning point: the Light, the Library, the voice, E.G.O
					scene(cinemaGui, Cutscene.play, ctx, cinemaGui, e)
				elseif e.kind == "story" then
					-- a new story takes hold of you
					scene(cinemaGui, Cutscene.play, ctx, cinemaGui, { style = "story", kicker = "A new story", title = e.title, lines = { e.text }, color = Theme.tone(e.tone) })
				end
			end
		end
		local life = state.life
		if life then
			hud:setLife(life)
			side:setLife(life)
			updateScene()
		end
		if res.crewDone and res.crewDone.outcome ~= "success" then
			Celebrate.banner(ctx, toastColumn, {
				title = if res.crewDone.outcome == "fail" then Theme.word("Expedition", "Expedition") .. " failed" elseif Theme.isHunter() then "Pulled out" else "Turned back",
				sub = res.crewDone.name,
				color = C.crimsonHi,
			})
		end
		if life and not life.alive then
			sound("death")
			-- the last scene of the life, then the end-of-life screen
			state.cinema = true
			local okScene = pcall(function()
				DeathScene.play(ctx, cinemaGui, { life = life, cause = res.lantern and res.lantern.cause, lantern = res.lantern })
			end)
			state.cinema = false
			if not okScene then
				task.wait(1.2)
			end
			-- (v0.18) a new life (an heir, a fresh start) may have begun while the last scene was
			-- playing: then the death screen would cover a life that's going, with its cards hidden
			local now = state.life
			if now and now ~= life and now.alive then
				task.defer(ensureDecision)
				return
			end
			if res.lantern then
				showScreen("death")
				deathScreen.show(res.lantern, life)
			else
				ctx.actions.showNewLife()
			end
			return
		end
		if battleView or duelView then
			return -- the fight is on screen; cards wait for it
		end
		if life and life.pending then
			task.wait(0.15)
			openEvent()
		elseif runPending() then
			task.wait(0.15)
			ctx.actions.openRun()
		end
	end

	-- Plays clashes, updates the log/HUD and routes to the death screen.
	-- state.applying stays true until the player can act again.
	-- (v0.18) a new Office: ask for its name, once, when nothing else is waiting
	function askOfficeName()
		local l = state.life
		if l and l.alive and l.office and l.office.named == false and not l.pending and state.officeAsked ~= l.id then
			state.officeAsked = l.id
			task.delay(0.9, function()
				local now = state.life
				if now and now.id == l.id and now.office and now.office.named == false and not now.pending and ctx.actions.openOffice then
					ctx.actions.openOffice({ naming = true })
				end
			end)
		end
	end

	function applyResponse(res)
        if res.grade then
            local scene=new("ScreenGui",{Name="ExamResult",DisplayOrder=130,ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,Parent=playerGui})
            local rank=string.upper(string.sub(tostring(res.grade),1,1))
            -- (the exam's result, on the one stage: UI/Moments)
            local ok=pcall(ctx.moment,{layer=scene,kind="exam",kicker="Hunter license",title=rank.."-rank Hunter",sub="The city and its Gates are open to you.",color=Theme.rankColor(rank),sound="rankUp",
                badge=function(px) return require(script.Parent.UI.HunterUi).rankBadge(rank,px) end,
                onDone=function() scene:Destroy() end})
            if not ok then scene:Destroy() end
            game:GetService("Debris"):AddItem(scene,10)
        end
		state.applying = true
		local ok, err = pcall(applyInner, res)
		state.applying = false
		if not ok then
			warn("[LifeSim] UI update failed: " .. tostring(err))
		end
		-- (a card in the street has been answered: the city has its screen back, and says what came of it)
		local waits = state.life and state.life.pending
		if state.streetCard and not closeEvent and not (waits and waits.street) then
			local title, words = state.streetCard, nil
			state.streetCard = nil
			for _, e in res.entries or {} do
				words = words or (e.kind == "log" and not e.hands and type(e.text) == "string" and e.text ~= "" and e.text or nil)
			end
			if inLiveCity() then
				local okCity, errCity = pcall(function()
					local HL = require(script.Parent:WaitForChild("HunterLive")) :: any
					HL.cardLayer(false)
					if words then
						HL.told(title, words)
					end
				end)
				if not okCity then
					warn("[LifeSim] a card in the street: " .. tostring(errCity))
				end
			end
		end
		task.defer(ensureDecision)
		askOfficeName()
	end

	-- ── actions ──
	local actions = ctx.actions

	-- A PRESS IS NEVER LOST. While the server still works on the last thing you did (a year, a choice), a
	-- button that opens a window waits for that, a second and a half at most, and then opens it. Pressed
	-- another one meanwhile: that one counts. (It was dropped without a word: a button that does nothing.)
	local pressed = 0
	local function soon(open: () -> ())
		pressed += 1
		if not state.busy then
			open()
			return
		end
		local mine, by = pressed, os.clock() + 1.5
		task.spawn(function()
			while state.busy and mine == pressed and os.clock() < by do
				task.wait()
			end
			if mine == pressed then
				open()
			end
		end)
	end

	function actions.ageUp()
		local life = state.life
		if life and life.alive and life.pending then
			-- DECIDE: the button brings the card back (and if none comes, asks the server again)
			ensureDecision(true)
			task.delay(0.6, function()
				if state.life and state.life.pending and not modalColumn:FindFirstChild("EventCard", true) then
					resync()
				end
			end)
			return
		end
		if state.busy or state.applying or not life or not life.alive then
			return
		end
		-- in a crew that ages together, a second press takes your ready back
		local crewAge = state.crew and state.crew.age
		if crewAge and crewAge.youReady then
			task.spawn(actions.crewCall, "crewAgeCancel")
			return
		end
		sound("ageUp")
		local res = call("ageUp")
		if not res and state.lastError == "Decide what to do first." then
			-- the server has a card this screen doesn't: get it
			task.spawn(resync)
			return
		end
		if res then
			if res.waiting then
				state.crew = res.crew or state.crew
				hud:setCrewAge(state.crew and state.crew.age)
				toast(res.toast or ("Waiting for your " .. Theme.word("crew", "crew") .. "."))
				return
			end
			applyResponse(res)
		end
	end

	-- the captain turns the year for whoever is ready
	function actions.crewAgeNow()
		local res = call("crewAgeNow")
		if res then
			if res.life and res.entries then
				applyResponse(res)
			else
				state.crew = res.crew or state.crew
				hud:setCrewAge(state.crew and state.crew.age)
			end
		end
	end

	-- anything up over the life screen (a sheet, a card, a prompt, the party screen, the Auction
	-- House, the Forge, a fight, a scene): the year keys wait for it, and so does a run of years
	-- (UI/Hud). Returns the name of what's up, or nil.
	local function overlayOpen(): string?
		-- (UI/GuildInvite: a guild's letter is its own layer, over the card it answers)
		for _, layer in { sheetColumn, modalColumn, clashColumn, partyGui, cinemaGui, introGui, playerGui:FindFirstChild("LifeSimInvite") } do
			for _, c in layer:GetChildren() do
				if c:IsA("GuiObject") and c.Visible then
					return c.Name
				end
			end
		end
		return nil
	end
	actions.overlayOpen = overlayOpen
	-- (UI/Hud) THE YEAR BUTTON'S KEYS: Space, or Enter when no button is selected, or a pad's X,
	-- on the life screen with nothing over it and nothing typed into. Tapped, a year; held, the
	-- button's hold (2 or 5 years); Esc or a pad's B lets a hold go.
	-- (by name: an EnumItem as a table key only works where the engine keeps one of each)
	local AGE_KEYS = { Space = true, Return = true, KeypadEnter = true, ButtonX = true }
	local function ageKey(input: any): boolean
		local code = input and input.KeyCode
		return code ~= nil and AGE_KEYS[code.Name] == true
	end
	function actions.ageKeyAllowed(input: any, processed: boolean?): boolean
		if processed or not ageKey(input) then
			return false
		end
		local okBox, box = pcall(function()
			return UserInputService:GetFocusedTextBox()
		end)
		if okBox and box ~= nil then
			return false
		end
		local gui = mainColumn.Parent
		if currentScreen ~= "hud" or not hud.root.Visible or (gui and gui:IsA("ScreenGui") and not gui.Enabled) then
			return false -- (walking the city turns the menus off: Space is a jump there)
		end
		if #Sheets.stack > 0 or closeEvent ~= nil or state.cinema or (side.drawer and side.drawer.isOpen) or overlayOpen() then
			return false
		end
		if input.KeyCode ~= Enum.KeyCode.Space and input.KeyCode ~= Enum.KeyCode.ButtonX then
			local okSel, selected = pcall(function()
				return GuiService.SelectedObject
			end)
			if okSel and selected ~= nil then
				return false -- (Enter presses the selected button)
			end
		end
		return true
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) and hud.hold and hud.hold.source == "key" then
			hud:holdCancel()
		elseif actions.ageKeyAllowed(input, processed) then
			hud:holdBegin("key")
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if ageKey(input) then
			hud:holdEnd("key")
		end
	end)

	-- ── duels ──
	function actions.duelChallenge(userId: number)
		local res = call("duelChallenge", { userId = userId })
		if res and res.toast then
			toast(res.toast)
		end
	end

	function actions.loadDuelTargets(after)
		task.spawn(function()
			local ok, res = pcall(function()
				return Request:InvokeServer("duelTargets")
			end)
			if ok and type(res) == "table" and res.ok then
				after(res.targets)
			else
				after(nil, type(res) == "table" and res.error)
			end
		end)
	end

	function actions.openDuels()
		soon(function()
			sound("click")
			Social.duels(ctx, sheetColumn)
		end)
	end

	-- ── expeditions ──
	local KIND_BAND = {
		mission = { label = "Mission", color = C.accentLo },
		dungeon = { label = "Dungeon", color = Theme.dim.teal },
		trip = { label = "Undertow Line", color = Theme.dim.blue },
		containment = { label = "Containment", color = C.crimson },
	}
	local openRunKey = nil
	local FORCE_PICK = 999 -- the captain's "go with the crew's picks" on a crew run card
	local runIntros = {} -- (v0.14) runs whose way in has been acted out
	function actions.openRun()
		if closeEvent then
			return
		end
		local run, isCrew = runPending()
		if not run then
			return
		end
		-- (v0.14) going in: the first time a run's card opens, you walk up to the way in
		local introKey = tostring(run.id or run.name)
		if (run.step or 1) <= 1 and not runIntros[introKey] and not state.cinema and Stage.enabled(ctx, "full") then
			runIntros[introKey] = true
			local word = if run.purpose
				then string.upper(string.sub(run.purpose, 1, 1)) .. string.sub(run.purpose, 2)
				else (KIND_BAND[run.kind] or KIND_BAND.mission).label
			scene(cinemaGui, Stage.descent, ctx, cinemaGui, { title = run.name, kicker = word, set = Stage.descentSet(run) })
			if closeEvent then
				return
			end
			run, isCrew = runPending()
			if not run then
				return
			end
		end
		local stage = run.stage
		local kb = KIND_BAND[run.kind] or KIND_BAND.mission
		local _captain = (not isCrew) or (state.crew ~= nil and state.crew.captain == true)
		local crewList = nil
		if isCrew then
			crewList = {}
			for _, m in state.crew.members do
				if m.character then
					table.insert(crewList, { appearance = m.character.appearance })
				end
			end
		end
		openRunKey = tostring(run.id) .. ":" .. tostring(run.step)
		-- (v0.16) the crew's picks: a count on each option, yours marked, and the captain's
		-- "go with the picks" once the crew has had its time
		local choices = stage.choices
		local voteNote = nil
		if isCrew then
			local votes = state.crew and state.crew.votes
			choices = {}
			for _, c in stage.choices do
				local copy = table.clone(c)
				local n = votes and votes.counts and votes.counts[tostring(c.index)]
				if n and n > 0 then
					copy.label = c.label .. "  ·  " .. tostring(n) .. (if n == 1 then " pick" else " picks")
				end
				if votes and votes.mine == c.index then
					copy.label = "(Your pick) " .. copy.label
				end
				table.insert(choices, copy)
			end
			if votes and votes.canForce then
				table.insert(choices, { index = FORCE_PICK, label = "Go with the " .. Theme.word("crew", "crew") .. "'s picks", hint = tostring(votes.voted) .. " of " .. tostring(votes.total) .. " have picked.", enabled = true })
			end
			if votes and votes.mine then
				voteNote = "You've picked. Waiting for " .. (if votes.waitingOn and #votes.waitingOn > 0 then table.concat(votes.waitingOn, ", ") else "the " .. Theme.word("crew", "crew")) .. ". You can still change your pick."
			else
				voteNote = "Everyone picks. The " .. Theme.word("crew", "crew") .. " does what most of you pick; a tie goes the " .. Theme.word("captain", "captain") .. "'s way."
			end
		end
		-- (v0.13) a delve found in the world is drawn as a descent, and says how deep it is
		local purposeWord = if run.purpose then (string.upper(string.sub(run.purpose, 1, 1)) .. string.sub(run.purpose, 2)) else nil
		closeEvent = EventCard.show(ctx, modalColumn, {
			title = stage.title,
			text = stage.text,
			choices = choices,
			tone = stage.tone,
			theme = if run.purpose then "delve" else nil,
			band = {
				band = if stage.tone == "danger" then C.crimson else kb.color,
				label = run.name,
				stamp = if stage.tone == "danger" then "Danger" else nil,
			},
			step = if purposeWord
				then purposeWord .. "  ·  " .. (run.depthWord or "step") .. " " .. tostring(run.step or 1) .. (if run.length then " of ~" .. tostring(run.length) else "")
				else kb.label .. "  ·  step " .. tostring(run.step or 1),
			crew = crewList,
			-- (v0.16) everyone on a crew run picks; the crew does what most of them pick
			readOnly = false,
			note = voteNote,
		}, function(index: number, approach: string?)
			closeEvent = nil
			openRunKey = nil
			task.spawn(function()
				local res = if isCrew and index == FORCE_PICK
					then call("crewChoose", { force = true })
					elseif isCrew then call("crewChoose", { index = index, approach = approach })
					else call("expeditionChoose", { index = index, approach = approach })
				if res then
					applyResponse(res)
				elseif runPending() then
					actions.openRun()
				end
			end)
		end, function(index: number)
			task.spawn(function()
				local res = call("crewSuggest", { index = index })
				if res and res.toast then
					toast(res.toast)
				end
			end)
		end)
	end

	function actions.expeditionStart(id: string)
		local crew = state.crew
		if crew and #crew.members > 1 then
			if crew.captain then
				actions.crewCall("crewPropose", { id = id }, function()
					actions.openCrew()
				end)
			else
				toast(if Theme.isHunter() then "Your team leader picks the raids." else "Your captain picks the expeditions.")
			end
			return
		end
		local res = call("expeditionStart", { id = id })
		if res then
			applyResponse(res)
		end
	end

	-- ── crews, rankings, the store, goals, music ──
	function actions.crewCall(action: string, payload: any?, after)
		local res = call(action, payload)
		if res then
			if res.toast then
				toast(res.toast)
			end
			if action ~= "crewSuggest" then
				state.crew = res.crew
				if res.players then
					state.crewPlayers = res.players
				end
				hud:setCrewAge(state.crew and state.crew.age)
			end
			if res.life then
				state.life = res.life
				hud:setLife(res.life)
			end
			if after then
				after(res)
			end
			updateScene()
		end
	end

	function actions.openCrew()
		soon(function()
			sound("click")
			Social.crew(ctx, sheetColumn)
		end)
	end

	function actions.openRankings()
		soon(function()
			sound("click")
			Social.rankings(ctx, sheetColumn)
		end)
	end

	function actions.loadLeaderboard(board: string, after)
		task.spawn(function()
			local ok, res = pcall(function()
				return Request:InvokeServer("leaderboard", { board = board })
			end)
			if after then
				if ok and type(res) == "table" and res.ok then
					after(res.board)
				else
					after(nil, type(res) == "table" and res.error)
				end
			end
		end)
	end

	-- the guidebook: fetched once, then kept
	function actions.loadGuide(after)
		if state.guide then
			after(state.guide)
			return
		end
		task.spawn(function()
			local ok, res = pcall(function()
				return Request:InvokeServer("guide")
			end)
			if ok and type(res) == "table" and res.ok then
				state.guide = res.guide
				after(res.guide)
			else
				after(nil, type(res) == "table" and res.error)
			end
		end)
	end

	-- the News page: what you missed first, then the country's news (UI/HunterBoard)
	function actions.openNews()
		(require(UI:WaitForChild("HunterBoard")) :: any).open(partyGui, call, nil, { tab = if Notices.unread > 0 then "you" else nil, choices = if state.life then actions.openChoices else nil })
	end
	-- HOW TO PLAY: six short cards (UI/HowTo); another pack has only its guidebook
	function actions.openHowTo()
		if not Theme.isHunter() then
			actions.openGuide()
			return
		end
		soon(function()
			sound("click")
			;(require(UI:WaitForChild("HowTo")) :: any).open(ctx, sheetColumn)
		end)
	end
	function actions.openGuide(section: string?)
		soon(function()
			sound("click")
			Guide.open(ctx, sheetColumn, section)
		end)
	end

	function actions.openStore()
		soon(function()
			sound("click")
			Social.store(ctx, quickColumn)
		end)
	end

	function actions.loadStore(after)
		task.spawn(function()
			local ok, res = pcall(function()
				return Request:InvokeServer("store")
			end)
			if after then
				if ok and type(res) == "table" and res.ok then
					after(res.store, res.note, res.looksOnly)
				else
					after(nil, type(res) == "table" and res.error)
				end
			end
		end)
	end

	-- (v0.17) a redeem code, typed in the store
	function actions.redeemCode(code: string, after)
		task.spawn(function()
			local res = call("redeemCode", { code = code })
			if res then
				if res.meta then
					state.meta = res.meta
					side:setMeta(state.meta)
				end
				if type(res.opened) == "table" then
					Notices.opened(res.opened)
					res.opened = nil
				else
					Celebrate.banner(ctx, toastColumn, { title = "Code redeemed", sub = res.toast or "", color = CELEBRATIONS.purchase.color })
				end
				if res.life then
					applyResponse(res)
				end
			end
			if after then
				after(res)
			end
		end)
	end

	-- an item priced in Lunacy: confirm, then pay from your Lunacy (no Roblox prompt)
	function actions.spendItem(item, after)
		local premium = (ctx.info and ctx.info.lunacy) or "Lunacy"
		Prompt.show(modalColumn, {
			title = item.name,
			text = string.format("Spend %d %s? You have %d.", item.lunacy or 0, premium, (state.meta and state.meta.lunacy) or 0) .. (if item.random and item.odds then "\nOdds: " .. item.odds else ""),
			buttons = {
				{ label = "Not now", style = "ghost" },
				{ label = "Spend " .. tostring(item.lunacy or 0), style = "primary", onClick = function()
					task.spawn(function()
						local res = call("storeSpend", { key = item.key })
						if res then
							state.meta = res.meta or state.meta
							if res.life then
								applyResponse(res)
							end
							sound("win")
							Celebrate.banner(ctx, toastColumn, { title = "Yours", sub = item.name, color = CELEBRATIONS.purchase.color })
							if after then
								after(res.store)
							end
						end
					end)
				end },
			},
		})
	end

	function actions.buyItem(item, after)
		if item.currency == "lunacy" then
			actions.spendItem(item, after)
			return
		end
		if item.test then
			local res = call("storeTestBuy", { key = item.key })
			if res then
				state.meta = res.meta or state.meta
				-- a boost changes the life you're living
				if res.life then
					applyResponse(res)
				end
				Celebrate.banner(ctx, toastColumn, { title = "Unlocked", sub = item.name .. " (test purchase)", color = CELEBRATIONS.purchase.color })
				if after then
					after(res.store)
				end
			end
			return
		end
		pcall(function()
			if item.kind == "pass" then
				MarketplaceService:PromptGamePassPurchase(player, item.id)
			else
				MarketplaceService:PromptProductPurchase(player, item.id)
			end
		end)
	end

	function actions.openGoals()
		soon(function()
			if state.life then
				sound("click")
				Social.goals(ctx, sheetColumn)
			end
		end)
	end

	function actions.toggleMusic()
		local on = not Music.isEnabled()
		Music.setEnabled(on)
		hud:setMusicLabel(on)
		task.spawn(function()
			pcall(function()
				Request:InvokeServer("setSetting", { key = "music", value = on })
			end)
		end)
	end

	function actions.setFrame(id: string, after)
		local res = call("setSetting", { key = "frame", value = id })
		if res then
			state.meta = res.meta or state.meta
			if res.life then
				state.life = res.life
				hud:setLife(res.life)
			end
			if after then
				after()
			end
		end
	end

	function actions.openActivities()
		soon(function()
			if state.life and state.life.alive and not state.applying then
				sound("click")
				if side and side.wide then
					-- (a wide screen has DO in the hub already: no second copy over the story)
					side:open("activities")
				else
					Sheets.activities(ctx, sheetColumn)
				end
			end
		end)
	end

	-- "Your life": what comes first, and how it's going (UI/LifePage)
	function actions.openLifePage()
		soon(function()
			if state.life then
				sound("click")
				require(script.Parent:WaitForChild("UI"):WaitForChild("LifePage")).open(ctx, sheetColumn)
			end
		end)
	end
	-- the FAMILY page: who they are, what home does for you, what they need (UI/FamilyPage)
	function actions.openFamilyPage()
		if state.life and not state.busy then
			sound("click")
			require(script.Parent:WaitForChild("UI"):WaitForChild("FamilyPage")).open(ctx, sheetColumn)
		end
	end
	-- "What your choices did": who is alive because of you, and how the streets are (UI/ChoicesPage)
	function actions.openChoices()
		if state.life and not state.busy then
			sound("click")
			require(script.Parent:WaitForChild("UI"):WaitForChild("ChoicesPage")).open(ctx, sheetColumn)
		end
	end
	function actions.openLife(tab: string?)
		soon(function()
			if state.life then
				sound("click")
				Sheets.life(ctx, sheetColumn, tab)
			end
		end)
	end
	-- the same Gear page as MORE, then Gear: from the walked city's BAG and a Gate's GEAR button
	-- (the life screens are hidden while you walk, so it opens on its own layer)
	local gearSheet: any = nil
	function actions.openGear()
		-- (its own key closes it again)
		if gearSheet and gearSheet.isClosed and not gearSheet.isClosed() then
			gearSheet.close()
			gearSheet = nil
			return
		end
		if state.life then
			sound("click")
			gearSheet = Sheets.life(ctx, gearColumn, "Gear")
		end
	end
	if Theme.isHunter() and script.Parent:FindFirstChild("HunterLive") then
		pcall(function()
			local HL = require(script.Parent:WaitForChild("HunterLive")) :: any
			HL.openGear = actions.openGear
			HL.lifeLends = function(): string?
				local L = state.life and state.life.loops
				return L and (L.lends or L.lendsHint)
			end
			HL.onHome = function()
				if ctx.actions.showDecision then
					ctx.actions.showDecision(true)
				end
			end
			-- (the corner's MY LIFE: the character's own face and age. Drawn again when they are a
			-- year older or look different)
			HL.myLife = function(): any
				local life = state.life
				if not life then
					return nil
				end
				local look, weapon = life.appearance, nil
				for _, g in life.gear or {} do
					if g.slot == "weapon" then
						weapon = g.id
					end
				end
				return {
					age = life.age,
					name = tostring(life.first or "") .. " " .. tostring(life.last or ""),
					money = Format.moneyShort(life.money),
					weapon = weapon,
					class = life.hunterClass,
					waiting = life.waiting or (if life.pending then 1 else 0),
					key = string.format("%s/%s/%s", tostring(life.id), tostring(life.age), tostring(look)),
					face = function(parent: Instance)
						local AvatarView = require(script.Parent:WaitForChild("UI"):WaitForChild("AvatarView")) :: any
						local v = AvatarView.new(ctx, { size = UDim2.fromScale(1, 1), framing = "portrait", background = false, zIndex = 8 })
						v.frame.Parent = parent
						v:set(look)
					end,
				}
			end
			-- (what an empty window's button does: UI/Ways)
			;(require(UI:WaitForChild("Ways")) :: any).start({
				acts = actions,
				life = function(): any
					return state.life
				end,
				at = function(): string
					if not inLiveCity() then
						return "life"
					end
					local ch = player.Character
					return if ch and ch:GetAttribute("Dungeon") ~= nil then "gate" else "city"
				end,
				city = function(): any
					return HL
				end,
			})
			-- (the settings, over the city or a fight, on the same layer)
			HL.openSettings = function()
				require(script.Parent:WaitForChild("UI"):WaitForChild("Settings")).open(ctx, gearColumn)
			end
			-- (the dock's MENU: back to the title; actions.toMainMenu is set further down)
			HL.toMainMenu = function()
				if actions.toMainMenu then
					task.spawn(actions.toMainMenu)
				end
			end
		end)
	end

	-- (v0.18) your own Office: the sign, the building, rooms, the roster, the lab
	function actions.openOffice(opts)
		soon(function()
			if state.life and state.life.office then
				sound("click")
				OfficeSheet.open(ctx, sheetColumn, opts)
			end
		end)
	end

	function actions.officeAct(op: string, arg: any, after)
		local res = call("officeAct", { op = op, arg = arg })
		if res then
			applyResponse(res)
			sound(if op == "fire" then "click" else "win")
		end
		if after then
			after(res)
		end
	end

	function actions.officeName(name: string?, motto: string?, color: string?, after)
		local res = call("officeName", { name = name, motto = motto, color = color })
		if res then
			applyResponse(res)
			sound("win")
		end
		if after then
			after(res)
		end
	end

	function actions.openPerson(rel)
		if state.life then
			sound("click")
			-- (v0.19) a pack with a party: someone in your life opens their profile (their story,
			-- what they like, your history, everything you can do together); a linked friend, a
			-- pack without one: the kit's person sheet
			if state.life.party and rel and not rel.linked and rel.alive and actions.openNpc then
				actions.openNpc(rel.id)
				return
			end
			task.delay(0.25, function()
				soon(function()
					Sheets.person(ctx, sheetColumn, rel)
				end)
			end)
		end
	end

	-- (v0.19) THE PARTY (UI/PartySheet) and one person's profile (UI/NpcProfile)
	-- something you chose in the city that is a card in your life: you go there, where it is
	local function toItsCard(res: any)
		if type(res) == "table" and res.life and (res.life.waiting or 0) > 0 and inLiveCity() then
			local ok, HL = pcall(require, script.Parent:WaitForChild("HunterLive"))
			if ok and (HL :: any).goLife then
				task.spawn((HL :: any).goLife)
			end
		end
	end
	local function partyOpts(extra: any?): any
		local o = {
			onResponse = function(res: any)
				applyResponse(res)
				toItsCard(res)
				if res and res.result and res.result.accepted == true then
					sound("win")
				elseif res and res.result and res.result.accepted == false then
					sound("lose")
				else
					sound("click")
				end
			end,
			toast = toast,
			currency = (ctx.info and ctx.info.meta and ctx.info.meta.currency) or "million won",
		}
		for k, v in extra or {} do
			o[k] = v
		end
		return o
	end
	-- (v0.20) the Forge (client/UI/ForgeUI): from the gear page, the menu, or a forge station in
	-- the city (the server pushes openForge)
	function actions.openForge(view: any?)
		local okF, Forge = pcall(function()
			return require(UI:WaitForChild("ForgeUI", 2)) :: any
		end)
		if okF and Forge then
			sound("click")
			local liveGui=playerGui:FindFirstChild("HunterLiveGui")
    Forge.open(if not partyGui.Enabled and liveGui then liveGui else partyGui, call, toast, view)
		end
	end
	-- (an empty window's "Go to the shop": the Forge, on its shop)
	function actions.openShop()
		local okF, Forge = pcall(function()
			return require(UI:WaitForChild("ForgeUI", 2)) :: any
		end)
		if okF and Forge then
			sound("click")
			local live = playerGui:FindFirstChild("HunterLiveGui")
			local handle = Forge.open(if not partyGui.Enabled and live then live else partyGui, call, toast, nil)
			if handle and handle.tab then
				handle.tab("shop")
			end
		end
	end
	-- (the estate) the Association's screen, MY PLACES and the Forge's CRAFT tab: from
	-- MORE on the life screen, or the Association's desk and bench in the city (the server
	-- pushes openAssoc / openCraft)
	local function estateGui(): ScreenGui
		local liveGui = playerGui:FindFirstChild("HunterLiveGui")
		return (if not partyGui.Enabled and liveGui then liveGui else partyGui) :: ScreenGui
	end
	function actions.openAssociation(view: any?, tab: string?)
		local okA, AssocUI = pcall(function()
			return require(UI:WaitForChild("AssociationUI", 2)) :: any
		end)
		if okA and AssocUI then
			sound("click")
			AssocUI.open(estateGui(), call, toast, if type(view) == "table" then view else nil, tab, actions.getLicence)
		end
	end
	-- MY PLACES (client/UI/PlacesUI). at: { id, call? } one of yours, { buy = id, home = tier? } one to buy
	function actions.openPlaces(view: any?, at: any?)
		local okA, PlacesUI = pcall(function()
			return require(UI:WaitForChild("PlacesUI", 2)) :: any
		end)
		if okA and PlacesUI then
			sound("click")
			PlacesUI.open(estateGui(), call, toast, if type(view) == "table" then view else nil, at)
		end
	end
	-- the Leveler's own page, from the goal strip (client/UI/LevelerPanel)
	function actions.openLeveler()
		sound("click")
		;(require(UI:WaitForChild("LevelerPanel")) :: any).open(estateGui(), { call = call, toast = toast })
	end
	function actions.openCraft()
		local okF, Forge = pcall(function()
			return require(UI:WaitForChild("ForgeUI", 2)) :: any
		end)
		if okF and Forge then
			sound("click")
			local handle = Forge.open(estateGui(), call, toast, nil)
			if handle and handle.tab then
				handle.tab("craft")
			end
		end
	end
	-- the Auction House (client/UI/AuctionUI, under the market's name MarketUI): from the menu,
	-- the MARKET button, or its stand on Market Street (the server pushes openAuction)
	-- (its own name: actions.openAuction is the guilds' Gate-rights board, set by UI/GuildUi)
	function actions.openAuctionHouse()
		local okA, Auction = pcall(function()
			return require(UI:WaitForChild("MarketUI", 2)) :: any
		end)
		if okA and Auction then
			sound("click")
			Auction.open(partyGui, call, toast)
		end
	end
	function actions.openParty()
		soon(function()
			if state.life and state.life.party and state.life.alive then
				sound("click")
				PartySheet.open(partyGui, call, partyOpts())
			end
		end)
	end
	function actions.openNpc(relId: number)
		soon(function()
			if state.life and state.life.party and state.life.alive and type(relId) == "number" then
				NpcProfile.open(partyGui, call, partyOpts({ relId = relId }))
			end
		end)
	end
	function actions.closeParty()
		PartySheet.close()
		NpcProfile.close()
	end
	-- (guilds) ALERTS and GUILD beside PARTY, and actions.openAlerts / openGuild / openAuction
	if okGuild and GuildUi then
		GuildUi.attach({ ctx = ctx, hud = hud, gui = partyGui, call = call, toast = toast, apply = function(res: any)
			applyResponse(res)
		end })
	end
	-- (the Hunter's Journey) JOURNAL on a life's screen, actions.openJournal / openLegacy (UI/Journal,
	-- UI/LegacyBook; on partyGui, so overlayOpen counts them)
	pcall(function()
		local Journal = require(UI:WaitForChild("Journal", 2)) :: any
		Journal.attach({ ctx = ctx, hud = hud, gui = partyGui, call = call, toast = toast })
	end)

	function actions.interact(relId: number, id: string, approach: string?)
		local res = call("interact", { relId = relId, id = id, approach = approach })
		if res then
			applyResponse(res)
		end
	end

	function actions.buyGear(id: string, after)
		local res = call("buyGear", { id = id })
		if res then
			applyResponse(res)
			if after then
				after()
			end
		end
	end

	function actions.buyMarket(market: string, good: string, after)
		local res = call("buyMarket", { market = market, good = good })
		if res then
			applyResponse(res)
			if after then
				after()
			end
		end
	end

	function actions.equipGear(id: string, after)
		local res = call("equipGear", { id = id })
		if res then
			applyResponse(res)
			if after then
				after(res)
			end
		end
	end

	-- (EQUIP wherever you're handed a thing, UI/PutOn and UI/ChestPop: a weapon in your hand, a piece to
	-- wear on you)
	function actions.putOn(it: any, done: (boolean?) -> ())
		task.spawn(function()
			local res = call(if it.wear then "wearEquip" else "equipGear", { id = it.id })
			if res then
				applyResponse(res)
			end
			done(res ~= nil)
		end)
	end
	;(require(UI.ChestPop) :: any).equip = actions.putOn
	;(require(UI.PutOn) :: any).go = actions.putOn

	-- (v-grips) loadouts: save what you carry as set n, or put set n back on
	-- (the Build page's view, for the Gear page's "needs": server/HunterLive/Power)
	function actions.buildView(): any
		local ok, res = pcall(function()
			return Request:InvokeServer("hwBuild")
		end)
		return if ok and type(res) == "table" then res.build else nil
	end
	function actions.saveLoadout(n: number, after)
		local res = call("saveLoadout", { n = n })
		if res then
			applyResponse(res)
			if after then
				after()
			end
		end
	end
	function actions.useLoadout(n: number, after)
		local res = call("useLoadout", { n = n })
		if res then
			applyResponse(res)
			if after then
				after(res)
			end
		end
	end

	function actions.sellGear(id: string, after)
		local res = call("sellGear", { id = id })
		if res then
			applyResponse(res)
			if after then
				after()
			end
		end
	end

	function actions.sellWeak(after)
		local res = call("sellWeak", {})
		if res then
			applyResponse(res)
			if after then
				after()
			end
		end
	end

	-- a bigger bag (Engine/Bag): more room in the stash and the wardrobe
	function actions.upgradeBag(after)
		local res = call("upgradeBag", {})
		if res then
			applyResponse(res)
			if after then
				after()
			end
		end
	end

	function actions.dropGear(slot: string, after)
		local res = call("dropGear", { slot = slot })
		if res then
			applyResponse(res)
			if after then
				after()
			end
		end
	end

	-- (builds) what's worn (Hunter/Wearables): wearEquip { id, slot? }, wearRemove { slot },
	-- wearBuy { id }, wearSell { id }, wearBest { id = "all" }
	function actions.wear(what: string, payload: any, after)
		local res = call(what, payload)
		if res then
			applyResponse(res)
			if after then
				after(res)
			end
		end
	end

	function actions.doActivity(id: string, arg: string?, approach: string?)
		local res = call("activity", { id = id, arg = arg, approach = approach })
		if res then
			-- (v0.14) what you did, acted out for a moment (a fight gets its own intro instead)
			local kind = Stage.vignetteFor(id)
			if kind and not res.clash and not state.cinema and Stage.enabled(ctx, "full") then
				local life = state.life
				scene(cinemaGui, Stage.vignette, ctx, cinemaGui, kind, { time = if life and life.side and life.side.id == "nest" then "day" else "night" })
			end
			applyResponse(res)
		end
	end

	-- a job off this year's board
	function actions.doJob(index: number, approach: string?)
		local res = call("job", { index = index, approach = approach })
		if res then
			applyResponse(res)
		end
	end

	function actions.openDistrict()
		soon(function()
			if state.life then
				sound("click")
				Sheets.district(ctx, sheetColumn)
			end
		end)
	end

	-- ── friends ──
	local function friendsCall(action: string, payload: any?, after)
		local res = call(action, payload)
		if res then
			if res.toast then
				toast(res.toast)
			end
			if res.life then
				state.life = res.life
				hud:setLife(res.life)
			end
			if res.entries then
				hud:appendEntries(res.entries)
			end
			if after then
				after(res.friends)
			end
		elseif action == "friends" and after then
			after(nil, state.lastError) -- (the page says so)
		end
	end

	function actions.loadFriends(after)
		friendsCall("friends", nil, after)
	end

	function actions.linkRequest(userId: number, after)
		friendsCall("linkRequest", { userId = userId }, after)
	end

	function actions.linkRespond(userId: number, accept: boolean, after)
		friendsCall("linkRespond", { userId = userId, accept = accept }, after)
	end

	function actions.setRough(on: boolean, after)
		friendsCall("setRough", { on = on }, after)
	end

	function actions.inviteFriends()
		local ok, canInvite = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		if ok and canInvite then
			pcall(function()
				SocialService:PromptGameInvite(player)
			end)
		else
			toast("Invites aren't available right now.")
		end
	end

	function actions.joinCareer(id: string)
		local res = call("joinCareer", { id = id })
		if res then
			applyResponse(res)
		end
	end

	function actions.leaveCareer()
		local res = call("leaveCareer")
		if res then
			applyResponse(res)
		end
	end

	local maybeTutorial -- defined below

	local function closeAllSheets()
		for _ = 1, #Sheets.stack + 2 do
			local top = Sheets.stack[#Sheets.stack]
			if not top then
				break
			end
			top()
		end
	end

	-- a new life: the City rolls where you land (BirthReveal), Canto I, then the HUD
	local function arrive(res)
		closeAllSheets()
		if res.goOn then
			-- (the party goes on with the lives they have: no birth to show)
			state.life = res.life
			showScreen("hud")
			hud:setLife(res.life)
			applyResponse(res)
			return
		end
		local rolled = state.info and state.info.creatorPicks == false
		if rolled and res.life then
			state.cinema = true
			local release: any = nil
			-- (a scene that breaks never keeps you from the life that has begun)
			part("birth scene", function()
			-- the age you were born into, in three lines, before anything else
			for _, era in (state.info and state.info.eras) or {} do
				if era.id == res.life.openingEra and era.opening then
					Cutscene.play(ctx, cinemaGui, { style = "age", kicker = "Year " .. tostring(res.life.year or ""), title = era.name, lines = era.opening })
				end
			end
			-- (the skyline) a birth: the city at dawn, waiting behind the reveal for when it ends
			if backdropStyle == "skyline" and res.life.district then
				pcall(Backdrop.setArea, { district = res.life.district.id, screen = "birth", busy = false, life = backdropLife(res.life) })
			end
			release = BirthReveal.play(ctx, cinemaGui, res.life)
			for _, e in res.log or {} do
				if e.kind == "chapter" then
					ChapterCard.play(ctx, cinemaGui, e)
				end
			end
			end)
			res.skipCards = true
			state.cinema = false
			showScreen("hud")
			if release then
				pcall(release)
			else
				-- (what it left on the screen goes with it)
				for _, d in cinemaGui:GetChildren() do
					if d:IsA("GuiObject") then
						d:Destroy()
					end
				end
			end
		else
			showScreen("hud")
		end
		applyResponse(res)
		maybeTutorial()
	end

	-- (BitLeveling) a look saved in the CHARACTER creator is the life's look too: its screens redraw
	-- you straight away (the server keeps life.r6 the same)
	if Theme.isHunter() then
		task.spawn(function()
			local ok, Creator = pcall(function()
				return require(UI:WaitForChild("R6Creator", 5)) :: any
			end)
			if ok and type(Creator) == "table" then
				-- (a Monarch's outfit put on or off: the life's screens draw it at once)
				ctx.crownWorn = function(worn: any)
					local life = state.life
					if life and life.appearance then
						life.appearance.crown = if type(worn) == "string" then worn else nil
						hud:setLife(life)
						side:setLife(life)
					end
				end
				Creator.onSaved = function(look: any)
					local life = state.life
					if life and life.appearance then
						life.appearance.r6 = look
						hud:setLife(life)
						side:setLife(life)
					end
				end
			end
		end)
	end

	-- (BitLeveling) the NEW LIFE creator's R6 look: the one the server keeps for you, and a haircut
	-- fetched so the stage can draw it
	function actions.r6Get(): any
		local res = call("r6Get")
		if res then
			-- (the creator and the title open with it at once the next time)
			state.r6Saved = res
		end
		return res
	end
	-- buy a piece for your character (Hunter/Unlocks): { field, id } or { acc }, pay "mana" | "won"
	function actions.r6Unlock(payload: any): any
		local res = call("r6Unlock", payload)
		if res and res.ok and (res.meta or res.life) then
			applyResponse(res)
		end
		return res
	end
	-- THE WARDROBE (UI/R6Creator): your look, what you own and what's locked, the rank sets
	function actions.openWardrobe(tab: string?)
		local ok, Creator = pcall(function()
			return require(UI:WaitForChild("R6Creator", 5)) :: any
		end)
		local okR, R6Rig = pcall(function()
			return require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("R6Rig", 5)) :: any
		end)
		if ok and Creator and okR and R6Rig then
			sound("click")
			local holder = playerGui:FindFirstChild("WardrobeLayer")
			if not holder then
				holder = Instance.new("ScreenGui")
				holder.Name = "WardrobeLayer"
				-- (a ScreenGui made by a script draws in ONE order for all of it unless it says otherwise: the shade
				-- behind the wardrobe then lay over everything in it, and took every press)
				holder.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
				holder.ResetOnSpawn = false
				holder.IgnoreGuiInset = true
				holder.DisplayOrder = 45
				holder.Parent = playerGui
			end
			Creator.onBought = function(res: any)
				applyResponse(res)
			end
			Creator.open(holder, call, R6Rig, { tab = tab })
		end
	end
	function actions.r6Hair(id: number): any
        local ok,result=pcall(function() return Request:InvokeServer("r6Hair",{id=id}) end)
        return if ok and type(result)=="table" then result else {ok=false,available=false}
	end

	function actions.newLife(originId: string, first: string, district: string?, look: any?, choices: any?)
		local res = call("newLife", {
			origin = originId,
			first = first,
			district = district,
			look = look,
			traits = choices and choices.traits,
			style = choices and choices.style,
			alloc = choices and choices.alloc,
			era = choices and choices.era,
			-- (BitLeveling) the R6 look picked in the creator: the one you walk the city in
			r6 = choices and choices.r6,
			-- (BitLeveling) the creator's FAMILY and TALENT spins are done (the server checks)
			hunterClass = choices and choices.hunterClass,
            raidPath = choices and choices.raidPath,
			spins = choices and choices.spins,
			mode = state.mode,
			difficulty = state.difficulty,
			confirm = state.life ~= nil and state.life.alive == true,
		})
		if not res and state.lastLate then
			-- (no answer in time, but the birth may have happened: look before asking for another)
			local before = state.life and state.life.id
			local again = call("hello")
			if again and again.life and again.life.alive and again.life.id ~= before then
				res = again
			end
		end
		if res then
			state.creatorFresh = true
			arrive(res)
			return true
		end
		return false
	end

	-- ── THE LOBBY: starting lives together ──
	-- "With friends" opens it. The host sets the age, the place and the rest; everyone makes a
	-- character in the same creator a life alone uses; the host starts every life at once.
	local lobbyView = nil
	local function drawLobby(animate: boolean?)
		if lobbyView then
			lobbyView.destroy()
			lobbyView = nil
		end
		local wide, canvasHeight = sizeMenu()
		local life = state.life
		lobbyView = Lobby.show(ctx, lobbyHolder, {
			wide = wide,
			canvasHeight = canvasHeight,
			crew = state.crew,
			players = state.crewPlayers,
			userId = player.UserId,
			hasLife = life ~= nil and life.alive == true,
			animate = animate == true,
			refresh = function()
				if currentScreen == "lobby" then
					drawLobby(false)
				end
			end,
		})
	end
	-- (the crew changed under an open lobby: a setting, someone ready, someone gone)
	ctx.lobbyRefresh = function()
		if currentScreen ~= "lobby" then
			return
		end
		if not state.crew then
			-- let go from the lobby: back to the menu
			state.together = false
			actions.showMenu()
			return
		end
		drawLobby(false)
	end

	-- who else is on the server changes while a lobby is open: the list is asked for again
	-- every few seconds, and the screen is redrawn only when it's different
	local lobbyWatch = 0
	local function watchLobby()
		lobbyWatch += 1
		local mine = lobbyWatch
		task.spawn(function()
			while mine == lobbyWatch and currentScreen == "lobby" do
				task.wait(6)
				if mine ~= lobbyWatch or currentScreen ~= "lobby" then
					break
				end
				local ok, res = pcall(function()
					return Request:InvokeServer("crewState")
				end)
				if ok and type(res) == "table" and res.ok and mine == lobbyWatch and currentScreen == "lobby" then
					local before, now = {}, {}
					for _, p in state.crewPlayers or {} do
						table.insert(before, tostring(p.userId) .. (if p.inCrew then "c" else ""))
					end
					for _, p in res.players or {} do
						table.insert(now, tostring(p.userId) .. (if p.inCrew then "c" else ""))
					end
					state.crewPlayers = res.players or {}
					if table.concat(before, ",") ~= table.concat(now, ",") and not state.busy then
						state.crew = res.crew or state.crew
						drawLobby(false)
					end
				end
			end
		end)
	end

	function actions.openLobby()
		local res = call("lobbyOpen")
		if not res then
			return
		end
		state.crew = res.crew
		state.crewPlayers = res.players or state.crewPlayers
		state.together = true
		closeAllSheets()
		showScreen("lobby")
		drawLobby(true)
		ctx.music("creator")
		watchLobby()
	end

	function actions.lobbySet(key: string, value: any)
		local res = call("lobbySet", { key = key, value = value })
		if res then
			state.crew = res.crew
			state.crewPlayers = res.players or state.crewPlayers
			ctx.lobbyRefresh()
		end
	end

	function actions.leaveLobby()
		local res = call("crewLeave")
		if res then
			state.crew = res.crew or nil
			state.together = false
			toast("You left the lobby.")
			actions.showMenu()
		end
	end

	function actions.togetherReady(originId: string, first: string, district: string?, look: any?, choices: any?)
		local res = call("crewTogetherReady", {
			origin = originId,
			first = first,
			district = district,
			look = look,
			traits = choices and choices.traits,
			style = choices and choices.style,
			alloc = choices and choices.alloc,
			era = choices and choices.era,
			r6 = choices and choices.r6,
			hunterClass = choices and choices.hunterClass,
			mode = state.mode,
			confirm = true,
		})
		if res then
			state.crew = res.crew
			state.crewPlayers = res.players or state.crewPlayers
			local crew = state.crew
			toast(if crew and crew.captain then "You're ready. Start when everyone is." else "You're ready. The host starts everyone's lives.")
			if crew and crew.lobby then
				showScreen("lobby")
				drawLobby(false)
			else
				actions.openCrew()
			end
		end
	end

	-- the creator, for a life that starts with the lobby: the same one a life alone uses, on
	-- the way of beginning the host chose
	function actions.makeTogetherCharacter()
		state.together = true
		closeAllSheets()
		local lobby = state.crew and state.crew.lobby
		actions.showQuickStart(if lobby then lobby.mode else state.mode)
	end

	function actions.togetherStart()
		local res = call("crewTogetherStart")
		if res then
			state.together = false
			closeAllSheets()
			arrive(res)
		end
	end

	-- ── the start menu, the intro, the tutorial ──
	local menu = nil
	-- (BitLeveling) the title screen and main menu (UI/TitleMenu) stand in for the kit's intro
	-- and mode select when the pack's live city is on (Config.hunterLive.titleMenu ~= false)
	local useTitle = false
	do
		local okCfg, Cfg = pcall(function()
			return require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Config"))
		end)
		useTitle = okTitle and okCfg and type(Cfg) == "table" and type(Cfg.hunterLive) == "table" and Cfg.hunterLive.enabled ~= false and Cfg.hunterLive.titleMenu ~= false
	end
	local titleSized = false
	function actions.showTitleMenu(direct: boolean?)
		if title then
			title.destroy()
			title = nil
		end
		if menu then
			menu.destroy()
			menu = nil
		end
		local life = state.life
		local hasLife = life ~= nil and life.alive == true
		local info = state.info or {}
		local diffs = info.difficulties or {}
		local hunter = ReplicatedStorage:WaitForChild("LifeSim"):FindFirstChild("Hunter")
		local function lib(name: string): any
			local ok, m = pcall(function()
				return require(hunter:WaitForChild(name, 2))
			end)
			return if ok then m else nil
		end
		local function ui(name: string): any
			local ok, m = pcall(function()
				return require(UI:WaitForChild(name, 2))
			end)
			return if ok then m else nil
		end
		-- the title is a whole screen, not a column: as wide as the canvas (the holder is centred
		-- on the main column, which is centred while the side panels are away), and it stays so
		local function sizeTitle()
			local gui = menuGui()
			local abs = if gui then gui.AbsoluteSize else Vector2.zero
			if abs.X <= 0 or abs.Y <= 0 then
				menuHolder.Size = UDim2.fromScale(1, 1)
				return
			end
			local sc = Layout.scaleFor(abs)
			-- the whole screen, edge to edge, wherever the main column sits: under Roblox's top bar
			-- too (this layer keeps the inset), and centred on the screen, not on the column
			local inset = 0
			pcall(function()
				if not gui.IgnoreGuiInset then
					inset = GuiService:GetGuiInset().Y
				end
			end)
			local off = Vector2.zero
			pcall(function()
				local centre = mainColumn.AbsolutePosition - gui.AbsolutePosition + mainColumn.AbsoluteSize / 2
				off = (Vector2.new(abs.X / 2, (abs.Y - inset) / 2) - centre) / sc
			end)
			menuHolder.AnchorPoint = Vector2.new(0.5, 0.5)
			menuHolder.Position = UDim2.new(0.5, math.floor(off.X + 0.5), 0.5, math.floor(off.Y + 0.5))
			menuHolder.Size = UDim2.fromOffset(math.max(320, math.ceil(abs.X / sc) + 2), math.ceil((abs.Y + inset) / sc) + 2)
		end
		sizeTitle()
		do
			local gui = menuGui()
			if gui and not titleSized then
				titleSized = true
				gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
					if title then
						sizeTitle()
					end
				end)
				mainColumn:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
					if title then
						sizeTitle()
					end
				end)
			end
		end
		local modeId = info.modes and info.modes[1] and info.modes[1].id or nil
		-- (who stands there, known before the place is: the life's own look, else the last one's.
		-- It used to be a stranger until the server had answered, then somebody else)
		local ap = hasLife and life.appearance
		local lived = state.meta ~= nil and (tonumber(state.meta.livesPlayed) or 0) > 0
		local saved = state.r6Saved
		local you: any, youAp: any = nil, nil
		if type(ap) == "table" and type(ap.r6) == "table" then
			you, youAp = ap.r6, ap
		elseif saved and saved.look and hasLife then
			you, youAp = saved.look, { rank = saved.rank, class = saved.class }
		elseif saved and saved.look and lived then
			you, youAp = saved.look, { rank = 0 }
		end
		local env: any = {
			OneLook = hunter and lib("OneLook"),
			look = you,
			ap = youAp,
			waitLook = you == nil and (hasLife or lived),
			direct = direct,
			hasLife = hasLife,
			life = if hasLife then life else nil,
			lifeLine = if hasLife then string.format("%s %s, %d", life.first, life.last, life.age) else nil,
			back = state.backTo,
			over = state.gateOver,
			near = state.near,
			otherLives = state.meta and tonumber(state.meta.otherLives) or 0,
			difficulties = diffs.list or {},
			difficulty = state.difficulty or (state.meta and state.meta.difficulty) or diffs.default,
			modes = info.modes,
			on = {
    replay=function()
     if not title or not title.gui.Visible then return end
     -- (with your own Hunter in it, as they are now; the title stands behind it and comes back by itself)
     local ok,err=pcall(function()
      require(script.Parent.OpeningSeven).play({you=require(script.Parent.OpeningCutscene).mine(state.life)})
     end)
     if not ok then warn(err) end
    end,
    continue = function()
					showScreen("hud")
					if state.life and state.life.pending then
						openEvent()
					end
				end,
				-- (GO BACK TO KAI: into the Gate they lost the connection in, or to that friend in the city.
				-- The title stays until the server has them there: server/HunterLive/WithFriends frBack)
				back = function()
					local was = title
					local res = call("frBack", {})
					if not res then
						-- (why not is on a toast; is it still there at all?)
						local now = call("frBackTo", {})
						state.backTo = now and now.backTo or nil
						if title and title == was and title.setBack then
							title.setBack(state.backTo)
						end
						return
					end
					if res.over or res.teleporting then
						return -- (the line about it comes by itself; or the way to the other server is up)
					end
					state.backTo = nil
					showScreen("hud")
					if res.toast then
						toast(res.toast, "good")
					end
				end,
				newLife = function(diffId)
					-- (the life you have is kept: is there a place for one more? Asked before you make
					-- somebody, not after)
					if info.keepLives ~= false and state.life and state.life.alive and state.meta and (tonumber(state.meta.otherLives) or 0) >= 2 then
						local res = call("characterSlots", {})
						if res and res.ok and res.free == false then
							Alerts.push("All your places hold a life. Clear one first, or go on with it.", { level = "info" })
							if title and title.page then
								title.page("slots")
							end
							return
						end
					end
					if state.life and state.life.alive then
						-- (another person: nothing of this one's look goes with them)
						state.creatorFresh, state.r6Saved = true, nil
					end
					state.difficulty = diffId
					state.together = false
					actions.showQuickStart(modeId)
				end,
				together = function(diffId)
					state.difficulty = diffId
					actions.openLobby()
				end,
				slots = function(slot,wipe,lifeId)
                    local res = call("characterSlots",{slot=slot,wipe=wipe,lifeId=lifeId})
                    if wipe then return res end
                    if res and not res.ok then Alerts.push(res.error or "Slot unavailable",{level="info"}) end
					if not slot then return res end
					if not res or not res.ok then return end
					state.life = res.life
					hud:resetLog(res.log or {})
					state.surnames, state.talent, state.meta = res.surnames, res.talent, res.meta
					state.together = false
					-- (another slot is another person: nothing of the last one's look stays)
					state.creatorFresh, state.r6Saved = true, nil
					if res.life and res.life.alive then
						applyResponse(res)
						showScreen("hud")
					else
						actions.showQuickStart(modeId)
					end
				end,
				-- (a life's own look: the wardrobe; before one, the creator)
				character = function()
					if state.life and state.life.alive then
						actions.openWardrobe()
					else
						actions.showQuickStart(modeId)
					end
				end,
				lifeCreator = function()
					actions.showQuickStart(modeId)
				end,
				-- (the creator, at its talent: the wheel is there, not at its first step)
				talentSpin = function()
					actions.showQuickStart(modeId)
					pcall(quickScreen.openTab, "talent")
				end,
				surnameSpin = function()
					actions.openSurnames()
				end,
				walk = function()
					showScreen("hud")
					actions.walkCity()
				end,
				news = function()
					local Board = ui("HunterBoard")
					if Board then
						Board.open(menuHolder, call, nil)
					end
				end,
				endings = function()
					local Board = ui("HunterBoard")
					if Board then
						Board.open(menuHolder, call, nil, { tab = "endings" })
					end
				end,
				market = function()
					local Market = ui("MarketUI")
					if Market then
						Market.open(menuHolder, call, nil)
					end
				end,
				forge = function()
					local Forge = ui("ForgeUI")
					if Forge then
						Forge.open(menuHolder, call, nil)
					end
				end,
				-- (the Hunter's Journey) the Legacy book between lives: the next life's perks
				legacy = function()
					local Book = ui("LegacyBook")
					if Book then
						Book.open(menuHolder, call, nil)
					end
				end,
				guide = function()
					actions.openHowTo()
				end,
				-- (a server of your own with your friends: UI/FriendsPlay)
				friends = function()
					local Friends = ui("FriendsPlay")
					if Friends then
						Friends.open(menuHolder, call, { toast = toast, together = function()
							actions.openLobby()
						end, meet = function(uid, close)
							-- (a friend who is out in this very city: straight to them. The title stays until you're there)
							local res = call("frGo", { uid = uid })
							if res and res.ok then
								close()
								state.backTo = nil
								showScreen("hud")
								if res.toast then
									toast(res.toast, "good")
								end
							end
						end })
					end
				end,
				settings = function()
					actions.openMenu()
				end,
			},
		}
		local okShow, made = pcall(TitleMenu.show, menuHolder, env)
		if not okShow then
			-- (a menu always comes up)
			warn("[BitLeveling] the title screen broke, a plain one stands in: " .. tostring(made))
			local left = menuHolder:FindFirstChild("BitLevelingTitle")
			if left then
				left:Destroy()
			end
			made = TitleMenu.plain(menuHolder, env)
		end
		title = made
		state.gateOver = nil
		showScreen("menu")
		if direct ~= false then
			-- (back from the game: whoever they were with a moment ago may still be there)
			local mine = title
			task.spawn(function()
				local now = call("frBackTo", {})
				if now and title == mine and mine.setBack then
					state.backTo, state.near = now.backTo or nil, now.near
					mine.setNear(state.near)
					mine.setBack(state.backTo)
				end
			end)
		end
		-- your Hunter on the podium (the server has the saved look; the next creator opens with it)
		local up = title
		task.spawn(function()
			local res = actions.r6Get()
			if you or title ~= up or not (res and res.look) then
				return
			end
			-- (never lived yet: the opening's own Hunter stands there, the one you could be)
			if hasLife then
				title.setLook(res.look, { rank = res.rank, class = res.class })
			elseif lived then
				title.setLook(res.look, { rank = 0 })
			end
		end)
	end
	-- MAIN MENU (the Menu sheet, MORE and the city's dock): out of the city if you're walking it,
	-- every sheet closed, and the title and its menu. The life waits: Continue picks it up.
	function actions.toMainMenu()
		sound("click")
		local okHL, HL = pcall(function()
			return if Theme.isHunter() and script.Parent:FindFirstChild("HunterLive") then require(script.Parent:WaitForChild("HunterLive")) :: any else nil
		end)
		if okHL and HL and HL.walking then
			-- (the city can say no: in a fight, inside a Gate, still arriving. Its words are on
			-- the toast, and the menu doesn't go up over a city the server still has you in)
			if not call("hwWalk", { on = false }) then
				return
			end
			-- (the server says walk = false; the city's layers come back before the menu goes up)
			local t0 = os.clock()
			while HL.walking and os.clock() - t0 < 3 do
				task.wait(0.05)
			end
			if HL.walking and HL.setWalking then
				pcall(HL.setWalking, false)
			end
		end
		closeAllSheets()
		actions.showMenu()
	end

	function actions.showMenu()
		if useTitle then
			actions.showTitleMenu(true)
			return
		end
		if title then
			title.destroy()
			title = nil
		end
		if menu then
			menu.destroy()
		end
		local life = state.life
		local hasLife = life ~= nil and life.alive == true
		local wide, canvasHeight = sizeMenu()
		menu = Intro.menu(ctx, menuHolder, {
			wide = wide,
			canvasHeight = canvasHeight,
			hasLife = hasLife,
			lifeLine = if hasLife then string.format("%s %s, %d", life.first, life.last, life.age) else nil,
			onContinue = function()
				showScreen("hud")
				if state.life and state.life.pending then
					openEvent()
				end
			end,
			onMode = function(modeId)
				state.together = false
				actions.showQuickStart(modeId)
			end,
			onUnlockMode = function(modeId)
				local res = call("unlockMode", { id = modeId })
				if res then
					state.meta = res.meta or state.meta
					if res.toast then
						Celebrate.banner(ctx, toastColumn, { title = "Unlocked", sub = res.toast, color = CELEBRATIONS.purchase.color })
					end
					actions.showMenu()
				end
			end,
			onFriends = function()
				actions.openLobby()
			end,
			onGuide = function()
				actions.openGuide()
			end,
			onLore = function()
				side:open("lore")
			end,
			onMenu = function()
				actions.openMenu()
			end,
		})
		showScreen("menu")
		if UserInputService.GamepadEnabled and menu.first then
			pcall(function()
				GuiService.SelectedObject = menu.first
			end)
		end
	end
	-- the window changed shape while the menu is up: lay it out again for the new shape
	do
		local queued = false
		local function reshape()
			if queued then
				return
			end
			if currentScreen == "lobby" then
				-- the lobby is laid out for the window it was opened in: again for the new one
				queued = true
				task.defer(function()
					queued = false
					local before = menuShape
					sizeMenu()
					if menuShape ~= before and ctx.lobbyRefresh then
						ctx.lobbyRefresh()
					end
				end)
				return
			end
			if currentScreen ~= "menu" or not menu then
				return
			end
			queued = true
			task.defer(function()
				queued = false
				if currentScreen ~= "menu" or not menu then
					return
				end
				local before = menuShape
				sizeMenu()
				if menuShape ~= before then
					actions.showMenu()
				end
			end)
		end
		local gui = menuGui()
		if gui then
			gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(reshape)
		end
		Layout.changed:Connect(reshape)
	end

	-- the quick creator for a game mode (the full creator is one tap away)
	function actions.showQuickStart(modeId: string?)
		state.mode = modeId
		local info = state.info or {}
		-- (blueprint) a game made with Base always gets the one-screen creator (info.modernCreator)
		if not (info.buildPresets and #info.buildPresets > 0) and not state.talent and not info.modernCreator then
			actions.showNewLife()
			return
		end
		showScreen("quick")
		quickScreen.refresh(modeId)
		ctx.music("creator")
	end

	-- the sins a player leans toward (shape the next talent rolls)
	function actions.setAffinities(ids, after)
		task.spawn(function()
			local ok, res = pcall(function()
				return Request:InvokeServer("setAffinities", { ids = ids })
			end)
			if ok and type(res) == "table" and res.ok then
				state.talent = res.talent or state.talent
			end
			if after then
				after(if ok then res else nil)
			end
		end)
	end

	-- (the creator's TALENT step) the spin that reveals the talent this life was dealt
	function actions.talentSpin(after)
		task.spawn(function()
			local res = call("talentSpin", {})
			if res then
				state.talent = res.talent or state.talent
			end
			if after then
				after(res)
			end
		end)
	end

	-- (the creator's FAMILY step) one spin for a family name from the birth country's names,
	-- and, with a name already there, which one this life carries
	function actions.familySpin(country: string, after)
		task.spawn(function()
			local res = call("familySpin", { country = country })
			if res and res.surnames then
				state.surnames = res.surnames
				pcall(function()
					side:setSurnames(state.surnames)
				end)
			end
			if after then
				after(res)
			end
		end)
	end
	function actions.familyPick(country: string, pick: string, after)
		task.spawn(function()
			local res = call("familyPick", { country = country, pick = pick })
			if res and res.surnames then
				state.surnames = res.surnames
			end
			if after then
				after(res)
			end
		end)
	end

	function actions.talentReroll(premium: boolean, lunacy: boolean, after)
		task.spawn(function()
			local res = call("talentReroll", { premium = premium, lunacy = lunacy })
			if res then
				state.talent = res.talent or state.talent
				state.meta = res.meta or state.meta
			end
			if after then
				after(if res then res.talent else nil, if res then res.rolled else nil)
			end
		end)
	end

	-- the intro's camera shots and shake (the City skyline only)
	function actions.shot(name: string, cut: boolean?)
		if Backdrop.shot then
			pcall(Backdrop.shot, name, cut)
		end
	end

	function actions.shake(amount: number)
		if Backdrop.shake then
			pcall(Backdrop.shake, amount)
		end
	end

	function actions.cinematic(on: boolean)
		pcall(Backdrop.cinematic, on)
		if not on then
			updateScene()
		end
	end

	-- the join cinematic: the full one the first time, a short title sting after that
	-- (Settings: intro = "full" | "short" | "off"); it hands over to the mode select
	-- (BitLeveling) the opening again, or the longer story film: with your own Hunter, over whatever is on the screen
	function actions.watchOpening(story: boolean?)
		local ok, err = pcall(function()
			local film = require(script.Parent:FindFirstChild("OpeningCutscene") :: any) :: any
			if story then
				film.play("full", nil, nil, { you = film.mine(state.life) })
			else
				(require(script.Parent:FindFirstChild("OpeningSeven") :: any) :: any).play({ you = film.mine(state.life) })
			end
		end)
		if not ok then
			warn("[BitLeveling] the opening: " .. tostring(err))
		end
	end
	function actions.playIntro(firstTime: boolean?, toMenu: boolean?)
		Intro.play(ctx, introGui, state.info.intro, function()
			if firstTime then
				task.spawn(call, "setFlag", { key = "seenIntro", value = true })
				state.meta.flags = state.meta.flags or {}
				state.meta.flags.seenIntro = true
			end
			if firstTime or toMenu then
				actions.showMenu()
			end
			updateScene()
		end, { short = not firstTime })
	end

	-- a pack may word the two lessons about its own stats (pack.tutorial = { stats, fights })
	local packTutorial = (ctx.info and ctx.info.tutorial) or {}
	local statsLesson = packTutorial.stats or { title = "Four virtues", text = "Fortitude is your body, Prudence your mind, Temperance your calm, Justice your nerve. Sanity tilts every coin you flip: above zero you land heads more often, below zero less." }
	local fightsLesson = packTutorial.fights or { title = "Fights and checks", text = "Most risks are a quick check of one virtue. Real fights use your discipline, and its status builds with every heads. Disciplines are taught by organizations: you'll find one, or it'll find you." }
	local hunterTour = Theme.isHunter()
	-- (five steps, each at the thing it names; on a wide screen the hub's own tabs)
	local function hubTab(id: string): any
		local panel = side and side.wide and side.right
		return panel and panel.buttons and panel.buttons[id]
	end
	local TUTORIAL = {
		{
			target = function()
				return if hud.full then hud.left else hud.header
			end,
			title = "This is you",
			text = if hunterTour then "Your name, your class and your stats. Stats grow as you live." else "Your name, your age, your money and your stats. Stats grow as you live.",
		},
		-- (the opening) NEXT GOAL: what to do now, and why (UI/NextGoal)
		{
			target = function()
				local strip = hud.goalStrip
				return if strip and strip.Visible then strip else hud.header
			end,
			title = "Your next goal",
			text = "This line shows your next step. Tap it to get started.",
		},
		{ target = function() return hud.ageButton end, title = "Live a year", text = "Press +1 YEAR to live a year. Things happen, and some ask you to choose." },
		{
			target = function()
				return hubTab("activities") or hud.activitiesButton
			end,
			title = "Do things",
			text = "You get a few actions each year: train, study, work. Pick them in DO.",
		},
		{
			target = function()
				local panel = side and side.wide and side.right
				return if panel then panel.bar else hud.root:FindFirstChild("Nav")
			end,
			title = "Find things",
			text = "People, your story, your stats and the rest are one tap away up here.",
		},
		if hunterTour
			then { target = function() return hud.walkButton end, title = "Hunter hub", text = "Rank Day comes at 12, and your Hunter license with it. Then the city and its Gates are one press away." }
			else { target = function() return hud.lifeButton end, title = "Your life", text = "Career, people, gear and quests. Climb a career all the way to the top, or don't." },
	}

	function actions.startTutorial()
		showScreen("hud")
		Notices.aside()
		Tutorial.start(ctx, tutorialGui, TUTORIAL, function()
			task.spawn(call, "setFlag", { key = "tutorialDone", value = true })
			state.meta.flags = state.meta.flags or {}
			state.meta.flags.tutorialDone = true
		end)
	end

	local tutorialWaiting = false
	local function screenClear(): boolean
		return currentScreen == "hud"
			and #Sheets.stack == 0
			and closeEvent == nil
			and not state.applying
			and not state.cinema
			and not state.busy
			and not (state.life and state.life.pending)
	end
	function maybeTutorial()
		local flags = state.meta and state.meta.flags
		if (flags and flags.tutorialDone) or tutorialWaiting then
			return
		elseif Theme.isHunter() then
			return -- (one line at the moment you need it: UI/FirstTips. The tour is in Settings)
		end
		tutorialWaiting = true
		task.spawn(function()
			-- wait until nothing is on top of the HUD for a moment (up to a few minutes)
			local clearFor = 0
			for _ = 1, 400 do
				task.wait(0.5)
				clearFor = if screenClear() then clearFor + 0.5 else 0
				if clearFor >= 1.5 then
					break
				end
			end
			tutorialWaiting = false
			if screenClear() then
				actions.startTutorial()
			end
		end)
	end

	ctx.inCity = inLiveCity -- (UI/AdminMenu's answer: a card it made is in your life, out of sight here)

	-- THE FIRST TIME: one short line, at the thing it speaks of (UI/FirstTips)
	if Theme.isHunter() then
		local FirstTips = require(UI:WaitForChild("FirstTips")) :: any
		local function live(): any
			local m = script.Parent:FindFirstChild("HunterLive")
			local ok, HL = pcall(require, m :: any)
			return if ok then HL else nil
		end
		local function onScreen(o: any): boolean
			local p = o
			while p and not p:IsA("ScreenGui") do
				if p:IsA("GuiObject") and not p.Visible then
					return false
				end
				p = p.Parent
			end
			return p ~= nil and p.Enabled and o.AbsoluteSize.X > 4
		end
		local flagsOf = (state.meta and state.meta.flags) or {}
		local seen = table.clone(flagsOf)
		FirstTips.start({
			seen = seen,
			seenAt = onScreen,
			on = function(): boolean
				return not (state.meta and state.meta.settings and state.meta.settings.tips == false)
			end,
			save = function(id: string)
				call("setFlag", { key = id, value = true })
			end,
			key = function(action: string): string?
				-- (a controller's own buttons, when that is what they hold: UI/AllKeys)
				local ok, k = pcall(function()
					return (require(UI:WaitForChild("AllKeys")) :: any).label(action)
				end)
				return if ok then k else nil
			end,
			kind = function(): string
				return (require(UI:WaitForChild("AllKeys")) :: any).kind()
			end,
			find = function(name: string): any
				if name == "AgeUp" then
					return if hud.ageButton and onScreen(hud.ageButton) then hud.ageButton else nil
				elseif name == "NextGoal" then
					local goal = state.life and state.life.nextGoal
					return if goal and goal.action == "nextGate" and hud.goalStrip and onScreen(hud.goalStrip) then hud.goalStrip else nil
				elseif name == "WalkCity" then
					return if hud.walkButton and onScreen(hud.walkButton) then hud.walkButton else nil
				end
				for _, g in { "HunterLiveGui", "HunterCombatHud", "LifeSimParty", "HunterCornerGui", "MovementGui" } do
					local at = playerGui:FindFirstChild(g)
					local o = at and at:FindFirstChild(name, true)
					if o and o:IsA("GuiObject") and onScreen(o) then
						return o
					end
				end
				return nil
			end,
			facts = function(): any
				local city = inLiveCity()
				local HL = if city then live() else nil
				local top = Layers.top()
				local f: any = if HL and HL.tipFacts then HL.tipFacts() else {}
				f.city = city
				f.window = top and top.name
				local l = state.life
				f.life = if l and l.alive then { age = l.age, licensed = l.hw ~= nil and l.hw.licensed == true and l.hw.rank ~= nil } else nil
				-- (the tour points at one thing at a time: no tip beside it)
				f.busy = f.busy or tutorialGui:FindFirstChild("Tutorial") ~= nil or (not city and (currentScreen ~= "hud" or not hud.root.Visible or state.cinema or state.applying or state.busy or closeEvent ~= nil or (side.drawer and side.drawer.isOpen) == true))
				return f
			end,
		})
	end

	-- ── the side panels, the menu, family names, lore, the mod menu ──
	function actions.openLorePanel()
		side:open("lore")
	end

	-- GET MY LICENCE: one press, from the life screen's city button, NEXT GOAL or the Association
	function actions.getLicence()
		local res = call("getLicence", {})
		if res and res.ok == false then
			Alerts.push(res.error or "Try again in a moment.", { level = "info" })
		elseif res then
			applyResponse(res)
		end
		return res
	end

	local function intoCity(to: string?)
    local life=state.life
    if not life or not life.alive then return end
    local hw=life.hw or {}
    if hw.rewritten then
        Alerts.push("Open More to restore the Gate timeline.",{level="info"})
        return
    end

    -- (no licence yet: the button says GET MY LICENCE, and does it)
    if hw.canLicence then
        actions.getLicence()
        return
    end
    if life.age<12 or not hw.licensed or not hw.rank then
        Alerts.push(if life.age<12 then "The city opens at 12, after Rank Day." elseif life.pending then "Answer your card first." else "Rank Day comes first. Press +1 YEAR.",{level="info"})
        return
    end
    local res=call("hwWalk",{on=true,to=to})
    if res and res.ok==false then Alerts.push(res.error or "Finish your activity first.",{level="info"}) end
    if res and res.ok and res.toast then Alerts.push(res.toast,{level="info"}) end
end
	function actions.walkCity()
		intoCity()
	end
	-- (NEXT GOAL is a Gate: straight to the nearest one you can go into, server hwWalk)
	function actions.nextGate()
		intoCity("gate")
	end
	-- (NEXT GOAL is a land somebody told you about: into the city, and there at once, server hwWalk)
	function actions.roadOut()
		intoCity("road")
	end
	-- (NEXT GOAL is the Association's jobs: into the city, with the board open: a job is taken on the street)
	function actions.openJobs()
		intoCity("jobs")
	end
    function actions.reopenTimeline()
        local res=call("restoreTimeline",{})
        if res and res.ok then applyResponse(res) end
    end
    function actions.cityRaid()
        local res=call("publicRaid",{})
        if res then applyResponse(res) end
    end
	-- SKIP TO 12: from the button beside +1 YEAR, from a childhood's card, from MORE. A card that is up goes with it
	function actions.skipToTwelve()
		local life = state.life
		if not life or not life.alive or life.age >= 12 or state.busy or state.applying then
			return
		end
		Prompt.show(modalColumn, {
			title = "Skip to 12?",
			text = "You go straight to Rank Day. Your childhood still happens, but you don't get to play it, and you miss its small rewards.",
			buttons = {
				{ label = "Not now", style = "ghost" },
				{ label = "Skip to 12", style = "primary", onClick = function()
					task.spawn(function()
						local res = call("skipChildhood", {})
						if res then
							if closeEvent then
								local shut = closeEvent
								closeEvent = nil
								pcall(shut)
							end
							sound("ageUp")
							applyResponse(res)
						end
					end)
				end },
			},
		})
	end
-- (no CITY tab any more: what asked for it walks the city where there is one)
	function actions.openCityPanel()
		if Theme.isHunter() then
			actions.walkCity()
		else
			side:open("story")
		end
	end

	function actions.openStory()
		side:open("story")
	end

	function actions.openYouPanel()
		side:open("you")
	end
	function actions.openMorePanel()
		side:open("more")
	end
	function actions.openFamily()
		side:open("family")
	end

	function actions.openMenu()
		Settings.open(ctx, sheetColumn)
	end

	function actions.setSetting(key: string, value: any)
		-- (it works the moment it is pressed, whatever the server says and however long it takes; the keys are the
		-- one thing the server cleans first)
		if key ~= "controls" and state.meta then
			state.meta.settings = state.meta.settings or {}
			state.meta.settings[key] = value
			applySettings(state.meta.settings)
		end
		local turn = (state.settingTurn or 0) + 1
		state.settingTurn = turn
		local res = call("setSetting", { key = key, value = value })
		if res and res.meta then
			-- (only the newest press's answer: an older one would turn it back for a moment)
			if turn == state.settingTurn then
				state.meta = res.meta
				applySettings(state.meta.settings)
			end
		elseif not res and os.clock() > (state.unsaved or 0) then
			-- (said once in a while: a slider asks many times)
			state.unsaved = os.clock() + 12
			toast("Not saved. It works until you leave.", "warning")
		end
	end

	function actions.loadSurnames(after)
		local res = call("surnames")
		if res then
			state.surnames = res.surnames
			side:setSurnames(state.surnames)
			if after then
				after(res.surnames)
			end
		elseif after then
			after(nil, state.lastError)
		end
	end

	function actions.openSurnames()
		SurnameRoll.open(ctx, sheetColumn, state.surnames)
	end

	function actions.surnameRoll(after, premium: boolean?)
		local res = call("surnameRoll", { premium = premium == true })
		if res then
			state.surnames = res.surnames
			side:setSurnames(state.surnames)
			if res.kept then
				state.meta.surname = res.surnames.current
			end
		end
		after(res or { ok = false })
	end

	function actions.surnameAlbum(after)
		task.spawn(function()
			local res = call("surnameAlbum", {})
			if after then
				after(res and res.album)
			end
		end)
	end
	function actions.surnameKeep(keep: boolean, after)
		local res = call("surnameKeep", { keep = keep })
		if res then
			state.surnames = res.surnames
			state.meta.surname = res.surnames and res.surnames.current
			side:setSurnames(state.surnames)
			side:setMeta(state.meta)
		end
		after(res)
	end

	function actions.loadCodex(after)
		if codexCache then
			after(codexCache)
			return
		end
		local ok, res = pcall(function()
			return Request:InvokeServer("codex")
		end)
		if ok and type(res) == "table" and res.ok then
			codexCache = res.entries
			after(codexCache)
		else
			after(nil, type(res) == "table" and res.error)
		end
	end

	function actions.openLore(id: string)
		actions.loadCodex(function(entries, why)
			local entry = entries and entries[id]
			if not entry then
				if not entries then
					toast(why or "That page didn't load. Press it again.", "warning")
				end
				return
			end
			local sheet = Sheets.open(sheetColumn, entry.title)
			if entry.secret then
				Kit.caps({ Text = "Secret", FontFace = F.type, TextSize = 13, TextColor3 = C.strange, LayoutOrder = 1, ZIndex = 2, Parent = sheet.content })
			end
			Kit.text({ Text = Format.exact(entry.text), FontFace = F.serif, TextSize = 14, TextColor3 = C.text, LayoutOrder = 2, ZIndex = 2, Parent = sheet.content })
			ctx.music("lore")
			task.spawn(function()
				while not sheet.isClosed() do
					task.wait(0.5)
				end
				updateScene()
			end)
		end)
	end

	local adminSheet = nil
	function actions.openAdmin()
		if state.isAdmin then
			-- (v0.17) the same key or button closes it again
			if adminSheet and adminSheet.isClosed and not adminSheet.isClosed() and adminSheet.close then
				adminSheet.close()
				adminSheet = nil
				return
			end
			adminSheet = AdminMenu.open(ctx, quickColumn)
		end
	end

	-- (UI/Kit: a page that didn't load can open itself again)
	for name, fn in table.clone(actions) do
		if string.sub(name, 1, 4) == "open" and type(fn) == "function" then
			actions[name] = function(...)
				local args = table.pack(...)
				Kit.opener(function()
					fn(table.unpack(args, 1, args.n))
				end)
				return fn(...)
			end
		end
	end

	-- (v0.17) QUICK ACCESS: a small bar at the top right, on every screen. STORE for everyone
	-- (when the store is open); MOD for admins, who also get a key (`, or F2) and the chat command /mod.
	do
		local quickGui = new("ScreenGui", {
			Name = "LifeSimQuickBar",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			DisplayOrder = 52,
			Parent = playerGui,
		})
		-- (it starts at x 116: Roblox's own buttons hold the top-left corner, 12 to 104 px. On a
		-- phone every pill leads with its icon and keeps to a count, so the row fits beside them)
		local small = false
		pcall(function()
			-- (a screen just made has no size until its first frame: the window's then)
			local w = quickGui.AbsoluteSize.X
			if w <= 1 then
				w = workspace.CurrentCamera.ViewportSize.X
			end
			small = w > 1 and w < 700
		end)
		local bar = new("Frame", {
			Name = "QuickBar",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, if small then 6 else 8),
			Size = UDim2.new(1, -126, 0, if small then 44 else 32), -- (a thumb: 44)
			Parent = quickGui,
		}, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		-- (UI/Motion) every pill here, ours and the ones others add (ALERTS), lifts and squashes
		-- like a button, and bumps when what it says changes (a count going up)
		local function livePill(b: Instance)
			if not b:IsA("GuiButton") then
				return
			end
			Motion.attach(b :: any, { press = 0.92 })
			-- (an ImageButton has no Text: asking for its signal throws in a real place)
			if not b:IsA("TextButton") then
				return
			end
			b:GetPropertyChangedSignal("Text"):Connect(function()
				if (b :: any).Visible then
					Motion.bump(b)
				end
			end)
		end
		bar.ChildAdded:Connect(livePill)
		local function fitTopbar()
			local ok, inset = pcall(function()
				return GuiService.TopbarInset
			end)
			if ok and typeof(inset) == "Rect" and inset.Height > 20 and inset.Max.X > 200 then
				local h = math.min(small and 44 or 32, inset.Height - 8)
				bar.AnchorPoint = Vector2.new(1, 0.5)
				bar.Position = UDim2.fromOffset(inset.Max.X - 8, inset.Min.Y + inset.Height / 2)
				bar.Size = UDim2.fromOffset(math.max(120, inset.Width - 16), h)
			end
		end
		pcall(function()
			GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitTopbar)
		end)
		fitTopbar()
		local function pill(name: string, text: string, color: Color3, order: number, icon: string, onClick)
			local b = Kit.topPill({ name = name, text = if small then "" else text, order = order, parent = bar })
			if small then
				Emblem.iconPill(b, icon)
				Tip.attach(b, text)
			end
			b.Activated:Connect(onClick)
			return b
		end
		-- THE WALKED CITY's top right is BACK TO MY LIFE, the map, the bag and the menu
		-- (UI/CityMenu's corner). These pills lay over them there and took the press meant for
		-- MY LIFE: STORE and ALERTS stay in the life (the city's menu has News), and an admin's
		-- MOD steps to the corner's left; on a narrow phone, to the free left edge.
		local city: any = { out = false }
		city.box = new("Frame", { Name = "QuickCity", BackgroundTransparency = 1, Visible = false, Parent = quickGui }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = if small then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right }),
		})
		task.spawn(function()
			while quickGui.Parent do
				local out = inLiveCity()
				if out ~= city.out then
					city.out = out
					bar.Visible = not out
					city.box.Visible = out
					if city.mod then
						city.mod.Parent = if out then city.box else bar
					end
				end
				if out then
					-- (asked each time: a window measured before its first frame said a phone was wide, and
					-- MOD lay under Roblox's own buttons)
					local w = quickGui.AbsoluteSize.X
					local thin = if w > 1 then w < 700 else small
					city.box.UIListLayout.HorizontalAlignment = if thin then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right
					if thin then
						city.box.AnchorPoint = Vector2.zero
						-- (under the line a Gate or a boss speaks, UI/CombatHud "Spoken": it lay over its first word)
						city.box.Position, city.box.Size = UDim2.new(0, 8, 0.45, 46), UDim2.fromOffset(120, 44)
					else
						-- (326: the corner's four buttons, UI/CityMenu)
						city.box.AnchorPoint = bar.AnchorPoint
						city.box.Position = bar.Position - UDim2.fromOffset(326 + 14, 0)
						city.box.Size = UDim2.new(0, 160, bar.Size.Y.Scale, bar.Size.Y.Offset)
					end
					-- (it lay over a window's tabs on a tablet: under a window it steps back, as the corner does)
					city.box.Visible = not Layers.up()
				end
				task.wait(0.2)
			end
		end)
		if ctx.info and (ctx.info.storeOpen or (ctx.info.storeOpen == nil and not ctx.info.fanWork)) then
			pill("QuickStore", "STORE", Theme.tint.gold, 1, "tab.store", function()
				actions.openStore()
			end)
		end
		if state.isAdmin then
			-- (the key is on the button: client/Binds "mod", changed in Settings > Controls)
			local mod = pill("QuickMod", "MOD", C.crimsonHi, 2, "act.tool", function()
				actions.openAdmin()
			end)
			city.mod = mod
			AdminMenu.hook(ctx, actions.openAdmin)
			local okB, Binds = pcall(require, script.Parent:FindFirstChild("Binds") :: any)
			if okB and not small and UserInputService.KeyboardEnabled then
				Binds.rules().adminShown = true
				local function label()
					mod.Text = "MOD [" .. Binds.label("mod") .. "]"
				end
				Binds.onChange(label)
				label()
			end
			pcall(function()
				local cmd = Instance.new("TextChatCommand")
				cmd.Name = "LifeSimModMenu"
				cmd.PrimaryAlias = "/mod"
				cmd.SecondaryAlias = "/admin"
				cmd.Parent = TextChatService
				cmd.Triggered:Connect(function()
					actions.openAdmin()
				end)
			end)
		end
	end

	-- the mod menu talks to the server directly (it shouldn't wait behind a life action)
	function actions.adminCall(payload, after)
		local ok, res = pcall(function()
			if payload.op == "__state" then
				return Request:InvokeServer("adminState", { known = payload.known == true })
			end
			return Request:InvokeServer("admin", payload)
		end)
		after(if ok and type(res)=="table" then res else {ok=false,error="Could not reach the server."})
	end

	function actions.continueHeir(id: number)
		local res = call("continueHeir", { id = id })
		if res then
			showScreen("hud")
			applyResponse(res)
		end
	end

	function actions.showNewLife(full: boolean?)
		-- (a game with the one-screen creator: every new life starts there, at its first step,
		-- WHERE (a country, then a city). The long file is only its MORE button: before, the death
		-- screen's "Begin a new life" opened the long file, which has no countries at all.)
		local info = state.info or {}
		if not full and ((info.buildPresets and #info.buildPresets > 0) or state.talent or info.modernCreator) then
			actions.showQuickStart(state.mode or (info.modes and info.modes[1] and info.modes[1].id) or nil)
			return
		end
		showScreen("newLife")
		newLifeScreen.refresh()
		ctx.music("creator")
	end

	function actions.releaseLantern(id: string, after)
		local res = call("releaseLantern", { id = id })
		if res then
			state.meta = res.meta
			toast(state.info.meta.releaseToast or "The lantern drifts out over the water.")
			if after then
				after()
			end
		end
	end

	function actions.unlockCosmetic(category: string, id: string, after)
		local res = call("unlockCosmetic", { category = category, id = id })
		if res then
			state.meta = res.meta
			sound("coin")
			if after then
				after()
			end
		end
	end

	-- a mode bought with Light (from the hub's Light tab)
	function actions.unlockMode(modeId: string, after)
		local res = call("unlockMode", { id = modeId })
		if res then
			state.meta = res.meta or state.meta
			side:setMeta(state.meta)
			if res.toast then
				Celebrate.banner(ctx, toastColumn, { title = "Unlocked", sub = res.toast, color = CELEBRATIONS.purchase.color })
			end
		end
		if after then
			after()
		end
	end

	function actions.unlockOrigin(id: string, after)
		local res = call("unlockOrigin", { id = id })
		if res then
			state.meta = res.meta
			if after then
				after()
			end
		end
	end

	-- ── live updates from the server (linked friends, invites) ──
	local invitePrompts = {}
	Push.OnClientEvent:Connect(function(payload)
		if mine ~= run then
			return
		end
		-- whatever arrived, a card it brought (or one it found closed) ends up on screen
		task.delay(0.4, ensureDecision)
		if type(payload) ~= "table" then
			return
		end
		-- (the one shape the server's notices have: client/Notices says what each field is)
		if type(payload.notice) == "table" then
			Notices.send(payload.notice)
		end
		if payload.noticeEnd then
			Notices.finish(payload.noticeEnd)
		end
		-- (a chest, a box, a gift opened: what was in it, at once)
		if type(payload.opened) == "table" then
			Notices.opened(payload.opened)
		end
		if payload.toast and not payload.gateAlert and not (payload.celebrate and CELEBRATIONS[payload.celebrate]) then
			-- (an older server line: a warning or a danger is worth waiting for, the rest is only
			-- said when the screen is free)
			local loud = payload.toastLevel == "warning" or payload.toastLevel == "danger"
			-- (toastHow: what to do about what's in front of you. In a fight it's the fight's own line)
			toast(payload.toast, { notice = if payload.toastHow then "how" elseif loud then "important" else "say", level = if type(payload.toastLevel) == "string" then payload.toastLevel else nil, title = if type(payload.toastTitle) == "string" then payload.toastTitle else nil })
		end
		-- (v0.20) a forge station in the city opened the Forge for us
		if payload.openForge then
			actions.openForge(payload.forge)
		end
		-- (the estate) the Association's desk and its crafting bench in the city
		if payload.openAssoc then
			actions.openAssociation(payload.assoc, if type(payload.assocTab) == "string" then payload.assocTab else nil)
		end
		if payload.openCraft then
			actions.openCraft()
		end
		-- a place's desk, a caller, a lot with nothing on it yet: MY PLACES at that page
		if type(payload.openPlaces) == "table" then
			actions.openPlaces(nil, payload.openPlaces)
		end
		-- the guild tower's table, the hangar's desk
		if payload.openGuild and actions.openGuild then
			actions.openGuild()
		end
		-- a wardrobe at home
		if payload.openWardrobe then
			actions.openWardrobe()
		end
		if payload.openTaxi then
			pcall(function()
				(require(script.Parent:WaitForChild("HunterLive", 2)) :: any).openTaxi()
			end)
		end
		-- a gear rack (the home's) opened the life's Gear page
		if payload.openGear then
			actions.openGear()
		end
		-- the Auction House: its stand in the city opens it; a sale, a win or an outbid refreshes it
		if payload.openAuction then
			actions.openAuctionHouse()
		elseif type(payload.auction) == "table" then
			pcall(function()
				(require(UI:WaitForChild("MarketUI", 2)) :: any).refresh()
			end)
		end
		-- the HQ's rankings board: the Hunter rankings (UI/HunterBoard's RANKINGS tab)
		if payload.hunterRanks then
			pcall(function()
				local Board = require(UI:WaitForChild("HunterBoard", 2)) :: any
				Board.open(partyGui, call, nil, { tab = "ranks" })
			end)
		end
		-- (guilds) a Gate alert, the HQ's auction board, a fresh guild view (UI/GuildUi)
		if okGuild and GuildUi and (payload.gateAlert or payload.gateAuction or payload.guilds) then
			pcall(GuildUi.onPush, payload)
		end
		-- (guild wars, trades, parties: UI/GuildWar, UI/Together)
		if payload.guildWar or payload.guildWarOffer then
			pcall(function()
				(require(script.Parent:WaitForChild("MusicWatch", 2)) :: any).guildWar(payload.guildWar)
			end)
			pcall(function()
				(require(UI:WaitForChild("GuildWar", 2)) :: any).onPush(partyGui, call, payload, toast)
			end)
		end
		if payload.trade ~= nil or payload.tradeOffer or payload.partyAsk or payload.spotlight then
			pcall(function()
				(require(UI:WaitForChild("Together", 2)) :: any).onPush(partyGui, call, payload, toast)
			end)
		end
		-- (the friend they can go back to: the title's first button. It's over: one line, on the title where
		-- the button stood, or as a notice when they are past it)
		if payload.backTo ~= nil or payload.gateOver then
			state.backTo = if type(payload.backTo) == "table" then payload.backTo else nil
			state.near = if type(payload.near) == "table" then payload.near else state.near
			if title and title.setBack then
				title.setNear(state.near)
				title.setBack(state.backTo, payload.gateOver)
			elseif payload.gateOver and (currentScreen == nil or currentScreen == "loading") then
				state.gateOver = payload.gateOver -- (the title is on its way)
			elseif payload.gateOver then
				Notices.send({ level = "important", tone = "good", key = "gateseat", text = payload.gateOver })
			end
		end
		-- (a friend asks you to their own server; the way there and back: UI/FriendsPlay)
		if payload.friendAsk or payload.friendTrip or payload.friendServer then
			pcall(function()
				(require(UI:WaitForChild("FriendsPlay", 2)) :: any).push(payload, call, toast)
			end)
		end
		-- AN INVITATION from another player: a small card. Its answer opens the question itself, so
		-- nobody's screen is taken by somebody else.
		local function ask(key: string, title: string, line: string, question: any)
			Notices.send({
				level = "important", key = key, title = title, text = line, icon = "tab.crew", hold = 20, asks = true,
				actions = {
					{ text = "Answer", onClick = function()
						Prompt.show(modalColumn, question)
					end },
					{ text = question.buttons[1].label, onClick = question.buttons[1].onClick },
				},
			})
		end
		-- (a Monarch's outfit put on or off; a set that came with a rank between two life actions)
		if payload.crownWorn ~= nil and ctx.crownWorn then
			pcall(ctx.crownWorn, payload.crownWorn)
		end
		if payload.unlocked and not payload.applyAll and Theme.isHunter() then
			pcall(ctx.unlockedMoment, payload.unlocked)
		end
		-- a whole response pushed to us (a crew age-up, a duel we started): play it like our own
		if payload.applyAll then
			task.spawn(applyResponse, payload)
			return
		end
		-- (v0.16) a crewmate is fighting a big boss: step in?
		if payload.battleInvite then
			local inv = payload.battleInvite
			-- (BitLeveling) a Gate over your rank: you'd be carried, for reduced rewards (Engine/Carry);
			-- saying yes here is saying yes to that
			local carry = type(inv.carry) == "table" and inv.carry or nil
			local text = if inv.walk
				then string.format("%s has gone into a Gate after %s. Go through after them and fight beside them in there.", tostring(inv.hostName or (if Theme.isHunter() then "A teammate" else "Your crewmate")), tostring(inv.boss or "its boss"))
				else string.format("%s is fighting %s. Every fighter chooses their own move, every turn.", tostring(inv.hostName or (if Theme.isHunter() then "A teammate" else "Your crewmate")), tostring(inv.boss or "a boss"))
			if carry and type(carry.words) == "string" then
				text ..= "\n\n" .. carry.words
			end
			ask("battle|" .. tostring(inv.host), "JOIN THE FIGHT", string.format("%s is up against %s.", tostring(inv.hostName or "A teammate"), tostring(inv.boss or "a boss")), {
				title = if carry then "Go in carried?" elseif inv.walk then "Go in with them?" else "Join the fight?",
				text = text,
				buttons = {
					{ label = "Not this time", style = "ghost", onClick = function() end },
					{ label = if carry then "Go in carried" elseif inv.walk then "Go in" else "Join", style = "danger", onClick = function()
						task.spawn(function()
							local res = call("battleJoin", { host = inv.host, carried = if carry then true else nil })
							if res then
								applyResponse(res)
							end
						end)
					end },
				},
			})
		end
		-- (v0.17) a duel: the other side's move came in, or it's over
		if payload.duelDone then
			task.spawn(applyResponse, payload)
		elseif type(payload.duel) == "table" and payload.duel.me then
			openDuel(payload.duel)
		end
		-- (v0.16) a turn of a fight you're in, decided by someone else's move
		if payload.battleDone then
			task.spawn(finishBattle, payload.battleDone)
		elseif payload.battle == false then
			closeBattle()
		elseif type(payload.battle) == "table" and payload.battle.boss then
			openBattle(payload.battle)
		end
		if payload.duelInvite then
			local inv = payload.duelInvite
			ask("duel|" .. tostring(inv.userId), if inv.rough then "A BLOOD DUEL" else "A DUEL", tostring(inv.name) .. " challenges you.", {
				title = if inv.rough then "A blood duel" else "A duel",
				text = string.format(
					"%s challenges you: %s%s.%s",
					inv.name,
					inv.character or "",
					if inv.style then " (" .. inv.style .. ")" else "",
					if inv.rough then "\nYou both play rough: it goes to the end. Yield in time, or the loser dies.\nFought in turns: you both choose every move." else "\nFirst real blood wins. Nobody dies.\nFought in turns: you both choose every move."
				),
				buttons = {
					{ label = "Decline", style = "ghost", onClick = function()
						task.spawn(call, "duelRespond", { userId = inv.userId, accept = false })
					end },
					{ label = "Fight", style = if inv.rough then "danger" else "primary", onClick = function()
						task.spawn(function()
							local res = call("duelRespond", { userId = inv.userId, accept = true })
							if res then
								showScreen("hud")
								applyResponse(res)
							end
						end)
					end },
				},
			})
		end
		if payload.world then
			local w = payload.world
			state.world = if w.ended then nil else w
			hud.setWorld(state.world)
			side:setWorld(state.world)
			Celebrate.banner(ctx, toastColumn, {
				title = if w.ended then (w.name .. " is over") else w.headline,
				sub = w.text,
				color = if w.ended then C.sub elseif w.tone == "danger" then C.crimsonHi else C.accentHi,
				notice = "news",
			})
			updateScene()
		end
		if payload.crew ~= nil then
			state.crew = payload.crew or nil
			hud:setCrewAge(state.crew and state.crew.age)
			if ctx.crewSheetRefresh then
				ctx.crewSheetRefresh()
			end
			if ctx.lobbyRefresh then
				ctx.lobbyRefresh()
			end
			-- the captain moved the run on: close the old stage card
			local run = runPending()
			local key = if run then tostring(run.id) .. ":" .. tostring(run.step) else nil
			if closeEvent and openRunKey and key ~= openRunKey then
				closeEvent()
				closeEvent = nil
				openRunKey = nil
			end
			updateScene()
		end
		if payload.crewInvite then
			local inv = payload.crewInvite
			ask("crew|" .. tostring(inv.userId), "AN INVITE", tostring(inv.name) .. " wants you in their lobby.", {
				title = "Join their lobby?",
				text = inv.name .. " wants you in. You'd start new lives together, and can run " .. Theme.word("expedition", "expedition") .. "s as a " .. Theme.word("crew", "crew") .. ".",
				buttons = {
					{ label = "Not now", style = "ghost", onClick = function()
						task.spawn(actions.crewCall, "crewRespond", { userId = inv.userId, accept = false })
					end },
					{ label = "Join", style = "primary", onClick = function()
						task.spawn(function()
							actions.crewCall("crewRespond", { userId = inv.userId, accept = true }, function(res)
								-- their lobby is open: straight in (unless a life is in the way of it)
								local crew = res and res.crew
								if crew and crew.lobby and (currentScreen == "menu" or currentScreen == "lobby" or not (state.life and state.life.alive)) then
									actions.openLobby()
								elseif crew and crew.lobby then
									toast("You're in. The lobby is under Menu > With friends.")
								end
							end)
						end)
					end },
				},
			})
		end
		if payload.lobbyOpened and state.crew then
			-- someone in your crew opened the lobby
			if currentScreen == "menu" then
				task.spawn(actions.openLobby)
			else
				toast(tostring(payload.lobbyOpened.name or "Someone") .. " opened the lobby: Menu, then With friends.", { notice = "important", key = "lobby" })
			end
		end
		if payload.readyCheck and state.crew and state.crew.proposal and not state.crew.proposal.youReady then
			local proposal = state.crew.proposal
			ask("ready", "READY TO SET OUT?", tostring(proposal.name) .. ": your team is waiting for your answer.", {
				title = "Ready to set out?",
				text = "Your " .. (if Theme.isHunter() then "team leader" else "captain") .. " wants to go: " .. proposal.name .. ". " .. (proposal.desc or ""),
				buttons = {
					{ label = "Not ready", style = "ghost", onClick = function()
						task.spawn(actions.crewCall, "crewReady", { accept = false })
					end },
					{ label = "Ready", style = "primary", onClick = function()
						task.spawn(actions.crewCall, "crewReady", { accept = true })
					end },
				},
			})
		end
		if payload.celebrate and CELEBRATIONS[payload.celebrate] then
			Celebrate.banner(ctx, toastColumn, { title = CELEBRATIONS[payload.celebrate].title, sub = payload.toast, color = CELEBRATIONS[payload.celebrate].color })
		end
		if payload.clash then
			task.spawn(function()
				state.applying = true
				-- (v0.18) a fight that fails to play never leaves the screen thinking it's busy
				local okClash, errClash = pcall(playClash, payload.clash)
				state.applying = false
				if not okClash then
					warn("[LifeSim] clash failed: " .. tostring(errClash))
				end
				task.defer(ctx.actions.showDecision)
			end)
		end
		if payload.news then
			chatNews(payload.news.text, payload.news.tone)
			Notices.send({ level = "news", text = payload.news.text })
		end
		if payload.holds then
			side:setHolds(payload.holds)
		end
		if payload.chronicle then
			side:addChronicle(payload.chronicle)
		end
		if payload.daily ~= nil then
			side:setDaily(payload.daily)
		end
		if payload.codexNew then
			loreFound(payload.codexNew)
		end
		if payload.together and payload.life then
			-- the host started everyone's lives: the lobby (or the crew sheet) goes away first
			state.together = false
			if lobbyView then
				lobbyView.destroy()
				lobbyView = nil
			end
			closeAllSheets()
			task.spawn(arrive, payload)
			return
		end
		if payload.invite and not invitePrompts[payload.invite.userId] then
			local inv = payload.invite
			invitePrompts[inv.userId] = true
			Prompt.show(modalColumn, {
				title = "Link lives?",
				text = inv.name .. " wants to link lives with you. Linked friends show up in each other's lives and can help each other out.",
				buttons = {
					{ label = "Not now", style = "ghost", onClick = function()
						invitePrompts[inv.userId] = nil
						task.spawn(actions.linkRespond, inv.userId, false)
					end },
					{ label = "Link", style = "primary", onClick = function()
						invitePrompts[inv.userId] = nil
						task.spawn(actions.linkRespond, inv.userId, true)
					end },
				},
			})
		end
		if payload.meta then
			state.meta = payload.meta
			side:setMeta(state.meta)
		end
		if payload.life and staleLife(payload.life) then
			payload.life = nil -- (v0.18) older than what this screen has: the rest of it still counts
		end
		if payload.life then
			state.life = payload.life
			if payload.entries then
				hud:appendEntries(payload.entries)
				celebrate(payload.entries)
			end
			hud:setLife(payload.life)
			side:setLife(payload.life)
			updateScene()
			askOfficeName()
			-- (v0.17) a fight that started from somewhere else (the mod menu)
			if type(payload.life.battle) == "table" and payload.life.battle.boss then
				openBattle(payload.life.battle)
			end
			if not payload.life.alive and payload.lantern then
				task.spawn(function()
					task.wait(1.2)
					showScreen("death")
					deathScreen.show(payload.lantern, payload.life)
				end)
			elseif payload.life.alive and not state.busy and not state.applying then
				-- something arrived that needs a decision (a world event, the next crew stage)
				if payload.life.pending then
					openEvent()
				elseif runPending() then
					actions.openRun()
				end
			end
		elseif payload.crew ~= nil and runPending() and not closeEvent then
			actions.openRun()
		end
	end)

	-- the daily streak, once the first screen is up
	if hello.daily and not useTitle then
		task.delay(1.5, function()
			Celebrate.daily(ctx, modalColumn, hello.daily)
		end)
	elseif hello.daily and state.meta and state.meta.flags and state.meta.flags.seenIntro then
		-- (a title first, BitLeveling: after PLAY, when the life screen has been clear for a moment. A
		-- first visit has enough to take in: theirs starts tomorrow)
		task.spawn(function()
			local clear = 0
			for _ = 1, 3600 do
				task.wait(0.5)
				clear = if screenClear() and state.life ~= nil and state.life.alive and hud.root.Visible and Layers.top() == nil then clear + 1 else 0
				if clear == 3 then
					Celebrate.daily(ctx, modalColumn, hello.daily)
					return
				end
			end
		end)
	end

	-- ── initial screen ──
	if hello.life and hello.life.alive then
		side:setLife(hello.life)
	end
	local firstJoin = not (state.meta and state.meta.flags and state.meta.flags.seenIntro)
	local introPref = (state.meta and state.meta.settings and state.meta.settings.intro) or "short"
	if useTitle and (hello.life == nil or hello.life.alive) then
		-- (BitLeveling) the opening has played (client/OpeningCutscene): the title, then PLAY
		state.life = hello.life
		state.backTo = state.backTo or (if type(hello.backTo) == "table" then hello.backTo else nil)
		state.near = state.near or (if type(hello.near) == "table" then hello.near else nil)
		if hello.life then
			hud:resetLog(hello.log or {})
			hud:setLife(hello.life)
		end
		if firstJoin then
			task.spawn(call, "setFlag", { key = "seenIntro", value = true })
		end
		if hello.life and hello.life.battle and hello.life.battle.physical then
			showScreen("hud")
			task.defer(function() call("dungeonEnter", {}) end)
		elseif player:GetAttribute("Arrived") == "lobby" then
			-- (with your party: everyone waits in the lobby until the host starts)
			actions.showTitleMenu(false)
			task.spawn(function()
				for _ = 1, 8 do
					actions.openLobby()
					if currentScreen == "lobby" then
						break
					end
					task.wait(1)
				end
			end)
		elseif player:GetAttribute("Arrived") and player:GetAttribute("Arrived") ~= "menu" and hello.life then
			-- (from another server, with your friends or after them: straight back to where you were)
			showScreen("hud")
			if player:GetAttribute("Arrived") == "city" or player:GetAttribute("Arrived") == "back" then
				task.spawn(function()
					pcall(function()
						Request:InvokeServer("openingDone", { openingFinished = true })
					end)
					if player:GetAttribute("Arrived") == "city" then
						actions.walkCity()
						return
					end
					-- (GO BACK TO KAI, pressed on the server they came from: the second half of that press)
					local res = call("frBack", {})
					if res and res.toast then
						toast(res.toast, "good")
					end
				end)
			elseif hello.life.pending then
				openEvent()
			end
		else
			actions.showTitleMenu(false)
		end
	elseif firstJoin then
		state.life = hello.life
		showScreen("menu")
		actions.playIntro(true)
	elseif introPref ~= "off" and (hello.life == nil or hello.life.alive) then
		-- every join: the title sting, then the mode select (Continue is on top)
		state.life = hello.life
		if hello.life then
			hud:resetLog(hello.log or {})
			hud:setLife(hello.life)
		end
		showScreen("menu")
		if introPref == "full" then
			actions.playIntro(true)
		else
			actions.playIntro(false, true)
		end
	elseif hello.life == nil then
		actions.showMenu()
	elseif hello.life.alive then
		state.life = hello.life
		showScreen("hud")
		hud:resetLog(hello.log or {})
		hud:setLife(hello.life)
		if hello.life.pending then
			openEvent()
		end
	else
		state.life = hello.life
		showScreen("death")
		if hello.lantern then
			deathScreen.show(hello.lantern, hello.life)
		else
			actions.showNewLife()
		end
	end
end

return App
